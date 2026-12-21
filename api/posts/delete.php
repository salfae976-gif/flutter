<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Methods: POST, DELETE, OPTIONS");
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

$data = json_decode(file_get_contents("php://input"));

$post_id = null;
$user_id = null;

if (!empty($data->post_id) && !empty($data->user_id)) {
    $post_id = htmlspecialchars(strip_tags($data->post_id));
    $user_id = htmlspecialchars(strip_tags($data->user_id));
} elseif (!empty($_POST['post_id']) && !empty($_POST['user_id'])) {
    $post_id = htmlspecialchars(strip_tags($_POST['post_id']));
    $user_id = htmlspecialchars(strip_tags($_POST['user_id']));
}

if (empty($post_id) || empty($user_id)) {
    http_response_code(400);
    echo json_encode(array("message" => "post_id dan user_id wajib diisi."));
    exit();
}

try {
    // 1. Cek keberadaan postingan dan kepemilikan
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
        echo json_encode(array("message" => "Akses ditolak. Anda hanya dapat menghapus postingan milik Anda sendiri."));
        exit();
    }

    // 2. Hapus file gambar di server jika ada
    if (!empty($existing_post['image'])) {
        $file_path = "../../" . $existing_post['image'];
        if (file_exists($file_path)) {
            @unlink($file_path);
        }
    }

    // 3. Hapus postingan dari database (comments dan likes akan terhapus via CASCADE)
    $query_delete = "DELETE FROM posts WHERE id = :post_id AND user_id = :user_id";
    $stmt_delete = $db->prepare($query_delete);
    $stmt_delete->bindParam(":post_id", $post_id);
    $stmt_delete->bindParam(":user_id", $user_id);

    if ($stmt_delete->execute()) {
        http_response_code(200);
        echo json_encode(array(
            "message" => "Postingan berhasil dihapus.",
            "post_id" => $post_id
        ));
    } else {
        http_response_code(503);
        echo json_encode(array("message" => "Gagal menghapus postingan."));
    }

} catch(PDOException $e) {
    http_response_code(500);
    echo json_encode(array("message" => "Error: " . $e->getMessage()));
}
?>


