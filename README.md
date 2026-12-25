# BowlingScore — Aplikasi Skor Bowling (Flutter Android)

**Nama:** Komang Sarjana Dharma Putra  
**NIM:** 2401020033  

Aplikasi Android offline berbasis **Flutter** untuk mencatat dan menghitung skor bowling secara otomatis bagi **1 sampai 6 pemain**, dilengkapi papan skor bergaya monitor arena bowling standar **USBC**, penyimpanan lokal **SQLite**, serta paket pengujian otomatis **Flutter Test & Maestro E2E**.

> **Unduh APK Android (v1.2):** [SkorBowling-v1.2.apk — GitHub Releases](https://github.com/Devnaz42/BowlingScore/releases/tag/v1.2)

## Fitur Utama

1. **Data Pemain**
   - Tambah, ubah nama, pilih avatar, serta hapus/arsip aman pemain dengan ID unik stabil (`players`).
   - Pemain yang sudah memiliki riwayat pertandingan diarsipkan secara aman (`archived_at`) agar statistik dan riwayat tetap utuh.
2. **Setup Permainan 1–6 Pemain & Nama Permainan Kustom**
   - Beri nama sesi permainan (opsional, otomatis fallback ke hari & jam jika dikosongkan).
   - Pilih 1 sampai 6 pemain tersimpan dan atur urutan giliran (`↑` / `↓`) sebelum bermain.
3. **Papan Skor Arena Bowling Asli (Standar USBC)**
   - Tampilan landscape kontras tinggi seperti monitor arena bowling.
   - Setiap frame menampilkan **2 sub-kotak lemparan (Frame 1–9)** dan **3 sub-kotak lemparan (Frame 10)** dengan simbol resmi:
     - **`X`** — Strike (10 pin pada lemparan ke-1 / rack baru)
     - **`/`** — Spare (menghabiskan seluruh sisa pin pada lemparan ke-2)
     - **`-`** — Miss / Gutter (0 pin)
     - **`1`–`9`** — Jumlah pin jatuh biasa
   - Skor kumulatif otomatis per frame (menunggu bonus strike/spare selesai), kolom **TOTAL** berjalan secara real-time, serta banner callout arena animasi (`⚡ STRIKE!`, `🔥 DOUBLE!`, `🦃 TURKEY!`, `✨ SPARE!`, `👑 PERFECT 300!`).
4. **Keypad Pintar & Undo Global**
   - Tombol angka `−` (`0`) sampai `9` serta tombol dinamis **`X STRIKE (10)`** / **`/ SPARE (sisa pin)`**.
   - Validasi otomatis menolak input pin tidak valid (mis. `7` lalu `5` dalam satu frame, atau `X-7-5` di Frame 10).
   - **Undo global** membatalkan lemparan terakhir dan otomatis mengembalikan giliran ke pemain tersebut.
5. **Riwayat, Statistik & Scoreboard Lengkap Landscape (SQLite Offline)**
   - Simpan otomatis setiap lemparan (`SQLite WAL mode`), lanjutkan game `in_progress`, atau batalkan game langsung dari Beranda.
   - Statistik per pemain di layar Hasil (**Strike, Spare, Open Frame, Gutter**) dan **Scoreboard Lengkap** otomatis tampil dalam mode **landscape penuh** tanpa scroll horizontal.
   - Riwayat pertandingan dan rata-rata skor per ID pemain tersimpan lokal di SQLite (`sqflite`).
   - Pengaturan **Bahasa Indonesia / English** dan **Mode Gelap / Terang**.

## Menjalankan & Menguji

```bash
# Unit & Widget Tests (16/16 pass)
cd app
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

```bash
# E2E Testing otomatis dengan Maestro (4/4 pass di Android Emulator)
maestro --device emulator-5554 test .maestro/flows
```
