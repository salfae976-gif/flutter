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

require_once '../../../config/Database.php';

$database = new Database();
$db = $database->getConnection();

$userId = isset($_GET['user_id']) ? intval($_GET['user_id']) : 0;

if ($userId <= 0) {
    http_response_code(400);
    echo json_encode(["message" => "user_id is required."]);
    exit;
}

try {
    // Ambil semua percakapan user beserta info lawan bicara dan pesan terakhir
    $query = "
        SELECT 
            c.id as conversation_id,
            c.user_one_id,
            c.user_two_id,
            c.updated_at,
            -- Info lawan bicara
            u.id as other_user_id,
            u.username as other_username,
            u.name as other_name,
            u.avatar as other_avatar,
            u.is_online as other_is_online,
            u.last_seen as other_last_seen,
            -- Pesan terakhir
            m.message as last_message,
            m.sender_id as last_message_sender_id,
            m.created_at as last_message_time,
            -- Hitung pesan belum dibaca
            (SELECT COUNT(*) FROM chat_messages 
             WHERE conversation_id = c.id 
             AND sender_id != :user_id 
             AND status != 'read') as unread_count
        FROM chat_conversations c
        -- Join ke user lawan bicara
        JOIN users u ON u.id = IF(c.user_one_id = :user_id2, c.user_two_id, c.user_one_id)
        -- Join ke pesan terakhir
        LEFT JOIN chat_messages m ON m.id = c.last_message_id
        WHERE c.user_one_id = :user_id3 OR c.user_two_id = :user_id4
        ORDER BY c.updated_at DESC
    ";

    $stmt = $db->prepare($query);
    $stmt->bindParam(':user_id', $userId, PDO::PARAM_INT);
    $stmt->bindParam(':user_id2', $userId, PDO::PARAM_INT);
    $stmt->bindParam(':user_id3', $userId, PDO::PARAM_INT);
    $stmt->bindParam(':user_id4', $userId, PDO::PARAM_INT);
    $stmt->execute();

    $conversations = [];
    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $conversations[] = [
            "id" => intval($row['conversation_id']),
            "other_user" => [
                "id" => intval($row['other_user_id']),
                "username" => $row['other_username'],
                "name" => $row['other_name'],
                "avatar" => $row['other_avatar'],
                "is_online" => intval($row['other_is_online']) === 1,
                "last_seen" => $row['other_last_seen'],
            ],
            "last_message" => $row['last_message'],
            "last_message_sender_id" => $row['last_message_sender_id'] ? intval($row['last_message_sender_id']) : null,
            "last_message_time" => $row['last_message_time'],
            "unread_count" => intval($row['unread_count']),
            "updated_at" => $row['updated_at'],
        ];
    }

    http_response_code(200);
    echo json_encode(["data" => $conversations]);

} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>

