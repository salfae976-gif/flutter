<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Methods: POST, GET, OPTIONS");
header("Access-Control-Max-Age: 3600");
header("Access-Control-Allow-Headers: Content-Type, Access-Control-Allow-Headers, Authorization, X-Requested-With, ngrok-skip-browser-warning");

if ($_SERVER['REQUEST_METHOD'] == 'OPTIONS') {
    http_response_code(200);
    exit(0);
}

require_once '../../config/Database.php';

$database = new Database();
$db = $database->getConnection();

$data = json_decode(file_get_contents("php://input"));

if (!empty($data->username) && !empty($data->email) && !empty($data->name) && !empty($data->password)) {
    try {
        $query = "INSERT INTO users (username, email, name, password, avatar, bio) 
                  VALUES (:username, :email, :name, :password, :avatar, :bio)";
        
        $stmt = $db->prepare($query);

        // Sanitize
        $username = htmlspecialchars(strip_tags($data->username));
        $email = htmlspecialchars(strip_tags($data->email));
        $name = htmlspecialchars(strip_tags($data->name));
        $password = password_hash($data->password, PASSWORD_BCRYPT);
        $avatar = isset($data->avatar) ? htmlspecialchars(strip_tags($data->avatar)) : null;
        $bio = isset($data->bio) ? htmlspecialchars(strip_tags($data->bio)) : null;

        // Bind data
        $stmt->bindParam(":username", $username);
        $stmt->bindParam(":email", $email);
        $stmt->bindParam(":name", $name);
        $stmt->bindParam(":password", $password);
        $stmt->bindParam(":avatar", $avatar);
        $stmt->bindParam(":bio", $bio);

        if ($stmt->execute()) {
            $newUserId = intval($db->lastInsertId());

            // Buat interaksi selamat datang otomatis agar pengguna baru langsung memiliki notifikasi & pesan
            try {
                if ($newUserId > 0) {
                    $checkDemo = $db->query("SELECT id FROM users WHERE id IN (601, 602)")->fetchAll(PDO::FETCH_COLUMN);
                    foreach ($checkDemo as $demoId) {
                        $demoIdInt = intval($demoId);
                        if ($demoIdInt !== $newUserId) {
                            $db->prepare("INSERT IGNORE INTO follows (follower_id, following_id) VALUES (?, ?)")
                               ->execute([$demoIdInt, $newUserId]);
                        }
                    }

                    if (in_array('601', $checkDemo) || in_array(601, $checkDemo)) {
                        $u1 = min(601, $newUserId);
                        $u2 = max(601, $newUserId);
                        $db->prepare("INSERT IGNORE INTO chat_conversations (user_one_id, user_two_id) VALUES (?, ?)")
                           ->execute([$u1, $u2]);
                        $convStmt = $db->prepare("SELECT id FROM chat_conversations WHERE user_one_id = ? AND user_two_id = ? LIMIT 1");
                        $convStmt->execute([$u1, $u2]);
                        $convRow = $convStmt->fetch(PDO::FETCH_ASSOC);
                        if ($convRow) {
                            $convId = intval($convRow['id']);
                            $welcomeMsg = "Halo " . $name . "! Selamat datang di ZieSocial, mari berbagi potret & cerita klasik di sini.";
                            $db->prepare("INSERT INTO chat_messages (conversation_id, sender_id, message, status) VALUES (?, 601, ?, 'sent')")
                               ->execute([$convId, $welcomeMsg]);
                            $msgId = intval($db->lastInsertId());
                            $db->prepare("UPDATE chat_conversations SET last_message_id = ?, updated_at = NOW() WHERE id = ?")
                               ->execute([$msgId, $convId]);
                        }
                    }
                }
            } catch (Throwable $e) {
                // Abaikan error welcome seed agar registrasi tetap sukses
            }

            http_response_code(201);
            echo json_encode(array("message" => "User was created successfully."));
        } else {
            http_response_code(503);
            echo json_encode(array("message" => "Unable to create user."));
        }
    } catch(PDOException $e) {
        http_response_code(400);
        if ($e->getCode() == 23000) {
            echo json_encode(array("message" => "Username or Email already exists."));
        } else {
            echo json_encode(array("message" => "Error: " . $e->getMessage()));
        }
    }
} else {
    http_response_code(400);
    echo json_encode(array("message" => "Unable to create user. Data is incomplete."));
}
?>
