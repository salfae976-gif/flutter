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
require_once '../../config/FCMService.php';

$database = new Database();
$db = $database->getConnection();

$data = json_decode(file_get_contents("php://input"));

if (empty($data->conversation_id) || empty($data->sender_id) || empty($data->message)) {
    http_response_code(400);
    echo json_encode(["message" => "conversation_id, sender_id, and message are required."]);
    exit;
}

$conversationId = intval($data->conversation_id);
$senderId = intval($data->sender_id);
$message = htmlspecialchars(strip_tags($data->message));
$clientTempId = isset($data->client_temp_id) ? htmlspecialchars(strip_tags($data->client_temp_id)) : null;

try {
    // 1. Validasi bahwa pengirim terlibat dalam percakapan
    $checkQuery = "SELECT user_one_id, user_two_id FROM chat_conversations 
                   WHERE id = :conv_id AND (user_one_id = :u1 OR user_two_id = :u2) LIMIT 1";
    $checkStmt = $db->prepare($checkQuery);
    $checkStmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
    $checkStmt->bindParam(':u1', $senderId, PDO::PARAM_INT);
    $checkStmt->bindParam(':u2', $senderId, PDO::PARAM_INT);
    $checkStmt->execute();

    if ($checkStmt->rowCount() === 0) {
        http_response_code(403);
        echo json_encode(["message" => "Access denied."]);
        exit;
    }

    $conv = $checkStmt->fetch(PDO::FETCH_ASSOC);
    $receiverId = ($conv['user_one_id'] == $senderId) 
        ? intval($conv['user_two_id']) 
        : intval($conv['user_one_id']);

    // Chat terbuka untuk semua pengguna tanpa kunci mutual follow

    // 2. Simpan pesan ke database
    $insertQuery = "INSERT INTO chat_messages (conversation_id, sender_id, message, client_temp_id, status) 
                    VALUES (:conv_id, :sender_id, :message, :client_temp_id, 'sent')";
    $insertStmt = $db->prepare($insertQuery);
    $insertStmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
    $insertStmt->bindParam(':sender_id', $senderId, PDO::PARAM_INT);
    $insertStmt->bindParam(':message', $message);
    $insertStmt->bindParam(':client_temp_id', $clientTempId);
    $insertStmt->execute();

    $messageId = intval($db->lastInsertId());

    // 3. Update last_message_id dan updated_at di conversation
    $updateConvQuery = "UPDATE chat_conversations SET last_message_id = :msg_id, updated_at = NOW() WHERE id = :conv_id";
    $updateConvStmt = $db->prepare($updateConvQuery);
    $updateConvStmt->bindParam(':msg_id', $messageId, PDO::PARAM_INT);
    $updateConvStmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
    $updateConvStmt->execute();

    // 4. Ambil data pesan lengkap untuk respons
    $msgQuery = "SELECT id, conversation_id, sender_id, message, status, client_temp_id, created_at, read_at 
                 FROM chat_messages WHERE id = :id";
    $msgStmt = $db->prepare($msgQuery);
    $msgStmt->bindParam(':id', $messageId, PDO::PARAM_INT);
    $msgStmt->execute();
    $savedMessage = $msgStmt->fetch(PDO::FETCH_ASSOC);

    $messageData = [
        "id" => intval($savedMessage['id']),
        "conversation_id" => intval($savedMessage['conversation_id']),
        "sender_id" => intval($savedMessage['sender_id']),
        "message" => $savedMessage['message'],
        "status" => $savedMessage['status'],
        "client_temp_id" => $savedMessage['client_temp_id'],
        "created_at" => $savedMessage['created_at'],
        "read_at" => $savedMessage['read_at'],
    ];

    // 5. Broadcast via Pusher & FCM (dibungkus try-catch agar tidak menggagalkan kirim pesan)
    $senderQuery = "SELECT name, avatar FROM users WHERE id = :id";
    $senderStmt = $db->prepare($senderQuery);
    $senderStmt->bindParam(':id', $senderId, PDO::PARAM_INT);
    $senderStmt->execute();
    $sender = $senderStmt->fetch(PDO::FETCH_ASSOC);

    try {
        PusherService::trigger(
            'private-chat.' . $conversationId,
            'new-message',
            $messageData
        );

        PusherService::trigger(
            'private-user.' . $receiverId,
            'conversation-updated',
            [
                "conversation_id" => $conversationId,
                "last_message" => $message,
                "sender_id" => $senderId,
                "sender_name" => $sender['name'] ?? 'Pengguna',
                "sender_avatar" => $sender['avatar'] ?? null,
                "timestamp" => $savedMessage['created_at'],
            ]
        );
    } catch (Throwable $e) {
        // Abaikan error broadcast realtime agar pesan tetap terkirim sukses
    }

    // 6. Kirim FCM push notification ke penerima (jika punya fcm_token)
    try {
        $tokenQuery = "SELECT fcm_token, is_online FROM users WHERE id = :id";
        $tokenStmt = $db->prepare($tokenQuery);
        $tokenStmt->bindParam(':id', $receiverId, PDO::PARAM_INT);
        $tokenStmt->execute();
        $receiver = $tokenStmt->fetch(PDO::FETCH_ASSOC);

        if (!empty($receiver['fcm_token'])) {
            FCMService::sendNotification(
                $receiver['fcm_token'],
                $sender['name'] ?? 'Pesan Baru',
                $message,
                [
                    "type" => "chat_message",
                    "conversation_id" => strval($conversationId),
                    "sender_id" => strval($senderId),
                    "sender_name" => $sender['name'] ?? 'Pengguna',
                    "message_id" => strval($messageId),
                ]
            );
        }
    } catch (Throwable $e) {
        // Abaikan error push notification
    }

    // 6.5. Jika mengirim pesan ke akun komunitas klasik (601-608), berikan balasan ramah otomatis
    if ($receiverId >= 601 && $receiverId <= 608 && $senderId > 608) {
        try {
            $replies = [
                "Halo! Terima kasih sudah mengirim pesan, salam kenal ya!",
                "Hai! Pesanmu sudah masuk, ada yang ingin kamu obrolkan?",
                "Senang banget dapat pesan darimu, semoga harimu menyenangkan!",
                "Halo, terima kasih sudah menyapa di ZieSocial!",
            ];
            $replyText = $replies[$messageId % count($replies)];
            $replyStmt = $db->prepare(
                "INSERT INTO chat_messages (conversation_id, sender_id, message, status, created_at)
                 VALUES (:conv_id, :sender_id, :message, 'sent', DATE_ADD(NOW(), INTERVAL 1 SECOND))"
            );
            $replyStmt->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
            $replyStmt->bindParam(':sender_id', $receiverId, PDO::PARAM_INT);
            $replyStmt->bindParam(':message', $replyText);
            $replyStmt->execute();
            $replyId = intval($db->lastInsertId());

            $updReply = $db->prepare("UPDATE chat_conversations SET last_message_id = :msg_id, updated_at = DATE_ADD(NOW(), INTERVAL 1 SECOND) WHERE id = :conv_id");
            $updReply->bindParam(':msg_id', $replyId, PDO::PARAM_INT);
            $updReply->bindParam(':conv_id', $conversationId, PDO::PARAM_INT);
            $updReply->execute();
        } catch (Throwable $e) {
            // Abaikan error balasan otomatis
        }
    }

    // 7. Kembalikan respons sukses
    http_response_code(201);
    echo json_encode([
        "message" => "Message sent successfully.",
        "data" => $messageData
    ]);

} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>


