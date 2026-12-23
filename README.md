# Tranex Flutter Frontend — Lavender Edition

Frontend Flutter Web dengan tema ungu lavender dan putih. Fitur:
- Welcome / halaman awal
- Login email dan password
- Registrasi akun
- Lupa kata sandi via Firebase Authentication
- Beranda setelah login
- Profil pengguna
- Logout
- Pemantauan sesi autentikasi (tetap login saat halaman dimuat ulang, sesuai sesi Firebase)

## 1. Persiapan
Pastikan Flutter SDK, Git, dan Visual Studio Code sudah terpasang.

Periksa instalasi:
```bash
flutter doctor
```

Aktifkan dukungan web bila diperlukan:
```bash
flutter config --enable-web
```

## 2. Buat / hubungkan proyek Firebase
1. Buka https://console.firebase.google.com/ lalu buat proyek, misalnya `tranex-ticketing`.
2. Pada menu Authentication > Get started > Sign-in method, aktifkan **Email/Password**.
3. Pasang Firebase CLI dan FlutterFire CLI sesuai panduan resmi:
   - https://firebase.google.com/docs/cli
   - https://firebase.google.com/docs/flutter/setup
4. Login ke Firebase CLI:
```bash
firebase login
```
5. Dari folder proyek ini, jalankan:
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```
Pilih proyek Firebase dan platform Web. Perintah tersebut membuat `lib/firebase_options.dart`.
6. Jalankan:
```bash
flutter pub get
flutter run -d chrome
```

> Jangan membuat sendiri file `firebase_options.dart`; biarkan FlutterFire CLI membuat konfigurasi untuk proyek Firebase milikmu.

## 3. Struktur folder
```text
lib/
  main.dart
  firebase_options.dart   # dibuat oleh flutterfire configure
  screens/
    auth_gate.dart
    welcome_screen.dart
    login_screen.dart
    register_screen.dart
    forgot_password_screen.dart
    home_screen.dart
    profile_screen.dart
  widgets/
    app_background.dart
    tranex_logo.dart
    auth_card.dart
    soft_button.dart
  theme/
    app_theme.dart
```

## 4. Catatan penting
- Frontend ini belum memesan tiket dan belum menyimpan jadwal atau booking ke Cloud Firestore.
- Akun dan sesi login dikelola oleh Firebase Authentication.
- Proyek ini tidak membuat role admin. Jangan memberikan hak admin hanya berdasarkan email yang dikirim dari frontend. Untuk sistem admin, gunakan custom claims atau kontrol akses tepercaya di backend serta Firebase Security Rules.
- Sebelum produksi, atur domain resmi, kebijakan privasi, validasi akses, proteksi spam, dan aturan keamanan Firebase.
