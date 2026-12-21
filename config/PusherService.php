<?php
// ==========================================================
// Pusher Helper - Server-side event trigger & auth
// ==========================================================
require_once __DIR__ . '/../vendor/autoload.php';
require_once __DIR__ . '/PusherConfig.php';

use Pusher\Pusher;

class PusherService {
    private static $instance = null;

    public static function getInstance() {
        if (self::$instance === null) {
            self::$instance = new Pusher(
                PUSHER_KEY,
                PUSHER_SECRET,
                PUSHER_APP_ID,
                [
                    'cluster' => PUSHER_CLUSTER,
                    'useTLS' => true
                ]
            );
        }
        return self::$instance;
    }

    /**
     * Trigger event ke channel Pusher
     */
    public static function trigger($channel, $event, $data) {
        try {
            $pusher = self::getInstance();
            $pusher->trigger($channel, $event, $data);
            return true;
        } catch (Exception $e) {
            error_log("Pusher trigger error: " . $e->getMessage());
            return false;
        }
    }

    /**
     * Autentikasi private channel
     */
    public static function authorizeChannel($channelName, $socketId) {
        $pusher = self::getInstance();
        return $pusher->authorizeChannel($channelName, $socketId);
    }
}
?>

