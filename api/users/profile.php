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

if (!$db) {
    http_response_code(500);
    echo json_encode(array("message" => "Koneksi database gagal."));
    exit();
}

$user_id = isset($_GET['user_id']) ? htmlspecialchars(strip_tags($_GET['user_id'])) : null;
$current_user_id = isset($_GET['current_user_id']) ? htmlspecialchars(strip_tags($_GET['current_user_id'])) : $user_id;

if (empty($user_id)) {
    http_response_code(400);
    echo json_encode(array("message" => "user_id wajib diisi."));
    exit();
}

try {
    // 1. Ambil data profil user beserta statistik
    $query_user = "
        SELECT 
            u.id, u.username, u.name, u.email, u.avatar, u.bio, u.is_online, u.create_date,
            (SELECT COUNT(*) FROM posts WHERE user_id = u.id) as post_count,
            (SELECT COUNT(*) FROM follows WHERE following_id = u.id) as followers_count,
            (SELECT COUNT(*) FROM follows WHERE follower_id = u.id) as following_count,
            " . ($current_user_id ? "(SELECT COUNT(*) FROM follows WHERE follower_id = :current_user_id AND following_id = u.id) as is_following,
             (SELECT COUNT(*) FROM follows WHERE follower_id = u.id AND following_id = :current_user_id_fb) as is_followed_by" : "0 as is_following, 0 as is_followed_by") . "
        FROM users u
        WHERE u.id = :user_id
        LIMIT 1
    ";

    $stmt_user = $db->prepare($query_user);
    $stmt_user->bindParam(":user_id", $user_id);
    if ($current_user_id) {
        $stmt_user->bindParam(":current_user_id", $current_user_id);
        $stmt_user->bindParam(":current_user_id_fb", $current_user_id);
    }
    $stmt_user->execute();

    if ($stmt_user->rowCount() == 0) {
        http_response_code(404);
        echo json_encode(array("message" => "Pengguna tidak ditemukan."));
        exit();
    }

    $user_row = $stmt_user->fetch(PDO::FETCH_ASSOC);

    $isFollowing = ((int)$user_row['is_following']) > 0;
    $isFollowedBy = ((int)$user_row['is_followed_by']) > 0;
    $isMutual = $isFollowing && $isFollowedBy;

    $user_data = array(
        "id" => (string)$user_row['id'],
        "username" => $user_row['username'],
        "name" => $user_row['name'],
        "email" => $user_row['email'],
        "avatar" => $user_row['avatar'],
        "bio" => $user_row['bio'] ?? '',
        "post_count" => (int)$user_row['post_count'],
        "followers_count" => (int)$user_row['followers_count'],
        "following_count" => (int)$user_row['following_count'],
        "is_following" => $isFollowing,
        "is_followed_by" => $isFollowedBy,
        "is_mutual" => $isMutual,
        "is_online" => ((int)$user_row['is_online']) === 1,
        "create_date" => $user_row['create_date']
    );

    // 2. Ambil postingan yang diunggah oleh user ini
    $query_posts = "
        SELECT 
            p.id, p.caption, p.image, p.create_date, p.updated_date,
            (SELECT COUNT(*) FROM likes l WHERE l.post_id = p.id) as like_count,
            (SELECT COUNT(*) FROM comments c WHERE c.post_id = p.id) as comment_count,
            (SELECT COUNT(*) FROM reposts r WHERE r.post_id = p.id) as repost_count,
            " . ($current_user_id ? "(SELECT COUNT(*) FROM likes l WHERE l.post_id = p.id AND l.user_id = :current_user_id2) as is_liked," : "0 as is_liked,") . "
            " . ($current_user_id ? "(SELECT COUNT(*) FROM reposts r WHERE r.post_id = p.id AND r.user_id = :current_user_id3) as is_reposted" : "0 as is_reposted") . "
        FROM posts p
        WHERE p.user_id = :user_id2
        ORDER BY p.create_date DESC
    ";

    $stmt_posts = $db->prepare($query_posts);
    $stmt_posts->bindParam(":user_id2", $user_id);
    if ($current_user_id) {
        $stmt_posts->bindParam(":current_user_id2", $current_user_id);
        $stmt_posts->bindParam(":current_user_id3", $current_user_id);
    }
    $stmt_posts->execute();

    $posts_arr = array();
    while ($post_row = $stmt_posts->fetch(PDO::FETCH_ASSOC)) {
        $post_item = array(
            "id" => (string)$post_row['id'],
            "caption" => html_entity_decode($post_row['caption'] ?? ''),
            "image" => $post_row['image'],
            "create_date" => $post_row['create_date'],
            "updated_date" => $post_row['updated_date'],
            "author" => array(
                "id" => (string)$user_row['id'],
                "username" => $user_row['username'],
                "name" => $user_row['name'],
                "avatar" => $user_row['avatar']
            ),
            "like_count" => (int)$post_row['like_count'],
            "comment_count" => (int)$post_row['comment_count'],
            "repost_count" => (int)$post_row['repost_count'],
            "is_liked" => ((int)$post_row['is_liked']) > 0,
            "is_reposted" => ((int)$post_row['is_reposted']) > 0
        );
        array_push($posts_arr, $post_item);
    }

    http_response_code(200);
    echo json_encode(array(
        "user" => $user_data,
        "posts" => $posts_arr
    ));

} catch(PDOException $e) {
    http_response_code(500);
    echo json_encode(array("message" => "Error: " . $e->getMessage()));
}
?>


