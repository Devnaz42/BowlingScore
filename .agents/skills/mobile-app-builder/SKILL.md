---
name: "mobile-app-builder"
description: "Bangun aplikasi mobile Flutter dari satu prompt lewat 6 tahap (PRD+desain UI, build, promosi, E2E Maestro di iOS Simulator/Android, fix) dengan dashboard live di localhost. Pakai saat user minta membuat atau melanjutkan app."
---

# Mobile App Builder

Pipeline untuk mengubah satu prompt user menjadi aplikasi mobile yang jadi, teruji, dan punya bahan promosi. Semua desain, progres, log, live view simulator, dan hasil ditampilkan live di dashboard `http://localhost:4000` di Mac user.

## Kapan dipakai
- User minta "buatkan app ...", "jalankan builder", "lanjutkan app <nama>".
- Jika folder project sudah punya `.builder/status.json`, ini adalah LANJUTAN: baca file itu dan `docs/STATUS.md`, pastikan dashboard berjalan (`pm2 list`), lalu lanjutkan dari tahap pertama yang belum `done`. Jangan mulai ulang.

## Stack (terkunci, jangan diganti kecuali user minta)
- Flutter stable, Dart, Riverpod, go_router
- Supabase (auth, database, storage) lewat connector Supabase untuk migrasi
- Maestro untuk E2E testing
- Platform: `ios` (default, iOS Simulator), `android` (Android Emulator), atau `both`. Dipilih di Tahap 1.
- Node.js murni untuk script status dan dashboard (tanpa npm install)
- Google Chrome headless untuk mengubah HTML desain dan promo menjadi PNG/PDF

## Lingkungan kerja
- Jika berjalan di Claude Code lokal di Mac user (terminal atau IDE), jalankan semua perintah langsung di folder kerja saat ini. Tidak perlu `device_bash` atau "Add folder".
- Jika berjalan di sesi cloud claude.ai, semua build, simulator, Maestro, dan dashboard berjalan di Mac user lewat `device_bash` di folder yang terhubung. Jika tidak ada folder terhubung, minta user membuka chat di aplikasi Claude desktop dan memilih "Add folder" dari menu +, lalu berhenti.
- Proses jangka panjang (dashboard, live view) HANYA dijalankan lewat pm2, karena proses latar belakang dari sesi chat bisa berhenti.
- Secret (Supabase key, dll.) hanya di `app/.env` yang masuk `.gitignore`. Jangan pernah tulis secret ke status.json, log, atau chat.

### Cek lingkungan (Tahap 0)
Umum: `flutter doctor`, `node -v`, `pm2 -v`, `maestro --version`, `java -version` (Maestro butuh Java 17+), `git --version`, dan keberadaan `/Applications/Google Chrome.app`.
iOS: `xcodebuild -version`, `xcrun simctl list devices available`, `pod --version`, dan bagian Xcode di `flutter doctor` harus hijau.
Android: `emulator -list-avds`, `adb devices`.
Catat hasilnya sebagai event. Jika ada yang gagal, tandai stage `failed`, beri user perintah perbaikannya, lalu berhenti.

## Struktur project
```
<slug>/
  app/                         # project Flutter
  docs/brief.md  docs/PRD.md  docs/STATUS.md
  design/tokens.css            # token warna, font, spacing, radius
  design/index.json            # daftar layar: [{"id":"login","title":"Login","order":2}]
  design/screens/<id>.html     # satu file HTML per layar, frame 390x844
  design/png/<id>.png          # render PNG dari HTML
  promo/*.html  promo/out/     # sumber promo dan hasil PNG/PDF
  promo/copy.md
  .maestro/flows/*.yaml        # alur E2E
  .maestro/tour.yaml           # tur yang mengunjungi semua layar dan mengambil screenshot
  .builder/status.json         # kontrak status (hanya diubah lewat script)
  .builder/events.jsonl        # log kejadian
  .builder/logs/*.log          # output terminal tiap langkah
  .builder/artifacts/build/<platform>/<id>.png
  .builder/artifacts/test/<platform>/
  .builder/artifacts/live/<platform>.png
  tools/builder-status.mjs  tools/liveview.sh  tools/render.sh
  dashboard/server.mjs  dashboard/index.html
```

## Kontrak status
Stage id dan urutan: `intake`, `design`, `build`, `promo`, `test`, `fix`.
Status: `pending`, `running`, `waiting_approval`, `done`, `failed`, `skipped`.

