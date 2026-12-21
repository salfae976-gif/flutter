<?php
require_once 'config/Database.php';

$database = new Database();
// Gunakan koneksi inisial (tanpa memilih database)
$db = $database->getInitialConnection();

try {
    // 1. Buat Database jika belum ada (sesuai config/Database.php: ziesocial_db)
    $query = "CREATE DATABASE IF NOT EXISTS ziesocial_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci";
    $db->exec($query);
    echo "Database 'ziesocial_db' created or already exists.<br>";

    // 2. Gunakan database tersebut
    $db->exec("USE ziesocial_db");

    // 3. Buat Tabel Users
    $query_users = "
    CREATE TABLE IF NOT EXISTS users (
        id INT AUTO_INCREMENT PRIMARY KEY,
        username VARCHAR(50) NOT NULL UNIQUE,
        email VARCHAR(100) NOT NULL UNIQUE,
        name VARCHAR(100) NOT NULL,
        password VARCHAR(255) NOT NULL,
        avatar VARCHAR(255) DEFAULT NULL,
        bio TEXT DEFAULT NULL,
        fcm_token VARCHAR(255) DEFAULT NULL,
        is_online TINYINT(1) NOT NULL DEFAULT 0,
        last_seen TIMESTAMP NULL DEFAULT NULL,
        create_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ";
    $db->exec($query_users);

    // Pastikan kolom chat/notifikasi ada pada tabel users yang sudah lama dibuat
    $userColumns = $db->query("SHOW COLUMNS FROM users")->fetchAll(PDO::FETCH_COLUMN);
    if (!in_array('fcm_token', $userColumns)) {
        $db->exec("ALTER TABLE users ADD COLUMN fcm_token VARCHAR(255) NULL AFTER bio");
    }
    if (!in_array('is_online', $userColumns)) {
        $db->exec("ALTER TABLE users ADD COLUMN is_online TINYINT(1) NOT NULL DEFAULT 0 AFTER fcm_token");
    }
    if (!in_array('last_seen', $userColumns)) {
        $db->exec("ALTER TABLE users ADD COLUMN last_seen TIMESTAMP NULL AFTER is_online");
    }
    echo "Table 'users' created or updated.<br>";

    // 4. Buat Tabel Posts
    $query_posts = "
    CREATE TABLE IF NOT EXISTS posts (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        caption TEXT,
        image VARCHAR(255) DEFAULT NULL,
        create_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ";
    $db->exec($query_posts);
    echo "Table 'posts' created or already exists.<br>";

    // 5. Buat Tabel Comments
    $query_comments = "
    CREATE TABLE IF NOT EXISTS comments (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        post_id INT NOT NULL,
        parent_id INT NULL DEFAULT NULL,
        text TEXT NOT NULL,
        create_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ";
    $db->exec($query_comments);
    $commentColumns = $db->query("SHOW COLUMNS FROM comments")->fetchAll(PDO::FETCH_COLUMN);
    if (!in_array('parent_id', $commentColumns)) {
        $db->exec("ALTER TABLE comments ADD COLUMN parent_id INT NULL DEFAULT NULL AFTER post_id");
    }
    echo "Table 'comments' created or updated.<br>";

    // 6. Buat Tabel Likes
    $query_likes = "
    CREATE TABLE IF NOT EXISTS likes (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        post_id INT NOT NULL,
        create_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE,
        UNIQUE KEY unique_like (user_id, post_id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ";
    $db->exec($query_likes);
    echo "Table 'likes' created or already exists.<br>";

    // 7. Buat Tabel Follows
    $query_follows = "
    CREATE TABLE IF NOT EXISTS follows (
        id INT AUTO_INCREMENT PRIMARY KEY,
        follower_id INT NOT NULL,
        following_id INT NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (follower_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (following_id) REFERENCES users(id) ON DELETE CASCADE,
        UNIQUE KEY unique_follow (follower_id, following_id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ";
    $db->exec($query_follows);
    echo "Table 'follows' created or already exists.<br>";

    // 8. Buat Tabel Chat Conversations
    $query_conversations = "
    CREATE TABLE IF NOT EXISTS chat_conversations (
        id INT NOT NULL AUTO_INCREMENT,
        user_one_id INT NOT NULL,
        user_two_id INT NOT NULL,
        last_message_id INT NULL,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        PRIMARY KEY (id),
        UNIQUE KEY uniq_user_pair (user_one_id, user_two_id),
        INDEX idx_user_one (user_one_id),
        INDEX idx_user_two (user_two_id),
        FOREIGN KEY (user_one_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (user_two_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ";
    $db->exec($query_conversations);
    echo "Table 'chat_conversations' created or already exists.<br>";

    // 9. Buat Tabel Chat Messages
    $query_messages = "
    CREATE TABLE IF NOT EXISTS chat_messages (
        id INT NOT NULL AUTO_INCREMENT,
        conversation_id INT NOT NULL,
        sender_id INT NOT NULL,
        message TEXT NOT NULL,
        status ENUM('sent','delivered','read') NOT NULL DEFAULT 'sent',
        client_temp_id VARCHAR(100) NULL,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        read_at TIMESTAMP NULL,
        PRIMARY KEY (id),
        INDEX idx_conversation (conversation_id),
        INDEX idx_sender (sender_id),
        INDEX idx_client_temp (client_temp_id),
        INDEX idx_created (created_at),
        FOREIGN KEY (conversation_id) REFERENCES chat_conversations(id) ON DELETE CASCADE,
        FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ";
    $db->exec($query_messages);
    echo "Table 'chat_messages' created or already exists.<br>";

    // 10. Buat Tabel Reposts
    $query_reposts = "
    CREATE TABLE IF NOT EXISTS reposts (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        post_id INT NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE,
        UNIQUE KEY unique_repost (user_id, post_id)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ";
    $db->exec($query_reposts);
    echo "Table 'reposts' created or already exists.<br>";

    // 11. Buat Tabel Dismissed Notifications (agar notifikasi yang dihapus tetap terhapus)
    $query_dismissed = "
    CREATE TABLE IF NOT EXISTS dismissed_notifications (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        notif_id VARCHAR(100) NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        UNIQUE KEY uniq_dismiss (user_id, notif_id),
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ";
    $db->exec($query_dismissed);
    echo "Table 'dismissed_notifications' created or already exists.<br>";

    echo "<h3>Setup Database Berhasil!</h3>";

} catch (PDOException $e) {
    echo "Error creating database/tables: " . $e->getMessage();
}
?>
