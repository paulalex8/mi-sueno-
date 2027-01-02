/* Mi gym: dibujo animado de cada ejercicio (figura de lado o de frente) con el músculo que trabaja en rosa.
   Cada ejercicio tiene dos posturas (A = inicio, B = final); la figura va y viene entre ellas.
   Coordenadas en un lienzo de 200 × 140 (viewBox 0 -12 200 140), piso en y = 124. */
(function () {
  'use strict';
  const FIG = {};
  const st = (sh, hp, kn, an) => ({ sh, hp, kn, an });
  /* postura de pie (de lado, viendo a la derecha) */
  const PIE = { sh: [100, 22], hp: [99, 60], kn: [101, 92], an: [100, 124] };
  const BANCA = (x, y, w, h) => ({ r: [x, y, w, h] });

  FIG.hip = { m: ['glu'], props: [BANCA(26, 80, 34, 44)], bar: 'hp', A: { sh: [50, 76], hp: [90, 102], kn: [122, 86], an: [128, 124], el: [72, 96], ha: [88, 96] },
    B: { sh: [49, 74], hp: [88, 70], kn: [122, 78], an: [128, 124], el: [70, 82], ha: [86, 66] } };
  FIG.smsq = { m: ['glu', 'cuad'], props: [{ l: [86, -12, 86, 124] }], bar: 'sh', A: { ...PIE, el: [87, 32], ha: [95, 18] },
    B: { sh: [106, 62], hp: [90, 96], kn: [122, 100], an: [100, 124], el: [94, 74], ha: [104, 58] } };
  FIG.pren = { m: ['glu'], props: [{ p: [[34, 70], [48, 64], [88, 108], [74, 114]] }, { p: [[70, 112], [104, 112], [104, 120], [70, 120]] }], padA: 'an',
    A: { sh: [50, 76], hp: [84, 106], kn: [90, 74], an: [118, 88], el: [70, 100], ha: [84, 112] },
    B: { sh: [50, 76], hp: [84, 106], kn: [106, 84], an: [128, 62], el: [70, 100], ha: [84, 112] } };
  const SENT_F = { hp: [92, 80], hp2: [108, 80], sh: [87, 42], sh2: [113, 42], el: [79, 62], ha: [84, 78], el2: [121, 62], ha2: [116, 78] };
  FIG.abd = { m: ['gmed'], front: 1, props: [BANCA(82, 30, 36, 56)], pads: ['kn', 'kn2'],
    A: { ...SENT_F, kn: [91, 92], an: [91, 120], kn2: [109, 92], an2: [109, 120] }, B: { ...SENT_F, kn: [74, 90], an: [70, 118], kn2: [126, 90], an2: [130, 118] } };
  FIG.adu = { m: ['add'], front: 1, props: FIG.abd.props, pads: ['kn', 'kn2'], A: FIG.abd.B, B: FIG.abd.A };
  FIG.pat = { m: ['glu'], props: [{ r: [150, -12, 10, 136] }], cable: [[150, 118], 'an2'],
    A: { sh: [122, 26], hp: [106, 60], kn: [108, 92], an: [108, 124], kn2: [104, 92], an2: [102, 124], el: [136, 40], ha: [150, 46] },
    B: { sh: [122, 26], hp: [106, 60], kn: [108, 92], an: [108, 124], kn2: [78, 72], an2: [52, 84], el: [136, 40], ha: [150, 46] } };
  FIG.pmr = { m: ['fem', 'glu'], db: ['ha'], A: { ...PIE, el: [99, 44], ha: [99, 66] },
    B: { sh: [120, 52], hp: [84, 60], kn: [98, 93], an: [100, 124], el: [121, 75], ha: [122, 96] } };
  FIG.bulg = { m: ['glu'], props: [BANCA(40, 96, 30, 28)], db: ['ha'],
    A: { sh: [100, 20], hp: [96, 58], kn: [108, 90], an: [118, 124], kn2: [86, 88], an2: [64, 94], el: [101, 42], ha: [101, 64] },
    B: { sh: [104, 44], hp: [92, 80], kn: [122, 94], an: [118, 124], kn2: [80, 108], an2: [64, 94], el: [105, 66], ha: [106, 88] } };
  FIG.curlf = { m: ['fem'], props: [BANCA(40, 82, 112, 8)], padA: 'an',
    A: { sh: [128, 74], hp: [90, 74], kn: [58, 76], an: [26, 76], el: [140, 86], ha: [150, 94] },
    B: { sh: [128, 74], hp: [90, 74], kn: [58, 76], an: [62, 44], el: [140, 86], ha: [150, 94] } };
  FIG.ext = { m: ['cuad'], props: [BANCA(70, 80, 46, 8), BANCA(64, 30, 8, 58)], padA: 'an',
    A: { sh: [84, 40], hp: [90, 78], kn: [122, 78], an: [124, 110], el: [82, 62], ha: [92, 84] },
    B: { sh: [84, 40], hp: [90, 78], kn: [122, 78], an: [154, 72], el: [82, 62], ha: [92, 84] } };
  FIG.zanc = { m: ['glu', 'cuad'], db: ['ha'],
    A: { sh: [100, 20], hp: [100, 58], kn: [108, 90], an: [114, 124], kn2: [94, 90], an2: [88, 124], el: [101, 42], ha: [101, 64] },
    B: { sh: [100, 46], hp: [96, 84], kn: [124, 94], an: [126, 124], kn2: [82, 114], an2: [54, 120], el: [101, 68], ha: [102, 90] } };
  FIG.pant = { m: ['pan'], props: [{ r: [92, 118, 40, 6] }], pads: ['sh'],
    A: { sh: [106, 24], hp: [105, 62], kn: [106, 94], an: [108, 124], el: [94, 30], ha: [100, 20] },
    B: { sh: [106, 14], hp: [105, 52], kn: [106, 84], an: [108, 114], el: [94, 20], ha: [100, 10] } };
  FIG.hiper = { m: ['glu'], props: [{ p: [[30, 118], [76, 82], [82, 90], [38, 124]] }], pads: ['hp'],
    A: { an: [40, 112], kn: [62, 96], hp: [84, 78], sh: [100, 112], el: [96, 96], ha: [102, 104] },
    B: { an: [40, 112], kn: [62, 96], hp: [84, 78], sh: [114, 55], el: [104, 72], ha: [110, 64] } };
  FIG.puente = { m: ['glu'],
    A: { sh: [40, 118], hp: [80, 118], kn: [106, 96], an: [118, 122], kn2: [108, 104], an2: [134, 90], el: [54, 122], ha: [66, 122] },
    B: { sh: [42, 116], hp: [84, 96], kn: [110, 88], an: [118, 122], kn2: [110, 80], an2: [134, 64], el: [54, 122], ha: [66, 122] } };
  const SENT = { sh: [100, 44], hp: [98, 82], kn: [128, 84], an: [130, 120] };
  FIG.jal = { m: ['esp'], props: [BANCA(84, 84, 30, 8)], bar: 'ha', cable: [[108, -12], 'ha'],
    A: { ...SENT, el: [104, 20], ha: [107, -2] }, B: { ...SENT, el: [94, 66], ha: [104, 48] } };
  FIG.remo = { m: ['esp'], props: [BANCA(76, 88, 34, 6), { r: [148, 78, 6, 24] }], cable: [[174, 64], 'ha'],
    A: { sh: [100, 50], hp: [92, 86], kn: [120, 74], an: [146, 90], el: [120, 58], ha: [141, 64] },
    B: { sh: [94, 48], hp: [92, 86], kn: [120, 74], an: [146, 90], el: [74, 58], ha: [94, 66] } };
  FIG.remm = { m: ['esp'], props: [BANCA(58, 82, 92, 8)], db: ['ha'],
    A: { sh: [126, 58], hp: [88, 60], kn: [82, 92], an: [78, 124], kn2: [94, 80], an2: [64, 80], el: [128, 80], ha: [128, 102], el2: [128, 70], ha2: [130, 80] },
    B: { sh: [126, 58], hp: [88, 60], kn: [82, 92], an: [78, 124], kn2: [94, 80], an2: [64, 80], el: [104, 64], ha: [108, 84], el2: [128, 70], ha2: [130, 80] } };
  const SENT_R = { sh: [92, 44], hp: [90, 84], kn: [120, 86], an: [122, 120] };
  FIG.pech = { m: ['pec'], props: [BANCA(76, 28, 8, 60), BANCA(76, 84, 32, 8)], pads: ['ha'],
    A: { ...SENT_R, el: [72, 56], ha: [92, 52] }, B: { ...SENT_R, el: [114, 48], ha: [136, 48] } };
  FIG.phom = { m: ['hom'], props: [BANCA(76, 28, 8, 60), BANCA(76, 84, 32, 8)], db: ['ha'],
    A: { ...SENT_R, el: [96, 60], ha: [100, 38] }, B: { ...SENT_R, el: [97, 21], ha: [99, -1] } };
  FIG.pmil = { ...FIG.phom, db: null, pads: ['ha'] };
  const PIE_F = { hp: [94, 62], hp2: [106, 62], sh: [86, 24], sh2: [114, 24], kn: [93, 94], an: [92, 124], kn2: [107, 94], an2: [108, 124] };
  FIG.elev = { m: ['hom2'], front: 1, db: ['ha', 'ha2'],
    A: { ...PIE_F, el: [82, 46], ha: [80, 68], el2: [118, 46], ha2: [120, 68] }, B: { ...PIE_F, el: [64, 26], ha: [42, 30], el2: [136, 26], ha2: [158, 30] } };
  FIG.face = { m: ['hom'], props: [{ r: [176, -12, 8, 136] }], cable: [[176, 14], 'ha'],
    A: { ...PIE, sh: [98, 24], el: [118, 22], ha: [140, 20] }, B: { ...PIE, sh: [98, 24], el: [78, 18], ha: [96, 8] } };
  FIG.pull = { m: ['esp'], props: [{ r: [172, -12, 8, 136] }], cable: [[172, 0], 'ha'],
    A: { sh: [104, 26], hp: [98, 62], kn: [101, 93], an: [100, 124], el: [124, 14], ha: [144, 4] }, B: { sh: [104, 26], hp: [98, 62], kn: [101, 93], an: [100, 124], el: [108, 50], ha: [112, 72] } };
  FIG.curlb = { m: ['bic'], db: ['ha'], A: { ...PIE, el: [100, 46], ha: [101, 68] }, B: { ...PIE, el: [100, 46], ha: [116, 32] } };
  FIG.tric = { m: ['tri'], cable: [[124, -12], 'ha'], bar: null, A: { ...PIE, el: [97, 46], ha: [116, 36] }, B: { ...PIE, el: [97, 46], ha: [101, 68] } };
  FIG.plank = { m: ['abd'], lento: 1, A: { an: [36, 120], kn: [66, 114], hp: [96, 106], sh: [132, 98], el: [132, 122], ha: [152, 122] },
    B: { an: [36, 120], kn: [66, 114], hp: [96, 105], sh: [132, 98], el: [132, 122], ha: [152, 122] } };
  FIG.dead = { m: ['abd'], A: { sh: [60, 116], hp: [98, 116], kn: [100, 92], an: [124, 92], el: [64, 94], ha: [66, 72], kn2: [100, 92], an2: [124, 92], el2: [64, 94], ha2: [66, 72] },
    B: { sh: [60, 116], hp: [98, 116], kn: [128, 110], an: [158, 114], el: [44, 104], ha: [24, 100], kn2: [100, 92], an2: [124, 92], el2: [64, 94], ha2: [66, 72] } };
  FIG.vac = { m: ['abd'], panza: 1, lento: 1, A: { ...PIE, el: [88, 44], ha: [96, 60] }, B: { ...PIE, el: [88, 44], ha: [96, 60] } };
  FIG.hipm = FIG.hip;
  FIG.jalc = { ...FIG.jal, A: { ...SENT, el: [110, 22], ha: [112, -2] }, B: { ...SENT, el: [98, 68], ha: [113, 52] } };
  FIG.inc = { m: ['pec', 'hom'], props: [{ p: [[62, 42], [70, 38], [96, 86], [88, 90]] }, BANCA(84, 86, 34, 8)], db: ['ha'],
    A: { sh: [80, 50], hp: [96, 82], kn: [126, 86], an: [128, 122], el: [84, 72], ha: [98, 52] },
    B: { sh: [80, 50], hp: [96, 82], kn: [126, 86], an: [128, 122], el: [92, 30], ha: [102, 9] } };
  FIG.paj = { m: ['hom'], db: ['ha'],
    A: { sh: [122, 54], hp: [86, 62], kn: [100, 93], an: [98, 124], el: [123, 76], ha: [124, 98] },
    B: { sh: [122, 54], hp: [86, 62], kn: [100, 93], an: [98, 124], el: [110, 36], ha: [102, 16] } };
  FIG.rodi = { m: ['abd'], piso: 0, props: [BANCA(84, 6, 6, 80), BANCA(96, 48, 30, 6)],
    A: { sh: [100, 26], hp: [100, 64], kn: [101, 96], an: [102, 126], el: [98, 48], ha: [120, 46] },
    B: { sh: [100, 26], hp: [100, 64], kn: [128, 56], an: [132, 86], el: [98, 48], ha: [120, 46] } };
  FIG.cam = { m: ['glu'], props: [{ p: [[30, 126], [170, 106], [170, 112], [30, 132]] }, { l: [160, 108, 152, 40] }, { l: [152, 40, 140, 42] }], rapido: 1,
    A: { sh: [104, 20], hp: [100, 58], kn: [112, 88], an: [118, 116], kn2: [94, 90], an2: [80, 122], el: [94, 40], ha: [100, 58], el2: [110, 40], ha2: [122, 52] },
    B: { sh: [104, 20], hp: [100, 58], kn: [94, 90], an: [80, 122], kn2: [112, 88], an2: [118, 116], el: [110, 40], ha: [122, 52], el2: [94, 40], ha2: [100, 58] } };

  const MUS = { glu: 'glúteo', cuad: 'muslo', fem: 'femoral', gmed: 'glúteo lateral', add: 'entrepierna', pan: 'pantorrilla', esp: 'espalda', pec: 'pecho', hom: 'hombro', hom2: 'hombros', bic: 'bíceps', tri: 'tríceps', abd: 'abdomen' };
  const L = (a, b, t) => a + (b - a) * t;
  const P = (a, b, t) => [L(a[0], b[0], t), L(a[1], b[1], t)];
  const f1 = n => Math.round(n * 10) / 10;
  const sub = (a, b) => [a[0] - b[0], a[1] - b[1]], len = v => Math.hypot(v[0], v[1]) || 1, nor = v => [v[0] / len(v), v[1] / len(v)];
  const ln = (a, b, w, c) => `<line x1="${f1(a[0])}" y1="${f1(a[1])}" x2="${f1(b[0])}" y2="${f1(b[1])}" stroke="${c}" stroke-width="${w}" stroke-linecap="round"/>`;
  const ell = (c, rx, ry, ang, op) => `<ellipse cx="${f1(c[0])}" cy="${f1(c[1])}" rx="${rx}" ry="${ry}" transform="rotate(${f1(ang)} ${f1(c[0])} ${f1(c[1])})" fill="#ff6bd5" opacity="${op}"/>`;
  const deg = v => Math.atan2(v[1], v[0]) * 180 / Math.PI;
  const CB = '#e9e2fb', CD = '#8f7fb8', CP = '#4a3a70', CC = '#b6a8d6';

  function pose(F, t) {
    const o = {};
    for (const k of Object.keys(F.A)) o[k] = P(F.A[k], F.B[k] || F.A[k], t);
    return o;
  }
  function muscle(F, p, pulso) {
    const op = 0.55 + 0.4 * pulso, out = [];
    const mid = (a, b, s) => [L(a[0], b[0], s), L(a[1], b[1], s)];
    const td = nor(sub(p.sh, p.hp)), back = [td[1], -td[0]];   /* lado de la espalda (figura viendo a la derecha) */
    const thd = nor(sub(p.kn, p.hp)), thB = [-thd[1], thd[0]];
    for (const m of F.m) {
      if (m === 'glu') out.push(ell([p.hp[0] + back[0] * 6 + thd[0] * 4, p.hp[1] + back[1] * 6 + thd[1] * 4], 9, 7, deg(thd), op));
      if (m === 'fem') { const c = mid(p.hp, p.kn, 0.5); out.push(ell([c[0] + thB[0] * 4, c[1] + thB[1] * 4], 13, 4.5, deg(thd), op)); }
      if (m === 'cuad') { const c = mid(p.hp, p.kn, 0.5); out.push(ell([c[0] - thB[0] * 4, c[1] - thB[1] * 4], 13, 5, deg(thd), op)); }
      if (m === 'pan') { const sd = nor(sub(p.an, p.kn)), c = mid(p.kn, p.an, 0.35); out.push(ell([c[0] - sd[1] * 4, c[1] + sd[0] * 4], 9, 4.5, deg(sd), op)); }
      if (m === 'esp') { const c = mid(p.hp, p.sh, 0.62); out.push(ell([c[0] + back[0] * 5, c[1] + back[1] * 5], 14, 5, deg(td), op)); }
      if (m === 'pec') { const c = mid(p.hp, p.sh, 0.8); out.push(ell([c[0] - back[0] * 5, c[1] - back[1] * 5], 7, 5, deg(td), op)); }
      if (m === 'abd') { const c = mid(p.hp, p.sh, 0.35); const z = F.panza ? 1 - 0.55 * pulsoPanza : 1; out.push(ell([c[0] - back[0] * (2 + 5 * z), c[1] - back[1] * (2 + 5 * z)], 11, 3 + 3 * z, deg(td), op)); }
      if (m === 'hom') out.push(ell(p.sh, 6.5, 6.5, 0, op));
      if (m === 'hom2') { out.push(ell(p.sh, 6, 6, 0, op)); out.push(ell(p.sh2, 6, 6, 0, op)); }
      if (m === 'bic' || m === 'tri') { const ad = nor(sub(p.el, p.sh)), c = mid(p.sh, p.el, 0.5), s = m === 'bic' ? -1 : 1, n = [-ad[1] * s, ad[0] * s]; out.push(ell([c[0] + n[0] * 3.5, c[1] + n[1] * 3.5], 9, 4, deg(ad), op)); }
      if (m === 'gmed') { out.push(ell([p.hp[0] - 7, p.hp[1] + 2], 5, 8, 0, op)); out.push(ell([p.hp2[0] + 7, p.hp2[1] + 2], 5, 8, 0, op)); }
      if (m === 'add') { for (const [h, k, s] of [[p.hp, p.kn, 1], [p.hp2, p.kn2, -1]]) { const c = mid(h, k, 0.45); const d = nor(sub(k, h)); out.push(ell([c[0] + s * 3, c[1]], 4, 9, deg(d) - 90, op)); } }
    }
    return out.join('');
  }
  let pulsoPanza = 0;
  function dibuja(id, t, pulso) {
    const F = FIG[id]; if (!F) return '';
    const p = pose(F, t), o = [];
    if (F.piso !== 0) o.push(`<line x1="4" y1="124.5" x2="196" y2="124.5" stroke="${CP}" stroke-width="2"/>`);
    for (const pr of F.props || []) {
      if (pr.r) o.push(`<rect x="${pr.r[0]}" y="${pr.r[1]}" width="${pr.r[2]}" height="${pr.r[3]}" rx="3" fill="${CP}"/>`);
      if (pr.p) o.push(`<polygon points="${pr.p.map(x => x.join(',')).join(' ')}" fill="${CP}"/>`);
      if (pr.l) o.push(ln([pr.l[0], pr.l[1]], [pr.l[2], pr.l[3]], 3, CP));
    }
    if (F.cable) o.push(ln(F.cable[0], p[F.cable[1]], 1.5, CC));
    const fr = !!F.front, hpM = fr ? P(p.hp, p.hp2, 0.5) : p.hp, shM = fr ? P(p.sh, p.sh2, 0.5) : p.sh;
    /* lo de atrás, más oscuro */
    const pie = (an, kn) => { const d = nor(sub(an, kn)); return fr ? [an[0], an[1] + 0.1] : [an[0] + d[1] * 8, an[1] - d[0] * 8]; };
    if (p.kn2 && !fr) { o.push(ln(p.hp, p.kn2, 8, CD), ln(p.kn2, p.an2, 7, CD), ln(p.an2, pie(p.an2, p.kn2), 5, CD)); }
    if (p.el2 && !fr) { o.push(ln(p.sh, p.el2, 6.5, CD), ln(p.el2, p.ha2, 5.5, CD)); }
    /* cuerpo */
    if (fr) { o.push(ln(p.hp, p.hp2, 9, CB), ln(p.sh, p.sh2, 8, CB)); }
    o.push(ln(hpM, shM, fr ? 14 : 11, CB));
    const td = nor(sub(shM, hpM)), head = [shM[0] + td[0] * 13, shM[1] + td[1] * 13];
    o.push(`<circle cx="${f1(head[0])}" cy="${f1(head[1])}" r="8.5" fill="${CB}"/>`);
    o.push(ln(p.hp, p.kn, 9, CB), ln(p.kn, p.an, 7.5, CB), ln(p.an, pie(p.an, p.kn), 5.5, CB));
    if (fr) o.push(ln(p.hp2, p.kn2, 9, CB), ln(p.kn2, p.an2, 7.5, CB));
    o.push(ln(p.sh, p.el, 7, CB), ln(p.el, p.ha, 6, CB));
    if (fr) o.push(ln(p.sh2, p.el2, 7, CB), ln(p.el2, p.ha2, 6, CB));
    o.push(muscle(F, p, pulso));
    /* pesas y apoyos */
    for (const j of F.db || []) { const h = p[j]; o.push(`<rect x="${f1(h[0] - 9)}" y="${f1(h[1] - 3)}" width="18" height="6" rx="2" fill="#7b68b0"/><rect x="${f1(h[0] - 10)}" y="${f1(h[1] - 5.5)}" width="5" height="11" rx="2" fill="#a493d6"/><rect x="${f1(h[0] + 5)}" y="${f1(h[1] - 5.5)}" width="5" height="11" rx="2" fill="#a493d6"/>`); }
    if (F.bar) { const b = p[F.bar], off = F.bar === 'sh' ? [-3, -4] : F.bar === 'hp' ? [2, -9] : [0, 0]; o.push(`<circle cx="${f1(b[0] + off[0])}" cy="${f1(b[1] + off[1])}" r="9" fill="none" stroke="#a493d6" stroke-width="4"/><circle cx="${f1(b[0] + off[0])}" cy="${f1(b[1] + off[1])}" r="2.5" fill="#a493d6"/>`); }
    for (const j of F.pads || []) { const h = p[j]; o.push(`<rect x="${f1(h[0] - 5)}" y="${f1(h[1] - 5)}" width="10" height="10" rx="3" fill="#a493d6" opacity=".9"/>`); }
    if (F.padA) { const h = p[F.padA]; o.push(`<circle cx="${f1(h[0])}" cy="${f1(h[1])}" r="6" fill="#a493d6"/>`); }
    return o.join('');
  }
  /* fase: 0 → 1 → 0 con pausas; suave (seno) */
  function fase(F, ms) {
    const dur = F.lento ? 4200 : F.rapido ? 1100 : 2600, x = (ms % dur) / dur;
    const e = s => 0.5 - 0.5 * Math.cos(Math.PI * s);
    return x < 0.42 ? e(x / 0.42) : x < 0.5 ? 1 : x < 0.92 ? 1 - e((x - 0.5) / 0.42) : 0;
  }
  const estado = {};   /* por ejercicio: pausado, arrastrando */
  function cuadro(svg, ms) {
    const id = svg.dataset.fx, F = FIG[id]; if (!F) return;
    const s = estado[id] = estado[id] || { pausa: false, t0: 0, fija: null, base: 0 };
    let t = s.fija != null ? s.fija : s.pausa ? s.base : fase(F, ms - s.t0);
    if (!s.pausa && s.fija == null) s.base = t;
    pulsoPanza = F.panza ? t : 0;
    const pulso = 0.5 + 0.5 * Math.sin(ms / 380);
    svg.querySelector('g').innerHTML = dibuja(id, t, pulso);
    const ic = svg.querySelector('.pp'); if (ic) ic.textContent = s.pausa ? '▶' : '';
  }
  function loop(ms) {
    let oculto = document.hidden; try { const fe = window.frameElement; if (fe && !fe.classList.contains('on')) oculto = true; } catch (e) {}
    if (oculto) { requestAnimationFrame(loop); return; }
    for (const svg of document.querySelectorAll('svg.fig')) {
      const r = svg.getBoundingClientRect(); if (r.bottom < 0 || r.top > innerHeight) continue;
      cuadro(svg, ms);
    }
    requestAnimationFrame(loop);
  }
  /* tocar = pausa / sigue; arrastrar de lado = mover el ejercicio a mano */
  let drag = null;
  document.addEventListener('pointerdown', e => { const svg = e.target.closest && e.target.closest('svg.fig'); if (!svg) return; drag = { svg, x: e.clientX, y: e.clientY, mov: false }; });
  document.addEventListener('pointermove', e => {
    if (!drag) return; const dx = e.clientX - drag.x;
    if (!drag.mov && Math.abs(dx) > 8 && Math.abs(dx) > Math.abs(e.clientY - drag.y)) drag.mov = true;
    if (drag.mov) { const r = drag.svg.getBoundingClientRect(), s = estado[drag.svg.dataset.fx] || (estado[drag.svg.dataset.fx] = {}); s.fija = Math.min(1, Math.max(0, (e.clientX - r.left) / r.width)); e.preventDefault(); }
  }, { passive: false });
  const suelta = e => {
    if (!drag) return; const id = drag.svg.dataset.fx, s = estado[id] || (estado[id] = {});
    if (drag.mov) { s.base = s.fija; s.fija = null; s.pausa = true; }
    else { s.pausa = !s.pausa; if (!s.pausa) { const F = FIG[id], dur = F.lento ? 4200 : F.rapido ? 1100 : 2600; s.t0 = performance.now() - (s.base || 0) * 0.42 * dur; } }
    drag = null;
  };
  document.addEventListener('pointerup', suelta); document.addEventListener('pointercancel', () => { if (drag && estado[drag.svg.dataset.fx]) estado[drag.svg.dataset.fx].fija = null; drag = null; });
  window.FIGURAS = {
    tiene: id => !!FIG[id],
    musculo: id => FIG[id] ? FIG[id].m.map(m => MUS[m]).filter((x, i, a) => a.indexOf(x) === i).join(' y ') : '',
    svg: id => FIG[id] ? `<svg class="fig" data-fx="${id}" viewBox="0 -12 200 140" role="img" aria-label="Cómo se hace"><g>${dibuja(id, 0, 1)}</g><text class="pp" x="188" y="0" text-anchor="end" font-size="14" fill="#b6a8d6"></text></svg>` : '',
    dibuja, fase, FIG
  };
  if (typeof requestAnimationFrame === 'function') requestAnimationFrame(loop);
})();