```json
{
  "app": {"name": "", "slug": "", "platforms": ["ios"], "prompt": ""},
  "updatedAt": "ISO",
  "current": {"stage": "build", "status": "running", "message": "Membuat layar Login", "log": ".builder/logs/build-ios.log"},
  "stages": [{"id": "intake", "title": "Prompt & Brief", "status": "done", "progress": 100, "startedAt": "", "endedAt": ""}],
  "outputs": [{"type": "prd|design|app|promo|report", "title": "", "url": "URL atau path relatif project", "at": ""}],
  "tests": [{"id": "login@ios", "flow": "login", "platform": "ios", "status": "pass|fail|running", "screenshot": "", "log": "", "at": ""}],
  "issues": [{"id": "ISS-1", "title": "", "flow": "", "status": "open|fixing|fixed|wontfix", "attempts": [{"n": 1, "result": "pass|fail", "summary": ""}]}]
}
```

ATURAN WAJIB:
- status.json hanya diubah lewat `node tools/builder-status.mjs`, tidak pernah ditulis manual.
- Panggil script setiap mulai langkah, setiap selesai langkah, dan setiap ada hasil.
- Setiap perintah yang lama atau penting dijalankan dengan output ke log, lalu daftarkan log-nya supaya tampil live di dashboard:
  `node tools/builder-status.mjs log .builder/logs/build-ios.log` lalu `<perintah> 2>&1 | tee -a .builder/logs/build-ios.log`.

## tools/builder-status.mjs
Buat persis seperti ini di Tahap 0 jika belum ada. Jalankan dari root project.

```js
#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';

const dir = path.resolve(process.env.BUILDER_DIR || '.builder');
const file = path.join(dir, 'status.json');
const evFile = path.join(dir, 'events.jsonl');
const STAGES = [
  ['intake', 'Prompt & Brief'], ['design', 'PRD & Desain UI'], ['build', 'Bangun Produk'],
  ['promo', 'Bahan Promosi'], ['test', 'E2E Testing'], ['fix', 'Fix Issue'],
];
const now = () => new Date().toISOString();
const load = () => JSON.parse(fs.readFileSync(file, 'utf8'));
const save = (s) => {
  s.updatedAt = now();
  const tmp = file + '.tmp';
  fs.writeFileSync(tmp, JSON.stringify(s, null, 2));
  fs.renameSync(tmp, file);
};
const log = (stage, msg, level = 'info') =>
  fs.appendFileSync(evFile, JSON.stringify({ t: now(), stage, level, msg }) + '\n');
const upsert = (arr, key, val, obj) => {
  const i = arr.findIndex((x) => x[key] === val);
  if (i >= 0) arr[i] = { ...arr[i], ...obj }; else arr.push(obj);
};

const [cmd, ...a] = process.argv.slice(2);

if (cmd === 'init') { // init <Nama> <slug> <ios|android|both> <prompt...>
  const [name, slug, plat = 'ios', ...p] = a;
  const platforms = plat === 'both' ? ['ios', 'android'] : [plat];
  for (const d of ['artifacts/live', 'artifacts/build', 'artifacts/test', 'logs'])
    fs.mkdirSync(path.join(dir, d), { recursive: true });
  save({ app: { name, slug, platforms, prompt: p.join(' ') }, current: null,
    stages: STAGES.map(([id, title]) => ({ id, title, status: 'pending', progress: 0 })),
    outputs: [], tests: [], issues: [] });
  log('intake', `Project ${name} dibuat (${platforms.join(' + ')})`);
  process.exit(0);
}

const s = load();
const cur = () => s.current?.stage || 'intake';

switch (cmd) {
  case 'stage': { // stage <id> <status> [progress|-] [pesan...]
    const [id, status, progress, ...m] = a;
    const st = s.stages.find((x) => x.id === id);
    if (!st) throw new Error('stage tidak dikenal: ' + id);
    st.status = status;
    if (progress !== undefined && progress !== '-') st.progress = Number(progress);
    if (status === 'running' && !st.startedAt) st.startedAt = now();
    if (['done', 'failed', 'skipped'].includes(status)) st.endedAt = now();
    if (status === 'done') st.progress = 100;
    const msg = m.join(' ') || `${st.title}: ${status}`;
    s.current = { ...(s.current || {}), stage: id, status, message: msg };
    log(id, msg, status === 'failed' ? 'error' : 'info');
    break;
  }
  case 'event': { // event <stage> <pesan...>
    const [id, ...m] = a;
    s.current = { ...(s.current || {}), stage: id, message: m.join(' ') };
    log(id, m.join(' '));
    break;
  }
  case 'log': { // log <path-log-relatif-project>
    s.current = { ...(s.current || {}), log: a[0] };
    break;
  }
  case 'output': { // output <type> <title> <url-atau-path>
    const [type, title, url] = a;
    s.outputs = s.outputs.filter((o) => !(o.type === type && o.title === title));
    s.outputs.push({ type, title, url, at: now() });
    log(cur(), `Hasil baru: ${title}`);
    break;
  }
  case 'test': { // test <flow> <platform> <pass|fail|running> [screenshot] [log]
    const [flow, platform, status, screenshot = '', logPath = ''] = a;
    const id = `${flow}@${platform}`;
    upsert(s.tests, 'id', id, { id, flow, platform, status, screenshot, log: logPath, at: now() });
    log('test', `Tes ${flow} (${platform}): ${status}`, status === 'fail' ? 'error' : 'info');
    break;
  }
  case 'issue': { // issue <id> <open|fixing|fixed|wontfix> [flow] [judul...]
    const [id, status, flow = '', ...t] = a;
    const prev = s.issues.find((x) => x.id === id);
    upsert(s.issues, 'id', id, { id, status, flow: flow || prev?.flow || '',
      title: t.join(' ') || prev?.title || '', attempts: prev?.attempts || [] });
    log('fix', `${id} ${status}${t.length ? ': ' + t.join(' ') : ''}`);
    break;
  }
  case 'attempt': { // attempt <issueId> <n> <pass|fail> <ringkasan...>
    const [id, n, result, ...sum] = a;
    const is = s.issues.find((x) => x.id === id);
    if (!is) throw new Error('issue tidak ada: ' + id);
    is.attempts.push({ n: Number(n), result, summary: sum.join(' ') });
    log('fix', `${id} percobaan ${n}: ${result}`, result === 'fail' ? 'warn' : 'info');
    break;
  }
  default:
    console.error('Perintah: init | stage | event | log | output | test | issue | attempt');
    process.exit(1);
}
save(s);
```

