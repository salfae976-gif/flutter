<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Max-Age: 3600");
header("Access-Control-Allow-Headers: Content-Type, Access-Control-Allow-Headers, Authorization, X-Requested-With, ngrok-skip-browser-warning");

if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    http_response_code(200);
    exit(0);
}

require_once '../../config/Database.php';

$database = new Database();
$db = $database->getConnection();

// Karena menggunakan multipart/form-data, data teks diambil dari $_POST
$user_id = isset($_POST['user_id']) ? htmlspecialchars(strip_tags($_POST['user_id'])) : null;
$caption = isset($_POST['caption']) ? htmlspecialchars(strip_tags($_POST['caption'])) : null;

if (!empty($user_id)) {
    $image_path = null;

    // Cek apakah ada file gambar yang diupload
    if (isset($_FILES['image']) && $_FILES['image']['error'] !== UPLOAD_ERR_NO_FILE) {
        $file = $_FILES['image'];

        // 1. Cek error upload
        if ($file['error'] !== UPLOAD_ERR_OK) {
            http_response_code(400);
            echo json_encode(array("message" => "Terjadi kesalahan saat mengunggah file."));
            exit();
        }

        // 2. Validasi ukuran file (Maksimal 5MB = 5 * 1024 * 1024 byte)
        $max_size = 5 * 1024 * 1024;
        if ($file['size'] > $max_size) {
            http_response_code(400);
            echo json_encode(array("message" => "Ukuran file terlalu besar. Maksimal 5MB."));
            exit();
        }

        // 3. Validasi ekstensi & tipe MIME (JPG / JPEG / PNG / WEBP)
        $file_info = pathinfo($file['name']);
        $extension = strtolower($file_info['extension'] ?? '');

        $allowed_extensions = array('jpg', 'jpeg', 'png', 'webp');
        $finfo = finfo_open(FILEINFO_MIME_TYPE);
        $mime_type = finfo_file($finfo, $file['tmp_name']);
        finfo_close($finfo);

        $allowed_mimes = array('image/jpeg', 'image/jpg', 'image/png', 'image/webp');

        if (!in_array($extension, $allowed_extensions) || !in_array($mime_type, $allowed_mimes)) {
            http_response_code(400);
            echo json_encode(array("message" => "Format file tidak didukung. Gunakan gambar JPG, PNG, atau WEBP."));
            exit();
        }

        // 4. Tentukan folder penyimpanan khusus
        $target_dir = "../../uploads/posts/";
        if (!is_dir($target_dir)) {
            mkdir($target_dir, 0777, true);
        }

        // Buat nama file unik agar tidak bentrok
        $new_filename = uniqid('post_', true) . '.' . $extension;
        $target_file = $target_dir . $new_filename;

        // Pindahkan file ke folder tujuan
        if (move_uploaded_file($file['tmp_name'], $target_file)) {
            // Path relatif yang disimpan ke database
            $image_path = "uploads/posts/" . $new_filename;
        } else {
            http_response_code(500);
            echo json_encode(array("message" => "Gagal menyimpan file gambar ke server."));
            exit();
        }
    }

    try {
        $query = "INSERT INTO posts (user_id, caption, image) VALUES (:user_id, :caption, :image)";
        $stmt = $db->prepare($query);

        $stmt->bindParam(":user_id", $user_id);
        $stmt->bindParam(":caption", $caption);
        $stmt->bindParam(":image", $image_path);

        if ($stmt->execute()) {
            http_response_code(201);
            echo json_encode(array(
                "message" => "Post was created successfully.",
                "post" => array(
                    "id" => $db->lastInsertId(),
                    "user_id" => $user_id,
                    "caption" => $caption,
                    "image" => $image_path
                )
            ));
        } else {
            http_response_code(503);
            echo json_encode(array("message" => "Unable to create post."));
        }
    } catch(PDOException $e) {
        http_response_code(500);
        echo json_encode(array("message" => "Error: " . $e->getMessage()));
    }
} else {
    http_response_code(400);
    echo json_encode(array("message" => "Unable to create post. user_id is required."));
}
?>

