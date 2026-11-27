// Convierte la hoja maestra (.md) a DOCX: Times New Roman 12, interlineado 1,5, sin colores.
const fs = require('fs');
const path = require('path');
const D = require('docx');
const {
  Document, Packer, Paragraph, TextRun, ImageRun, Table, TableRow, TableCell, WidthType, BorderStyle,
  AlignmentType, HeadingLevel, LevelFormat, Header, Footer, PageNumber, TabStopType, PageOrientation,
  TableOfContents, ExternalHyperlink, VerticalAlign, LineRuleType, PageBreak,
} = D;

const MD = process.argv[2];
const OUT = process.argv[3];
const IMG_DIR = path.dirname(MD);
const FONT = 'Times New Roman';
const SZ = 24;                 // 12 pt
const LINE = 360;              // interlineado 1,5
const BLACK = '000000';
const PORTRAIT_W = 11906, PORTRAIT_H = 16838, MARGIN = 1440;
const TEXT_W = PORTRAIT_W - 2 * MARGIN;          // 9026
const TEXT_W_LAND = PORTRAIT_H - 2 * MARGIN;     // 13958
const HEADER_TXT = 'SISTEMA DE INTELIGENCIA DE NEGOCIOS PARA UNA RED DE CENTROS GERIÁTRICOS';

// ---------- utilidades ----------
const raw = fs.readFileSync(MD, 'utf8').replace(/\r\n/g, '\n');
const lines = raw.split('\n');

