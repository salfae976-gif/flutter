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

if (empty($data->user_id) || empty($data->is_online)) {
    // is_online bisa 0 jadi cek keberadaan field saja
}

$userId = isset($data->user_id) ? intval($data->user_id) : 0;
$isOnline = isset($data->is_online) ? intval($data->is_online) : 0;

if ($userId <= 0) {
    http_response_code(400);
    echo json_encode(["message" => "user_id is required."]);
    exit;
}

try {
    if ($isOnline) {
        $query = "UPDATE users SET is_online = 1, last_seen = NOW() WHERE id = :user_id";
    } else {
        $query = "UPDATE users SET is_online = 0, last_seen = NOW() WHERE id = :user_id";
    }
    $stmt = $db->prepare($query);
    $stmt->bindParam(':user_id', $userId, PDO::PARAM_INT);
    $stmt->execute();

    http_response_code(200);
    echo json_encode(["message" => "Status updated.", "is_online" => $isOnline]);
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>


