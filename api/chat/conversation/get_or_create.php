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

require_once '../../../config/Database.php';

$database = new Database();
$db = $database->getConnection();

$data = json_decode(file_get_contents("php://input"));

if (empty($data->user_id) || empty($data->other_user_id)) {
    http_response_code(400);
    echo json_encode(["message" => "user_id and other_user_id are required."]);
    exit;
}

$userId = intval($data->user_id);
$otherUserId = intval($data->other_user_id);

if ($userId === $otherUserId) {
    http_response_code(400);
    echo json_encode(["message" => "Cannot create conversation with yourself."]);
    exit;
}

try {
    // Chat terbuka untuk semua pengguna tanpa harus saling mengikuti (mutual follow)

    // Pastikan user_one_id < user_two_id untuk konsistensi
    $userOneId = min($userId, $otherUserId);
    $userTwoId = max($userId, $otherUserId);

    // Cek apakah percakapan sudah ada
    $checkQuery = "SELECT id FROM chat_conversations WHERE user_one_id = :u1 AND user_two_id = :u2 LIMIT 1";
    $checkStmt = $db->prepare($checkQuery);
    $checkStmt->bindParam(':u1', $userOneId, PDO::PARAM_INT);
    $checkStmt->bindParam(':u2', $userTwoId, PDO::PARAM_INT);
    $checkStmt->execute();

    if ($checkStmt->rowCount() > 0) {
        // Percakapan sudah ada, kembalikan data-nya
        $conv = $checkStmt->fetch(PDO::FETCH_ASSOC);

        // Ambil info lawan bicara
        $otherQuery = "SELECT id, username, name, avatar, is_online, last_seen FROM users WHERE id = :other_id";
        $otherStmt = $db->prepare($otherQuery);
        $otherStmt->bindParam(':other_id', $otherUserId, PDO::PARAM_INT);
        $otherStmt->execute();
        $otherUser = $otherStmt->fetch(PDO::FETCH_ASSOC);

        http_response_code(200);
        echo json_encode([
            "message" => "Conversation already exists.",
            "conversation" => [
                "id" => intval($conv['id']),
                "user_one_id" => $userOneId,
                "user_two_id" => $userTwoId,
                "other_user" => $otherUser
            ]
        ]);
    } else {
        // Validasi bahwa kedua user ada di database
        $validQuery = "SELECT COUNT(*) as cnt FROM users WHERE id IN (:u1, :u2)";
        $validStmt = $db->prepare($validQuery);
        $validStmt->bindParam(':u1', $userOneId, PDO::PARAM_INT);
        $validStmt->bindParam(':u2', $userTwoId, PDO::PARAM_INT);
        $validStmt->execute();
        $validResult = $validStmt->fetch(PDO::FETCH_ASSOC);

        if (intval($validResult['cnt']) < 2) {
            http_response_code(404);
            echo json_encode(["message" => "One or both users not found."]);
            exit;
        }

        // Buat percakapan baru
        $insertQuery = "INSERT INTO chat_conversations (user_one_id, user_two_id) VALUES (:u1, :u2)";
        $insertStmt = $db->prepare($insertQuery);
        $insertStmt->bindParam(':u1', $userOneId, PDO::PARAM_INT);
        $insertStmt->bindParam(':u2', $userTwoId, PDO::PARAM_INT);
        $insertStmt->execute();

        $convId = intval($db->lastInsertId());

        // Ambil info lawan bicara
        $otherQuery = "SELECT id, username, name, avatar, is_online, last_seen FROM users WHERE id = :other_id";
        $otherStmt = $db->prepare($otherQuery);
        $otherStmt->bindParam(':other_id', $otherUserId, PDO::PARAM_INT);
        $otherStmt->execute();
        $otherUser = $otherStmt->fetch(PDO::FETCH_ASSOC);

        http_response_code(201);
        echo json_encode([
            "message" => "Conversation created successfully.",
            "conversation" => [
                "id" => $convId,
                "user_one_id" => $userOneId,
                "user_two_id" => $userTwoId,
                "other_user" => $otherUser
            ]
        ]);
    }
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>