function stripEmoji(s) { return s.replace(/[\u{1F534}\u{1F7E0}-\u{1F7EB}]️?\s*/gu, ''); }
function unescapeMd(s) { return s.replace(/\\([\\`*_{}\[\]()#+\-.!|<>~])/g, '$1'); }

// Tamaño de imagen (PNG / JPG)
function imageInfo(file) {
  const b = fs.readFileSync(file);
  if (b[0] === 0x89 && b[1] === 0x50) return { type: 'png', w: b.readUInt32BE(16), h: b.readUInt32BE(20), data: b };
  let i = 2;
  while (i < b.length) {
    if (b[i] !== 0xFF) { i++; continue; }
    const m = b[i + 1];
    if (m >= 0xC0 && m <= 0xCF && m !== 0xC4 && m !== 0xC8 && m !== 0xCC) return { type: 'jpg', h: b.readUInt16BE(i + 5), w: b.readUInt16BE(i + 7), data: b };
    i += 2 + b.readUInt16BE(i + 2);
  }
  throw new Error('imagen no reconocida ' + file);
}

// ---------- inline ----------
// devuelve arreglo de TextRun / ExternalHyperlink
function runOpts(extra) { return Object.assign({ font: FONT, size: SZ, color: BLACK }, extra || {}); }
function textRuns(text, fmt) {
  // separa ☐ para darle una fuente con ese glifo; maneja <br>
  const out = [];
  const parts = text.split(/(<br\s*\/?>)/i);
  for (const p of parts) {
    if (/^<br\s*\/?>$/i.test(p)) { out.push(new TextRun(runOpts(Object.assign({}, fmt, { break: 1 })))); continue; }
    if (p === '') continue;
    const segs = p.split(/(☐)/);
    for (const s of segs) {
      if (s === '') continue;
      if (s === '☐') out.push(new TextRun(Object.assign(runOpts(fmt), { font: 'Segoe UI Symbol', text: s })));
      else out.push(new TextRun(Object.assign(runOpts(fmt), { text: s })));
    }
  }
  return out;
}
function linkify(text, fmt) {
  const out = [];
  const re = /(https?:\/\/[^\s)]+[^\s).,;])/g;
  let last = 0, m;
  while ((m = re.exec(text))) {
    if (m.index > last) out.push(...textRuns(text.slice(last, m.index), fmt));
    out.push(new ExternalHyperlink({ link: m[1], children: [new TextRun(Object.assign(runOpts(fmt), { text: m[1], underline: {} }))] }));
    last = m.index + m[1].length;
  }
  if (last < text.length) out.push(...textRuns(text.slice(last), fmt));
  return out;
}
function inline(src, base) {
  src = stripEmoji(src);
  const fmt0 = Object.assign({}, base || {});
  const out = [];
  // tokenización: `code`, **bold**, *italic*, [txt](url)
  const re = /(`[^`]+`|\*\*(?:[^*]|\*(?!\*))+\*\*|\*[^*\s](?:[^*]*[^*\s])?\*(?!\*)|\[[^\]]+\]\([^)]+\))/g;
  let last = 0, m;
  const plain = (t) => { if (t) out.push(...linkify(unescapeMd(t), fmt0)); };
  while ((m = re.exec(src))) {
    // los asteriscos escapados (\*) no son marcas
    if (m.index > 0 && src[m.index - 1] === '\\') { continue; }
    plain(src.slice(last, m.index));
    const tok = m[0];
    if (tok.startsWith('`')) out.push(...textRuns(tok.slice(1, -1), fmt0));
    else if (tok.startsWith('**')) out.push(...inline(tok.slice(2, -2), Object.assign({}, fmt0, { bold: true })));
    else if (tok.startsWith('*')) out.push(...inline(tok.slice(1, -1), Object.assign({}, fmt0, { italics: true })));
    else { const mm = /\[([^\]]+)\]\(([^)]+)\)/.exec(tok); out.push(new ExternalHyperlink({ link: mm[2], children: [new TextRun(Object.assign(runOpts(fmt0), { text: unescapeMd(mm[1]), underline: {} }))] })); }
    last = m.index + tok.length;
  }
  plain(src.slice(last));
  return out;
}
function plainText(src) { return unescapeMd(stripEmoji(src).replace(/<br\s*\/?>/gi, ' ').replace(/\*\*/g, '').replace(/(^|[^\\])\*/g, '$1').replace(/`/g, '')); }

// ---------- estimación de anchos (TNR 12 pt) ----------
function charW(ch, bold) {
  const narrow = 'iljtf.,:;\'|!()[]/ íì';
  let w;
  if (ch === ' ') w = 60;
  else if (narrow.includes(ch)) w = 62;
  else if ('mwMW'.includes(ch)) w = ch === 'm' ? 160 : (ch === 'w' ? 150 : 200);
  else if (/[A-ZÁÉÍÓÚÑÜ]/.test(ch)) w = 145;
  else if (/[0-9]/.test(ch)) w = 120;
  else w = 105;
  return w * (bold ? 1.06 : 1);
}
function textW(s, bold) { let w = 0; for (const ch of s) w += charW(ch, bold); return w; }
function longestWord(s, bold) { let m = 0; for (const wd of s.split(/[\s\/]+/)) m = Math.max(m, textW(wd, bold)); return m; }

// ---------- bloques ----------
const start = lines.findIndex(l => l.startsWith('# I. RESUMEN'));
if (start < 0) throw new Error('no se encontró I. RESUMEN');
const coverLines = lines.slice(0, lines.findIndex(l => l.startsWith('**ÍNDICE**')));
const body = lines.slice(start);

const blocks = []; // {type, ...}
let inRefs = false;
for (let i = 0; i < body.length; i++) {
  const l = body[i];
  if (l.trim() === '') continue;
  let m;
  if ((m = /^(#{1,4})\s+(.*)$/.exec(l))) {
    const text = plainText(m[2]);
    blocks.push({ type: 'h', level: m[1].length, text });
    if (m[1].length === 1) inRefs = /REFERENCIAS/.test(text);
    continue;
  }
  if (l.startsWith('|')) {
    const rows = [];
    while (i < body.length && body[i].startsWith('|')) { rows.push(body[i]); i++; }
    i--;
    blocks.push({ type: 'table', rows });
    continue;
  }
  if (l.startsWith('>')) {
    const t = l.replace(/^>\s?/, '');
    if (t.trim() !== '') blocks.push({ type: 'quote', text: t });
    continue;
  }
  if ((m = /^!\[([^\]]*)\]\(([^)]+)\)\s*$/.exec(l))) { blocks.push({ type: 'img', alt: m[1], src: m[2] }); continue; }
  if ((m = /^- (.*)$/.exec(l))) { blocks.push({ type: 'bullet', text: m[1] }); continue; }
  if ((m = /^(\d+)\. (.*)$/.exec(l))) { blocks.push({ type: inRefs ? 'ref' : 'num', n: m[1], text: m[2] }); continue; }
  blocks.push({ type: 'p', text: l });
}

// ---------- construcción ----------
const numberingConfig = [
  { reference: 'bullets', levels: [{ level: 0, format: LevelFormat.BULLET, text: '-', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 720, hanging: 360 } }, run: { font: FONT, size: SZ, color: BLACK } } }] },
];
let numInstance = 0;
const numberingRefs = [];
function newNumbering() {
  numInstance++;
  const ref = 'num' + numInstance;
  numberingConfig.push({ reference: ref, levels: [{ level: 0, format: LevelFormat.DECIMAL, text: '%1.', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 720, hanging: 360 } }, run: { font: FONT, size: SZ, color: BLACK } } }] });
  return ref;
}

const spacing = (o) => Object.assign({ line: LINE, lineRule: LineRuleType.AUTO, before: 0, after: 0 }, o || {});
const noBorder = { style: BorderStyle.NONE, size: 0, color: 'FFFFFF' };
const cellBorder = { style: BorderStyle.SINGLE, size: 4, color: BLACK };
const cellBorders = { top: cellBorder, bottom: cellBorder, left: cellBorder, right: cellBorder };

function headingPara(b, first) {
  const lv = { 1: HeadingLevel.HEADING_1, 2: HeadingLevel.HEADING_2, 3: HeadingLevel.HEADING_3, 4: HeadingLevel.HEADING_4 }[b.level];
  const brk = b.level === 1 || (b.level === 2 && /^Anexo \d/.test(b.text));
  return new Paragraph({
    heading: lv, pageBreakBefore: brk && !first,
    alignment: b.level === 1 ? AlignmentType.CENTER : AlignmentType.LEFT,
    keepNext: true, keepLines: true,
    spacing: spacing({ before: b.level === 1 ? 0 : 240, after: 120 }),
    children: [new TextRun(runOpts({ text: b.text, bold: true, italics: b.level >= 3 }))],
  });
}

function tableFrom(rows, avail) {
  const split = (r) => { const s = r.trim().replace(/^\|/, '').replace(/\|$/, ''); return s.split(/(?<!\\)\|/).map(c => c.trim()); };
  const sepIdx = rows.findIndex(r => /^\|\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)*\|?\s*$/.test(r));
  const aligns = [];
  let dataRows = rows;
  if (sepIdx >= 0) {
    split(rows[sepIdx]).forEach((c, k) => { aligns[k] = /^:-+:$/.test(c) ? 'center' : (/-+:$/.test(c) ? 'right' : 'left'); });
    dataRows = rows.filter((_, k) => k !== sepIdx);
  }
  const cells = dataRows.map(split).filter(r => r.some((c, idx) => c !== '' || true));
  const ncol = Math.max(...cells.map(r => r.length));
  cells.forEach(r => { while (r.length < ncol) r.push(''); });
  // anchos
  const margin = 200;
  const minW = new Array(ncol).fill(0), nat = new Array(ncol).fill(0), sum = new Array(ncol).fill(0), cnt = new Array(ncol).fill(0);
  cells.forEach((r, ri) => r.forEach((c, k) => {
    const t = plainText(c); const bold = /^\*\*/.test(c.trim());
    const lw = textW(t, bold);
    minW[k] = Math.max(minW[k], longestWord(t, bold) * 1.04 + margin);
    nat[k] = Math.max(nat[k], Math.min(lw, 3600));
    if (t) { sum[k] += Math.min(lw, 3600); cnt[k]++; }
  }));
  const natural = nat.map((n, k) => 0.55 * n + 0.45 * (cnt[k] ? sum[k] / cnt[k] : 0) + margin);
  const needMin = minW.reduce((a, b) => a + b, 0);
  let widths;
  if (needMin >= avail) { widths = minW.map(w => Math.floor(w * avail / needMin)); }
  else {
    const extra = avail - needMin;
    const gap = natural.map((n, k) => Math.max(0, n - minW[k]));
    const gsum = gap.reduce((a, b) => a + b, 0);
    widths = minW.map((w, k) => Math.floor(w + (gsum > 0 ? extra * gap[k] / gsum : extra / ncol)));
  }
  const diff = avail - widths.reduce((a, b) => a + b, 0);
  widths[widths.length - 1] += diff;
  const headerRow = cells[0].every(c => /^\*\*.*\*\*$/.test(c.trim()) && c.trim() !== '');
  const trs = cells.map((r, ri) => new TableRow({
    cantSplit: true, tableHeader: headerRow && ri === 0,
    children: r.map((c, k) => new TableCell({
      width: { size: widths[k], type: WidthType.DXA }, borders: cellBorders,
      margins: { top: 20, bottom: 20, left: 100, right: 100 }, verticalAlign: VerticalAlign.TOP,
      children: [new Paragraph({
        alignment: ri === 0 && headerRow ? AlignmentType.CENTER : (aligns[k] === 'center' ? AlignmentType.CENTER : AlignmentType.LEFT),
        spacing: spacing(), children: inline(c),
      })],
    })),
  }));
  return { table: new Table({ width: { size: avail, type: WidthType.DXA }, columnWidths: widths, rows: trs }), needMin, ncol };
}

function imagePara(b) {
  const file = path.join(IMG_DIR, b.src);
  const info = imageInfo(file);
  const maxW = 560;
  let w = Math.min(info.w, maxW), h = Math.round(info.h * w / info.w);
  // los fragmentos publicados (jpg) se muestran a su tamaño, sin ampliar
  if (info.type === 'jpg') { w = Math.min(info.w, 520); h = Math.round(info.h * w / info.w); }
  return new Paragraph({
    alignment: AlignmentType.CENTER, keepLines: true, spacing: spacing({ before: 60, after: 120, line: 240 }),
    children: [new ImageRun({ type: info.type, data: info.data, transformation: { width: w, height: h }, altText: { title: path.basename(b.src), description: b.alt || path.basename(b.src), name: path.basename(b.src) } })],
  });
}

// primera pasada: ¿qué tablas no caben en vertical?
function buildBody() {
  const sections = []; // {landscape, children}
  let cur = { landscape: false, children: [] };
  const push = (el) => cur.children.push(el);
  const newSection = (landscape) => { if (cur.children.length) sections.push(cur); cur = { landscape, children: [] }; };
  let firstHeading = true;
  let numRef = null, prevType = null;
  const report = [];
  for (let bi = 0; bi < blocks.length; bi++) {
    const b = blocks[bi];
    if (b.type !== 'num') numRef = null;
    switch (b.type) {
      case 'h': {
        push(headingPara(b, false)); break;
      }
      case 'table': {
        // medir con ancho vertical; si no cabe, sección apaisada
        const t0 = tableFrom(b.rows, TEXT_W);
        if (t0.needMin > TEXT_W) {
          const t1 = tableFrom(b.rows, TEXT_W_LAND);
          report.push(`APAISADA: ${b.rows[0].slice(0, 60)} (mín ${Math.round(t0.needMin)} / ${TEXT_W}; ${t0.ncol} columnas)`);
          if (!cur.landscape) newSection(true);
          push(t1.table);
          push(new Paragraph({ spacing: spacing(), children: [] }));
          // vuelve a vertical antes del siguiente bloque que no sea tabla
          const nx = blocks[bi + 1];
          if (!(nx && nx.type === 'table' && tableFrom(nx.rows, TEXT_W).needMin > TEXT_W)) newSection(false);
        } else {
          if (cur.landscape) newSection(false);
          push(t0.table);
          push(new Paragraph({ spacing: spacing({ after: 120 }), children: [] }));
        }
        break;
      }
      case 'quote': {
        if (cur.landscape) newSection(false);
        push(new Paragraph({
          spacing: spacing({ after: 60 }), indent: { left: 360 },
          border: { left: { style: BorderStyle.SINGLE, size: 12, color: BLACK, space: 8 } },
          children: inline(b.text),
        })); break;
      }
      case 'img': {
        if (cur.landscape) newSection(false);
        push(imagePara(b)); break;
      }
      case 'bullet': {
        if (cur.landscape) newSection(false);
        push(new Paragraph({ numbering: { reference: 'bullets', level: 0 }, spacing: spacing(), children: inline(b.text) })); break;
      }
      case 'num': {
        if (cur.landscape) newSection(false);
        if (!numRef) numRef = newNumbering();
        push(new Paragraph({ numbering: { reference: numRef, level: 0 }, spacing: spacing(), children: inline(b.text) })); break;
      }
      case 'ref': {
        if (cur.landscape) newSection(false);
        push(new Paragraph({ alignment: AlignmentType.LEFT, indent: { left: 567, hanging: 567 }, spacing: spacing({ after: 60 }), children: inline(b.n + '.\t' + b.text) })); break;
      }
      case 'p': {
        if (cur.landscape) newSection(false);
        const t = b.text;
        const isCaption = /^\*\*(Figura|Tabla)\s/.test(t);
        const keepNext = isCaption;
        push(new Paragraph({
          alignment: isCaption ? AlignmentType.CENTER : AlignmentType.JUSTIFIED,
          indent: isCaption ? undefined : { firstLine: 720 },
          keepNext, spacing: spacing({ before: isCaption ? 120 : 0 }),
          tabStops: [{ type: TabStopType.LEFT, position: 567 }],
          children: inline(t),
        })); break;
      }
    }
    prevType = b.type;
  }
  if (cur.children.length) sections.push(cur);
  return { sections, report };
}

// ---------- carátula (se conserva el diseño del DOCX original) ----------
function coverParas() {
  const txt = coverLines.map(l => l.trim()).filter(l => l !== '');
  const title1 = plainText(txt[0]);
  const title2 = plainText(txt[1]);
  const uni = plainText(txt[2]);
  const fac = plainText(txt[3].replace(/!\[\]\([^)]*\)/, ''));
  const alumnos = txt.filter(l => /^- /.test(l)).map(l => plainText(l.slice(2)));
  const docenteLine = txt.find(l => /^\*\*DOCENTE:\*\*/.test(l));
  const docente = plainText(docenteLine.replace(/^\*\*DOCENTE:\*\*\s*/, ''));
  const city = plainText(txt[txt.length - 2]);
  const year = plainText(txt[txt.length - 1]);
  const c = (t, o) => new Paragraph(Object.assign({ alignment: AlignmentType.CENTER, spacing: spacing({ before: 240, after: 240 }) }, o, { children: [new TextRun(runOpts({ text: t, bold: !(o && o.plain) }))] }));
  const logo = imageInfo(path.join(IMG_DIR, 'images/image1.png'));
  const out = [
    c(title1, { spacing: spacing({ before: 240, after: 240, line: 432 }) }),
    c(title2, { spacing: spacing({ before: 240, after: 240, line: 432 }), indent: { left: 600, right: 600 } }),
    c(uni),
    c(fac, { plain: true }),
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: spacing({ before: 120, after: 240, line: 240 }), children: [new ImageRun({ type: 'png', data: logo.data, transformation: { width: 297, height: 211 }, altText: { title: 'Escudo de la Universidad Nacional de Trujillo', description: 'Escudo de la Universidad Nacional de Trujillo', name: 'image1.png' } })] }),
    new Paragraph({ spacing: spacing({ before: 240, after: 120 }), children: [new TextRun(runOpts({ text: 'ALUMNOS:', bold: true }))] }),
    ...alumnos.map(a => new Paragraph({ numbering: { reference: 'bullets', level: 0 }, spacing: spacing(), children: [new TextRun(runOpts({ text: a.trim() }))] })),
    new Paragraph({ spacing: spacing({ before: 120, after: 120 }), children: [new TextRun(runOpts({ text: 'DOCENTE: ', bold: true })), new TextRun(runOpts({ text: docente }))] }),
    c(city, { plain: true, spacing: spacing({ before: 360, after: 0 }) }),
    c(year, { plain: true, spacing: spacing({ before: 0, after: 0 }) }),
  ];
  return out;
}

// ---------- ensamblado ----------
const { sections: bodySections, report } = buildBody();

function hdr() {
  return new Header({ children: [new Paragraph({ spacing: { line: 240 }, children: [new TextRun({ font: FONT, size: 20, color: BLACK, text: HEADER_TXT })] })] });
}
function ftr(width) {
  return new Footer({ children: [new Paragraph({ spacing: { line: 240 }, tabStops: [{ type: TabStopType.RIGHT, position: width }], children: [new TextRun({ font: FONT, size: 20, color: BLACK, text: 'Inteligencia de Negocios' }), new TextRun({ font: FONT, size: 20, color: BLACK, children: ['\t', PageNumber.CURRENT] })] })] });
}
const emptyHdr = () => new Header({ children: [new Paragraph({ children: [] })] });
const emptyFtr = () => new Footer({ children: [new Paragraph({ children: [] })] });

const tocTitle = new Paragraph({ alignment: AlignmentType.CENTER, pageBreakBefore: false, spacing: spacing({ before: 0, after: 240 }), children: [new TextRun(runOpts({ text: 'ÍNDICE', bold: true }))] });
const toc = new TableOfContents('Índice', { hyperlink: true, headingStyleRange: '1-2' });

const docSections = [];
bodySections.forEach((s, idx) => {
  const children = [];
  if (idx === 0) {
    children.push(...coverParas());
    children.push(new Paragraph({ children: [new PageBreak()] }));
    children.push(tocTitle, toc);
  }
  children.push(...s.children);
  const page = s.landscape
    ? { size: { width: PORTRAIT_W, height: PORTRAIT_H, orientation: PageOrientation.LANDSCAPE }, margin: { top: MARGIN, bottom: MARGIN, left: MARGIN, right: MARGIN, header: 720, footer: 720 } }
    : { size: { width: PORTRAIT_W, height: PORTRAIT_H }, margin: { top: MARGIN, bottom: MARGIN, left: MARGIN, right: MARGIN, header: 720, footer: 720 } };
  if (idx === 0) page.pageNumbers = { start: 0 };
  docSections.push({
    properties: { titlePage: idx === 0, page },
    headers: idx === 0 ? { default: hdr(), first: emptyHdr() } : { default: hdr() },
    footers: idx === 0 ? { default: ftr(TEXT_W), first: emptyFtr() } : { default: ftr(s.landscape ? TEXT_W_LAND : TEXT_W) },
    children,
  });
});

const headingStyle = (id, italics) => ({
  id, name: id, basedOn: 'Normal', next: 'Normal', quickFormat: true,
  run: { font: FONT, size: SZ, bold: true, italics: !!italics, color: BLACK },
  paragraph: { spacing: { before: 240, after: 120, line: LINE }, keepNext: true, keepLines: true },
});
const doc = new Document({
  creator: 'Equipo de Inteligencia de Negocios', title: 'Estimulación musical y sensorial personalizada: sistema de inteligencia de negocios',
  styles: {
    default: { document: { run: { font: FONT, size: SZ, color: BLACK }, paragraph: { spacing: { line: LINE, lineRule: LineRuleType.AUTO, before: 0, after: 0 } } } },
    paragraphStyles: [
      Object.assign(headingStyle('Heading1'), { run: { font: FONT, size: SZ, bold: true, color: BLACK }, paragraph: { spacing: { before: 0, after: 120, line: LINE }, keepNext: true, keepLines: true, outlineLevel: 0 } }),
      Object.assign(headingStyle('Heading2'), { paragraph: { spacing: { before: 240, after: 120, line: LINE }, keepNext: true, keepLines: true, outlineLevel: 1 } }),
      Object.assign(headingStyle('Heading3', true), { paragraph: { spacing: { before: 240, after: 120, line: LINE }, keepNext: true, keepLines: true, outlineLevel: 2 } }),
      Object.assign(headingStyle('Heading4', true), { paragraph: { spacing: { before: 240, after: 120, line: LINE }, keepNext: true, keepLines: true, outlineLevel: 3 } }),
      { id: 'TOC1', name: 'toc 1', basedOn: 'Normal', next: 'Normal', run: { font: FONT, size: SZ, color: BLACK, bold: true }, paragraph: { spacing: { before: 60, after: 0, line: LINE }, tabStops: [{ type: TabStopType.RIGHT, position: TEXT_W, leader: 'dot' }] } },
      { id: 'TOC2', name: 'toc 2', basedOn: 'Normal', next: 'Normal', run: { font: FONT, size: SZ, color: BLACK }, paragraph: { spacing: { before: 0, after: 0, line: LINE }, indent: { left: 360 }, tabStops: [{ type: TabStopType.RIGHT, position: TEXT_W, leader: 'dot' }] } },
    ],
  },
  numbering: { config: numberingConfig },
  sections: docSections,
});

Packer.toBuffer(doc).then(buf => {
  fs.writeFileSync(OUT, buf);
  console.log('docx escrito:', OUT, buf.length, 'bytes;', 'secciones:', docSections.length, '; bloques:', blocks.length);
  report.forEach(r => console.log(r));
});
