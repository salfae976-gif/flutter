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

if (!empty($data->user_id) && !empty($data->post_id)) {
    try {
        $user_id = htmlspecialchars(strip_tags($data->user_id));
        $post_id = htmlspecialchars(strip_tags($data->post_id));

        // Cek apakah user sudah like post ini
        $query_check = "SELECT id FROM likes WHERE user_id = :user_id AND post_id = :post_id LIMIT 1";
        $stmt_check = $db->prepare($query_check);
        $stmt_check->bindParam(":user_id", $user_id);
        $stmt_check->bindParam(":post_id", $post_id);
        $stmt_check->execute();

        if ($stmt_check->rowCount() > 0) {
            // Sudah like, maka unlike (delete)
            $query_delete = "DELETE FROM likes WHERE user_id = :user_id AND post_id = :post_id";
            $stmt_delete = $db->prepare($query_delete);
            $stmt_delete->bindParam(":user_id", $user_id);
            $stmt_delete->bindParam(":post_id", $post_id);

            if ($stmt_delete->execute()) {
                http_response_code(200);
                echo json_encode(array("message" => "Post unliked.", "status" => "unliked"));
            }
        } else {
            // Belum like, maka like (insert)
            $query_insert = "INSERT INTO likes (user_id, post_id) VALUES (:user_id, :post_id)";
            $stmt_insert = $db->prepare($query_insert);
            $stmt_insert->bindParam(":user_id", $user_id);
            $stmt_insert->bindParam(":post_id", $post_id);

            if ($stmt_insert->execute()) {
                http_response_code(201);
                echo json_encode(array("message" => "Post liked.", "status" => "liked"));
            }
        }
    } catch(PDOException $e) {
        http_response_code(500);
        echo json_encode(array("message" => "Error: " . $e->getMessage()));
    }
} else {
    http_response_code(400);
    echo json_encode(array("message" => "Unable to toggle like. Data is incomplete."));
}
?>

