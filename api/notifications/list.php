<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Methods: GET, OPTIONS");
header("Access-Control-Max-Age: 3600");
header("Access-Control-Allow-Headers: Content-Type, Access-Control-Allow-Headers, Authorization, X-Requested-With, ngrok-skip-browser-warning");

if (isset($_SERVER['REQUEST_METHOD']) && $_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    http_response_code(200);
    exit(0);
}

require_once __DIR__ . '/../../config/Database.php';

$database = new Database();
$db = $database->getConnection();

if (!$db) {
    http_response_code(500);
    echo json_encode(["message" => "Koneksi database gagal."]);
    exit();
}

$userId = isset($_GET['user_id']) ? intval($_GET['user_id']) : 0;

if ($userId <= 0) {
    http_response_code(400);
    echo json_encode(["message" => "user_id wajib diisi."]);
    exit();
}

try {
    $notifications = [];

    // 1. Notifikasi Like pada postingan user ini
    $likeQuery = "
        SELECT
            CONCAT('like_', l.id) AS notif_id,
            u.id AS sender_id,
            u.name AS sender_name,
            u.username AS sender_username,
            u.avatar AS sender_avatar,
            'like' AS type,
            p.id AS target_post_id,
            p.caption AS post_caption,
            p.image AS target_post_image,
            l.create_date AS created_at
        FROM likes l
        JOIN posts p ON p.id = l.post_id
        JOIN users u ON u.id = l.user_id
        WHERE p.user_id = :uid AND l.user_id != :uid2
        ORDER BY l.create_date DESC
        LIMIT 30
    ";
    $stmtLike = $db->prepare($likeQuery);
    $stmtLike->bindParam(':uid', $userId, PDO::PARAM_INT);
    $stmtLike->bindParam(':uid2', $userId, PDO::PARAM_INT);
    $stmtLike->execute();
    while ($row = $stmtLike->fetch(PDO::FETCH_ASSOC)) {
        $caption = trim(html_entity_decode($row['post_caption'] ?? ''));
        $msg = $caption !== ''
            ? 'menyukai postingan Anda "' . mb_strimwidth($caption, 0, 45, '...') . '".'
            : 'menyukai postingan Anda.';
        $notifications[] = [
            "id" => $row['notif_id'],
            "sender_id" => intval($row['sender_id']),
            "sender_name" => $row['sender_name'],
            "sender_username" => $row['sender_username'],
            "sender_avatar" => $row['sender_avatar'],
            "type" => "like",
            "message" => $msg,
            "target_post_id" => (string)$row['target_post_id'],
            "target_post_image" => $row['target_post_image'],
            "is_following" => false,
            "created_at" => $row['created_at'],
        ];
    }

    // 2. Notifikasi Komentar pada postingan user ini
    $commentQuery = "
        SELECT
            CONCAT('comment_', c.id) AS notif_id,
            u.id AS sender_id,
            u.name AS sender_name,
            u.username AS sender_username,
            u.avatar AS sender_avatar,
            'comment' AS type,
            c.text AS comment_text,
            p.id AS target_post_id,
            p.image AS target_post_image,
            c.create_date AS created_at
        FROM comments c
        JOIN posts p ON p.id = c.post_id
        JOIN users u ON u.id = c.user_id
        WHERE p.user_id = :uid AND c.user_id != :uid2
        ORDER BY c.create_date DESC
        LIMIT 30
    ";
    $stmtComment = $db->prepare($commentQuery);
    $stmtComment->bindParam(':uid', $userId, PDO::PARAM_INT);
    $stmtComment->bindParam(':uid2', $userId, PDO::PARAM_INT);
    $stmtComment->execute();
    while ($row = $stmtComment->fetch(PDO::FETCH_ASSOC)) {
        $text = trim(html_entity_decode($row['comment_text'] ?? ''));
        $notifications[] = [
            "id" => $row['notif_id'],
            "sender_id" => intval($row['sender_id']),
            "sender_name" => $row['sender_name'],
            "sender_username" => $row['sender_username'],
            "sender_avatar" => $row['sender_avatar'],
            "type" => "comment",
            "message" => 'mengomentari postingan Anda: "' . mb_strimwidth($text, 0, 60, '...') . '"',
            "target_post_id" => (string)$row['target_post_id'],
            "target_post_image" => $row['target_post_image'],
            "is_following" => false,
            "created_at" => $row['created_at'],
        ];
    }

    // 3. Notifikasi Pengikut baru (Follow)
    $followQuery = "
        SELECT
            CONCAT('follow_', f.id) AS notif_id,
            u.id AS sender_id,
            u.name AS sender_name,
            u.username AS sender_username,
            u.avatar AS sender_avatar,
            'follow' AS type,
            f.created_at AS created_at,
            (SELECT COUNT(*) FROM follows f2 WHERE f2.follower_id = :uid3 AND f2.following_id = u.id) AS is_following
        FROM follows f
        JOIN users u ON u.id = f.follower_id
        WHERE f.following_id = :uid AND f.follower_id != :uid2
        ORDER BY f.created_at DESC
        LIMIT 30
    ";
    $stmtFollow = $db->prepare($followQuery);
    $stmtFollow->bindParam(':uid', $userId, PDO::PARAM_INT);
    $stmtFollow->bindParam(':uid2', $userId, PDO::PARAM_INT);
    $stmtFollow->bindParam(':uid3', $userId, PDO::PARAM_INT);
    $stmtFollow->execute();
    while ($row = $stmtFollow->fetch(PDO::FETCH_ASSOC)) {
        $notifications[] = [
            "id" => $row['notif_id'],
            "sender_id" => intval($row['sender_id']),
            "sender_name" => $row['sender_name'],
            "sender_username" => $row['sender_username'],
            "sender_avatar" => $row['sender_avatar'],
            "type" => "follow",
            "message" => "mulai mengikuti akun Anda.",
            "target_post_id" => null,
            "target_post_image" => null,
            "is_following" => intval($row['is_following']) > 0,
            "created_at" => $row['created_at'],
        ];
    }

    // 4. Notifikasi Repost pada postingan user ini
    $repostQuery = "
        SELECT
            CONCAT('repost_', r.id) AS notif_id,
            u.id AS sender_id,
            u.name AS sender_name,
            u.username AS sender_username,
            u.avatar AS sender_avatar,
            'mention' AS type,
            p.id AS target_post_id,
            p.image AS target_post_image,
            r.created_at AS created_at
        FROM reposts r
        JOIN posts p ON p.id = r.post_id
        JOIN users u ON u.id = r.user_id
        WHERE p.user_id = :uid AND r.user_id != :uid2
        ORDER BY r.created_at DESC
        LIMIT 30
    ";
    $stmtRepost = $db->prepare($repostQuery);
    $stmtRepost->bindParam(':uid', $userId, PDO::PARAM_INT);
    $stmtRepost->bindParam(':uid2', $userId, PDO::PARAM_INT);
    $stmtRepost->execute();
    while ($row = $stmtRepost->fetch(PDO::FETCH_ASSOC)) {
        $notifications[] = [
            "id" => $row['notif_id'],
            "sender_id" => intval($row['sender_id']),
            "sender_name" => $row['sender_name'],
            "sender_username" => $row['sender_username'],
            "sender_avatar" => $row['sender_avatar'],
            "type" => "mention",
            "message" => "memposting ulang (repost) postingan Anda.",
            "target_post_id" => (string)$row['target_post_id'],
            "target_post_image" => $row['target_post_image'],
            "is_following" => false,
            "created_at" => $row['created_at'],
        ];
    }

    // 5. Notifikasi Pesan Masuk (Chat)
    $chatQuery = "
        SELECT
            CONCAT('msg_', m.id) AS notif_id,
            m.conversation_id AS conversation_id,
            u.id AS sender_id,
            u.name AS sender_name,
            u.username AS sender_username,
            u.avatar AS sender_avatar,
            m.message AS chat_text,
            m.created_at AS created_at
        FROM chat_messages m
        JOIN chat_conversations c ON c.id = m.conversation_id
        JOIN users u ON u.id = m.sender_id
        WHERE (c.user_one_id = :uid OR c.user_two_id = :uid2)
          AND m.sender_id != :uid3
        ORDER BY m.created_at DESC
        LIMIT 30
    ";
    $stmtChat = $db->prepare($chatQuery);
    $stmtChat->bindParam(':uid', $userId, PDO::PARAM_INT);
    $stmtChat->bindParam(':uid2', $userId, PDO::PARAM_INT);
    $stmtChat->bindParam(':uid3', $userId, PDO::PARAM_INT);
    $stmtChat->execute();
    while ($row = $stmtChat->fetch(PDO::FETCH_ASSOC)) {
        $text = trim(html_entity_decode($row['chat_text'] ?? ''));
        $notifications[] = [
            "id" => $row['notif_id'],
            "conversation_id" => intval($row['conversation_id']),
            "sender_id" => intval($row['sender_id']),
            "sender_name" => $row['sender_name'],
            "sender_username" => $row['sender_username'],
            "sender_avatar" => $row['sender_avatar'],
            "type" => "message",
            "message" => 'mengirim pesan: "' . mb_strimwidth($text, 0, 60, '...') . '"',
            "target_post_id" => null,
            "target_post_image" => null,
            "is_following" => false,
            "created_at" => $row['created_at'],
        ];
    }

    // Ambil daftar notif_id yang sudah dihapus user ini
    $dismissedStmt = $db->prepare("SELECT notif_id FROM dismissed_notifications WHERE user_id = :uid");
    $dismissedStmt->bindParam(':uid', $userId, PDO::PARAM_INT);
    $dismissedStmt->execute();
    $dismissedIds = array_flip($dismissedStmt->fetchAll(PDO::FETCH_COLUMN));

    // Filter yang belum dihapus
    $notifications = array_values(array_filter($notifications, function ($item) use ($dismissedIds) {
        return !isset($dismissedIds[$item['id']]);
    }));

    // Urutkan semua notifikasi dari yang paling baru
    usort($notifications, function ($a, $b) {
        return strtotime($b['created_at']) <=> strtotime($a['created_at']);
    });

    http_response_code(200);
    echo json_encode([
        "status" => "success",
        "data" => $notifications,
    ]);
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>

