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

if (!$db) {
    http_response_code(500);
    echo json_encode(array("message" => "Koneksi database gagal."));
    exit();
}

// Deteksi Content-Type (JSON atau multipart/form-data)
$content_type = isset($_SERVER["CONTENT_TYPE"]) ? trim($_SERVER["CONTENT_TYPE"]) : '';
$post_id = null;
$user_id = null;
$caption = null;

if (strpos($content_type, 'application/json') !== false) {
    $data = json_decode(file_get_contents("php://input"));
    $post_id = isset($data->post_id) ? htmlspecialchars(strip_tags($data->post_id)) : null;
    $user_id = isset($data->user_id) ? htmlspecialchars(strip_tags($data->user_id)) : null;
    $caption = isset($data->caption) ? htmlspecialchars(strip_tags($data->caption)) : '';
} else {
    $post_id = isset($_POST['post_id']) ? htmlspecialchars(strip_tags($_POST['post_id'])) : null;
    $user_id = isset($_POST['user_id']) ? htmlspecialchars(strip_tags($_POST['user_id'])) : null;
    $caption = isset($_POST['caption']) ? htmlspecialchars(strip_tags($_POST['caption'])) : '';
}

if (empty($post_id) || empty($user_id)) {
    http_response_code(400);
    echo json_encode(array("message" => "post_id dan user_id wajib diisi."));
    exit();
}

try {
    // 1. Cek apakah postingan ada dan validasi kepemilikan
    $query_check = "SELECT id, user_id, image FROM posts WHERE id = :post_id LIMIT 1";
    $stmt_check = $db->prepare($query_check);
    $stmt_check->bindParam(":post_id", $post_id);
    $stmt_check->execute();

    if ($stmt_check->rowCount() == 0) {
        http_response_code(404);
        echo json_encode(array("message" => "Postingan tidak ditemukan."));
        exit();
    }

    $existing_post = $stmt_check->fetch(PDO::FETCH_ASSOC);

    // Validasi apakah user yang meminta adalah pengunggah asli postingan
    if ((string)$existing_post['user_id'] !== (string)$user_id) {
        http_response_code(403);
        echo json_encode(array("message" => "Akses ditolak. Anda hanya dapat mengedit postingan milik Anda sendiri."));
        exit();
    }

    $image_path = $existing_post['image']; // Default pakai gambar lama

    // 2. Cek apakah ada upload gambar baru
    if (isset($_FILES['image']) && $_FILES['image']['error'] !== UPLOAD_ERR_NO_FILE) {
        $file = $_FILES['image'];

        if ($file['error'] !== UPLOAD_ERR_OK) {
            http_response_code(400);
            echo json_encode(array("message" => "Terjadi kesalahan saat mengunggah file."));
            exit();
        }

        $max_size = 5 * 1024 * 1024;
        if ($file['size'] > $max_size) {
            http_response_code(400);
            echo json_encode(array("message" => "Ukuran file terlalu besar. Maksimal 5MB."));
            exit();
        }

        $file_info = pathinfo($file['name']);
        $extension = strtolower($file_info['extension'] ?? '');

        $allowed_extensions = array('jpg', 'jpeg', 'png', 'webp');
        $finfo = finfo_open(FILEINFO_MIME_TYPE);
        $mime_type = finfo_file($finfo, $file['tmp_name']);
        finfo_close($finfo);

        $allowed_mimes = array('image/jpeg', 'image/jpg', 'image/png', 'image/webp');

        if (!in_array($extension, $allowed_extensions) || !in_array($mime_type, $allowed_mimes)) {
            http_response_code(400);
            echo json_encode(array("message" => "Format file tidak didukung. Hanya file gambar JPG/PNG/WEBP yang diperbolehkan."));
            exit();
        }

        $target_dir = "../../uploads/posts/";
        if (!is_dir($target_dir)) {
            mkdir($target_dir, 0777, true);
        }

        $new_filename = uniqid('post_', true) . '.' . $extension;
        $target_file = $target_dir . $new_filename;

        if (move_uploaded_file($file['tmp_name'], $target_file)) {
            $image_path = "uploads/posts/" . $new_filename;
        } else {
            http_response_code(500);
            echo json_encode(array("message" => "Gagal menyimpan file gambar ke server."));
            exit();
        }
    }

    // 3. Update postingan ke database
    $query_update = "
        UPDATE posts 
        SET caption = :caption, image = :image, updated_date = NOW() 
        WHERE id = :post_id AND user_id = :user_id
    ";
    $stmt_update = $db->prepare($query_update);
    $stmt_update->bindParam(":caption", $caption);
    $stmt_update->bindParam(":image", $image_path);
    $stmt_update->bindParam(":post_id", $post_id);
    $stmt_update->bindParam(":user_id", $user_id);

    if ($stmt_update->execute()) {
        http_response_code(200);
        echo json_encode(array(
            "message" => "Postingan berhasil diperbarui.",
            "post" => array(
                "id" => $post_id,
                "caption" => $caption,
                "image" => $image_path
            )
        ));
    } else {
        http_response_code(503);
        echo json_encode(array("message" => "Gagal memperbarui postingan."));
    }

} catch(PDOException $e) {
    http_response_code(500);
    echo json_encode(array("message" => "Error: " . $e->getMessage()));
}
?>


