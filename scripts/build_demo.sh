#!/bin/zsh
# Rebuild this demo from the tablet app source with a mocked backend (nothing is recorded or sent).
#   scripts/build_demo.sh [path/to/SRIRACHA/tablet/frontend]
set -euo pipefail
SRC=${1:-$HOME/SRIRACHA/tablet/frontend}
OUT=${0:A:h:h}
BASE=/SocialHarness_AsyncConsent/
WORK=$(mktemp -d)
trap 'rm -rf $WORK' EXIT
cp -R $SRC/{index.html,package.json,package-lock.json,vite.config.js,src,public} $WORK/
ln -s $SRC/node_modules $WORK/node_modules
node - $WORK/src/main.jsx $BASE <<'JS'
const fs = require('fs');
const [file, base] = process.argv.slice(2);
let s = fs.readFileSync(file, 'utf8');
const mock = `
const demoWait = ms => new Promise(r => setTimeout(r, ms));
const demoId = () => Math.random().toString(16).slice(2, 10) + 'demo0000';
async function demoApi(path) {
  await demoWait(250);
  if (path === '/health') return { ok: true, researcher_mode: true };
  if (path === '/pair') return { tablet_key: 'demo-key' };
  if (path === '/consents') return { consent_id: demoId() };
  if (path === '/sessions') return { session_id: demoId(), recorded: true };
  if (path === '/sessions/unrecorded') return { session_id: demoId(), recorded: false };
  if (path === '/researcher/participants') return { participants: [
    { pid: '101', initials: 'A.B.', sessions: 2, first_session: '2026-11-18T15:00:00Z', last_session: '2026-11-24T16:30:00Z' },
    { pid: '102', initials: 'C.D.', sessions: 1, first_session: '2026-11-20T14:10:00Z', last_session: '2026-11-20T14:10:00Z' } ] };
  if (path === '/researcher/sessions') return { session_id: demoId(), recorded: true, pid: '101' };
  if (path === '/admin/status' || path.startsWith('/admin/release/')) return { uploads_held: false, running: [], pending: {} };
  return {};
}
`;
const patch = (from, to) => { if (!s.includes(from)) throw new Error('demo patch: not found: ' + from); s = s.split(from).join(to); };
patch("import './style.css';\n", "import './style.css';\n" + mock);
patch("async function api(path, method='GET', body) {", "async function api(path, method='GET', body) {\n  return demoApi(path);");
patch("async function uploadBlob(path, blob) {", "async function uploadBlob(path, blob) {\n  return demoApi(path);");
patch("useState(() => !!getTabletKey())", "useState(() => true)");   // demo: no pairing screen
patch('src="/jibo.jpeg"', `src="${base}jibo.jpeg"`);
fs.writeFileSync(file, s);
JS
(cd $WORK && npx vite build --base=$BASE --outDir $WORK/dist --emptyOutDir >/dev/null)
rm -rf $OUT/assets && cp -R $WORK/dist/assets $OUT/assets && cp $WORK/dist/index.html $OUT/index.html
echo "demo built into $OUT"
