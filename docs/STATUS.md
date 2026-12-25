# Laporan Akhir — Skor Bowling (v1.1)

Aplikasi Android offline berbasis **Flutter + SQLite** untuk mencatat dan menghitung skor bowling **1–6 pemain** dengan papan skor bergaya monitor arena bowling standar **USBC** (`X`, `/`, `-`, `1–9`).

- **Repository GitHub:** https://github.com/Devnaz42/BowlingScore (`main` — PR `version 1.0` & `version 1.1` ter-merge)
- **APK Android Release:** `app/build/app/outputs/flutter-apk/app-release.apk` (48.3 MB)

---

## Ringkasan Fitur yang Dibangun
1. **Engine Scoring & Simbol Resmi USBC (`app/lib/models/bowling_scoring.dart`)**
   - Validasi pin ketat (`maxValidPins`, `isFreshRack`): mendukung 10 frame, bonus strike/spare, aturan Frame 10 hingga 3 lemparan, skor maksimal `300`, menolak lemparan ilegal (`7` lalu `5`, `X-7-5`), dan menerima `X-7-3`.
   - Format kotak resmi: **2 sub-kotak (Frame 1–9)** dan **3 sub-kotak (Frame 10)** untuk simbol `X`, `/`, `-`, `1–9`, plus `runningTotal` real-time dan statistik per pemain (Strike, Spare, Open Frame, Gutter).
2. **Papan Skor Arena & Keypad Pintar (`app/lib/widgets/arena_scoreboard.dart`, `app/lib/screens/game_screen.dart`)**
   - Papan skor landscape kontras tinggi dengan highlight giliran aktif, 2-box/3-box frame asli, dan kolom **TOTAL** berjalan.
   - Keypad angka `− (0)`–`9` + tombol dinamis **`X STRIKE (10)`** / **`/ SPARE (sisa pin)`** + **Undo global** yang mengembalikan giliran ke pemain lemparan terakhir.
   - Banner callout animasi non-blocking (`⚡ STRIKE!`, `🔥 DOUBLE!`, `🦃 TURKEY!`, `⚡ FOUR-BAGGER!`, `✨ SPARE!`, `👑 PERFECT 300!`).
   - **Scoreboard Lengkap (`ScoreDetailScreen`)** otomatis terbuka dalam **mode landscape penuh** tanpa scroll horizontal.
3. **Penyimpanan Lokal SQLite v2 (`app/lib/data/bowling_database.dart`)**
   - Tabel `players`, `games` (dengan kolom `title` kustom + fallback tanggal/jam), `game_players`, `rolls`, dan `settings`.
   - Arsip aman pemain (`archived_at`), simpan & lanjutkan game `in_progress`, tombol **Batalkan Game** di Beranda, riwayat multi-game, rata-rata per ID pemain, serta pengaturan Bahasa Indonesia / English & Mode Gelap / Terang.

---

## Hasil Verifikasi & Pengujian

### 1. Static Analysis & Unit/Widget Test (Flutter)
- `flutter analyze`: **No issues found!** (0 error, 0 warning, 0 info).
- `flutter test`: **16/16 lulus** (`app/test/bowling_scoring_test.dart` & `app/test/arena_scoreboard_widget_test.dart`).

### 2. E2E Testing Otomatis (Maestro CLI 2.14.0 di Android Emulator `Medium_Phone_API_37.0`)
| Flow | Platform | Status | Cakupan Pengujian | Bukti Screenshot |
| --- | --- | :---: | --- | --- |
| `01-players` | Android | **PASS** | Navigasi ke Pemain, tambah pemain baru (`Budi`), verifikasi tersimpan & tampil, kembali ke Beranda | `.builder/artifacts/test/android/01-players.png` |
| `02-game-scoring` | Android | **PASS** | Nama permainan kustom (`Latihan Sore`), input Strike `X`, `7` + Spare `/ (3)`, Gutter `−` + `9`, Undo, verifikasi kartu *Permainan Berjalan* di Beranda, dan *Batalkan Game* | `.builder/artifacts/test/android/02-game-scoring.png`, `.builder/artifacts/test/android/02-home-in-progress.png` |
| `03-perfect-game-history` | Android | **PASS** | Nama game `Final UAS 300`, 1 pemain solo, 12x Strike → skor `300`, layar Hasil, **Scoreboard Lengkap landscape**, dan verifikasi tersimpan di Riwayat SQLite | `.builder/artifacts/test/android/03-result.png`, `.builder/artifacts/test/android/03-landscape-scoreboard.png`, `.builder/artifacts/test/android/03-history.png` |
| `tour` | Android | **PASS** | Tur seluruh layar utama (`home`, `players`, `setup`, `game`, `history`) + banner callout arena | `.builder/artifacts/build/android/*.png` |

**Issue tersisa:** Tidak ada (seluruh 4/4 E2E flow lulus, tahap `fix` di-skip).

---

## Cara Menjalankan Aplikasi & Test Maestro

```powershell
# Jalankan unit & widget test
cd app
flutter analyze
flutter test

# Jalankan E2E Maestro di emulator yang menyala (Windows PowerShell)
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
$env:PATH = "$env:JAVA_HOME\bin;$env:LOCALAPPDATA\Android\Sdk\platform-tools;$env:USERPROFILE\.maestro\maestro\bin;$env:PATH"
maestro --device emulator-5554 test .maestro/flows
```
