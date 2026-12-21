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

try {
    // Validasi bahwa user terlibat dalam percakapan
    $checkQuery = "SELECT user_one_id, user_two_id FROM chat_conversations 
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

    $conv = $checkStmt->fetch(PDO::FETCH_ASSOC);
    $otherUserId = ($conv['user_one_id'] == $userId) 
        ? intval($conv['user_two_id']) 
        : intval($conv['user_one_id']);

    // Update semua pesan yang belum dibaca (dari lawan bicara) menjadi 'read'
    $updateQuery = "UPDATE chat_messages 
                    SET status = 'read', read_at = NOW() 
                    WHERE conversation_id = :conv_id 
                    AND sender_id = :other_id 
                    AND status != 'read'";
    $updateStmt = $db->prepare($updateQuery);
    $updateStmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
    $updateStmt->bindParam(':other_id', $otherUserId, PDO::PARAM_INT);
    $updateStmt->execute();

    $updatedCount = $updateStmt->rowCount();

    if ($updatedCount > 0) {
        // Broadcast status update via Pusher
        PusherService::trigger(
            'private-chat.' . $conversationId,
            'messages-read',
            [
                "conversation_id" => $conversationId,
                "reader_id" => $userId,
                "read_at" => date('Y-m-d H:i:s'),
            ]
        );
    }

    http_response_code(200);
    echo json_encode([
        "message" => "Messages marked as read.",
        "updated_count" => $updatedCount
    ]);

} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>


