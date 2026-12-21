<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Methods: GET, OPTIONS");
header("Access-Control-Max-Age: 3600");
header("Access-Control-Allow-Headers: Content-Type, Access-Control-Allow-Headers, Authorization, X-Requested-With, ngrok-skip-browser-warning");

if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    http_response_code(200);
    exit(0);
}

require_once '../../config/Database.php';

$database = new Database();
$db = $database->getConnection();

$conversationId = isset($_GET['conversation_id']) ? intval($_GET['conversation_id']) : 0;
$userId = isset($_GET['user_id']) ? intval($_GET['user_id']) : 0;
$afterId = isset($_GET['after_id']) ? intval($_GET['after_id']) : 0;
$limit = isset($_GET['limit']) ? intval($_GET['limit']) : 50;

if ($conversationId <= 0 || $userId <= 0) {
    http_response_code(400);
    echo json_encode(["message" => "conversation_id and user_id are required."]);
    exit;
}

try {
    // Validasi bahwa user ini terlibat dalam percakapan
    $checkQuery = "SELECT id FROM chat_conversations 
                   WHERE id = :conv_id AND (user_one_id = :u1 OR user_two_id = :u2) LIMIT 1";
    $checkStmt = $db->prepare($checkQuery);
    $checkStmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
    $checkStmt->bindParam(':u1', $userId, PDO::PARAM_INT);
    $checkStmt->bindParam(':u2', $userId, PDO::PARAM_INT);
    $checkStmt->execute();

    if ($checkStmt->rowCount() === 0) {
        http_response_code(403);
        echo json_encode(["message" => "Access denied. You are not part of this conversation."]);
        exit;
    }

    // Ambil pesan-pesan
    if ($afterId > 0) {
        // Sync mode: ambil pesan setelah ID tertentu (untuk sinkronisasi setelah offline)
        $query = "SELECT id, conversation_id, sender_id, message, status, client_temp_id, created_at, read_at
                  FROM chat_messages 
                  WHERE conversation_id = :conv_id AND id > :after_id
                  ORDER BY id ASC
                  LIMIT :lim";
        $stmt = $db->prepare($query);
        $stmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
        $stmt->bindParam(':after_id', $afterId, PDO::PARAM_INT);
        $stmt->bindParam(':lim', $limit, PDO::PARAM_INT);
    } else {
        // History mode: ambil pesan terbaru
        $query = "SELECT id, conversation_id, sender_id, message, status, client_temp_id, created_at, read_at
                  FROM chat_messages 
                  WHERE conversation_id = :conv_id
                  ORDER BY id DESC
                  LIMIT :lim";
        $stmt = $db->prepare($query);
        $stmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
        $stmt->bindParam(':lim', $limit, PDO::PARAM_INT);
    }

    $stmt->execute();

    $messages = [];
    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $messages[] = [
            "id" => intval($row['id']),
            "conversation_id" => intval($row['conversation_id']),
            "sender_id" => intval($row['sender_id']),
            "message" => $row['message'],
            "status" => $row['status'],
            "client_temp_id" => $row['client_temp_id'],
            "created_at" => $row['created_at'],
            "read_at" => $row['read_at'],
        ];
    }

    // Jika history mode, balik urutan supaya dari lama ke baru
    if ($afterId <= 0) {
        $messages = array_reverse($messages);
    }

    // Ambil last_read_message_id (pesan terakhir yang dikirim user ini dan sudah dibaca oleh lawan)
    $readStmt = $db->prepare("SELECT MAX(id) as last_read_id FROM chat_messages WHERE conversation_id = :conv_id AND sender_id = :user_id AND status = 'read'");
    $readStmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
    $readStmt->bindParam(':user_id', $userId, PDO::PARAM_INT);
    $readStmt->execute();
    $readRow = $readStmt->fetch(PDO::FETCH_ASSOC);
    $lastReadId = !empty($readRow['last_read_id']) ? intval($readRow['last_read_id']) : 0;

    http_response_code(200);
    echo json_encode([
        "data" => $messages,
        "last_read_message_id" => $lastReadId,
    ]);

} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>

