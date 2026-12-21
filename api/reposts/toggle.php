<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Max-Age: 3600");
header("Access-Control-Allow-Headers: Content-Type, Access-Control-Allow-Headers, Authorization, X-Requested-With, ngrok-skip-browser-warning");

if (isset($_SERVER['REQUEST_METHOD']) && $_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    http_response_code(200);
    exit(0);
}

require_once '../../config/Database.php';

$database = new Database();
$db = $database->getConnection();

if (!$db) {
    http_response_code(500);
    echo json_encode(["message" => "Koneksi database gagal."]);
    exit();
}

$data = json_decode(file_get_contents("php://input"));
$user_id = !empty($data->user_id) ? htmlspecialchars(strip_tags($data->user_id)) : ($_POST['user_id'] ?? null);
$post_id = !empty($data->post_id) ? htmlspecialchars(strip_tags($data->post_id)) : ($_POST['post_id'] ?? null);

if (empty($user_id) || empty($post_id)) {
    http_response_code(400);
    echo json_encode(["message" => "user_id dan post_id wajib diisi."]);
    exit();
}

try {
    // Cek apakah postingan ada
    $stmtPost = $db->prepare("SELECT id FROM posts WHERE id = :post_id LIMIT 1");
    $stmtPost->bindParam(":post_id", $post_id);
    $stmtPost->execute();
    if ($stmtPost->rowCount() == 0) {
        http_response_code(404);
        echo json_encode(["message" => "Postingan tidak ditemukan."]);
        exit();
    }

    // Cek apakah sudah di-repost
    $stmtCheck = $db->prepare("SELECT id FROM reposts WHERE user_id = :user_id AND post_id = :post_id LIMIT 1");
    $stmtCheck->bindParam(":user_id", $user_id);
    $stmtCheck->bindParam(":post_id", $post_id);
    $stmtCheck->execute();

    if ($stmtCheck->rowCount() > 0) {
        $stmtDel = $db->prepare("DELETE FROM reposts WHERE user_id = :user_id AND post_id = :post_id");
        $stmtDel->bindParam(":user_id", $user_id);
        $stmtDel->bindParam(":post_id", $post_id);
        $stmtDel->execute();

        $stmtCount = $db->prepare("SELECT COUNT(*) FROM reposts WHERE post_id = :post_id");
        $stmtCount->bindParam(":post_id", $post_id);
        $stmtCount->execute();
        $repostCount = (int)$stmtCount->fetchColumn();

        http_response_code(200);
        echo json_encode([
            "message" => "Repost dibatalkan.",
            "status" => "unreposted",
            "is_reposted" => false,
            "repost_count" => $repostCount,
        ]);
    } else {
        $stmtIns = $db->prepare("INSERT INTO reposts (user_id, post_id) VALUES (:user_id, :post_id)");
        $stmtIns->bindParam(":user_id", $user_id);
        $stmtIns->bindParam(":post_id", $post_id);
        $stmtIns->execute();

        $stmtCount = $db->prepare("SELECT COUNT(*) FROM reposts WHERE post_id = :post_id");
        $stmtCount->bindParam(":post_id", $post_id);
        $stmtCount->execute();
        $repostCount = (int)$stmtCount->fetchColumn();

        http_response_code(201);
        echo json_encode([
            "message" => "Postingan berhasil di-repost.",
            "status" => "reposted",
            "is_reposted" => true,
            "repost_count" => $repostCount,
        ]);
    }
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>

