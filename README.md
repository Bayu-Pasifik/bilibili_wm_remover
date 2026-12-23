# Bilibili WM Remover

<img src="docs/logo.png" width="96" alt="Logo">

Aplikasi desktop Windows (Flutter) untuk menghilangkan watermark pada video hasil unduhan Bilibili. Area watermark ditambal memakai filter `delogo` dari ffmpeg.

Halaman proyek dan demo: https://bayu-pasifik.github.io/bilibili_wm_remover/

## Pasang

Unduh `bilibili_wm_remover-setup.exe` dari [rilis terbaru](https://github.com/Bayu-Pasifik/bilibili_wm_remover/releases/latest). Dipasang untuk pengguna saat ini, tanpa admin. Installer belum ditandatangani, jadi Windows SmartScreen bisa muncul: klik **More info** lalu **Run anyway**. ffmpeg tidak disertakan.

## Syarat

- `ffmpeg.exe` dan `ffprobe.exe`, lewat `PATH` atau dipilih dari Pengaturan.
- Untuk build: Flutter dan Visual Studio Build Tools (C++).

## Menjalankan

```
flutter run -d windows
```

Build rilis: `flutter build windows`, hasilnya di `build\windows\x64\runner\Release\`. Salin seluruh folder itu, bukan hanya file `.exe`.

## Cara pakai

1. **Tambah video** (bisa banyak sekaligus), atau seret file video ke jendela.
2. Geser kotak ke atas watermark. Ubah ukurannya lewat pegangan di pojok kanan bawah.
3. Geser slider waktu dan aktifkan **Pratinjau hasil** untuk memeriksa: kiri asli, kanan hasil, garisnya bisa digeser. Tombol kaca pembesar memperbesar kotak yang aktif.
4. **Proses**. Hasil tersimpan sebagai `<nama>_nowm.mp4`, file asli tidak diubah. Setelah selesai muncul notifikasi Windows; tombol folder di daftar membuka lokasi hasil.

Susunan kotak bisa disimpan lewat **Preset saya** untuk dipakai lagi.

Jika watermark hanya muncul sebagian waktu, geser slider lalu pilih **Mulai di sini** dan **Akhiri di sini** pada menu ikon jam di samping slider. Rentang berlaku untuk kotak yang sedang aktif. Rentang pada kotak bersama tidak diingat setelah aplikasi ditutup.

Posisi kotak, kualitas, dan folder hasil diingat saat aplikasi dibuka lagi. Posisi kotak berlaku untuk semua video dalam antrean dan mengikuti skala resolusi. Untuk video dengan posisi watermark berbeda, pilih videonya lalu aktifkan **Khusus video ini**.

## Encoder GPU

Di **Pengaturan > Encoder** pilih GPU jika muncul. Jauh lebih cepat, tetapi file hasil biasanya lebih besar untuk kualitas yang setara. Jika GPU gagal, video diproses ulang dengan CPU. NVENC sudah diuji; Quick Sync dan AMF belum diuji di perangkat asli.

## Batasan

- Area yang ditambal bisa terlihat buram, terutama pada latar yang ramai.
- Video di-encode ulang (H.264). Subtitle di dalam file tidak disalin.
- Watermark yang berpindah posisi tidak didukung.

## Pengujian

```
flutter analyze
flutter test
flutter test integration_test -d windows
```

Dokumen: [PRD](docs/PRD.md), [Design](docs/DESIGN.md), [Tasks](docs/TASKS.md).

## Update dan rilis

Aplikasi mengecek [GitHub Releases](https://github.com/Bayu-Pasifik/bilibili_wm_remover/releases) saat dibuka. Jika ada versi baru, klik **Perbarui**. Taruh aplikasi di folder yang bisa ditulis (bukan `Program Files`).

Menerbitkan versi baru: naikkan `version` di `pubspec.yaml`, commit, lalu

```
git tag vX.Y.Z
git push origin main vX.Y.Z
```

GitHub Actions membangun dan mengunggah paketnya.
