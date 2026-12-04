# Panduan Rilis

## 1. Buat kunci rilis (sekali saja)

Simpan di luar folder proyek dan buat cadangan (flashdisk atau penyimpanan aman). Kalau kunci hilang, pengguna harus uninstall dulu untuk memperbarui aplikasi.

```powershell
New-Item -ItemType Directory -Force D:\keystore
keytool -genkey -v -keystore D:\keystore\bonku-release.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias bonku
```

Jika `keytool` tidak dikenali, pakai milik Android Studio:
`& "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe" ...`

## 2. Konfigurasi penandatanganan

Salin `android/key.properties.example` menjadi `android/key.properties`, lalu isi kata sandi dan jalurnya. File ini diabaikan git; jangan pernah di-commit.

## 3. Daftarkan sidik jari kunci rilis di Firebase

```powershell
keytool -list -v -keystore D:\keystore\bonku-release.jks -alias bonku
```

Salin SHA-1 dan SHA-256, lalu tambahkan di Firebase Console, Project settings, Your apps, bonku_app (android), Add fingerprint. Tanpa ini, scan di APK rilis gagal.

## 4. Build

```powershell
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

Simpan folder `build/symbols` secara privat (dipakai membaca stack trace). Hasil: `build\app\outputs\flutter-apk\app-release.apk`.

## 5. Uji APK, bukan lewat flutter run

Pasang di HP lain dan cek: daftar akun, scan, pengingat, offline, ekspor CSV, share gambar, keluar akun, hapus akun.

## 6. Checksum

```powershell
Get-FileHash build\app\outputs\flutter-apk\app-release.apk -Algorithm SHA256
```

Cantumkan hasilnya di catatan rilis supaya pengguna bisa memverifikasi berkas.

## 7. Publikasikan

GitHub, Releases, Draft a new release: buat tag (misalnya `v1.0.0`), lampirkan APK, tulis catatan rilis dan checksum.

## 8. Pengaturan konsol (sekali saja)

- **Aturan Firestore:** tempel isi `firestore.rules` di Firebase Console, Firestore Database, Rules, lalu Publish.
- **Pembatasan API key** (Google Cloud Console, APIs & Services, Credentials, kunci Android): batasi ke aplikasi Android dengan package `com.example.bonku_app` dan SHA-1 kunci rilis serta kunci debug; batasi API hanya yang dipakai (Cloud Firestore, Identity Toolkit, Token Service, Firebase App Check, Firebase Installations, Firebase AI Logic). Uji ulang scan setelahnya.
- **App Check:** pertahankan enforcement untuk Firebase AI Logic. Aktifkan untuk Firestore dan Authentication hanya setelah APK rilis terbukti lolos Play Integrity di beberapa HP.
- **Authentication:** aktifkan Email Enumeration Protection dan kebijakan kata sandi (minimal 8 karakter).
- **Batas pemakaian:** di AI Logic, turunkan batas permintaan per pengguna dan pasang peringatan kuota atau anggaran.
- **GitHub:** aktifkan Private vulnerability reporting, Secret scanning, dan Dependabot alerts di Settings, Code security.