## tools/liveview.sh
Mengambil screenshot simulator/emulator setiap 3 detik untuk panel live view.

```bash
#!/bin/bash
# Pakai: PLATFORM=ios|android|both tools/liveview.sh  (jalankan dari root project)
PLATFORM="${PLATFORM:-ios}"
OUT=.builder/artifacts/live
mkdir -p "$OUT"
while true; do
  if [[ "$PLATFORM" != "android" ]]; then
    xcrun simctl io booted screenshot --type=png "$OUT/ios.tmp.png" >/dev/null 2>&1 \
      && mv "$OUT/ios.tmp.png" "$OUT/ios.png"
  fi
  if [[ "$PLATFORM" != "ios" ]]; then
    adb exec-out screencap -p > "$OUT/android.tmp.png" 2>/dev/null \
      && [[ -s "$OUT/android.tmp.png" ]] && mv "$OUT/android.tmp.png" "$OUT/android.png"
  fi
  sleep 3
done
```
Jalankan saat Tahap 3 dimulai: `PLATFORM=<platform> pm2 start tools/liveview.sh --name liveview-<slug> --cwd "$(pwd)" --interpreter bash`. Hentikan dengan `pm2 delete liveview-<slug>` setelah tahap fix selesai.

## tools/render.sh
Mengubah HTML menjadi PNG atau PDF dengan Chrome headless.

```bash
#!/bin/bash
# Pakai (parameter lewat variabel lingkungan):
#   MODE=png SRC=design/screens/login.html OUT=design/png/login.png W=390 H=844 tools/render.sh
#   MODE=pdf SRC=promo/flyer-a5.html OUT=promo/out/flyer-a5.pdf tools/render.sh
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
IN="file://$(cd "$(dirname "$SRC")" && pwd)/$(basename "$SRC")"
mkdir -p "$(dirname "$OUT")"
if [[ "$MODE" == "png" ]]; then
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 \
    --window-size="${W:-390},${H:-844}" --screenshot="$OUT" "$IN"
else
  "$CHROME" --headless=new --disable-gpu --no-pdf-header-footer --print-to-pdf="$OUT" "$IN"
fi
```
Catatan untuk yang mengedit skill ini: jangan memakai argumen posisi shell (tanda dolar diikuti angka) di dalam skill. Pola itu diganti otomatis oleh argumen perintah saat skill dimuat, sehingga script jadi rusak. Selalu pakai variabel lingkungan bernama.
Jika Chrome tidak ada, pakai `npx playwright screenshot` sebagai alternatif dan catat sebagai event.

