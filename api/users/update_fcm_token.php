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

$data = json_decode(file_get_contents("php://input"));

if (empty($data->user_id) || empty($data->fcm_token)) {
    http_response_code(400);
    echo json_encode(["message" => "user_id and fcm_token are required."]);
    exit;
}

$userId = intval($data->user_id);
$fcmToken = htmlspecialchars(strip_tags($data->fcm_token));

try {
    $query = "UPDATE users SET fcm_token = :fcm_token WHERE id = :user_id";
    $stmt = $db->prepare($query);
    $stmt->bindParam(':fcm_token', $fcmToken);
    $stmt->bindParam(':user_id', $userId, PDO::PARAM_INT);
    $stmt->execute();

    http_response_code(200);
    echo json_encode(["message" => "FCM token updated successfully."]);
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>


