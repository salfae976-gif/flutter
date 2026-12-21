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
require_once '../../config/PusherService.php';

$database = new Database();
$db = $database->getConnection();

$data = json_decode(file_get_contents("php://input"));

if (empty($data->conversation_id) || empty($data->user_id)) {
    http_response_code(400);
    echo json_encode(["message" => "conversation_id and user_id are required."]);
    exit;
}

$conversationId = intval($data->conversation_id);
$userId = intval($data->user_id);
$isTyping = isset($data->is_typing) ? (bool) $data->is_typing : false;

try {
    // Validasi bahwa user terlibat dalam percakapan
    $checkQuery = "SELECT id FROM chat_conversations 
                   WHERE id = :conv_id AND (user_one_id = :u1 OR user_two_id = :u2) LIMIT 1";
    $checkStmt = $db->prepare($checkQuery);
    $checkStmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
    $checkStmt->bindParam(':u1', $userId, PDO::PARAM_INT);
    $checkStmt->bindParam(':u2', $userId, PDO::PARAM_INT);
    $checkStmt->execute();

    if ($checkStmt->rowCount() === 0) {
        http_response_code(403);
        echo json_encode(["message" => "Access denied."]);
        exit;
    }

    // Broadcast typing indicator via Pusher
    PusherService::trigger(
        'private-chat.' . $conversationId,
        'typing',
        [
            "conversation_id" => $conversationId,
            "user_id" => $userId,
            "is_typing" => $isTyping,
        ]
    );

    http_response_code(200);
    echo json_encode(["message" => "Typing event sent."]);

} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>


