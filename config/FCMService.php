<?php
// ==========================================================
// Firebase Cloud Messaging Helper - FCM HTTP v1 API
// ==========================================================
require_once __DIR__ . '/FirebaseConfig.php';

class FCMService {
    
    /**
     * Mendapatkan OAuth2 access token dari Service Account JSON
     */
    private static function getAccessToken() {
        $serviceAccountPath = FIREBASE_SERVICE_ACCOUNT_PATH;
        
        if (!file_exists($serviceAccountPath)) {
            error_log("FCM: Service account file not found at: " . $serviceAccountPath);
            return null;
        }

        $serviceAccount = json_decode(file_get_contents($serviceAccountPath), true);
        if (!$serviceAccount) {
            error_log("FCM: Invalid service account JSON");
            return null;
        }

        // Buat JWT untuk mendapatkan access token
        $now = time();
        $header = self::base64urlEncode(json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
        $payload = self::base64urlEncode(json_encode([
            'iss' => $serviceAccount['client_email'],
            'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
            'aud' => 'https://oauth2.googleapis.com/token',
            'iat' => $now,
            'exp' => $now + 3600,
        ]));

        $signInput = $header . '.' . $payload;
        $signature = '';
        openssl_sign($signInput, $signature, $serviceAccount['private_key'], 'SHA256');
        $jwt = $signInput . '.' . self::base64urlEncode($signature);

        // Exchange JWT for access token
        $ch = curl_init('https://oauth2.googleapis.com/token');
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST => true,
            CURLOPT_POSTFIELDS => http_build_query([
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $jwt,
            ]),
        ]);

        $response = curl_exec($ch);
        $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);

        if ($httpCode !== 200) {
            error_log("FCM: Failed to get access token. HTTP $httpCode. Response: $response");
            return null;
        }

        $data = json_decode($response, true);
        return $data['access_token'] ?? null;
    }

    private static function base64urlEncode($data) {
        return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
    }

    /**
     * Kirim push notification via FCM HTTP v1 API
     * 
     * @param string $fcmToken    Token FCM perangkat penerima
     * @param string $title       Judul notifikasi
     * @param string $body        Isi notifikasi
     * @param array  $data        Data payload tambahan (conversation_id, sender_id, dll)
     */
    public static function sendNotification($fcmToken, $title, $body, $data = []) {
        if (empty($fcmToken)) {
            return false;
        }

        $accessToken = self::getAccessToken();
        if (!$accessToken) {
            error_log("FCM: Cannot send notification - no access token");
            return false;
        }

        $projectId = FIREBASE_PROJECT_ID;
        $url = "https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send";

        // Pastikan semua data value adalah string
        $stringData = [];
        foreach ($data as $key => $value) {
            $stringData[$key] = strval($value);
        }

        $message = [
            'message' => [
                'token' => $fcmToken,
                'notification' => [
                    'title' => $title,
                    'body' => $body,
                ],
                'data' => $stringData,
                'android' => [
                    'priority' => 'high',
                    'notification' => [
                        'channel_id' => 'chat_messages_floating',
                        'notification_priority' => 'PRIORITY_MAX',
                        'default_sound' => true,
                        'default_vibrate_timings' => true,
                        'click_action' => 'FLUTTER_NOTIFICATION_CLICK',
                    ]
                ]
            ]
        ];

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST => true,
            CURLOPT_HTTPHEADER => [
                'Authorization: Bearer ' . $accessToken,
                'Content-Type: application/json',
            ],
            CURLOPT_POSTFIELDS => json_encode($message),
        ]);

        $response = curl_exec($ch);
        $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);

        if ($httpCode !== 200) {
            error_log("FCM: Failed to send notification. HTTP $httpCode. Response: $response");
            return false;
        }

        return true;
    }
}
?>