## Dashboard (dashboard/server.mjs + dashboard/index.html)
Jika folder `dashboard/` sudah ada, pakai ulang. Jika belum, buat dengan spesifikasi ini.

server.mjs (Node murni):
- Port dari env `PORT`, default 4000. Root project dari argumen `--project <path>`.
- `GET /` mengirim index.html.
- `GET /api/status` mengirim `{ status, events }`, dengan events = 300 baris terakhir events.jsonl.
- `GET /api/log?path=<p>&lines=300` mengirim baris terakhir file log (hanya dari `.builder/logs/`).
- `GET /api/git` menjalankan `git log -n 30 --date=iso --pretty=format:%h|%ad|%s --name-status` dengan `execFile` di root project, lalu mengirimnya sebagai JSON. Jika belum ada repo git, kirim list kosong.
- `GET /events` adalah SSE. `fs.watch` secara rekursif pada `.builder`, `design`, `promo`, dan `docs` dengan debounce 300 ms. ABAIKAN perubahan di `.builder/artifacts/live` (live view direfresh sendiri oleh browser). Kirim event `update` dengan daftar area yang berubah (`status`, `log`, `design`, `promo`, `docs`). Kirim heartbeat tiap 15 detik.
- `GET /files/<path>` menyajikan file HANYA dari `.builder/artifacts/`, `.builder/logs/`, `design/`, `promo/`, `docs/`. Tolak path yang keluar dari folder tersebut (cek setelah `path.resolve`). Set content-type yang benar untuk html, css, png, pdf, md, log.

index.html (HTML + CSS + JS vanilla dalam satu file, tema gelap dengan aksen biru neon ala HUD):
1. Header: nama app, platform, prompt awal, waktu update terakhir, indikator koneksi SSE.
2. Pipeline stepper 6 tahap dengan warna status (abu = pending, biru beranimasi = running, kuning = waiting_approval, hijau = done, merah = failed), progress bar, dan durasi.
3. Banner kuning "Menunggu persetujuan kamu di chat" saat ada tahap `waiting_approval`.
4. Kartu aktivitas sekarang: `current.message` dalam teks besar.
5. Tab Desain: kanvas berisi semua layar dari `design/index.json`, ditampilkan sebagai iframe `design/screens/<id>.html` berukuran 390x844 yang diskalakan, berurutan dengan judul. Klik untuk memperbesar. Iframe direload saat area `design` berubah.
6. Tab Desain vs Hasil: untuk setiap layar, tampilkan PNG desain di samping screenshot aplikasi per platform (`.builder/artifacts/build/<platform>/<id>.png`).
7. Panel Live view: gambar `.builder/artifacts/live/<platform>.png` per platform dalam bingkai HP, direfresh tiap 3 detik dengan cache-buster. Sembunyikan panel jika file belum ada.
8. Panel Log terminal: tail `current.log` lewat `/api/log`, font monospace, auto-scroll, dan dropdown untuk memilih log lain.
9. Tab PRD: render `docs/PRD.md` (konverter markdown sederhana: heading, list, tabel, paragraf, kode).
10. Tabel hasil tes per flow x platform. Klik baris untuk melihat screenshot dan log.
11. Daftar issue dengan riwayat percobaan perbaikan.
12. Feed commit dari `/api/git`.
13. Hasil akhir: semua `outputs` sebagai kartu link atau unduhan, termasuk preview promo.
14. Timeline event, terbaru di atas, warna per level.
Fallback polling tiap 3 detik jika SSE putus.

Menjalankan: `pm2 start dashboard/server.mjs --name builder-<slug> -- --project "$(pwd)"`. Jika port 4000 dipakai, gunakan `PORT=4001`. Verifikasi dengan `curl -s localhost:4000/api/status`, lalu beri tahu user URL-nya.

