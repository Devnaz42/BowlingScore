# PRD — Skor Bowling

## Ringkasan
Aplikasi Android offline untuk mencatat skor bowling 1–6 pemain dengan perhitungan otomatis, tampilan scoreboard kontras tinggi bergaya monitor arena, permainan yang dapat dilanjutkan, riwayat, serta statistik pemain. Aplikasi menyediakan pilihan bahasa Indonesia dan English yang dapat diganti dari Pengaturan.

## Target pengguna
Pemain kasual, teman, dan keluarga yang membutuhkan pencatatan cepat dan akurat di arena bowling, termasuk kemampuan melanjutkan permainan yang terputus.

## User stories
- Sebagai pengguna, saya dapat mengganti bahasa antarmuka antara Bahasa Indonesia dan English, dan pilihan tersimpan setelah aplikasi ditutup.
- Sebagai pencatat, saya dapat memilih pemain tersimpan dengan cepat atau membuat pemain baru.
- Sebagai pengelola pemain, saya dapat mengubah nama atau menghapus pemain tanpa menggabungkan statistik dari ID berbeda.
- Sebagai pemain, saya dapat memulai permainan dengan 1–6 pemain dan urutan pilihan.
- Sebagai pencatat, saya dapat memasukkan tiap lemparan melalui keypad yang hanya mengaktifkan jumlah pin valid dan membatalkan lemparan terakhir.
- Sebagai pemain, saya dapat melihat lemparan, skor per frame, dan skor kumulatif otomatis.
- Sebagai pengguna, saya dapat meninggalkan aplikasi dan melanjutkan permainan `in_progress` dari Beranda.
- Sebagai pemain, saya dapat meninjau hasil, scoreboard read-only, riwayat, dan rata-rata per ID pemain.

## Layar
| ID | Nama | Tujuan | Komponen dan navigasi |
| --- | --- | --- | --- |
| home | Beranda | Memulai permainan, melanjutkan, membuka riwayat/pemain | CTA Permainan Baru, kartu Lanjutkan untuk game `in_progress` yang membuka scoreboard terakhir, kartu Permainan selesai yang membuka Riwayat, tautan Kelola pemain yang membuka layar Pemain, game terakhir, rata-rata, navigasi bawah Riwayat–Beranda–Pemain dengan Beranda menonjol di tengah, tombol tema dan Pengaturan di kanan atas; ke setup/game/history/players/settings |
| players | Pemain | Mengelola pemain tersimpan | ID stabil, pilih avatar, tambah/ubah nama/hapus; arsip aman untuk pemain yang sudah direferensikan; ke setup/beranda |
| setup | Pilih Pemain | Memilih 1–6 pemain tersimpan dan urutannya | Pilih cepat, tambah pemain, atur urutan; ke scoreboard |
| game | Papan Skor | Mencatat lemparan dan memantau permainan | Scoreboard arena 10 frame, simbol X / / / -, kotak lemparan, avatar di samping nama, highlight giliran aktif, skor kumulatif, keypad dinamis, Undo; ke hasil setelah semua selesai |
| result | Hasil Permainan | Menyajikan game yang selesai dan statistik | Peringkat, skor final/frame, strike, spare, open frame, gutter, riwayat/main lagi; detail read-only |
| history | Riwayat & Rata-rata | Menelusuri permainan dan statistik | Daftar game selesai, detail scoreboard read-only, rata-rata per ID pemain; ke Beranda |
| settings | Pengaturan | Mengubah bahasa antarmuka | Pilihan Bahasa Indonesia / English yang langsung mengubah label antarmuka dan tersimpan lokal, kontrol tema terang/gelap; navigasi kembali memakai tombol sistem |

## Alur pengguna utama
1. Beranda → Permainan Baru.
2. Pilih pemain tersimpan atau tambah pemain, tentukan 1–6 peserta dan urutannya → Mulai.
3. Masukkan pin untuk pemain aktif. Tombol keypad yang akan menghasilkan jumlah tidak valid dinonaktifkan.
4. Setelah seorang pemain menyelesaikan frame, giliran otomatis berpindah ke pemain berikutnya. Strike langsung menyelesaikan frame; frame ke-10 mengikuti aturan bonus.
5. Game disimpan otomatis sebagai `in_progress` sesudah setiap lemparan. Undo membatalkan lemparan valid terakhir dan menyimpan perubahan.
6. Beranda menawarkan Lanjutkan sampai semua pemain selesai; setelah selesai status menjadi `completed` dan hasil ditampilkan.
7. Pengguna meninjau detail read-only dan rata-rata melalui Riwayat.
8. Pengguna membuka Pengaturan dan mengganti Bahasa Indonesia/English serta tema terang/gelap dari kontrol kanan atas; pilihan bertahan setelah restart.

