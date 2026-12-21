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

$comment_id = null;
$user_id = null;

if (!empty($data->comment_id) && !empty($data->user_id)) {
    $comment_id = htmlspecialchars(strip_tags($data->comment_id));
    $user_id = htmlspecialchars(strip_tags($data->user_id));
} elseif (!empty($_POST['comment_id']) && !empty($_POST['user_id'])) {
    $comment_id = htmlspecialchars(strip_tags($_POST['comment_id']));
    $user_id = htmlspecialchars(strip_tags($_POST['user_id']));
}

if (empty($comment_id) || empty($user_id)) {
    http_response_code(400);
    echo json_encode(array("message" => "comment_id dan user_id wajib diisi."));
    exit();
}

try {
    // 1. Cek keberadaan komentar dan verifikasi hak akses
    // Pemilik komentar ATAU pemilik postingan berhak menghapus komentar
    $query_check = "
        SELECT c.id, c.user_id, c.post_id, p.user_id as post_author_id 
        FROM comments c 
        LEFT JOIN posts p ON c.post_id = p.id 
        WHERE c.id = :comment_id 
        LIMIT 1
    ";
    $stmt_check = $db->prepare($query_check);
    $stmt_check->bindParam(":comment_id", $comment_id);
    $stmt_check->execute();

    if ($stmt_check->rowCount() == 0) {
        http_response_code(404);
        echo json_encode(array("message" => "Komentar tidak ditemukan."));
        exit();
    }

    $existing_comment = $stmt_check->fetch(PDO::FETCH_ASSOC);

    $is_comment_author = ((string)$existing_comment['user_id'] === (string)$user_id);
    $is_post_author = ((string)$existing_comment['post_author_id'] === (string)$user_id);

    if (!$is_comment_author && !$is_post_author) {
        http_response_code(403);
        echo json_encode(array("message" => "Akses ditolak. Anda hanya dapat menghapus komentar milik Anda sendiri."));
        exit();
    }

    // 2. Hapus komentar dari database
    $query_delete = "DELETE FROM comments WHERE id = :comment_id";
    $stmt_delete = $db->prepare($query_delete);
    $stmt_delete->bindParam(":comment_id", $comment_id);

    if ($stmt_delete->execute()) {
        http_response_code(200);
        echo json_encode(array(
            "message" => "Komentar berhasil dihapus.",
            "comment_id" => $comment_id,
            "post_id" => $existing_comment['post_id']
        ));
    } else {
        http_response_code(503);
        echo json_encode(array("message" => "Gagal menghapus komentar."));
    }

} catch(PDOException $e) {
    http_response_code(500);
    echo json_encode(array("message" => "Error: " . $e->getMessage()));
}
?>