## Perintah per platform
| | iOS Simulator | Android Emulator |
|---|---|---|
| Siapkan device | `xcrun simctl boot "<iPhone tersedia>"` lalu `open -a Simulator` | `emulator -avd <avd> &` lalu `adb wait-for-device` |
| Build | `flutter build ios --simulator --debug` | `flutter build apk --debug` |
| Install | `xcrun simctl install booted app/build/ios/iphonesimulator/Runner.app` | `adb install -r app/build/app/outputs/flutter-apk/app-debug.apk` |
| Buka app | `xcrun simctl launch booted <bundle-id>` | `adb shell monkey -p <package> 1` |
| Maestro | `maestro --device <udid> test ...` | `maestro --device emulator-5554 test ...` |

Pilih iPhone pertama yang tersedia dari `xcrun simctl list devices available`, lalu catat UDID-nya di `docs/STATUS.md`.

## Tahapan

### Tahap 0: Setup
1. Cek lingkungan (lihat di atas).
2. Buat folder `<slug>/` dan semua file di `tools/`, lalu `chmod +x tools/*.sh`.
3. `node tools/builder-status.mjs init "<Nama>" <slug> <platform> "<prompt>"`. Jika platform belum diketahui, isi `ios` dulu dan perbarui setelah Tahap 1.
4. Buat dan jalankan dashboard, lalu kirim URL ke user sejak awal.
5. `git init`, buat `.gitignore` (termasuk `app/.env`, `.builder/artifacts/`, `.builder/logs/`), lalu hubungkan ke repo GitHub jika user memberikannya.

### Tahap 1: intake (Prompt & Brief)
- Dari prompt user, tentukan: nama app, target pengguna, masalah yang diselesaikan, 3 sampai 6 fitur inti, gaya visual, perlu login atau tidak, data yang disimpan, dan platform (default iOS).
- Tanyakan hanya yang benar-benar tidak bisa disimpulkan (maksimal 4 pertanyaan, pakai AskUserQuestion). Selalu sertakan pilihan platform: iOS (Recommended) / Android / Keduanya. Sisanya pakai default yang masuk akal dan catat sebagai asumsi.
- Tulis `docs/brief.md`, lalu tandai stage `done`.

### Tahap 2: design (PRD & Desain UI)
1. Tulis `docs/PRD.md` (sumber utama, tampil di dashboard). Bagian: Ringkasan, Target pengguna, User stories, Daftar layar (id, nama, tujuan, komponen, navigasi), Alur pengguna utama (ini yang nanti jadi tes E2E), Model data (tabel Supabase), Non-goals, Asumsi. Opsional: buat juga artifact Docs untuk versi yang bisa dibagikan.
2. Tulis `design/tokens.css`: warna (light/dark), skala tipografi, spacing, radius, bayangan.
3. Tulis `design/index.json`, lalu satu file `design/screens/<id>.html` per layar. Aturannya: frame 390x844, memakai `tokens.css`, konten realistis dalam bahasa app (bukan lorem ipsum), dan menampilkan status bar serta safe area. Update progress setiap satu layar selesai, supaya user melihat desain muncul satu per satu di dashboard.
4. Render setiap layar ke `design/png/<id>.png` dengan `MODE=png SRC=design/screens/<id>.html OUT=design/png/<id>.png W=390 H=844 tools/render.sh`.
5. Opsional: buat artifact Design dari HTML yang sama sebagai versi kanvas yang bisa diedit user.
6. `output prd "PRD" docs/PRD.md` dan `output design "Desain UI" design/`.
7. GERBANG 1: `stage design waiting_approval - "Menunggu persetujuan PRD & desain"`. Ringkas hasilnya di chat dan TUNGGU persetujuan. Revisi jika diminta, dengan mengedit HTML-nya langsung.

