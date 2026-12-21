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
$type = isset($_GET['type']) ? trim($_GET['type']) : 'following'; // 'followers' or 'following'
$currentUserId = isset($_GET['current_user_id']) ? intval($_GET['current_user_id']) : $userId;

if ($userId <= 0) {
    http_response_code(400);
    echo json_encode(["message" => "user_id wajib diisi."]);
    exit();
}

try {
    if ($type === 'followers') {
        // Daftar akun yang MENGIKUTI user ini
        $query = "
            SELECT 
                u.id, u.name, u.username, u.avatar, u.bio,
                (SELECT COUNT(*) FROM follows WHERE follower_id = :current_u1 AND following_id = u.id) as is_following,
                (SELECT COUNT(*) FROM follows WHERE follower_id = u.id AND following_id = :current_u2) as is_followed_by
            FROM follows f
            JOIN users u ON u.id = f.follower_id
            WHERE f.following_id = :target_user_id
            ORDER BY f.id DESC
        ";
    } else {
        // Daftar akun yang DIIKUTI oleh user ini (following)
        $query = "
            SELECT 
                u.id, u.name, u.username, u.avatar, u.bio,
                (SELECT COUNT(*) FROM follows WHERE follower_id = :current_u1 AND following_id = u.id) as is_following,
                (SELECT COUNT(*) FROM follows WHERE follower_id = u.id AND following_id = :current_u2) as is_followed_by
            FROM follows f
            JOIN users u ON u.id = f.following_id
            WHERE f.follower_id = :target_user_id
            ORDER BY f.id DESC
        ";
    }

    $stmt = $db->prepare($query);
    $stmt->bindParam(':current_u1', $currentUserId, PDO::PARAM_INT);
    $stmt->bindParam(':current_u2', $currentUserId, PDO::PARAM_INT);
    $stmt->bindParam(':target_user_id', $userId, PDO::PARAM_INT);
    $stmt->execute();

    $list = [];
    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $isFollowing = intval($row['is_following']) > 0;
        $isFollowedBy = intval($row['is_followed_by']) > 0;
        $list[] = [
            "id" => (string)$row['id'],
            "name" => $row['name'],
            "username" => $row['username'],
            "avatar" => $row['avatar'],
            "bio" => $row['bio'] ?? '',
            "is_following" => $isFollowing,
            "is_followed_by" => $isFollowedBy,
            "is_mutual" => ($isFollowing && $isFollowedBy),
        ];
    }

    http_response_code(200);
    echo json_encode([
        "status" => "success",
        "type" => $type,
        "data" => $list
    ]);

} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>
