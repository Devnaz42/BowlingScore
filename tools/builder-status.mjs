#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';

const dir = path.resolve(process.env.BUILDER_DIR || '.builder');
const file = path.join(dir, 'status.json');
const evFile = path.join(dir, 'events.jsonl');
const STAGES = [
  ['intake', 'Prompt & Brief'],
  ['design', 'PRD & Desain UI'],
  ['build', 'Bangun Produk'],
  ['promo', 'Bahan Promosi'],
  ['test', 'E2E Testing'],
  ['fix', 'Fix Issue'],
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
  if (i >= 0) arr[i] = { ...arr[i], ...obj };
  else arr.push(obj);
};

const [cmd, ...a] = process.argv.slice(2);

if (cmd === 'init') {
  const [name, slug, plat = 'ios', ...p] = a;
  const platforms = plat === 'both' ? ['ios', 'android'] : [plat];
  for (const d of ['artifacts/live', 'artifacts/build', 'artifacts/test', 'logs'])
    fs.mkdirSync(path.join(dir, d), { recursive: true });
  save({
    app: { name, slug, platforms, prompt: p.join(' ') },
    current: null,
    stages: STAGES.map(([id, title]) => ({ id, title, status: 'pending', progress: 0 })),
    outputs: [],
    tests: [],
    issues: [],
  });
  log('intake', `Project ${name} dibuat (${platforms.join(' + ')})`);
  process.exit(0);
}

const s = load();
const cur = () => s.current?.stage || 'intake';

switch (cmd) {
  case 'stage': {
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
  case 'event': {
    const [id, ...m] = a;
    s.current = { ...(s.current || {}), stage: id, message: m.join(' ') };
    log(id, m.join(' '));
    break;
  }
  case 'log': {
    s.current = { ...(s.current || {}), log: a[0] };
    break;
  }
  case 'output': {
    const [type, title, url] = a;
    s.outputs = s.outputs.filter((o) => !(o.type === type && o.title === title));
    s.outputs.push({ type, title, url, at: now() });
    log(cur(), `Hasil baru: ${title}`);
    break;
  }
  case 'test': {
    const [flow, platform, status, screenshot = '', logPath = ''] = a;
    const id = `${flow}@${platform}`;
    upsert(s.tests, 'id', id, { id, flow, platform, status, screenshot, log: logPath, at: now() });
    log('test', `Tes ${flow} (${platform}): ${status}`, status === 'fail' ? 'error' : 'info');
    break;
  }
  case 'issue': {
    const [id, status, flow = '', ...t] = a;
    const prev = s.issues.find((x) => x.id === id);
    upsert(s.issues, 'id', id, {
      id,
      status,
      flow: flow || prev?.flow || '',
      title: t.join(' ') || prev?.title || '',
      attempts: prev?.attempts || [],
    });
    log('fix', `${id} ${status}${t.length ? ': ' + t.join(' ') : ''}`);
    break;
  }
  case 'attempt': {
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
