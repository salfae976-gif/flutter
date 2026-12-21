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

$userId = isset($_GET['user_id']) ? intval($_GET['user_id']) : 0;
$query = isset($_GET['query']) ? trim($_GET['query']) : '';
$onlyMutual = isset($_GET['only_mutual']) ? intval($_GET['only_mutual']) : 0;

if ($userId <= 0) {
    http_response_code(400);
    echo json_encode(["message" => "user_id is required."]);
    exit;
}

try {
    $sql = "
        SELECT 
            u.id, u.username, u.name, u.avatar, u.is_online, u.last_seen,
            (SELECT COUNT(*) FROM follows WHERE follower_id = :u1 AND following_id = u.id) as f1,
            (SELECT COUNT(*) FROM follows WHERE follower_id = u.id AND following_id = :u2) as f2
        FROM users u
        WHERE u.id != :u3
    ";

    if (!empty($query)) {
        $sql .= " AND (u.name LIKE :query OR u.username LIKE :query2)";
    }

    if ($onlyMutual) {
        $sql .= " HAVING f1 > 0 AND f2 > 0";
    }

    $sql .= " ORDER BY f1 DESC, u.name ASC LIMIT 30";

    $stmt = $db->prepare($sql);
    $stmt->bindParam(':u1', $userId, PDO::PARAM_INT);
    $stmt->bindParam(':u2', $userId, PDO::PARAM_INT);
    $stmt->bindParam(':u3', $userId, PDO::PARAM_INT);

    if (!empty($query)) {
        $searchTerm = '%' . $query . '%';
        $stmt->bindParam(':query', $searchTerm);
        $stmt->bindParam(':query2', $searchTerm);
    }

    $stmt->execute();

    $users = [];
    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $isFollowing = intval($row['f1']) > 0;
        $isFollowedBy = intval($row['f2']) > 0;
        $isMutual = ($isFollowing && $isFollowedBy);
        $users[] = [
            "id" => intval($row['id']),
            "username" => $row['username'],
            "name" => $row['name'],
            "avatar" => $row['avatar'],
            "is_online" => intval($row['is_online']) === 1,
            "last_seen" => $row['last_seen'],
            "is_following" => $isFollowing,
            "is_followed_by" => $isFollowedBy,
            "is_mutual" => $isMutual,
        ];
    }

    http_response_code(200);
    echo json_encode(["data" => $users]);

} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>
