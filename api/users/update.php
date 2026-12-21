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

// Deteksi Content-Type
$content_type = isset($_SERVER["CONTENT_TYPE"]) ? trim($_SERVER["CONTENT_TYPE"]) : '';
$user_id = null;
$name = null;
$username = null;
$bio = '';

if (strpos($content_type, 'application/json') !== false) {
    $data = json_decode(file_get_contents("php://input"));
    $user_id = isset($data->user_id) ? htmlspecialchars(strip_tags($data->user_id)) : null;
    $name = isset($data->name) ? htmlspecialchars(strip_tags($data->name)) : null;
    $username = isset($data->username) ? htmlspecialchars(strip_tags($data->username)) : null;
    $bio = isset($data->bio) ? htmlspecialchars(strip_tags($data->bio)) : '';
} else {
    $user_id = isset($_POST['user_id']) ? htmlspecialchars(strip_tags($_POST['user_id'])) : null;
    $name = isset($_POST['name']) ? htmlspecialchars(strip_tags($_POST['name'])) : null;
    $username = isset($_POST['username']) ? htmlspecialchars(strip_tags($_POST['username'])) : null;
    $bio = isset($_POST['bio']) ? htmlspecialchars(strip_tags($_POST['bio'])) : '';
}

if (empty($user_id) || empty($name) || empty($username)) {
    http_response_code(400);
    echo json_encode(array("message" => "user_id, name, dan username wajib diisi."));
    exit();
}

try {
    // 1. Cek keberadaan user
    $query_check = "SELECT id, avatar, username FROM users WHERE id = :user_id LIMIT 1";
    $stmt_check = $db->prepare($query_check);
    $stmt_check->bindParam(":user_id", $user_id);
    $stmt_check->execute();

    if ($stmt_check->rowCount() == 0) {
        http_response_code(404);
        echo json_encode(array("message" => "User tidak ditemukan."));
        exit();
    }

    $existing_user = $stmt_check->fetch(PDO::FETCH_ASSOC);

    // 2. Cek keunikan username jika diubah
    if ($username !== $existing_user['username']) {
        $query_unique = "SELECT id FROM users WHERE username = :username AND id != :user_id LIMIT 1";
        $stmt_unique = $db->prepare($query_unique);
        $stmt_unique->bindParam(":username", $username);
        $stmt_unique->bindParam(":user_id", $user_id);
        $stmt_unique->execute();

        if ($stmt_unique->rowCount() > 0) {
            http_response_code(400);
            echo json_encode(array("message" => "Username '$username' sudah digunakan oleh pengguna lain."));
            exit();
        }
    }

    $avatar_path = $existing_user['avatar']; // Default pakai avatar lama

    // 3. Proses upload avatar baru jika ada
    if (isset($_FILES['avatar']) && $_FILES['avatar']['error'] !== UPLOAD_ERR_NO_FILE) {
        $file = $_FILES['avatar'];

        if ($file['error'] !== UPLOAD_ERR_OK) {
            http_response_code(400);
            echo json_encode(array("message" => "Terjadi kesalahan saat mengunggah foto avatar."));
            exit();
        }

        $max_size = 5 * 1024 * 1024;
        if ($file['size'] > $max_size) {
            http_response_code(400);
            echo json_encode(array("message" => "Ukuran file avatar maksimal 5MB."));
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
            echo json_encode(array("message" => "Format gambar tidak didukung. Gunakan JPG, PNG, atau WEBP."));
            exit();
        }

        $target_dir = "../../uploads/avatars/";
        if (!is_dir($target_dir)) {
            mkdir($target_dir, 0777, true);
        }

        $new_filename = uniqid('avatar_', true) . '.' . $extension;
        $target_file = $target_dir . $new_filename;

        if (move_uploaded_file($file['tmp_name'], $target_file)) {
            // Hapus file avatar lama jika ada
            if (!empty($existing_user['avatar'])) {
                $old_avatar = "../../" . $existing_user['avatar'];
                if (file_exists($old_avatar)) {
                    @unlink($old_avatar);
                }
            }
            $avatar_path = "uploads/avatars/" . $new_filename;
        } else {
            http_response_code(500);
            echo json_encode(array("message" => "Gagal menyimpan foto avatar ke server."));
            exit();
        }
    }

    // 4. Update data ke database
    $query_update = "
        UPDATE users 
        SET name = :name, username = :username, bio = :bio, avatar = :avatar 
        WHERE id = :user_id
    ";
    $stmt_update = $db->prepare($query_update);
    $stmt_update->bindParam(":name", $name);
    $stmt_update->bindParam(":username", $username);
    $stmt_update->bindParam(":bio", $bio);
    $stmt_update->bindParam(":avatar", $avatar_path);
    $stmt_update->bindParam(":user_id", $user_id);

    if ($stmt_update->execute()) {
        http_response_code(200);
        echo json_encode(array(
            "message" => "Profil berhasil diperbarui.",
            "user" => array(
                "id" => (string)$user_id,
                "name" => $name,
                "username" => $username,
                "bio" => $bio,
                "avatar" => $avatar_path
            )
        ));
    } else {
        http_response_code(503);
        echo json_encode(array("message" => "Gagal memperbarui profil pengguna."));
    }

} catch(PDOException $e) {
    http_response_code(500);
    echo json_encode(array("message" => "Error: " . $e->getMessage()));
}
?>


