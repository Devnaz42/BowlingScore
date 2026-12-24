# Status — Skor Bowling

## Gerbang 2 — Build Android untuk ditinjau
- APK release terbaru: `app/build/app/outputs/flutter-apk/app-release.apk` (48.3 MB).
- `flutter analyze`: **No issues found!** (0 error, 0 warning, 0 info).
- `flutter test`: **16/16 test lulus** (12 unit test scoring + simbol USBC + validasi transisi frame + deteksi callout Strike/Double/Turkey/Spare/Perfect 300 + 4 unit/widget test `GameRecord.displayTitle`, `ArenaScoreboardRow`, dan `ScoreDetailScreen` landscape).

## Pembaruan Utama (Sesuai Kriteria UAS & PRD)
1. **Engine Scoring & Simbol Resmi USBC (`app/lib/models/bowling_scoring.dart`)**
   - Validasi pin ketat lewat `maxValidPins` & `isFreshRack`: memperbaiki bug lemparan pertama setelah open frame dan transisi Frame 9 → Frame 10.
   - Simbol kotak resmi: **`X`** (Strike di kotak kanan atas Frame 1–9, dan semua kombinasi strike Frame 10 seperti `X | X | X`, `5 | / | X`), **`/`** (Spare termasuk `- | /` dan `X | 7 | /`), **`-`** (Miss/Gutter 0 pin), dan angka **`1`–`9`**.
   - `runningTotal` untuk total skor berjalan secara real-time, serta `stats` per pemain (strike, spare, open frame, gutter) yang akurat termasuk Frame 10.
2. **Papan Skor Arena Asli & Keypad Pintar (`app/lib/widgets/arena_scoreboard.dart`, `app/lib/screens/game_screen.dart`)**
   - Setiap frame memakai **2 sub-kotak lemparan (Frame 1–9)** dan **3 sub-kotak lemparan lebih lebar (Frame 10)** dengan skor kumulatif besar di bawah dan kolom **TOTAL** real-time di kanan.
   - Keypad angka `−` (`0`) sampai `9` + tombol dinamis **`X STRIKE (10)`** saat rack penuh atau **`/ SPARE (sisa)`** saat lemparan ke-2, mencegah input pin tidak valid.
   - **Undo global** menghapus lemparan terakhir di SQLite dan otomatis mengembalikan giliran ke pemain tersebut.
   - Daftar pemain di `GameScreen` scrollable (`ListView`) agar aman untuk 1–6 pemain di landscape, serta perbaikan crash saat pemain terakhir menyelesaikan Frame 10.
   - Banner callout animasi non-blocking ala monitor arena (`⚡ STRIKE!`, `🔥 DOUBLE!`, `🦃 TURKEY!`, `⚡ FOUR-BAGGER!`, `✨ SPARE!`, `👑 PERFECT 300!`) saat pemain mencetak strike/spare.
   - Tombol **Batalkan** dengan dialog konfirmasi pada kartu *Permainan Berjalan* di Beranda (`discardActiveGame`), tanpa memengaruhi riwayat permainan selesai.
   - `ScoreDetailScreen` (*Lihat Scoreboard Lengkap*) otomatis berputar ke **mode landscape penuh** tanpa scroll horizontal, menyorot pemenang, dan otomatis kembali ke portrait saat keluar.
3. **Migrasi SQLite Lokal & Nama Permainan Kustom (`app/lib/data/bowling_database.dart`, `app/lib/screens/setup_screen.dart`)**
   - Skema SQLite v2 (`players`, `games` + kolom `title`, `game_players`, `rolls`, `settings`) dengan `onUpgrade` otomatis & migrasi satu kali dari `SharedPreferences`.
   - Input **Nama permainan** di bagian atas `SetupScreen` (opsional, dengan fallback otomatis berupa hari + waktu, mis. `Kamis siang · 12:15`), tampil konsisten di kartu **Permainan Berjalan** Beranda, header **Papan Skor**, **Hasil**, **Scoreboard Lengkap**, dan **Riwayat**.
   - Arsip aman pemain (`archived_at`) bila sudah memiliki riwayat game; hapus permanen bila belum pernah bermain.
   - `SetupScreen` mendukung urutan pilihan 1–6 pemain yang dapat digeser naik/turun (`↑`/`↓`).
   - Seluruh layar (`Home`, `Setup`, `Players`, `History`, `Result`, `Settings`) terhubung reaktif lewat `BowlingController`, memperbaiki bug dialog `Navigator.pop`, sinkronisasi switch Mode Gelap, refresh daftar pemain, dan judul sesi dinamis.

## Lingkungan
Windows 11, Flutter 3.50.3, Dart 3.14.3, Node v26.13.1.
