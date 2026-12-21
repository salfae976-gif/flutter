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

require_once '../../config/Database.php';

$database = new Database();
$db = $database->getConnection();

if (!$db) {
    http_response_code(500);
    echo json_encode(array("message" => "Koneksi database gagal."));
    exit();
}

try {
    $current_user_id = isset($_GET['user_id']) ? htmlspecialchars(strip_tags($_GET['user_id'])) : null;
    $search_query = isset($_GET['query']) ? trim($_GET['query']) : '';
    $sort = isset($_GET['sort']) ? trim($_GET['sort']) : 'latest';

    $whereClause = "";
    if (!empty($search_query)) {
        $whereClause = "WHERE (p.caption LIKE :q1 OR u.name LIKE :q2 OR u.username LIKE :q3)";
    }

    $orderClause = ($sort === 'trending')
        ? "ORDER BY (like_count * 2 + comment_count * 2 + repost_count * 3) DESC, p.create_date DESC"
        : "ORDER BY p.create_date DESC";

    $query = "
        SELECT 
            p.id, p.caption, p.image, p.create_date, p.updated_date,
            u.id as user_id, u.username, u.name, u.avatar, u.is_online,
            (SELECT COUNT(*) FROM likes l WHERE l.post_id = p.id) as like_count,
            (SELECT COUNT(*) FROM comments c WHERE c.post_id = p.id) as comment_count,
            (SELECT COUNT(*) FROM reposts r WHERE r.post_id = p.id) as repost_count,
            " . ($current_user_id ? "(SELECT COUNT(*) FROM likes l WHERE l.post_id = p.id AND l.user_id = :current_user_id) as is_liked" : "0 as is_liked") . ",
            " . ($current_user_id ? "(SELECT COUNT(*) FROM reposts r WHERE r.post_id = p.id AND r.user_id = :current_user_id3) as is_reposted" : "0 as is_reposted") . ",
            " . ($current_user_id ? "(SELECT COUNT(*) FROM follows f WHERE f.follower_id = :current_user_id2 AND f.following_id = u.id) as is_following" : "0 as is_following") . "
        FROM posts p
        LEFT JOIN users u ON p.user_id = u.id
        $whereClause
        $orderClause
    ";

    $stmt = $db->prepare($query);
    if ($current_user_id) {
        $stmt->bindParam(":current_user_id", $current_user_id);
        $stmt->bindParam(":current_user_id2", $current_user_id);
        $stmt->bindParam(":current_user_id3", $current_user_id);
    }
    if (!empty($search_query)) {
        $likeTerm = '%' . $search_query . '%';
        $stmt->bindParam(":q1", $likeTerm);
        $stmt->bindParam(":q2", $likeTerm);
        $stmt->bindParam(":q3", $likeTerm);
    }
    $stmt->execute();

    $posts_arr = array();
    $posts_arr["data"] = array();

    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $post_item = array(
            "id" => $row['id'],
            "caption" => html_entity_decode($row['caption'] ?? ''),
            "image" => $row['image'],
            "create_date" => $row['create_date'],
            "updated_date" => $row['updated_date'],
            "author" => array(
                "id" => $row['user_id'],
                "username" => $row['username'],
                "name" => $row['name'],
                "avatar" => $row['avatar'],
                "is_online" => ((int)$row['is_online']) === 1,
                "is_following" => ((int)$row['is_following']) > 0
            ),
            "like_count" => (int)$row['like_count'],
            "comment_count" => (int)$row['comment_count'],
            "repost_count" => (int)$row['repost_count'],
            "is_liked" => ((int)$row['is_liked']) > 0,
            "is_reposted" => ((int)$row['is_reposted']) > 0
        );

        array_push($posts_arr["data"], $post_item);
    }

    http_response_code(200);
    echo json_encode($posts_arr);

} catch(PDOException $e) {
    http_response_code(500);
    echo json_encode(array("message" => "Error: " . $e->getMessage()));
}
?>
