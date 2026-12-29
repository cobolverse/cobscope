import { $, $$, editor, renderDials, loadCob } from './kit.js';
import { compile, withDial } from './vendor/cobgl/cobgl.js';
import { createStage } from './vendor/cobgl/stage.js';

const canvas = $('#screen');
const status = $('#status');
const outBox = $('#out');
const dialsBox = $('#dials');
const patchNameEl = $('#patch-name');
const audioLbl = $('#audio-lbl');

const stage = createStage(canvas, { pixelRatio: Math.min(devicePixelRatio || 1, 2) });

const PATCH_LABELS = { 1: 'LISSAJOUS', 2: '3D CUBE', 3: 'FM CHIME', 4: 'SPIRAL' };
const SAMPLES = 1024;
const waveBuf = new Float32Array(SAMPLES * 2);

const files = {
  'SYNTH.cob': await loadCob('cob/SYNTH.cob'),
  'SCOPE-V.cob': await loadCob('cob/SCOPE-V.cob'),
  'SCOPE-P.cob': await loadCob('cob/SCOPE-P.cob'),
  'CRT.cob': await loadCob('cob/CRT.cob'),
};

let activeFile = 'SYNTH.cob';
let viewMode = 0;
let audioCtx = null;
let audioNode = null;
let audioOn = false;
let audioTime = 0;
let synthMod = null;
let synthDials = [];
let gpuDials = [];
let lastPasses = [];
let clock = 0;
let opening = false;

function compileSynth() {
  try {
    const res = compile(files['SYNTH.cob'], { target: 'js', file: 'SYNTH.cob' });
    synthMod = new Function(res.code)();
    synthDials = res.dials || [];
    if (activeFile === 'SYNTH.cob') outBox.textContent = res.code;
    return { ok: true, res };
  } catch (e) {
    return { ok: false, error: { file: 'SYNTH.cob', line: e.line || 0, message: e.message } };
  }
}

function compileGpu() {
  const r = stage.edit([
    {
      name: 'SCOPE',
      vertex: files['SCOPE-V.cob'],
      vertexFile: 'SCOPE-V.cob',
      pixel: files['SCOPE-P.cob'],
      file: 'SCOPE-P.cob',
      to: 'BEAM',
      mode: 'lines',
      count: (SAMPLES - 1) * 2,
      blend: 'add',
    },
    { name: 'CRT', pixel: files['CRT.cob'], file: 'CRT.cob' },
  ]);
  if (r.ok) {
    lastPasses = r.passes;
    gpuDials = r.dials;
    if (activeFile !== 'SYNTH.cob') updateOut();
  }
  return r;
}

function compileAll() {
  const t0 = performance.now();
  const s = compileSynth();
  if (!s.ok) { showError(s.error); return; }
  const g = compileGpu();
  if (!g.ok) { showError(g.error); return; }
  const ms = Math.max(1, Math.round(performance.now() - t0));
  status.className = 'status';
  status.textContent = `Compiled SYNTH (JS) + SCOPE + CRT (GLSL) in ${ms} ms.`;
  codeEditor.mark();
  renderDials(dialsBox, [...synthDials, ...gpuDials], activeFile, onTurnDial);
}

function showError(e) {
  status.className = 'status bad';
  status.textContent = `${e.file} line ${e.line}: ${e.message}`;
  codeEditor.mark((n) => (e.file === activeFile && n === e.line ? 'hit' : ''));
}

function updateOut() {
  if (activeFile === 'SYNTH.cob') {
    const r = compileSynth();
    if (r.ok) outBox.textContent = r.res.code;
  } else if (activeFile === 'SCOPE-V.cob') {
    const p = lastPasses.find((x) => x.name === 'SCOPE');
    if (p) outBox.textContent = p.vertex.code;
  } else {
    const p = lastPasses.find((x) => x.name === 'CRT');
    if (p) outBox.textContent = p.pixel.code;
  }
}

function onTurnDial(d, val) {
  const next = withDial(files[d.file], d, val);
  files[d.file] = next;
  codeEditor.replace(next);
  codeEditor.mark((n) => (n === d.line ? 'turned' : ''));
  if (d.file === 'SYNTH.cob' && d.name === 'PATCH-NO') {
    patchNameEl.textContent = PATCH_LABELS[Math.round(val)] || `PATCH ${val}`;
    $$('[data-patch]').forEach((b) => b.setAttribute('aria-pressed', String(Number(b.dataset.patch) === Math.round(val))));
  }
}

