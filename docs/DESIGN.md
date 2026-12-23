# Design: Bilibili Watermark Remover

Acuan: [PRD.md](PRD.md)

## 1. Keputusan teknis

| Topik | Pilihan | Alasan |
|-------|---------|--------|
| Platform | Flutter desktop, Windows | Project sudah Flutter; pemrosesan video ada di PC |
| Mesin video | `ffmpeg` + `ffprobe` eksternal via `Process` | Sudah ada di `D:\program\bilibili-tools` (versi 9.0), tanpa plugin native |
| Metode hapus | Filter `delogo` | Menambal area dari piksel sekitar, ukuran frame tetap |
| Dialog file | Package `file_picker` | Mendukung Windows dan multi-pilih |
| State | `ChangeNotifier` bawaan Flutter | Cukup untuk satu layar |
| UI | `material_ui` (sudah jadi dependency) | Konsisten dengan project |

Alternatif yang tidak dipakai: **crop** (memotong sebagian gambar dan mengubah rasio) dan **inpainting AI** (butuh model dan GPU, terlalu berat untuk v1).

## 2. Struktur kode

```
lib/
  main.dart                  # entry point, tema
  models/
    wm_region.dart           # kotak relatif (0..1), konversi ke piksel
    video_job.dart           # file, info video, status, progress
    video_info.dart          # resolusi, durasi, audio
  services/
    ffmpeg_locator.dart      # cari ffmpeg/ffprobe
    ffmpeg_service.dart      # probe, ambil frame, proses, batal
    ffmpeg_args.dart         # fungsi murni pembentuk argumen (mudah diuji)
  state/
    app_controller.dart      # antrean, region aktif, pengaturan
  ui/
    home_page.dart
    preview_canvas.dart      # frame + kotak yang bisa digeser/diubah ukurannya
    controls.dart            # slider waktu, preset, tombol proses
    settings_dialog.dart
    job_list.dart
```

## 3. Alur

1. Saat mulai, cari ffmpeg: path tersimpan, lalu `PATH`, lalu pilih manual.
2. Tambah file, `ffprobe -print_format json -show_streams -show_format` untuk resolusi, durasi, rotasi.
3. Ambil frame pratinjau ke folder temp: `ffmpeg -ss <t> -i <input> -frames:v 1 <frame.png>`.
4. Pengguna mengatur kotak. Koordinat disimpan relatif terhadap ukuran video.
5. "Pratinjau hasil": frame yang sama dirender dengan filter.
6. "Proses": antrean dijalankan satu per satu.

## 4. Perintah ffmpeg

```
ffmpeg -hide_banner -nostdin -y -i <input>
  -vf "delogo=x=X:y=Y:w=W:h=H"
  -c:v libx264 -crf 18 -preset medium -pix_fmt yuv420p
  -c:a copy -movflags +faststart
  -progress pipe:1 -nostats
  <output.partial.mp4>
```

- Beberapa kotak: filter `delogo` dirangkai dengan koma.
- Progress: baca `out_time_us` dibagi durasi.
- File ditulis sebagai `.partial.mp4`, di-rename setelah sukses; dihapus jika gagal atau batal.
- Jika nama output sudah ada, tambahkan nomor (`_nowm (2).mp4`).
- Jika audio tidak bisa disalin ke MP4, ulangi dengan `-c:a aac -b:a 192k`.
- Argumen dikirim sebagai list (tanpa shell), aman untuk nama file Unicode dan spasi.

## 5. Aturan koordinat

- Disimpan sebagai rasio agar batch beda resolusi tetap pas.
- Saat diubah ke piksel, kotak dijepit minimal 1 px dari tepi frame (`delogo` gagal jika menyentuh atau keluar tepi).
- Preset kanan atas (awal, bisa digeser): `x=0.75, y=0.025, w=0.24, h=0.08`. Dikalibrasi dengan video Bilibili 1280x720 (nama uploader + logo). Nama uploader yang lebih panjang perlu kotak lebih lebar.

## 6. Tampilan

```
+---------------------------------------------------------------+
| Bilibili WM Remover                               [Pengaturan] |
+----------------+----------------------------------------------+
| [+ Tambah]     |                                              |
| video1.mp4  ok |        frame pratinjau        [kotak WM]     |
| video2.mp4 45% |                                              |
| video3.mp4 ... |  ----o----------------  00:12 / 04:30        |
|                |  Preset: [Kanan atas] [Kiri atas] [+Kotak]   |
|                |  [Pratinjau hasil]        [Proses] [Batal]   |
+----------------+----------------------------------------------+
```

## 7. Penanganan error

| Kondisi | Respons |
|---------|---------|
| ffmpeg tidak ditemukan | Banner dengan tombol pilih lokasi |
| File rusak atau tanpa stream video | Job ditandai gagal, antrean lanjut |
| ffmpeg keluar dengan error | Tampilkan baris terakhir stderr pada job |
| Disk penuh atau tidak bisa menulis | Job gagal, file partial dihapus |

## 8. Pengujian

- Unit test: konversi dan penjepitan region, pembentukan argumen, parsing ffprobe dan progress, penamaan output.
- Widget test: layar awal (menggantikan test counter bawaan).
- Uji nyata: video sintetis dari ffmpeg, lalu video unduhan Bilibili milik pengguna.

## 9. In-app update

| Topik | Pilihan | Alasan |
|-------|---------|--------|
| Sumber | GitHub Releases repo ini (publik) | Gratis, tanpa server dan tanpa token |
| Paket | Zip folder `Release` + checksum SHA-256 | Tidak butuh installer |
| Penerbitan | GitHub Actions: push tag `vX.Y.Z` membangun dan mengunggah zip | Rilis konsisten, tidak manual |
| Versi terpasang | `package_info_plus` | Diambil dari `version` di `pubspec.yaml` |

Alur:

1. Saat dibuka, aplikasi membaca `releases/latest`. Jika gagal (offline), diam saja.
2. Jika versi rilis lebih baru, tampilkan banner berisi versi, catatan rilis, dan tombol **Perbarui**. Tidak pernah memasang tanpa persetujuan.
3. Unduh zip ke folder temp dengan progress bar, lalu cocokkan SHA-256. Jika tidak cocok, file dibuang.
4. Ekstrak, jalankan skrip PowerShell pembantu, lalu tutup aplikasi.
5. Skrip menunggu proses berhenti, menyalin file baru (versi lama dicadangkan dan dikembalikan jika gagal), lalu membuka aplikasi lagi.

Batasan:

- Tombol Perbarui nonaktif selama video sedang diproses.
- Folder aplikasi harus bisa ditulis (jangan di `Program Files`). Jika tidak, arahkan ke halaman rilis.
- Checksum menjaga dari unduhan rusak, bukan dari akun GitHub yang diambil alih. Paket belum ditandatangani.
- Aplikasi yang sudah terpasang sebelum fitur ini harus diganti manual satu kali.

Struktur tambahan: `services/update_service.dart`, `services/update_installer.dart`, `ui/update_banner.dart`, `.github/workflows/release.yml`.
