# Task List: Bilibili Watermark Remover

Acuan: [PRD.md](PRD.md), [DESIGN.md](DESIGN.md). Pengerjaan dimulai setelah dokumen disetujui.

## Fase 1: Fondasi
- [x] T1. Tambah `file_picker`, ganti template counter dengan kerangka aplikasi
- [x] T2. Model `WmRegion` (rasio ke piksel, penjepitan) + unit test
- [x] T3. `ffmpeg_args` (argumen, nama output) + unit test

## Fase 2: Layanan ffmpeg
- [x] T4. `ffmpeg_locator` (path tersimpan, PATH, manual)
- [x] T5. Probe video dan ambil frame pratinjau
- [x] T6. Proses video: progress, batal, file partial, fallback audio

## Fase 3: Antarmuka
- [x] T7. Daftar file dan status antrean
- [x] T8. Kanvas pratinjau dengan kotak yang bisa digeser dan diubah ukurannya
- [x] T9. Preset, slider waktu, pratinjau hasil
- [x] T10. Folder output, kualitas CRF, pesan error

## Fase 4: Verifikasi
- [x] T11. `flutter analyze` dan `flutter test` bersih
- [x] T12. Uji end-to-end dengan video sintetis (termasuk nama file Mandarin dan spasi)
- [x] T13. `flutter build windows`, uji aplikasi dengan integration test di Windows
- [x] T13b. Kalibrasi preset dengan video Bilibili asli (1280x720)
- [x] T14. Perbarui README (cara pakai dan syarat ffmpeg)

## Fase 5: In-app update
- [x] T15. Cek versi terbaru (parsing rilis, perbandingan versi) + unit test
- [x] T16. Unduh dengan progress dan verifikasi SHA-256
- [ ] T17. Pemasang: skrip pembantu, cadangan, buka ulang + uji di folder sementara
- [ ] T18. Banner update dan tombol cek di Pengaturan
- [ ] T19. Workflow GitHub Actions untuk rilis
- [ ] T20. Rilis v1.0.0 dan v1.0.1, uji update dari aplikasi terpasang

## Definisi selesai
Semua kriteria sukses di PRD bagian 8 terpenuhi.