### Tahap 3: build (Bangun Produk)
1. Jalankan live view (pm2).
2. `flutter create` di `app/` dengan org dan nama dari brief, untuk platform yang dipilih. Tambahkan riverpod, go_router, supabase_flutter, flutter_dotenv.
3. Terjemahkan `design/tokens.css` menjadi `ThemeData`. Bangun setiap layar mengikuti HTML desainnya (warna, jarak, ukuran font).
4. Buat skema Supabase dari Model data PRD lewat connector Supabase (migrasi + RLS). Simpan URL dan anon key di `app/.env`.
5. Bangun per layar sesuai urutan alur utama. Setelah setiap layar: `stage build running <persen> "Layar X selesai"`, lalu git commit dengan pesan yang jelas.
6. Berikan `Key` dan `Semantics(label: ...)` yang konsisten pada elemen interaktif supaya flow Maestro yang sama jalan di iOS dan Android.
7. `flutter analyze` dan `flutter test` (dengan log) harus bersih.
8. Untuk setiap platform: siapkan device, build, install, dan buka app (lihat tabel). Lalu jalankan `.maestro/tour.yaml` yang mengunjungi semua layar dengan `takeScreenshot`. Simpan hasilnya sebagai `.builder/artifacts/build/<platform>/<id>.png` dengan id yang sama seperti desain.
9. `output app "Build <platform>" <path Runner.app atau apk>`.
10. GERBANG 2: `stage build waiting_approval`. Minta user melihat tab Desain vs Hasil di dashboard, lalu TUNGGU persetujuan.

### Tahap 4: promo (Bahan Promosi)
- Tulis `promo/copy.md`: tagline, deskripsi singkat, 3 manfaat utama, CTA.
- Buat sebagai HTML memakai screenshot asli dari Tahap 3 (screenshot iPhone dalam bingkai HP) dan token warna: `promo/flyer-a5.html`, `promo/brosur-trifold.html` (depan dan belakang), `promo/post-1080.html`.
- Render ke `promo/out/` (PDF untuk flyer dan brosur, PNG untuk post) dengan `tools/render.sh`.
- Opsional: impor ke artifact Design atau Adobe Express jika user ingin mengedit sendiri.
- Catat setiap hasil dengan `output promo ...`.

### Tahap 5: test (E2E Testing)
1. Satu file Maestro per alur pengguna utama di PRD (`.maestro/flows/<alur>.yaml`), memakai selector id/label yang sama untuk semua platform, dengan `takeScreenshot` di langkah penting.
2. Data tes: buat akun dan data tes khusus di Supabase. Jangan pakai data asli user.
3. Untuk setiap platform dan setiap flow: `test <alur> <platform> running`, jalankan dengan log ke `.builder/logs/test-<platform>-<alur>.log` dan output di `.builder/artifacts/test/<platform>/`, lalu `test <alur> <platform> pass|fail <screenshot> <log>`.
4. Jika semua lulus: `stage fix skipped`, lanjut ke penutup.

### Tahap 6: fix (Fix Issue)
Untuk setiap tes yang gagal:
1. `issue ISS-<n> open <alur> <judul>`, lalu baca log, screenshot, dan kode terkait untuk mencari penyebab.
2. `issue ISS-<n> fixing`, perbaiki, `flutter analyze`, build, install, lalu jalankan ulang flow itu di platform yang gagal.
3. `attempt ISS-<n> <percobaan> pass|fail <ringkasan>`, lalu git commit `fix(ISS-<n>): ...`.
4. Maksimal 3 percobaan per issue. Jika masih gagal, tandai `wontfix`, jelaskan penyebab dugaan, dan lanjut ke issue berikutnya.
Setelah semua issue ditangani, jalankan ulang SELURUH suite di semua platform sekali lagi untuk memastikan tidak ada regresi.

### Penutup
- Hentikan live view (`pm2 delete liveview-<slug>`). Biarkan dashboard tetap menyala.
- Perbarui `docs/STATUS.md` sebagai laporan akhir: apa yang dibangun, hasil tes per platform, issue tersisa, cara menjalankan app, dan semua link. Lalu `output report "Laporan akhir" docs/STATUS.md`.
- Di chat: ringkasan singkat, link dashboard, dan satu langkah lanjutan yang masuk akal.

## Aturan umum
- Jangan lewati gerbang persetujuan, kecuali user secara eksplisit berkata untuk jalan terus tanpa berhenti.
- Perbarui `docs/STATUS.md` setiap selesai satu tahap, supaya pekerjaan bisa dilanjutkan di chat baru.
- Jika ada error lingkungan (simulator tidak boot, Mac tidak terjangkau, Xcode belum siap), tandai stage `failed` dengan pesan yang jelas dan laporkan ke user. Jangan diam-diam mengganti stack atau platform.
- Narasi di chat seperlunya saja. Detail progres ada di dashboard.