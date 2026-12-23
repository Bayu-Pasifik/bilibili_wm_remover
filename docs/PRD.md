# PRD: Bilibili Watermark Remover

Status: **Draft, menunggu persetujuan** (23 Desember 2026)

## 1. Masalah

Video hasil unduhan Bilibili sering membawa watermark yang menempel di gambar (logo "bilibili" dan/atau nama uploader, biasanya di pojok kanan atas). Menghapusnya lewat command line ffmpeg merepotkan karena posisi kotak harus dihitung manual untuk tiap resolusi.

## 2. Tujuan

Aplikasi desktop Windows: pilih video, tandai area watermark di pratinjau, proses, dapatkan file baru tanpa watermark.

## 3. Pengguna

Pemilik project, untuk mengolah video unduhan pribadi di PC Windows.

## 4. Kebutuhan fungsional

| ID | Kebutuhan | Prioritas |
|----|-----------|-----------|
| F1 | Pilih satu atau banyak file video (mp4, mkv, flv, mov, webm) | Wajib |
| F2 | Tampilkan resolusi, durasi, dan satu frame pratinjau; waktu frame bisa digeser | Wajib |
| F3 | Gambar, geser, dan ubah ukuran kotak watermark di atas pratinjau (bisa lebih dari satu kotak) | Wajib |
| F4 | Preset posisi: kanan atas (default), kiri atas | Wajib |
| F5 | Pratinjau hasil pada satu frame sebelum memproses seluruh video | Wajib |
| F6 | Proses video dengan progress bar dan tombol batal | Wajib |
| F7 | Batch: antrean banyak file, posisi kotak mengikuti skala resolusi | Wajib |
| F8 | Hasil disimpan sebagai `<nama>_nowm.mp4`; file asli tidak diubah atau ditimpa | Wajib |
| F9 | Pilih folder output dan kualitas (CRF) | Sebaiknya |
| F10 | Deteksi ffmpeg otomatis, atau pilih lokasinya manual | Wajib |
| F11 | Cek versi baru di GitHub Releases saat aplikasi dibuka dan lewat tombol di Pengaturan | Wajib |
| F12 | Unduh dan pasang update dari dalam aplikasi setelah pengguna setuju, lalu buka ulang | Wajib |
| F13 | Seret file video ke jendela untuk menambah ke antrean | Sebaiknya |
| F14 | Posisi kotak, kualitas, dan folder hasil diingat saat aplikasi dibuka lagi | Sebaiknya |
| F15 | Simpan susunan kotak sebagai preset bernama, pakai dan hapus | Sebaiknya |
| F16 | Notifikasi Windows saat antrean selesai dan tombol buka folder hasil | Sebaiknya |
| F17 | Kotak watermark khusus per video, menggantikan kotak bersama | Sebaiknya |
| F18 | Rentang waktu per kotak: area hanya ditambal saat watermark muncul | Sebaiknya |
| F19 | Pilih encoder GPU (NVENC, Quick Sync, AMF) jika tersedia; gagal berarti diulang dengan CPU | Sebaiknya |
| F20 | Bandingkan sebelum/sesudah dengan garis geser, dan perbesar area watermark | Sebaiknya |

## 5. Kebutuhan non-fungsional

- Pemrosesan video berjalan offline. Satu-satunya akses jaringan adalah cek dan unduh update dari GitHub; video dan nama file tidak dikirim keluar.
- Audio disalin tanpa re-encode.
- UI tetap responsif selama pemrosesan.
- Nama file berkarakter Mandarin, spasi, dan simbol harus berfungsi.

## 6. Di luar cakupan (v1)

- Mengunduh video dari Bilibili.
- Deteksi watermark otomatis.
- Watermark yang berpindah posisi selama video.
- Inpainting berbasis AI.
- Android, iOS, web, macOS, Linux.

## 7. Batasan yang perlu diketahui

- Watermark sudah menyatu dengan piksel, jadi tidak bisa "dicabut". Area tersebut ditambal dari piksel sekitarnya, sehingga bisa terlihat buram, terutama pada latar yang ramai.
- Video harus di-encode ulang, ada sedikit penurunan kualitas dan butuh waktu.
- Untuk pemakaian pribadi. Mengunggah ulang karya orang lain tanpa izin adalah tanggung jawab pengguna.

## 8. Kriteria sukses

1. Video 1080p unduhan Bilibili: watermark tidak terbaca pada hasil.
2. Resolusi dan durasi hasil sama dengan aslinya, audio identik.
3. Batch minimal 3 file selesai tanpa intervensi.
4. `flutter analyze` bersih dan `flutter test` lulus.
