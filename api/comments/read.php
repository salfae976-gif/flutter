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

$post_id = isset($_GET['post_id']) ? htmlspecialchars(strip_tags($_GET['post_id'])) : null;

if (empty($post_id)) {
    http_response_code(400);
    echo json_encode(array("message" => "post_id diperlukan."));
    exit();
}

try {
    $query = "
        SELECT c.id, c.user_id, c.post_id, c.parent_id, c.text, c.create_date,
               u.username, u.name, u.avatar,
               pu.username as reply_to_username
        FROM comments c
        LEFT JOIN users u ON c.user_id = u.id
        LEFT JOIN comments pc ON c.parent_id = pc.id
        LEFT JOIN users pu ON pc.user_id = pu.id
        WHERE c.post_id = :post_id
        ORDER BY COALESCE(c.parent_id, c.id) ASC, c.parent_id IS NOT NULL ASC, c.create_date ASC
    ";

    $stmt = $db->prepare($query);
    $stmt->bindParam(":post_id", $post_id);
    $stmt->execute();

    $comments_arr = array();
    $comments_arr["data"] = array();

    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        $comment_item = array(
            "id" => (string)$row['id'],
            "post_id" => (string)$row['post_id'],
            "parent_id" => $row['parent_id'] !== null ? (string)$row['parent_id'] : null,
            "reply_to_username" => $row['reply_to_username'],
            "text" => html_entity_decode($row['text']),
            "create_date" => $row['create_date'],
            "author" => array(
                "id" => (string)$row['user_id'],
                "username" => $row['username'],
                "name" => $row['name'],
                "avatar" => $row['avatar']
            )
        );

        array_push($comments_arr["data"], $comment_item);
    }

    http_response_code(200);
    echo json_encode($comments_arr);

} catch(PDOException $e) {
    http_response_code(500);
    echo json_encode(array("message" => "Error: " . $e->getMessage()));
}
?>
