# Brief — Skor Bowling

## Tujuan
Aplikasi Android offline untuk mencatat dan menghitung skor bowling bagi 1–6 pemain, dengan APK yang bisa dibagikan kepada teman untuk dicoba.

## Pengguna
Pemain bowling kasual, teman, dan keluarga yang ingin melihat skor setiap frame tanpa hitung manual.

## Fitur inti
- Pemain tersimpan dengan ID unik; pilih cepat, tambah, ubah nama, hapus/arsip aman.
- Game 1–6 pemain, input pin per lemparan, keypad angka valid, dan Undo.
- Giliran otomatis berpindah setelah pemain menyelesaikan frame.
- Skor 10 frame, strike/spare, bonus frame ke-10, total maksimum 300.
- Simpan otomatis dan lanjutkan game `in_progress`.
- Scoreboard gelap berkontras tinggi seperti monitor arena bowling.
- Hasil dengan statistik strike/spare/open/gutter, riwayat, rata-rata per ID pemain.
- Pengaturan bahasa antarmuka Bahasa Indonesia/English dengan pilihan tersimpan di perangkat.

## Platform dan bahasa
Android; Flutter/Dart. Bahasa awal UI Indonesia, tersedia English melalui Pengaturan.

## Asumsi
- Penyimpanan SQLite lokal, offline tanpa login/backend/Supabase.
- APK untuk instalasi langsung di perangkat teman, bukan Play Store pada lingkup awal.
- Game memiliki 10 frame; lemparan dengan jumlah pin tidak valid dicegah oleh keypad.
