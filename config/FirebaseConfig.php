<?php
// ==========================================================
// Firebase Cloud Messaging (FCM) Configuration
// ==========================================================
// PENTING: Letakkan file Service Account JSON Firebase Anda
// di folder config/ dan ganti nama file di bawah ini.
//
// Cara mendapatkan Service Account JSON:
// 1. Buka Firebase Console -> Project Settings -> Service Accounts
// 2. Klik "Generate new private key"
// 3. Simpan file JSON yang terunduh ke folder config/
// ==========================================================

define('FIREBASE_SERVICE_ACCOUNT_PATH', __DIR__ . '/firebase-service-account.json');
define('FIREBASE_PROJECT_ID', 'ziesocial-80a2e');
?>

