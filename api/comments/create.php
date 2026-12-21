<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Methods: POST, OPTIONS");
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

$data = json_decode(file_get_contents("php://input"));

if (!empty($data->user_id) && !empty($data->post_id) && !empty($data->text)) {
    try {
        $user_id = htmlspecialchars(strip_tags($data->user_id));
        $post_id = htmlspecialchars(strip_tags($data->post_id));
        $text = htmlspecialchars(strip_tags($data->text));
        $parent_id = (isset($data->parent_id) && !empty($data->parent_id))
            ? intval($data->parent_id)
            : null;

        $query = "INSERT INTO comments (user_id, post_id, parent_id, text) VALUES (:user_id, :post_id, :parent_id, :text)";
        $stmt = $db->prepare($query);

        $stmt->bindParam(":user_id", $user_id);
        $stmt->bindParam(":post_id", $post_id);
        if ($parent_id !== null) {
            $stmt->bindParam(":parent_id", $parent_id, PDO::PARAM_INT);
        } else {
            $stmt->bindValue(":parent_id", null, PDO::PARAM_NULL);
        }
        $stmt->bindParam(":text", $text);

        if ($stmt->execute()) {
            $comment_id = $db->lastInsertId();

            $query_comment = "
                SELECT c.id, c.user_id, c.post_id, c.parent_id, c.text, c.create_date,
                       u.username, u.name, u.avatar,
                       pu.username as reply_to_username
                FROM comments c
                LEFT JOIN users u ON c.user_id = u.id
                LEFT JOIN comments pc ON c.parent_id = pc.id
                LEFT JOIN users pu ON pc.user_id = pu.id
                WHERE c.id = :comment_id
                LIMIT 1
            ";
            $stmt_comment = $db->prepare($query_comment);
            $stmt_comment->bindParam(":comment_id", $comment_id);
            $stmt_comment->execute();
            $row = $stmt_comment->fetch(PDO::FETCH_ASSOC);

            http_response_code(201);
            echo json_encode(array(
                "message" => "Comment was added.",
                "comment" => array(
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
                )
            ));
        } else {
            http_response_code(503);
            echo json_encode(array("message" => "Unable to add comment."));
        }
    } catch(PDOException $e) {
        http_response_code(500);
        echo json_encode(array("message" => "Error: " . $e->getMessage()));
    }
} else {
    http_response_code(400);
    echo json_encode(array("message" => "Unable to add comment. Data is incomplete."));
}
?>
