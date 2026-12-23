# Task List: Bilibili Watermark Remover

Acuan: [PRD.md](PRD.md), [DESIGN.md](DESIGN.md). Pengerjaan dimulai setelah dokumen disetujui.

## Fase 1: Fondasi
- [x] T1. Tambah `file_picker`, ganti template counter dengan kerangka aplikasi
- [x] T2. Model `WmRegion` (rasio ke piksel, penjepitan) + unit test
- [x] T3. `ffmpeg_args` (argumen, nama output) + unit test

## Fase 2: Layanan ffmpeg
- [x] T4. `ffmpeg_locator` (path tersimpan, PATH, manual)
- [ ] T5. Probe video dan ambil frame pratinjau
- [ ] T6. Proses video: progress, batal, file partial, fallback audio

## Fase 3: Antarmuka
- [ ] T7. Daftar file dan status antrean
- [ ] T8. Kanvas pratinjau dengan kotak yang bisa digeser dan diubah ukurannya
- [ ] T9. Preset, slider waktu, pratinjau hasil
- [ ] T10. Folder output, kualitas CRF, pesan error

## Fase 4: Verifikasi
- [ ] T11. `flutter analyze` dan `flutter test` bersih
- [ ] T12. Uji end-to-end dengan video sintetis (termasuk nama file Mandarin dan spasi)
- [ ] T13. `flutter build windows`, uji aplikasi, kalibrasi preset dengan video Bilibili asli
- [ ] T14. Perbarui README (cara pakai dan syarat ffmpeg)

## Definisi selesai
Semua kriteria sukses di PRD bagian 8 terpenuhi.
