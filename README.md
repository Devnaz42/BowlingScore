# BowlingScore — Aplikasi Skor Bowling (Flutter Android)

Aplikasi Android offline berbasis **Flutter** untuk mencatat dan menghitung skor bowling secara otomatis bagi **1 sampai 6 pemain**, dilengkapi papan skor bergaya monitor arena bowling asli dan penyimpanan lokal **SQLite**.

## Fitur Utama

1. **Data Pemain**
   - Tambah, ubah nama, pilih avatar, serta hapus/arsip aman pemain dengan ID unik stabil (`players`).
   - Pemain yang sudah memiliki riwayat pertandingan diarsipkan secara aman (`archived_at`) agar statistik dan riwayat tetap utuh.
2. **Permainan 1–6 Pemain**
   - Pilih 1 sampai 6 pemain tersimpan dan atur urutan giliran (`↑` / `↓`) sebelum bermain.
3. **Papan Skor Arena Bowling Asli (Standar USBC)**
   - Tampilan landscape kontras tinggi seperti monitor arena bowling.
   - Setiap frame menampilkan **2 sub-kotak lemparan (Frame 1–9)** dan **3 sub-kotak lemparan (Frame 10)** dengan simbol resmi:
     - **`X`** — Strike (10 pin pada lemparan ke-1 / rack baru)
     - **`/`** — Spare (menghabiskan seluruh sisa pin pada lemparan ke-2)
     - **`-`** — Miss / Gutter (0 pin)
     - **`1`–`9`** — Jumlah pin jatuh biasa
   - Skor kumulatif otomatis per frame (menunggu bonus strike/spare selesai) dan kolom **TOTAL** berjalan secara real-time.
4. **Keypad Pintar & Undo**
   - Tombol angka `−` (`0`) sampai `9` serta tombol dinamis **`X STRIKE (10)`** / **`/ SPARE (sisa pin)`**.
   - Validasi otomatis menolak input pin tidak valid (mis. `7` lalu `5` dalam satu frame, atau `X-7-5` di Frame 10).
   - **Undo global** membatalkan lemparan terakhir dan otomatis mengembalikan giliran ke pemain tersebut.
5. **Riwayat, Statistik & Rata-rata (SQLite Offline)**
   - Simpan otomatis setiap lemparan dan lanjutkan game `in_progress` dari Beranda.
   - Statistik per pemain di layar Hasil (**Strike, Spare, Open Frame, Gutter**) dan papan skor lengkap read-only.
   - Riwayat pertandingan dan rata-rata skor per ID pemain tersimpan lokal di SQLite (`sqflite`).
   - Pengaturan **Bahasa Indonesia / English** dan **Mode Gelap / Terang**.

## Menjalankan & Menguji

```bash
cd app
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
