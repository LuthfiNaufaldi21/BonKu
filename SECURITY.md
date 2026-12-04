# Kebijakan Keamanan

BonKu adalah proyek tugas kuliah (JD Team, Universitas Sumatera Utara). Kami tetap menganggap keamanan data pengguna serius dan menanggapi laporan secara best-effort.

## Versi yang didukung

Hanya rilis terbaru di halaman Releases yang mendapat perbaikan keamanan.

## Melaporkan kerentanan

Jangan membuka issue publik untuk masalah keamanan.

1. Buka tab **Security** di repositori ini.
2. Pilih **Report a vulnerability** (laporan privat lewat GitHub).
3. Jelaskan masalahnya, langkah mereproduksi, dan dampaknya.

Kami berusaha membalas dalam 7 hari dan memperbaiki masalah serius secepat mungkin. Mohon beri kami waktu memperbaiki sebelum laporan diumumkan.

## Ruang lingkup

Termasuk: aplikasi Android BonKu, aturan Firestore di `firestore.rules`, dan cara aplikasi menangani data pengguna.

Tidak termasuk: serangan fisik pada perangkat yang di-root, serangan terhadap layanan pihak ketiga (Firebase, Google), social engineering, dan uji beban/DoS.

Pengujian dengan itikad baik pada akunmu sendiri tidak akan kami tindak. Jangan mengakses, mengubah, atau menghapus data akun orang lain.

## Langkah keamanan yang diterapkan

- Aturan Firestore: hanya pemilik akun yang bisa membaca atau menulis datanya, dengan validasi bentuk dan ukuran data; selain itu ditolak.
- Firebase App Check (Play Integrity) melindungi layanan AI dari klien yang tidak sah.
- Tidak ada kunci rahasia di dalam aplikasi; pembacaan struk lewat proxy Firebase AI Logic.
- Salinan data offline disimpan terenkripsi (Android Keystore) dan dihapus saat keluar akun.
- Kata sandi minimal 8 karakter dengan huruf dan angka; pesan galat login tidak membocorkan apakah email terdaftar.
- Pengguna dapat menghapus akun beserta seluruh datanya dari dalam aplikasi.
- Ekspor CSV menetralkan sel yang diawali karakter rumus (CSV injection).
- Cadangan otomatis Android dimatikan; lalu lintas jaringan hanya lewat HTTPS.
- APK rilis ditandatangani dengan kunci rilis, diobfuskasi, dan disertai checksum SHA-256.