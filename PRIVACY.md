# Kebijakan Privasi BonKu

Terakhir diperbarui: 8 Desember 2026

BonKu membantu mencatat pengeluaran dari struk fisik dan resi digital. Dokumen ini menjelaskan data apa yang kami proses dan hakmu atas data itu.

## Data yang diproses

| Data | Tujuan | Tempat penyimpanan |
|---|---|---|
| Email, nama, dan kata sandi | Membuat dan mengamankan akunmu | Firebase Authentication (kata sandi disimpan ter-hash oleh Firebase, tidak terlihat oleh kami) |
| Resi: toko, tanggal, item, harga, kategori, catatan | Fitur inti aplikasi | Cloud Firestore, terpisah per akun |
| Profil (nama, telepon, bio, foto) | Opsional, untuk halaman profil | Cloud Firestore |
| Foto struk yang kamu scan | Dibaca AI menjadi data resi | Dikirim sementara ke layanan Google Gemini; BonKu tidak menyimpannya di database |
| Salinan resi untuk mode offline | Menampilkan data saat tidak ada internet | Di perangkatmu, terenkripsi; dihapus saat keluar akun |
| Pengaturan (tema, pengingat) | Preferensi tampilan | Di perangkatmu |

## Akses oleh pengelola proyek

Data resi, kategori, dan profil disimpan di Cloud Firestore tanpa enkripsi tambahan dari sisi aplikasi. Karena itu, anggota tim pengelola yang memiliki akses ke Firebase Console secara teknis dapat melihat isi data tersebut. Kami membatasi akses Console hanya untuk anggota yang memerlukannya, dan data pengguna tidak dibuka tanpa keperluan pemeliharaan atau penanganan masalah. Firebase sendiri mengenkripsi data saat tersimpan dan saat dikirim. Jika kamu tidak ingin datamu tersimpan di server, kamu dapat menghapus akunmu kapan saja.

## Pembacaan struk oleh AI

Saat kamu memindai struk, fotonya dikirim lewat Firebase AI Logic ke layanan Google Gemini untuk diubah menjadi data. Pemrosesan di sisi Google mengikuti kebijakan dan ketentuan Google. BonKu meminta persetujuanmu sebelum scan pertama. Hindari memotret informasi sensitif seperti nomor kartu atau PIN. Hasil AI bisa keliru, jadi selalu periksa sebelum menyimpan. Kamu juga bisa mencatat tanpa AI lewat Input Manual.

## Notifikasi

Pengingat, notifikasi Monthly Wrapped, dan pengingat merapikan kategori dijadwalkan langsung di perangkatmu; tidak ada data yang dikirim ke server untuk keperluan ini. Notifikasi dimulai setelah kamu memberi izin notifikasi, dan bisa dimatikan kapan saja lewat pengaturan notifikasi Android.

## Yang tidak kami lakukan

- Tidak menjual atau membagikan datamu untuk iklan.
- Tidak menampilkan iklan dan tidak memakai layanan analitik atau pelacakan.
- Tidak mengunggah gambar struk ke database BonKu.

## Hakmu

- **Akses dan salinan:** ekspor semua pengeluaranmu ke CSV dari Pengaturan, Ekspor Pengeluaran.
- **Penghapusan:** hapus akun beserta seluruh datamu dari Pengaturan, Hapus Akun. Data di Firestore dan akunmu dihapus; cadangan sistem Google dapat bertahan sementara sesuai kebijakan Firebase.
- **Koreksi:** ubah atau hapus resi, kategori, dan profil kapan saja di dalam aplikasi.

## Keamanan

Lihat [SECURITY.md](SECURITY.md) untuk langkah keamanan dan cara melaporkan kerentanan.

## Anak-anak

BonKu tidak ditujukan untuk anak di bawah 13 tahun.

## Perubahan

Perubahan kebijakan akan dicatat di berkas ini beserta tanggal pembaruan.

## Kontak

Pertanyaan privasi dapat diajukan lewat tab Issues repositori ini (jangan menulis data pribadi di issue publik) atau lewat laporan privat di tab Security.