## Aturan bowling
- Setiap pemain bermain 10 frame.
- Frame 1–9: strike bernilai 10 ditambah dua lemparan berikutnya; spare bernilai 10 ditambah lemparan berikutnya; open frame bernilai jumlah pin dua lemparan.
- Frame ke-10 tanpa strike/spare: maksimal dua lemparan.
- Frame ke-10 spare: satu lemparan bonus dengan rack baru hingga 10 pin.
- Strike pada lemparan pertama frame ke-10: lemparan kedua memakai rack baru hingga 10 pin. Jika lemparan kedua strike juga, lemparan ketiga memakai rack baru hingga 10. Jika lemparan kedua bukan strike, lemparan ketiga memakai rack sama dan maksimum `10 - lemparan kedua`. Maka `X-7-5` ditolak dan `X-7-3` diterima.
- Frame 1–9 tidak boleh melebihi total 10 pin pada dua lemparan. Keypad menonaktifkan pilihan yang melampaui sisa pin; setelah 7, pilihan 4–10 nonaktif.
- Gutter dicatat sebagai 0 dan tetap dihitung sebagai lemparan.
- Skor maksimum 300 (12 strike beruntun).
- Skor kumulatif tetap menunggu bonus strike/spare sampai lemparan bonus dimasukkan.

## Model data lokal
- `Player(id, name, avatarId, createdAt, archivedAt?)`: ID unik lokal yang stabil. Ubah nama mempertahankan ID/riwayat. Pemain yang sudah direferensikan game diarsipkan agar data lama tetap utuh.
- `Game(id, status, startedAt, completedAt?, playerOrder)`: status `in_progress` atau `completed`.
- `GamePlayer(gameId, playerId, position)`: snapshot peserta dan urutan.
- `Roll(id, gameId, playerId, frameIndex, rollIndex, pins, createdAt)`: sumber data skor; roll pada game selesai tidak diubah.
- Skor frame/total dihitung oleh scoring service murni; statistik berasal dari lemparan dan game selesai.
- SQLite lokal (misalnya `sqflite`) untuk penyimpanan saat restart, tanpa login, jaringan, backend, atau Supabase.
- `Settings(languageCode, themeMode)`: preferensi bahasa `id`/`en` dan tema `light`/`dark` disimpan lokal.

## Validasi dan statistik
- Hanya jumlah pin valid untuk keadaan frame/lemparan saat ini yang dapat dimasukkan.
- Undo menghapus lemparan terakhir di game berjalan lalu menghitung ulang skor dan giliran.
- Game berjalan dapat dilanjutkan tanpa kehilangan pemain atau lemparan.
- Hasil mencakup jumlah strike, spare, open frame, dan gutter per pemain.
- Rata-rata hanya dari game `completed` dengan `playerId` yang sama; nama sama dengan ID berbeda tidak menyatukan statistik.
- Avatar pemain tersimpan berdasarkan ID dan tampil pada papan skor.\n- Semua label UI yang terlihat tersedia dalam Bahasa Indonesia dan English; mengganti bahasa tidak mengubah data game/nama pemain.\n- Preferensi tema terang/gelap diterapkan konsisten di semua layar dan tetap tersimpan saat berpindah layar atau membuka ulang aplikasi.

## Acceptance tests scoring
- Semua strike (12 × 10) menghasilkan 300.
- Tiap frame 9 lalu 0 menghasilkan 90.
- Tiap frame spare 5+5 dengan bonus 5 menghasilkan 150.
- Lemparan 7 lalu 5 pada frame yang sama ditolak.
- Lemparan frame ke-10 X-7-5 ditolak karena lemparan ketiga melebihi pin tersisa; X-7-3 diterima.

## Non-goals
- Login, backend, sinkronisasi cloud, multiplayer online, turnamen online, iklan, dan publikasi Play Store dalam lingkup ini.

## Asumsi
- Target rilis awal adalah APK Android untuk dibagikan langsung.
- Bahasa awal aplikasi Bahasa Indonesia; English bisa dipilih lewat Pengaturan.
- Tampilan portrait; scoreboard dapat digulir horizontal untuk 10 frame sambil mempertahankan informasi pemain aktif.
- Rata-rata memakai game selesai saja.




