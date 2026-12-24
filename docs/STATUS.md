# Status — Skor Bowling

## Gerbang 2 — Build Android untuk ditinjau
- APK release terbaru: `app/build/app/outputs/flutter-apk/app-release.apk` (48.1 MB).
- `flutter analyze`: **No issues found!** (0 error, 0 warning, 0 info).
- `flutter test`: **13/13 test lulus** (11 unit test scoring + simbol USBC + validasi transisi frame + 2 widget test `ArenaScoreboardRow`).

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
   - `ScoreDetailScreen` ikut memakai widget papan skor arena asli (`X`, `/`, `-`).
3. **Migrasi SQLite Lokal (`app/lib/data/bowling_database.dart`)**
   - Tabel `players`, `games`, `game_players`, `rolls`, dan `settings` dengan foreign keys & migrasi otomatis satu kali dari `SharedPreferences` lama.
   - Arsip aman pemain (`archived_at`) bila sudah memiliki riwayat game; hapus permanen bila belum pernah bermain.
   - `SetupScreen` mendukung urutan pilihan 1–6 pemain yang dapat digeser naik/turun (`↑`/`↓`).
   - Seluruh layar (`Home`, `Setup`, `Players`, `History`, `Result`, `Settings`) terhubung reaktif lewat `BowlingController`, memperbaiki bug dialog `Navigator.pop`, sinkronisasi switch Mode Gelap, refresh daftar pemain, dan judul sesi dinamis.

## Lingkungan
Windows 11, Flutter 3.50.3, Dart 3.14.3, Node v26.13.1.
