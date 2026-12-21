<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Methods: POST, DELETE, OPTIONS");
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

$data = json_decode(file_get_contents("php://input"));
$userId = isset($data->user_id) ? intval($data->user_id) : intval($_POST['user_id'] ?? 0);
$notifId = isset($data->notif_id) ? trim($data->notif_id) : trim($_POST['notif_id'] ?? '');
$notifIds = isset($data->notif_ids) && is_array($data->notif_ids) ? $data->notif_ids : [];

if ($userId <= 0 || (empty($notifId) && empty($notifIds))) {
    http_response_code(400);
    echo json_encode(["message" => "user_id dan notif_id wajib diisi."]);
    exit();
}

try {
    $idsToDelete = !empty($notifIds) ? $notifIds : [$notifId];
    $stmt = $db->prepare("INSERT IGNORE INTO dismissed_notifications (user_id, notif_id) VALUES (:uid, :nid)");

    $count = 0;
    foreach ($idsToDelete as $nid) {
        $cleanId = htmlspecialchars(strip_tags(trim((string)$nid)));
        if ($cleanId !== '') {
            $stmt->bindValue(':uid', $userId, PDO::PARAM_INT);
            $stmt->bindValue(':nid', $cleanId, PDO::PARAM_STR);
            $stmt->execute();
            $count++;
        }
    }

    http_response_code(200);
    echo json_encode([
        "status" => "success",
        "message" => "Notifikasi berhasil dihapus.",
        "deleted_count" => $count,
    ]);
} catch (PDOException $e) {
    http_response_code(500);
    echo json_encode(["message" => "Error: " . $e->getMessage()]);
}
?>

