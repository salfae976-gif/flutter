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

// Pusher auth endpoint menerima data form-encoded dari Pusher client
$socketId = isset($_POST['socket_id']) ? $_POST['socket_id'] : null;
$channelName = isset($_POST['channel_name']) ? $_POST['channel_name'] : null;

// Juga support JSON body
if (empty($socketId) || empty($channelName)) {
    $data = json_decode(file_get_contents("php://input"));
    $socketId = isset($data->socket_id) ? $data->socket_id : $socketId;
    $channelName = isset($data->channel_name) ? $data->channel_name : $channelName;
}

// User ID bisa dikirim via header, query param, atau body
$userId = isset($_GET['user_id']) ? intval($_GET['user_id']) : 0;
if ($userId <= 0 && isset($_POST['user_id'])) {
    $userId = intval($_POST['user_id']);
}
if ($userId <= 0 && isset($data->user_id)) {
    $userId = intval($data->user_id);
}

if (empty($socketId) || empty($channelName) || $userId <= 0) {
    http_response_code(400);
    echo json_encode(["message" => "socket_id, channel_name, and user_id are required."]);
    exit;
}

try {
    $authorized = false;

    // Cek tipe channel
    if (strpos($channelName, 'private-chat.') === 0) {
        // Channel percakapan: private-chat.{conversation_id}
        $conversationId = intval(str_replace('private-chat.', '', $channelName));

        $checkQuery = "SELECT id FROM chat_conversations 
                       WHERE id = :conv_id AND (user_one_id = :u1 OR user_two_id = :u2) LIMIT 1";
        $checkStmt = $db->prepare($checkQuery);
        $checkStmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
        $checkStmt->bindParam(':u1', $userId, PDO::PARAM_INT);
        $checkStmt->bindParam(':u2', $userId, PDO::PARAM_INT);
        $checkStmt->execute();

        $authorized = ($checkStmt->rowCount() > 0);

    } elseif (strpos($channelName, 'private-user.') === 0) {
        // Channel personal: private-user.{user_id}
        $channelUserId = intval(str_replace('private-user.', '', $channelName));
        $authorized = ($channelUserId === $userId);
    }

    if ($authorized) {
        $auth = PusherService::authorizeChannel($channelName, $socketId);
        http_response_code(200);
        echo $auth;
    } else {
        http_response_code(403);
        echo json_encode(["message" => "Forbidden. You are not authorized to subscribe to this channel."]);
    }

} catch (Exception $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>


