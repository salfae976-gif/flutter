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

if (!empty($data->email) && !empty($data->password)) {
    try {
        $query = "SELECT id, username, email, name, password, avatar, bio FROM users WHERE email = :email LIMIT 0,1";
        $stmt = $db->prepare($query);

        $email = htmlspecialchars(strip_tags($data->email));
        $stmt->bindParam(":email", $email);
        $stmt->execute();

        $num = $stmt->rowCount();

        if ($num > 0) {
            $row = $stmt->fetch(PDO::FETCH_ASSOC);
            $password_hash = $row['password'];

            if (password_verify($data->password, $password_hash)) {
                http_response_code(200);
                // Dalam produksi sebaiknya gunakan JWT token, 
                // untuk kesederhanaan kita kembalikan data user langsung.
                echo json_encode(array(
                    "message" => "Successful login.",
                    "user" => array(
                        "id" => $row['id'],
                        "username" => $row['username'],
                        "email" => $row['email'],
                        "name" => $row['name'],
                        "avatar" => $row['avatar'],
                        "bio" => $row['bio']
                    )
                ));
            } else {
                http_response_code(401);
                echo json_encode(array("message" => "Login failed. Password incorrect."));
            }
        } else {
            http_response_code(401);
            echo json_encode(array("message" => "Login failed. Email not found."));
        }
    } catch(PDOException $e) {
        http_response_code(500);
        echo json_encode(array("message" => "Error: " . $e->getMessage()));
    }
} else {
    http_response_code(400);
    echo json_encode(array("message" => "Unable to login. Email and password are required."));
}
?>
