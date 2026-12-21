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

$data = json_decode(file_get_contents("php://input"));

$follower_id = null;
$following_id = null;

if (!empty($data->follower_id) && !empty($data->following_id)) {
    $follower_id = htmlspecialchars(strip_tags($data->follower_id));
    $following_id = htmlspecialchars(strip_tags($data->following_id));
} elseif (!empty($_POST['follower_id']) && !empty($_POST['following_id'])) {
    $follower_id = htmlspecialchars(strip_tags($_POST['follower_id']));
    $following_id = htmlspecialchars(strip_tags($_POST['following_id']));
}

if (empty($follower_id) || empty($following_id)) {
    http_response_code(400);
    echo json_encode(array("message" => "follower_id dan following_id wajib diisi."));
    exit();
}

if ((string)$follower_id === (string)$following_id) {
    http_response_code(400);
    echo json_encode(array("message" => "Anda tidak dapat mengikuti akun sendiri."));
    exit();
}

try {
    // 1. Cek apakah user tujuan ada
    $query_target = "SELECT id FROM users WHERE id = :following_id LIMIT 1";
    $stmt_target = $db->prepare($query_target);
    $stmt_target->bindParam(":following_id", $following_id);
    $stmt_target->execute();

    if ($stmt_target->rowCount() == 0) {
        http_response_code(404);
        echo json_encode(array("message" => "Akun yang ingin diikuti tidak ditemukan."));
        exit();
    }

    // 2. Cek apakah sudah follow
    $query_check = "SELECT id FROM follows WHERE follower_id = :follower_id AND following_id = :following_id LIMIT 1";
    $stmt_check = $db->prepare($query_check);
    $stmt_check->bindParam(":follower_id", $follower_id);
    $stmt_check->bindParam(":following_id", $following_id);
    $stmt_check->execute();

    if ($stmt_check->rowCount() > 0) {
        // Sudah follow -> Unfollow (hapus dari database)
        $query_delete = "DELETE FROM follows WHERE follower_id = :follower_id AND following_id = :following_id";
        $stmt_delete = $db->prepare($query_delete);
        $stmt_delete->bindParam(":follower_id", $follower_id);
        $stmt_delete->bindParam(":following_id", $following_id);

        if ($stmt_delete->execute()) {
            http_response_code(200);
            echo json_encode(array(
                "message" => "Batal mengikuti akun.",
                "status" => "unfollowed",
                "is_following" => false
            ));
        } else {
            http_response_code(503);
            echo json_encode(array("message" => "Gagal membatalkan follow."));
        }
    } else {
        // Belum follow -> Follow (insert ke database)
        $query_insert = "INSERT INTO follows (follower_id, following_id) VALUES (:follower_id, :following_id)";
        $stmt_insert = $db->prepare($query_insert);
        $stmt_insert->bindParam(":follower_id", $follower_id);
        $stmt_insert->bindParam(":following_id", $following_id);

        if ($stmt_insert->execute()) {
            http_response_code(201);
            echo json_encode(array(
                "message" => "Berhasil mengikuti akun.",
                "status" => "followed",
                "is_following" => true
            ));
        } else {
            http_response_code(503);
            echo json_encode(array("message" => "Gagal mengikuti akun."));
        }
    }

} catch(PDOException $e) {
    http_response_code(500);
    echo json_encode(array("message" => "Error: " . $e->getMessage()));
}
?>