const codeEditor = editor($('#editor'), {
  label: 'COBOL oscilloscope source',
  wait: 220,
  onChange(text) {
    files[activeFile] = text;
    compileAll();
  },
});

function selectTab(name) {
  activeFile = name;
  $$('.tab').forEach((t) => t.setAttribute('aria-pressed', String(t.dataset.file === name)));
  opening = true;
  codeEditor.set(files[name], true);
  opening = false;
  updateOut();
  renderDials(dialsBox, [...synthDials, ...gpuDials], activeFile, onTurnDial);
}

$$('.tab').forEach((t) => t.addEventListener('click', () => selectTab(t.dataset.file)));

$('#show-out').addEventListener('click', (e) => {
  const show = outBox.hidden;
  outBox.hidden = !show;
  $('#editor').hidden = show;
  e.target.setAttribute('aria-pressed', String(show));
  if (show) updateOut();
});

$$('[data-patch]').forEach((b) => b.addEventListener('click', () => {
  const patch = Number(b.dataset.patch);
  patchNameEl.textContent = PATCH_LABELS[patch];
  $$('[data-patch]').forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
  const d = synthDials.find((x) => x.name === 'PATCH-NO');
  if (d) {
    files['SYNTH.cob'] = withDial(files['SYNTH.cob'], d, patch);
    if (activeFile === 'SYNTH.cob') codeEditor.replace(files['SYNTH.cob']);
    else compileAll();
  }
}));

$$('[data-mode]').forEach((b) => b.addEventListener('click', () => {
  viewMode = Number(b.dataset.mode);
  $$('[data-mode]').forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
}));

$$('[data-phos]').forEach((b) => b.addEventListener('click', () => {
  const ph = Number(b.dataset.phos);
  $$('[data-phos]').forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
  const d = gpuDials.find((x) => x.file === 'CRT.cob' && x.name === 'PHOSPHOR');
  if (d) {
    files['CRT.cob'] = withDial(files['CRT.cob'], d, ph);
    if (activeFile === 'CRT.cob') codeEditor.replace(files['CRT.cob']);
    else compileAll();
  }
}));

$('#audio-btn').addEventListener('click', async (e) => {
  if (!audioOn) {
    if (!audioCtx) {
      audioCtx = new (window.AudioContext || window.webkitAudioContext)();
      audioNode = audioCtx.createScriptProcessor(1024, 0, 2);
      audioNode.onaudioprocess = (ev) => {
        const Lch = ev.outputBuffer.getChannelData(0);
        const Rch = ev.outputBuffer.getChannelData(1);
        const sr = audioCtx.sampleRate;
        if (!synthMod) return;
        for (let i = 0; i < Lch.length; i++) {
          synthMod.L.TIME_SEC = audioTime;
          synthMod.RUN();
          const lv = synthMod.L.OUT_L * 0.22;
          const rv = synthMod.L.OUT_R * 0.22;
          Lch[i] = lv;
          Rch[i] = rv;
          if (i < SAMPLES) { waveBuf[i * 2] = synthMod.L.OUT_L; waveBuf[i * 2 + 1] = synthMod.L.OUT_R; }
          audioTime += 1 / sr;
        }
      };
    }
    await audioCtx.resume();
    audioNode.connect(audioCtx.destination);
    audioOn = true;
    e.target.textContent = 'Mute';
    audioLbl.textContent = 'LIVE 48 kHz';
  } else {
    audioNode.disconnect();
    audioOn = false;
    e.target.textContent = 'Sound on';
    audioLbl.textContent = 'MUTED';
  }
});

function sampleSilent() {
  if (!synthMod) return;
  const sr = 48000;
  for (let i = 0; i < SAMPLES; i++) {
    synthMod.L.TIME_SEC = clock + (i / sr) * 1.1;
    synthMod.RUN();
    waveBuf[i * 2] = synthMod.L.OUT_L;
    waveBuf[i * 2 + 1] = synthMod.L.OUT_R;
  }
}

let prev = performance.now();
function loop(now) {
  requestAnimationFrame(loop);
  clock += Math.min(0.05, (now - prev) / 1000);
  prev = now;
  if (!audioOn) sampleSilent();
  stage.frame({
    CLOCK: clock,
    'VIEW-MODE': viewMode,
    'SAMPLE-COUNT': SAMPLES,
    'WAVE-XY': waveBuf,
  });
}

opening = true;
codeEditor.set(files[activeFile], true);
compileAll();
opening = false;
sampleSilent();
requestAnimationFrame(loop);

