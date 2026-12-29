// Shared studio UI helpers for cobolverse cobgl pages.
export const $ = (sel, root = document) => root.querySelector(sel);
export const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];
export const esc = (s) => String(s).replace(/[&<>"]/g, (c) => (
  { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]
));

const WORDS = new Set(`ACCEPT ADD ADVANCING AFTER ALL AND ARE ASCENDING ASSIGN AT AUTHOR
BEFORE BINARY BLANK BY CALL COMP COMP-1 COMP-2 COMP-3 COMP-4 COMP-5 COMPUTE CONFIGURATION
CONTENT CONTINUE CONVERTING COPY CORRESPONDING COUNT DATA DIVISION DOWN ELSE END END-ADD
END-CALL END-COMPUTE END-EVALUATE END-IF END-PERFORM END-STRING ENVIRONMENT EQUAL EVALUATE
EXIT EXTERNAL FALSE FILLER FROM FUNCTION GIVING GO GOBACK GREATER IDENTIFICATION IF IN
INDEXED INITIAL INITIALIZE INPUT INTO IS JUSTIFIED KEY LEADING LESS LINE LINKAGE
LOCAL-STORAGE LOW-VALUE LOW-VALUES HIGH-VALUE HIGH-VALUES MOVE MULTIPLY NEXT NOT NUMERIC
OBJECT-COMPUTER OCCURS OF ON OR OUTPUT OVERFLOW PACKED-DECIMAL PERFORM PIC PICTURE
POINTER PROCEDURE PROGRAM PROGRAM-ID QUOTE REDEFINES REFERENCE REMAINDER RENAMES
REPLACING RETURNING RETURN-CODE ROUNDED RUN SECTION SELECT SET SIGN SIZE SPACE SPACES
STOP STRING SUBTRACT TEST THAN THEN THROUGH THRU TIMES TO TRUE UNTIL USAGE USING VALUE
VALUES VARYING WHEN WITH WORKING-STORAGE WRITE ZERO ZEROS ZEROES`.split(/\s+/));

const TOKEN = /(\*>.*$)|("(?:[^"]|"")*"?|'(?:[^']|'')*'?)|([A-Za-z0-9][A-Za-z0-9-]*)|([^A-Za-z0-9"'*]+|\*)/g;

export function cobolLine(line) {
  if (/^.{6}[*/]/.test(line)) return `<span class="c">${esc(line)}</span>`;
  return line.replace(TOKEN, (m, com, str, word) => {
    if (com) return `<span class="c">${esc(com)}</span>`;
    if (str) return `<span class="s">${esc(str)}</span>`;
    if (!word) return esc(m);
    if (WORDS.has(word.toUpperCase())) return `<span class="k">${word}</span>`;
    return /^\d+$/.test(word) ? `<span class="n">${word}</span>` : esc(word);
  });
}

export const cobol = (text, mark = () => '') =>
  text.replace(/\n$/, '').split('\n')
    .map((l, i) => `<span class="ln ${mark(i + 1) || ''}" data-l="${i + 1}">${cobolLine(l)}</span>`)
    .join('');

export function editor(el, { label, onChange, wait = 220 }) {
  el.classList.add('editor');
  el.innerHTML = `<div class="in"><pre aria-hidden="true"></pre><textarea spellcheck="false" autocapitalize="off" autocomplete="off" autocorrect="off" wrap="off"></textarea></div>`;
  const pre = $('pre', el), area = $('textarea', el);
  area.setAttribute('aria-label', label);
  let mark, timer;
  const paint = () => { pre.innerHTML = cobol(area.value + '\n ', mark); };
  area.addEventListener('input', () => {
    mark = undefined;
    paint();
    clearTimeout(timer);
    timer = setTimeout(() => onChange(area.value), wait);
  });
  return {
    area,
    pre,
    get text() { return area.value; },
    set(text, silent = false) {
      area.value = text;
      mark = undefined;
      paint();
      el.scrollTo(0, 0);
      clearTimeout(timer);
      if (!silent) onChange(text);
    },
    replace(text) {
      area.value = text;
      paint();
      clearTimeout(timer);
      onChange(text);
    },
    mark(fn) { mark = fn; paint(); },
  };
}

export function renderDials(box, dials, activeFile, onTurn) {
  const list = dials.filter((d) => d.min !== null && (!activeFile || d.file === activeFile));
  const key = list.map((d) => `${d.file}:${d.name}`).join('|');
  if (box.dataset.key !== key) {
    box.dataset.key = key;
    box.innerHTML = list.map((d) =>
      `<label class="dial">
        <span class="dial-head"><span>${esc(d.name)}</span><output></output></span>
        <input type="range" data-name="${esc(d.name)}" data-file="${esc(d.file || '')}">
      </label>`
    ).join('');
    box.onchange = box.oninput = (e) => {
      if (!e.target.matches('input[type=range]')) return;
      const d = list.find((x) => x.name === e.target.dataset.name && (x.file || '') === e.target.dataset.file);
      if (!d) return;
      const val = Number(e.target.value);
      const out = $('output', e.target.closest('.dial'));
      if (out) out.textContent = formatNum(val, d.type);
      onTurn(d, val);
    };
  }
  box.hidden = !list.length;
  list.forEach((d, i) => {
    const row = box.children[i];
    if (!row) return;
    const input = $('input', row);
    const step = d.type === 'int' ? 1 : Number(((d.max - d.min) / 400).toPrecision(2)) || 0.01;
    input.min = d.min;
    input.max = d.max;
    input.step = step;
    if (document.activeElement !== input) input.value = d.value;
    $('output', row).textContent = formatNum(d.value, d.type);
  });
}

function formatNum(v, type) {
  if (type === 'int') return String(Math.round(v));
  const av = Math.abs(v);
  if (av === 0) return '0';
  if (av < 0.01) return v.toFixed(4);
  if (av < 1) return v.toFixed(3);
  if (av < 100) return v.toFixed(2);
  return v.toFixed(1);
}

export async function loadCob(path) {
  const r = await fetch(path);
  if (!r.ok) throw new Error(`Failed to load ${path}: ${r.status}`);
  return r.text();
}

export function downloadText(filename, content, mime = 'text/plain;charset=utf-8') {
  const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob([content], { type: mime }));
  a.download = filename;
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 1500);
}

export function downloadCanvas(filename, canvas) {
  canvas.toBlob((blob) => {
    if (!blob) return;
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = filename;
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href), 1500);
  }, 'image/png');
}

export function saveHash(name, text) {
  try {
    const bytes = new TextEncoder().encode(text);
    let bin = '';
    bytes.forEach((b) => { bin += String.fromCharCode(b); });
    const enc = btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
    history.replaceState(null, '', `#cob=${encodeURIComponent(name)}.${enc}`);
    return location.href;
  } catch { return location.href; }
}

export function readHash() {
  if (!location.hash.startsWith('#cob=')) return null;
  try {
    const raw = decodeURIComponent(location.hash.slice(5));
    const dot = raw.indexOf('.');
    if (dot < 0) return null;
    const name = raw.slice(0, dot);
    const b64 = raw.slice(dot + 1).replace(/-/g, '+').replace(/_/g, '/');
    const bin = atob(b64);
    const bytes = Uint8Array.from(bin, (c) => c.charCodeAt(0));
    return { name, text: new TextDecoder().decode(bytes) };
  } catch { return null; }
}

