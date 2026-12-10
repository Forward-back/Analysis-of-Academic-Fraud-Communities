(function () {
  "use strict";

  const D = window.REPORT_DATA || {};
  const FIG = window.FIGURES || {};
  const DASH = window.DASH_STATES || {};
  const SECTION_TO_DASH = window.SECTION_TO_DASH || {};
  const CONCLUSION_DASH = {
    chapter: "结论", role: "收束",
    title: "两条发现，一条规矩，三个动作",
    question: "撤稿如何到达？",
    answer: "2023 峰值由出版社批次化处理驱动；跨年重复合作不是撤稿特异信号；批次结构不能事前预警或分诊。",
    boundary: "这些结论不指向个人或机构的责任判定，而指向治理资源的投入方向。",
    verdict: "结论", tone: "neutral",
    denom: "24,974 篇 · 10,028 篇峰值 · 8.13× / 170.73×",
    metrics: [
      { v: "10,028", l: "2023 撤稿论文" },
      { v: "8.13×", l: "撤稿网络 / 零模型" }
    ],
    evidence: ["E01", "E02", "E11"],
    source: "报告 §11"
  };
  const $ = (s, r) => (r || document).querySelector(s);
  const $$ = (s, r) => Array.from((r || document).querySelectorAll(s));
  const reduced = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const NS = "http://www.w3.org/2000/svg";

  function svg(tag, attrs) {
    const el = document.createElementNS(NS, tag);
    Object.entries(attrs || {}).forEach(([k, v]) => el.setAttribute(k, v));
    return el;
  }
  function fmt(n) {
    return Number(n).toLocaleString("en-US");
  }

  /* ---------------- cover ---------------- */
  const cover = $("#cover");
  const quoteScenes = [];

  function escapeHtml(value) {
    return String(value).replace(/[&<>"']/g, ch => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[ch]));
  }

  class QuoteScene {
    constructor(stage, quotes, options) {
      this.stage = stage;
      this.quotes = quotes || [];
      this.options = Object.assign({ count: 12, xMin: 0.04, xMax: 0.96, yMin: 0.06, yMax: 0.92, avoid: false, baseOpacity: 0.9 }, options || {});
      this.leaves = [];
      this.raf = 0;
      this.running = false;
      this.build();
    }
    build() {
      this.stage.innerHTML = "";
      this.leaves = [];
      const count = window.innerWidth < 820 ? Math.min(7, this.options.count) : this.options.count;
      const source = this.options.layout === "grid" ? this.quotes.slice(0, count) : this.quotes.slice().sort(() => Math.random() - 0.5).slice(0, count);
      source.forEach((quote, index) => {
        const el = document.createElement("div");
        el.className = "leaf";
        el.textContent = quote;
        el.addEventListener("click", () => openQuote(quote));
        this.stage.appendChild(el);
        const rect = el.getBoundingClientRect();
        const width = Math.max(rect.width, 80);
        const height = Math.max(rect.height, 24);
        const state = {
          el, width, height,
          x: 0, y: 0,
          vy: 0.18 + Math.random() * 0.28,
          sway: 0.15 + Math.random() * 0.35,
          phase: Math.random() * Math.PI * 2,
          rot: -12 + Math.random() * 24,
          vr: -0.006 + Math.random() * 0.012,
          hover: false,
          baseOpacity: this.options.baseOpacity * (0.65 + Math.random() * 0.25)
        };
        el.addEventListener("mouseenter", () => { state.hover = true; el.style.zIndex = 6; });
        el.addEventListener("mouseleave", () => { state.hover = false; el.style.zIndex = ""; });
        this.leaves.push(state);
      });
      this.resize(true);
    }
    resize(initial) {
      const w = this.stage.clientWidth || 1;
      const h = this.stage.clientHeight || 1;
      if (this.options.layout === "grid") { this.layoutGrid(w, h); return; }
      this.leaves.forEach(p => {
        if (initial || p.x > w || p.y > h) {
          const pos = this.pickPosition(p, w, h, initial);
          p.x = pos.x;
          p.y = pos.y;
        }
        p.x = Math.max(4, Math.min(w - p.width - 4, p.x));
      });
      if (reduced) this.drawStatic();
    }
    layoutGrid(w, h) {
      const n = this.leaves.length || 1;
      const cols = w < 520 ? 1 : w < 740 ? 2 : 3;
      const gapX = 26;
      const gapY = 22;
      const cellW = Math.max(120, (w - gapX * (cols - 1)) / cols);
      const rows = Math.ceil(n / cols);
      const cellH = Math.max(90, (h - gapY * (rows - 1)) / rows);
      this.leaves.forEach((p, i) => {
        const col = i % cols;
        const row = Math.floor(i / cols);
        p.x = col * (cellW + gapX);
        p.y = row * (cellH + gapY);
        p.rot = 0;
        p.el.style.width = cellW + "px";
        p.el.style.maxWidth = cellW + "px";
        p.el.style.opacity = "1";
        p.el.style.transform = `translate3d(${p.x}px, ${p.y}px, 0)`;
      });
    }
    pickPosition(p, w, h, initial) {
      const xMin = w * this.options.xMin;
      const xMax = Math.max(xMin + 1, w * this.options.xMax - p.width);
      const yMin = h * this.options.yMin;
      const yMax = Math.max(yMin + 1, h * this.options.yMax - p.height);
      const random = () => ({
        x: xMin + Math.random() * (xMax - xMin),
        y: initial ? yMin + Math.random() * (yMax - yMin) : -p.height - Math.random() * 60
      });
      let pos = random();
      if (!this.options.avoid) return pos;
      const pad = 14;
      for (let attempt = 0; attempt < 50; attempt++) {
        const blocked = this.leaves.some(q => q !== p &&
          pos.x < q.x + q.width + pad && pos.x + p.width + pad > q.x &&
          pos.y < q.y + q.height + pad && pos.y + p.height + pad > q.y);
        if (!blocked) break;
        pos = random();
      }
      return pos;
    }
    drawStatic() {
      this.leaves.forEach((p, i) => {
        p.el.style.opacity = String(p.baseOpacity);
        p.el.style.transform = `translate3d(${p.x}px, ${p.y}px, 0) rotate(${p.rot}deg)`;
      });
    }
    step(ts) {
      if (!this.running) return;
      const h = this.stage.clientHeight || 1;
      const w = this.stage.clientWidth || 1;
      const t = ts / 1000;
      this.leaves.forEach(p => {
        if (!p.hover) {
          p.y += p.vy;
          p.x += Math.sin(t * 0.8 + p.phase) * p.sway;
          p.rot += p.vr;
        }
        if (p.y > h + p.height + 20) {
          p.y = -p.height - 20;
          p.x = w * (this.options.xMin + Math.random() * (this.options.xMax - this.options.xMin));
          p.rot = -12 + Math.random() * 24;
        }
        if (p.x < 2) p.x = 2;
        if (p.x > w - p.width - 2) p.x = w - p.width - 2;
        const scale = p.hover ? 1.06 : 1;
        p.el.style.opacity = String(p.hover ? 1 : p.baseOpacity);
        p.el.style.transform = `translate3d(${p.x}px, ${p.y}px, 0) rotate(${p.rot}deg) scale(${scale})`;
      });
      this.raf = requestAnimationFrame(this.step.bind(this));
    }
    start() {
      if (this.options.layout === "grid") { this.drawStatic(); return; }
      if (reduced) { this.drawStatic(); return; }
      if (this.running) return;
      this.running = true;
      this.raf = requestAnimationFrame(this.step.bind(this));
    }
    stop() {
      this.running = false;
      if (this.raf) cancelAnimationFrame(this.raf);
      this.raf = 0;
    }
  }

  function openQuote(quote) {
    openDrill("", escapeHtml(quote), "");
  }

  function initLeafScenes() {
    const coverStage = $("#cover-leaves");
    const codaStage = $("#coda-leaves");
    if (coverStage && window.QUOTES) {
      quoteScenes.push(new QuoteScene(coverStage, window.QUOTES.cover, {
        count: 13, xMin: 0.02, xMax: 0.92, baseOpacity: 0.85, mode: "cover"
      }));
    }
    if (codaStage && window.QUOTES) {
      quoteScenes.push(new QuoteScene(codaStage, window.QUOTES.coda, {
        count: 8, layout: "grid", baseOpacity: 1, mode: "coda"
      }));
    }
    quoteScenes.forEach(scene => {
      scene.resize(true);
      scene.start();
    });
  }

  /* ---------------- dashboard canvas ---------------- */
  const dashRail = $("#dash-rail");
  const dashCanvas = $("#dash-canvas");
  let dashCtx = null, dashW = 0, dashH = 0, dashRaf = 0, dashT = 0;
  let dashStateKey = "summary";
  let dashNodes = [];
  const dashPalette = { summary: "#1f6f78", methods: "#7b4f8a", event: "#7b4f8a", network: "#1f6f78", batch: "#A7C0DF", within: "#DCA7EB", paper: "#DCA7EB", coda: "#7b4f8a", extra: "#A0D0D0", limits: "#DCA7EB", close: "#1f6f78", data: "#1f6f78", appendix: "#1f6f78", credits: "#7b4f8a" };

  function resetDash() {
    if (!dashCanvas) return;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    dashW = dashCanvas.clientWidth;
    dashH = dashCanvas.clientHeight;
    dashCanvas.width = Math.round(dashW * dpr);
    dashCanvas.height = Math.round(dashH * dpr);
    dashCtx = dashCanvas.getContext("2d");
    dashCtx.setTransform(dpr, 0, 0, dpr, 0, 0);
    dashNodes = Array.from({ length: 110 }, (_, i) => {
      const col = i % 11;
      const row = Math.floor(i / 11);
      return {
        x: 22 + col * ((dashW - 44) / 10) + Math.sin(i * 1.7) * 7,
        y: 170 + row * ((dashH - 330) / 9) + Math.cos(i * 2.3) * 9,
        r: 0.8 + (i % 5) * 0.22,
        ph: i * 0.63
      };
    });
  }
  function drawDash(ts) {
    if (!dashCtx) return;
    dashT = ts || 0;
    const ctx = dashCtx;
    ctx.clearRect(0, 0, dashW, dashH);
    const accent = dashPalette[dashStateKey] || "#1f6f78";
    const t = reduced ? 0 : dashT / 1000;
    ctx.lineWidth = 0.5;
    for (let i = 0; i < dashNodes.length; i++) {
      const a = dashNodes[i];
      for (let j = i + 1; j < dashNodes.length; j++) {
        const b = dashNodes[j];
        const d = Math.hypot(a.x - b.x, a.y - b.y);
        if (d < 58) {
          ctx.strokeStyle = "rgba(31,111,120," + (0.028 * (1 - d / 58)).toFixed(3) + ")";
          ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
        }
      }
      ctx.beginPath();
      ctx.fillStyle = accent + "3d";
      ctx.arc(a.x, a.y + Math.sin(t * 0.6 + a.ph) * 1.6, a.r, 0, Math.PI * 2);
      ctx.fill();
    }
  }
  function loopDash(ts) {
    if (!dashCtx || !dashRail || !dashRail.classList.contains("on")) { dashRaf = 0; return; }
    drawDash(ts);
    if (!reduced) dashRaf = requestAnimationFrame(loopDash);
  }
  function startDash() {
    if (!dashCtx) return;
    if (reduced) { drawDash(0); return; }
    if (!dashRaf) dashRaf = requestAnimationFrame(loopDash);
  }

  /* ---------------- dashboard HTML ---------------- */
  const MOD = window.MODULE_DATA || {};
  const DASH_FONT = "Menlo, Consolas, monospace";
  const DASH_C = {
    ink: "#0d1f2a", inkMd: "#435666", inkLo: "#5f7080",
    line: "#dbe2e8", lineLo: "#edf1f5",
    accent: "#1f6f78", accent2: "#7b4f8a", neg: "#b0445a",
    blue: "#A7C0DF", pink: "#DCA7EB", mint: "#A0D0D0"
  };

  function dashText(x, y, text, size, fill, anchor, family) {
    return `<text x="${x}" y="${y}" text-anchor="${anchor || "start"}" font-size="${(size * 1.22).toFixed(1)}" fill="${fill}" font-family="${family || DASH_FONT}">${escapeHtml(text)}</text>`;
  }

  function dashSvg(w, h, label, body) {
    return `<svg viewBox="0 0 ${w} ${h}" role="img" aria-label="${escapeHtml(label)}">${body}</svg>`;
  }

  function anchorTrend(a) {
    const rows = (a.series === "yearTotals" ? (D.yearTotals || []).map(row => ({ m: String(row.y), p: row.p })) : (D.monthly2023 || [])).slice();
    if (rows.length < 2) return "";
    const W = 400, H = 380, L = 8, R = 8, T = 26, B = 44;
    const vals = rows.map(row => Number(row.p));
    const max = Math.max(...vals) * 1.12 || 1;
    const base = H - B;
    const X = i => L + (i / (rows.length - 1)) * (W - L - R);
    const Y = v => base - (v / max) * (H - T - B);
    let body = "";
    [0, 0.5, 1].forEach(k => {
      const y = Y(max * k);
      body += `<line x1="${L}" y1="${y.toFixed(1)}" x2="${W - R}" y2="${y.toFixed(1)}" stroke="${DASH_C.lineLo}" stroke-width="1"/>`;
    });
    const step = 6;
    for (let x = L; x <= W - R + 0.01; x += step) {
      const t = (x - L) / (W - L - R) * (rows.length - 1);
      const i0 = Math.floor(t);
      const i1 = Math.min(rows.length - 1, i0 + 1);
      const k = t - i0;
      const v = vals[i0] + (vals[i1] - vals[i0]) * k;
      const y = Y(v);
      for (let gy = base; gy >= y - 0.01; gy -= step) {
        body += `<circle cx="${x.toFixed(1)}" cy="${gy.toFixed(1)}" r="1.05" fill="${DASH_C.accent}" opacity=".34"/>`;
      }
    }
    const path = vals.map((v, i) => `${i ? "L" : "M"}${X(i).toFixed(1)} ${Y(v).toFixed(1)}`).join("");
    body += `<path d="${path}" fill="none" stroke="${DASH_C.ink}" stroke-width="1.35" stroke-dasharray="3.5 2.5" stroke-linejoin="round"/>`;
    const peakIndex = vals.indexOf(Math.max(...vals));
    const px = X(peakIndex), py = Y(vals[peakIndex]);
    body += `<circle cx="${px.toFixed(1)}" cy="${py.toFixed(1)}" r="3.2" fill="${DASH_C.accent}" stroke="#fff" stroke-width="1.3"/>`;
    body += dashText(px > W - 90 ? px - 7 : px + 7, py - 8, `${rows[peakIndex].m} ${fmt(vals[peakIndex])}`, 9, DASH_C.inkMd, px > W - 90 ? "end" : "start");
    [0, Math.floor((rows.length - 1) / 2), rows.length - 1].forEach((i, idx) => {
      const anchor = idx === 0 ? "start" : idx === 2 ? "end" : "middle";
      body += dashText(X(i), H - 12, rows[i].m, 9, DASH_C.inkLo, anchor);
    });
    return dashSvg(W, H, a.title + "迷你图", body);
  }

  function anchorBars(a) {
    const items = (a.items || []).slice();
    if (!items.length) return "";
    const W = 400, L = 82, R = 122, T = 14;
    const H = 400;
    const rowH = (H - T - 12) / items.length;
    const max = Math.max(...items.map(item => Math.max(0, Number(item.value) || 0))) || 1;
    let body = "";
    items.forEach((item, i) => {
      const y = T + (i + 0.5) * rowH;
      const value = Math.max(0, Number(item.value) || 0);
      const barW = Math.max(2, value / max * (W - L - R));
      body += `<line x1="${L}" y1="${y + 28}" x2="${W - R}" y2="${y + 28}" stroke="${DASH_C.lineLo}" stroke-width="1"/>`;
      body += `<rect x="${L}" y="${y + 12}" width="${(W - L - R).toFixed(1)}" height="16" fill="${DASH_C.lineLo}"/>`;
      body += `<rect x="${L}" y="${y + 12}" width="${barW.toFixed(1)}" height="16" fill="${i === 0 ? DASH_C.accent : i === 1 ? DASH_C.accent2 : DASH_C.mint}" opacity=".72"/>`;
      body += dashText(L - 8, y + 27, item.label, 10.5, DASH_C.ink, "end", "Noto Serif CJK SC, Songti SC, serif");
      body += dashText(W - 4, y + 27, item.display || fmt(value), 9.5, DASH_C.inkMd, "end");
    });
    return dashSvg(W, H, a.title + "条形图", body);
  }

  function anchorFunnel(a) {
    return anchorBars(a);
  }

  function anchorCI(a) {
    const items = (a.items || []).slice();
    if (!items.length) return "";
    const W = 400, H = 360, L = 92, R = 66, T = 34;
    const lo = Math.min(0, ...items.map(item => Number(item.lo)));
    const hi = Math.max(0, ...items.map(item => Number(item.hi)));
    const pad = (hi - lo) * 0.15 || 1;
    const min = lo - pad, max = hi + pad;
    const X = v => L + (v - min) / (max - min) * (W - L - R);
    let body = "";
    [0].concat(items.map(item => item.est)).forEach(v => {
      body += `<line x1="${X(v).toFixed(1)}" y1="${T - 6}" x2="${X(v).toFixed(1)}" y2="${H - 28}" stroke="${v === 0 ? DASH_C.inkLo : DASH_C.lineLo}" stroke-width="${v === 0 ? 1 : 0.8}" stroke-dasharray="${v === 0 ? "0" : "3 3"}"/>`;
    });
    items.forEach((item, i) => {
      const y = T + 44 + i * ((H - T - 100) / Math.max(1, items.length - 1));
      body += dashText(L - 8, y + 4, item.label, 10.5, DASH_C.ink, "end", "Noto Serif CJK SC, Songti SC, serif");
      body += `<line x1="${X(item.lo).toFixed(1)}" y1="${y}" x2="${X(item.hi).toFixed(1)}" y2="${y}" stroke="${item.color || DASH_C.accent}" stroke-width="2" opacity=".7"/>`;
      body += `<circle cx="${X(item.est).toFixed(1)}" cy="${y}" r="3.6" fill="${item.color || DASH_C.accent}" stroke="#fff" stroke-width="1.2"/>`;
      body += dashText(W - 4, y + 4, `${item.est > 0 ? "+" : ""}${Number(item.est).toFixed(1)}`, 9.5, DASH_C.inkMd, "end");
    });
    const zero = dashText(X(0), H - 8, "0", 9, DASH_C.inkLo, "middle");
    body += zero;
    return dashSvg(W, H, a.title + "区间图", body);
  }

  function anchorNetwork(a) {
    const n = D.network || { raw: [8.13, 170.73], per1000: [15.71, 16.25] };
    const raw = n.raw || [8.13, 170.73];
    const norm = n.per1000 || [15.71, 16.25];
    const W = 400, H = 380;
    const L = 92, R = 58;
    let body = "";
    body += dashText(L, 16, "观察 / 零模型（对数）", 9.5, DASH_C.inkLo);
    const rawMin = 1, rawMax = 220;
    const RX = v => L + Math.log10(Math.max(1, v)) / Math.log10(rawMax) * (W - L - R);
    [1, 10, 100].forEach(v => {
      body += `<line x1="${RX(v).toFixed(1)}" y1="26" x2="${RX(v).toFixed(1)}" y2="146" stroke="${DASH_C.lineLo}" stroke-width="1"/>`;
      body += dashText(RX(v), 160, fmt(v) + "×", 8.5, DASH_C.inkLo, "middle");
    });
    ["撤稿网络", "非撤稿对照"].forEach((label, i) => {
      const y = 58 + i * 42;
      const v = Number(raw[i]);
      body += dashText(L - 8, y + 3, label, 10, DASH_C.ink, "end", "Noto Serif CJK SC, Songti SC, serif");
      body += `<line x1="${RX(1).toFixed(1)}" y1="${y}" x2="${RX(v).toFixed(1)}" y2="${y}" stroke="${DASH_C.line}" stroke-width="1.2"/>`;
      body += `<circle cx="${RX(v).toFixed(1)}" cy="${y}" r="3.8" fill="${i === 0 ? DASH_C.accent : DASH_C.blue}" stroke="${DASH_C.ink}" stroke-width=".45"/>`;
      body += dashText(RX(v) + 7, y - 7, v.toFixed(2) + "×", 9.5, DASH_C.inkMd, "start");
    });
    body += dashText(L, 214, "每千作者对超额", 9.5, DASH_C.inkLo);
    const NX = v => L + Math.max(0, Number(v)) / 20 * (W - L - R);
    [0, 5, 10, 15, 20].forEach(v => {
      body += `<line x1="${NX(v).toFixed(1)}" y1="226" x2="${NX(v).toFixed(1)}" y2="340" stroke="${DASH_C.lineLo}" stroke-width="1"/>`;
      body += dashText(NX(v), 356, fmt(v), 8.5, DASH_C.inkLo, "middle");
    });
    ["撤稿网络", "非撤稿对照"].forEach((label, i) => {
      const y = 246 + i * 38;
      const v = Number(norm[i]);
      body += dashText(L - 8, y + 3, label, 10, DASH_C.ink, "end", "Noto Serif CJK SC, Songti SC, serif");
      body += `<line x1="${NX(0).toFixed(1)}" y1="${y}" x2="${NX(v).toFixed(1)}" y2="${y}" stroke="${DASH_C.line}" stroke-width="1.2"/>`;
      body += `<circle cx="${NX(v).toFixed(1)}" cy="${y}" r="3.8" fill="${i === 0 ? DASH_C.accent : DASH_C.blue}" stroke="${DASH_C.ink}" stroke-width=".45"/>`;
      body += dashText(NX(v) + 7, y - 7, v.toFixed(2), 9.5, DASH_C.inkMd, "start");
    });
    return dashSvg(W, H, a.title + "对比图", body);
  }

  function anchorLayers(a) {
    let items = a.items || [];
    if (a.source === "decisions") {
      items = (MOD.decisions || []).map(item => ({
        label: item.id, value: item.verdict,
        note: item.level === "main" ? "主" : item.level === "secondary" ? "次" : "边界"
      }));
    } else if (a.source === "triggers") {
      items = (MOD.triggers || []).map(item => ({
        label: item.id, value: item.current,
        note: item.status === "watch" ? "关注" : "正常"
      }));
    }
    items = items.slice(0, 6);
    if (!items.length) return "";
    return `<div class="da-layers${items.length <= 3 ? " few" : ""}">` + items.map((item, i) =>
      `<div class="da-layer">` +
      `<span class="dl-no">${String(i + 1).padStart(2, "0")}</span>` +
      `<span class="dl-label">${escapeHtml(item.label)}</span>` +
      `<span class="dl-value">${escapeHtml(item.value)}</span>` +
      `<span class="dl-note">${escapeHtml(item.note || "")}</span>` +
      `</div>`
    ).join("") + `</div>`;
  }

  function anchorGridItems(a) {
    if (a.source === "decisions") {
      return ((MOD.decisions || []).slice(0, 6).map(item => ({
        label: item.id, value: item.verdict,
        note: item.level === "main" ? "主" : item.level === "secondary" ? "次" : "边界",
        tone: item.verdict === "支持" ? "pos" : item.verdict === "负结果成立" ? "neg" : "on"
      })));
    }
    if (a.source === "triggers") {
      return ((MOD.triggers || []).slice(0, 6).map(item => ({
        label: item.id, value: item.current,
        note: item.status === "watch" ? "关注" : "正常",
        tone: item.status === "watch" ? "on" : "pos"
      })));
    }
    if (a.source === "evidence") {
      return ((MOD.evidence || []).slice(0, 16).map(item => ({
        label: item.id, value: item.label, note: "", tone: "on"
      })));
    }
    return (a.items || []).slice();
  }

  function anchorGrid(a) {
    const items = anchorGridItems(a);
    if (!items.length) return "";
    const cols = a.cols || 3;
    const rows = Math.ceil(items.length / cols);
    const gap = 3;
    const W = 400;
    const cellW = (W - gap * (cols - 1)) / cols;
    const cellH = items.length > 8 ? (cols >= 4 ? 84 : 62) : 150;
    const H = rows * cellH + (rows - 1) * gap;
    let body = "";
    items.forEach((item, i) => {
      const col = i % cols;
      const row = Math.floor(i / cols);
      const x = col * (cellW + gap);
      const y = row * (cellH + gap);
      const fill = item.tone === "pos" ? "rgba(31,111,120,.1)" : item.tone === "neg" ? "rgba(176,68,90,.1)" : "rgba(123,79,138,.1)";
      body += `<rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${cellW.toFixed(1)}" height="${cellH}" rx="2" fill="${fill}" stroke="${DASH_C.lineLo}" stroke-width="1"/>`;
      body += dashText(x + 6, y + (items.length > 8 ? 14 : 18), item.label, 9, DASH_C.inkMd, "start", "Noto Serif CJK SC, Songti SC, serif");
      if (item.value) {
        const maxChars = items.length > 8 ? 9 : 12;
        const first = item.value.length > maxChars ? item.value.slice(0, maxChars) : item.value;
        const rest = item.value.length > maxChars ? item.value.slice(maxChars) : "";
        body += dashText(x + 6, y + (items.length > 8 ? 34 : 42), first, items.length > 8 ? 9 : 10, DASH_C.ink, "start", "Noto Serif CJK SC, Songti SC, serif");
        if (rest) body += dashText(x + 6, y + (items.length > 8 ? 46 : 56), rest.slice(0, maxChars), items.length > 8 ? 9 : 10, DASH_C.ink, "start", "Noto Serif CJK SC, Songti SC, serif");
      }
    });
    return dashSvg(W, H, a.title + "矩阵", body);
  }

  function anchorPaperGrid(a) {
    const effects = ((MOD.paperLayer || {}).effects || []);
    if (effects.length !== 12) return "";
    const outcomes = ["跨层级", "跨省", "国际", "正距离"];
    const families = ["出版流程", "图像完整性", "剽窃/署名"];
    const W = 400, H = 400, left = 68, top = 44;
    const cellW = (W - left - 4) / 4;
    const cellH = 100;
    let body = "";
    outcomes.forEach((label, i) => {
      body += dashText(left + i * cellW + cellW / 2, 14, label, 9, DASH_C.inkLo, "middle", "Noto Serif CJK SC, Songti SC, serif");
    });
    families.forEach((family, row) => {
      body += dashText(left - 8, top + row * cellH + 27, family, 9.5, DASH_C.ink, "end", "Noto Serif CJK SC, Songti SC, serif");
      outcomes.forEach((outcome, col) => {
        const item = effects.find(effect => effect.familyLabel === family && effect.outcomeLabel.indexOf(outcome.slice(0, 2)) >= 0) || effects[row * 4 + col];
        const x = left + col * cellW;
        const y = top + row * cellH;
        const fill = item.or > 1 ? "rgba(123,79,138,.16)" : "rgba(31,111,120,.13)";
        body += `<rect x="${x.toFixed(1)}" y="${y}" width="${(cellW - 4).toFixed(1)}" height="${cellH - 4}" rx="2" fill="${fill}" stroke="${DASH_C.lineLo}" stroke-width="1"/>`;
        body += dashText(x + (cellW - 4) / 2, y + cellH / 2 - 2, Number(item.or).toFixed(2), 12, DASH_C.ink, "middle");
        body += dashText(x + (cellW - 4) / 2, y + cellH / 2 + 14, item.lo.toFixed(2) + "–" + item.hi.toFixed(2), 8, DASH_C.inkLo, "middle");
      });
    });
    return dashSvg(W, H, a.title + "矩阵", body);
  }

  function renderAnchor(st) {
    const a = st.anchor;
    if (!a) return "";
    let body = "";
    if (a.kind === "layers") body = anchorLayers(a);
    else if (a.kind === "trend") body = anchorTrend(a);
    else if (a.kind === "ci") body = anchorCI(a);
    else if (a.kind === "network") body = anchorNetwork(a);
    else if (a.kind === "grid" && a.source === "paper_effects") body = anchorPaperGrid(a);
    else if (a.kind === "grid") body = anchorGrid(a);
    else if (a.kind === "funnel") body = anchorFunnel(a);
    else body = anchorBars(a);
    return `<div class="dash-anchor">
      <div class="da-head"><span>${escapeHtml(a.title || "")}</span><span>${escapeHtml(a.unit || "")}</span></div>
      <div class="da-body">${body}</div>
      <div class="da-big"><span class="v">${escapeHtml(a.big || "")}</span><span class="c">${escapeHtml(a.bigLabel || "")}</span></div>
      ${a.read ? `<div class="da-read">${escapeHtml(a.read)}</div>` : ""}
    </div>`;
  }

  function renderMetrics(st) {
    const metrics = (st.metrics || []).slice(0, 4);
    if (!metrics.length) return "";
    return `<div class="dash-metrics" role="list">` + metrics.map(item =>
      `<div class="dash-metric" role="listitem"><span class="v">${escapeHtml(item.v)}</span><span class="l">${escapeHtml(item.l)}</span></div>`
    ).join("") + `</div>`;
  }

  function renderGlyphs(st) {
    const glyphs = (st.glyphs || []).slice(0, 8);
    if (!glyphs.length) return "";
    const toneClass = tone => ["pos", "neg", "on", "muted"].includes(tone) ? tone : "on";
    return `<div class="dash-glyphs" role="list" aria-label="本节符号">` + glyphs.map(item =>
      `<span class="dg-item ${toneClass(item.tone)}" role="listitem"><span class="dg-sym">${escapeHtml(item.sym)}</span><span class="dg-label">${escapeHtml(item.label)}</span></span>`
    ).join("") + `</div>`;
  }

  function renderQA(st) {
    if (!st.question && !st.answer) return "";
    return `<div class="dash-qa">
      ${st.question ? `<p class="dq-q"><span>Q</span>${escapeHtml(st.question)}</p>` : ""}
      ${st.answer ? `<p class="dq-a"><span>A</span>${escapeHtml(st.answer)}</p>` : ""}
    </div>`;
  }

  /* ---------------- section-specific right rail ---------------- */
  const RAIL_ORDER = ["sec-summary", "sec-data", "sec-methods", "sec-event", "sec-batch", "sec-network", "sec-paper", "sec-within", "sec-judgment", "sec-close", "sec-conclusion", "sec-coda", "sec-extra", "sec-appendix", "sec-credits"];
  const RAIL = {
    "sec-summary": {
      no: "§1", role: "阅读地图", kind: "map",
      stage: "问题",
      title: "四条证据，四组判断",
      intro: "先看分母，再看区间；四条证据不能相加，只能互相印证。",
      items: [
        { no: "01", label: "2023 治理事件", q: "峰值由谁、以什么节奏发出", href: "#sec-event" },
        { no: "02", label: "原因标签", q: "哪一类失效、在哪个环节", href: "#sec-batch" },
        { no: "03", label: "非撤稿对照网络", q: "网络能否独立给出信号", href: "#sec-network" },
        { no: "04", label: "同社同日批次", q: "社内还剩多少条件关联", href: "#sec-within" }
      ],
      deck: [["24,974", "主样本"], ["10,028", "2023 峰值"], ["44,287", "对照"], ["6,794", "批次"]],
      meta: [["证据", "E01–E16"], ["口径", "冻结审计表"], ["读法", "先分母，后区间"]]
    },
    "sec-data": {
      no: "§2", role: "分母地图", kind: "map",
      stage: "数据",
      title: "五组数字，五个分母",
      intro: "每个数字对应一个分母，不能相加，也不能互相替代。",
      items: [
        { no: "24,974", label: "主样本", q: "原因标签 / 批次类型学", href: "#sec-batch" },
        { no: "44,287", label: "匹配对照", q: "论文层结构比较", href: "#sec-paper" },
        { no: "14,827", label: "网络子集", q: "零模型与审计簇", href: "#sec-network" },
        { no: "6,794", label: "同社同日批次", q: "批次类型学", href: "#sec-batch" },
        { no: "2,280", label: "社内主样本", q: "出版社×年条件关联", href: "#sec-within" }
      ],
      deck: [["59.37%", "网络完整率"], ["55.7%", "机构完整率"], ["40.15%", "2023 占比"], ["11.1%", "零对照"]],
      meta: [["冻结表", "analysis_sample_registry.csv"], ["校验", "SHA256"]]
    },
    "sec-methods": {
      no: "§3", role: "三道坎", kind: "gates",
      stage: "数据",
      title: "过了这三道，才进主样本",
      items: [
        { label: "DOI 主键", note: "通知折叠为论文级事件；缺失 DOI 直接排除", status: "已通过" },
        { label: "国家双源", note: "任一来源命中中国机构 + OpenAlex 复核", status: "已通过" },
        { label: "三轴编码", note: "撤稿动作 / 流程环节 / 责任主体", status: "已通过" }
      ],
      guard: "未登记原因标签 → 停止并补登记表",
      deck: [["73,597", "原始通知"], ["49,294", "唯一 DOI"], ["112", "原始标签"], ["55", "进入审计"]],
      meta: [["轴名", "v2 冻结版"], ["停止规则", "未登记即停"]]
    },
    "sec-event": {
      no: "§4", role: "2023 事件", kind: "verdict",
      stage: "描述",
      deck: [["10,028", "峰值篇数"], ["8,441", "大规模批次"], ["84.2%", "大规模占比"], ["40.15%", "占全样本"]],
      title: "描述成立", sub: "2023 峰值是出版社批次治理事件",
      grade: "A", gradeUse: "进入管理建议",
      use: [
        { text: "停用对外撤稿总数与排名", href: "#mgmt-metric" },
        { text: "改用批次化占比与分通道时滞", href: "#mgmt-metric" }
      ],
      avoid: [
        { text: "换算国家不端率", href: "#mgmt-metric" },
        { text: "把峰值归因于某一次关刊", href: "#mgmt-boundary" }
      ],
      meta: [["分母", "10,028 篇 · 8,441 大规模批次"], ["证据", "E02–E04"], ["来源", "event_2023_*.csv"]],
      source: "P3 本地 2023 事件表；外部治理证据表。"
    },
    "sec-batch": {
      no: "§5", role: "批次类型学", kind: "verdict",
      stage: "描述",
      deck: [["6,794", "同社同日批次"], ["206", "大规模批"], ["59.0%", "论文占比"], ["79.3%", "出版流程族"]],
      title: "机制差异", sub: "三类批次对应三种到达方式",
      grade: "B", gradeUse: "进入管理建议",
      use: [
        { text: "按批次类型分轨核查", href: "#mgmt-invest" },
        { text: "把审计资源投向出版流程", href: "#mgmt-invest" }
      ],
      avoid: [
        { text: "把批次当作论文特征", href: "#mgmt-boundary" },
        { text: "据此做个人 / 团队评分", href: "#mgmt-dont" }
      ],
      meta: [["分母", "6,794 批 · 24,974 篇"], ["证据", "E05–E06"], ["来源", "batch_typology_*.csv"]],
      source: "批次类型学与阈值敏感性冻结表。"
    },
    "sec-network": {
      no: "§6", role: "网络负结果", kind: "verdict",
      stage: "证伪",
      deck: [["14,827", "撤稿网络"], ["44,287", "对照网络"], ["8.13×", "撤稿倍数"], ["170.73×", "对照倍数"]],
      title: "H3 未获支持", sub: "不是证伪；重复合作不是撤稿特异信号",
      stamp: "负结果",
      use: [
        { text: "保留 25 个审计簇作人工核查", href: "#mgmt-dont" },
        { text: "审计时用同规模、同年份对照", href: "#mgmt-dont" }
      ],
      avoid: [
        { text: "把重复合作当风险信号", href: "#mgmt-dont" },
        { text: "用网络密度做自动筛查", href: "#mgmt-dont" }
      ],
      meta: [["分母", "14,827 / 44,287 篇"], ["证据", "E11–E12"], ["来源", "control_network_comparison.csv"]],
      source: "网络零模型与对照网络冻结表。"
    },
    "sec-paper": {
      no: "§7", role: "论文层", kind: "verdict",
      stage: "条件关联",
      deck: [["12,373", "机构完整"], ["55.7%", "完整率"], ["219", "规格"], ["0.783", "H1 出版流程 OR"]],
      title: "弱且不稳健", sub: "H1 逆向、H2 弱、H4 稳健；12 个结局只作探索",
      grade: "D", gradeUse: "不进入管理建议",
      use: [
        { text: "只作探索性描述", href: "#mgmt-boundary" },
        { text: "保留国际合作的方向性线索", href: "#mgmt-boundary" }
      ],
      avoid: [
        { text: "个人 / 团队风险评分", href: "#mgmt-dont" },
        { text: "把 OR 当因果", href: "#mgmt-boundary" }
      ],
      meta: [["分母", "12,373 / 22,198 篇 · 219 规格"], ["证据", "E13–E14"], ["来源", "primary_effects_frozen.csv"]],
      source: "论文层条件 logistic 与规范曲线冻结表。"
    },
    "sec-within": {
      no: "§8", role: "社内比较", kind: "verdict",
      stage: "条件关联",
      deck: [["2,280", "社内样本"], ["611", "批次"], ["10", "支持层"], ["+56.3", "出版流程 pp"]],
      title: "条件关联", sub: "方向稳定，量级受期刊构成影响",
      grade: "C", gradeUse: "仅取方向",
      use: [
        { text: "流程指标的方向", href: "#mgmt-metric" },
        { text: "批次分轨与审计资源", href: "#mgmt-invest" }
      ],
      avoid: [
        { text: "个人 / 团队风险评分", href: "#mgmt-dont" },
        { text: "因果归责或出版社排名", href: "#mgmt-boundary" }
      ],
      meta: [["分母", "2,280 篇 / 611 批 / 10 层"], ["证据", "E07–E10"], ["来源", "batch_within_publisher_models.csv"]],
      source: "出版社×年固定效应与期刊构成分解冻结表。"
    },
    "sec-judgment": {
      no: "§9", role: "证据分级", kind: "ladder",
      stage: "规范",
      title: "A–D：哪些能进管理建议",
      items: [
        { grade: "A", label: "2023 峰值", use: "进入", tone: "yes" },
        { grade: "B", label: "批次类型学 / 资助覆盖", use: "进入", tone: "yes" },
        { grade: "C", label: "出版社内条件关联", use: "仅取方向", tone: "partial" },
        { grade: "D", label: "机构地理 / 网络族内 / 标签聚类", use: "待研究", tone: "no" }
      ],
      deck: [["A", "1 条"], ["B", "2 条"], ["C", "1 条"], ["D", "3 条"]],
      meta: [["进入管理建议", "A–C 级"], ["待研究", "D 级"], ["证据", "E01–E16"]]
    },
    "sec-close": {
      no: "§10", role: "管理动作", kind: "actions",
      stage: "规范",
      title: "五块动作，各有状态",
      items: [
        { label: "换度量", status: "执行", href: "#mgmt-metric", tone: "run" },
        { label: "投入", status: "试点", href: "#mgmt-invest", tone: "pilot" },
        { label: "不做", status: "禁止", href: "#mgmt-dont", tone: "stop" },
        { label: "组织", status: "保留", href: "#mgmt-org", tone: "keep" },
        { label: "边界", status: "制度", href: "#mgmt-boundary", tone: "rule" }
      ],
      deck: [["5", "块动作"], ["3", "类不做"], ["0", "风险评分"], ["5", "条边界"]],
      meta: [["证据级别", "A–C"], ["责任名单", "不生成"]]
    },
    "sec-conclusion": {
      no: "§11", role: "结论索引", kind: "index",
      stage: "结论",
      title: "两条发现，一条规矩，三个动作",
      items: [
        { no: "01", label: "发现一", q: "2023 批次治理事件", href: "#sec-event" },
        { no: "02", label: "发现二", q: "H3 未获支持", href: "#sec-network" },
        { no: "03", label: "一条规矩", q: "不能事前预警或分诊", href: "#sec-within" },
        { no: "04", label: "三个动作", q: "换度量 / 投入 / 不做", href: "#sec-close" }
      ],
      deck: [["2", "发现"], ["1", "规矩"], ["3", "动作"], ["0", "责任名单"]],
      meta: [["结论", "不指向责任判定"], ["来源", "§1–§10"]]
    },
    "sec-coda": {
      no: "尾声", role: "语录归档", kind: "note",
      title: "语录只作尾声",
      body: "8 条语录，不参与分析。",
      meta: [["语录", "8 条"], ["参与分析", "否"], ["边界", "不构成不端认定"]],
      link: { text: "回到结论", href: "#sec-conclusion" }
    },
    "sec-extra": {
      no: "附录 A", role: "补充证据", kind: "map",
      title: "四类补充，只作描述",
      items: [
        { no: "01", label: "原因标签", q: "共现与批次剖面", href: "#sec-extra" },
        { no: "02", label: "作者位序", q: "国字头机构占比", href: "#sec-extra" },
        { no: "03", label: "资助覆盖", q: "记录可见度，不是资助有无", href: "#sec-extra" },
        { no: "04", label: "安慰剂", q: "OA 与引用量", href: "#sec-extra" }
      ],
      meta: [["性质", "描述"], ["参与主模型", "否"]]
    },
    "sec-appendix": {
      no: "附录 B", role: "复现", kind: "index",
      title: "从冻结表回到证据",
      items: [
        { no: "01", label: "证据登记", q: "E01–E16", href: "#evidence-registry" },
        { no: "02", label: "样本流", q: "73,597 → 24,974", href: "#table-repro" },
        { no: "03", label: "复现入口", q: "run_in_ascii_stage.ps1", href: "#sec-appendix" }
      ],
      meta: [["证据", "E01–E16"], ["复现", "run_in_ascii_stage.ps1"], ["哈希", "按文件字节"]]
    },
    "sec-credits": {
      no: "附录 C", role: "研究定位", kind: "note",
      title: "三支证据，不合并成因果模型",
      body: "撤稿记录做描述；出版社治理校准事件；合作网络做证伪。",
      meta: [["证据支线", "3 支"], ["定位", "出版治理审计"], ["不端认定", "否"]]
    }
  };

  function railEsc(value) { return escapeHtml(String(value)); }

  function railMeta(meta) {
    const rows = (meta || []).filter(Array.isArray);
    if (!rows.length) return "";
    return `<div class="rail-meta">` + rows.map(row =>
      `<div class="rail-meta-row"><span>${railEsc(row[0])}</span><b>${railEsc(row[1])}</b></div>`
    ).join("") + `</div>`;
  }

  function railLinks(label, cls, items) {
    if (!items || !items.length) return "";
    return `<div class="rail-section ${cls}"><div class="rail-label">${label}</div><ul>` +
      items.map(item => `<li><a href="${item.href}"><span>${railEsc(item.text)}</span><i>→</i></a></li>`).join("") +
      `</ul></div>`;
  }


  const RAIL_STAGES = [
    { key: "问题", href: "#sec-summary", note: "业务情境" },
    { key: "数据", href: "#sec-data", note: "样本与分母" },
    { key: "描述", href: "#sec-event", note: "2023 与批次" },
    { key: "条件关联", href: "#sec-within", note: "社内比较" },
    { key: "证伪", href: "#sec-network", note: "网络负结果" },
    { key: "规范", href: "#sec-judgment", note: "证据分级" },
    { key: "结论", href: "#sec-conclusion", note: "两条发现" }
  ];

  function renderSpine(current) {
    const idx = RAIL_STAGES.findIndex(item => item.key === current);
    return `<div class="rail-spine"><div class="rail-spine-title">论证位置</div><div class="rail-spine-list">` +
      RAIL_STAGES.map((item, i) =>
        `<a class="rail-stage ${i === idx ? "on" : i < idx ? "done" : "todo"}" href="${item.href}"${i === idx ? ' aria-current="step"' : ""}><span class="st-name">${railEsc(item.key)}</span><span class="st-note">${railEsc(item.note)}</span></a>`
      ).join("") + `</div></div>`;
  }

  function renderDeck(deck) {
    if (!deck || !deck.length) return "";
    return `<div class="rail-deck"><div class="rail-deck-title">数据面板</div><div class="rail-deck-grid">` +
      deck.map(item => `<div class="rail-deck-cell"><b>${railEsc(item[0])}</b><span>${railEsc(item[1])}</span></div>`).join("") +
      `</div></div>`;
  }

  function renderRail(id) {
    const card = RAIL[id];
    if (!card) return;
    const orderIndex = Math.max(0, RAIL_ORDER.indexOf(id));
    const progress = Math.round((orderIndex + 1) / RAIL_ORDER.length * 100);
    const head = `<div class="rail-eyebrow"><span>${railEsc(card.no)}</span><span>${railEsc(card.role)}</span></div><div class="rail-progress"><span style="width:${progress}%"></span></div>`;
    let body = "";
    if (card.kind === "verdict") {
      body = `<div class="rail-verdict">${railEsc(card.title)}</div>`;
      if (card.sub) body += `<p class="rail-sub">${railEsc(card.sub)}</p>`;
      body += `<div class="rail-grade-row">`;
      body += card.grade
        ? `<div class="rail-grade ${card.gradeTone || ""}">${railEsc(card.grade)}</div>`
        : `<div class="rail-stamp">${railEsc(card.stamp || "负结果")}</div>`;
      body += `<div class="rail-grade-copy"><span>证据级别</span><b>${railEsc(card.gradeUse || "")}</b></div></div>`;
      body += railLinks("能用于", "use", card.use);
      body += railLinks("不能用于", "avoid", card.avoid);
    } else if (card.kind === "map") {
      body = `<div class="rail-title">${railEsc(card.title)}</div>`;
      if (card.intro) body += `<p class="rail-intro">${railEsc(card.intro)}</p>`;
      body += `<div class="rail-map">` + card.items.map(item =>
        `<a class="rail-map-item" href="${item.href}"><span class="no">${railEsc(item.no)}</span><span class="body"><b>${railEsc(item.label)}</b><span>${railEsc(item.q)}</span></span><span class="arrow">→</span></a>`
      ).join("") + `</div>`;
    } else if (card.kind === "gates") {
      body = `<div class="rail-title">${railEsc(card.title)}</div><div class="rail-gates">` +
        card.items.map(item => `<div class="rail-gate"><div><b>${railEsc(item.label)}</b><span>${railEsc(item.note)}</span></div><span class="status">${railEsc(item.status)}</span></div>`).join("") +
        `</div>`;
      if (card.guard) body += `<div class="rail-guard">${railEsc(card.guard)}</div>`;
    } else if (card.kind === "ladder") {
      body = `<div class="rail-title">${railEsc(card.title)}</div><div class="rail-ladder">` +
        card.items.map(item => `<div class="rail-ladder-row"><span class="g ${item.tone}">${railEsc(item.grade)}</span><div class="l"><b>${railEsc(item.label)}</b><span>${railEsc(item.use)}</span></div></div>`).join("") +
        `</div>`;
    } else if (card.kind === "actions") {
      body = `<div class="rail-title">${railEsc(card.title)}</div><div class="rail-actions">` +
        card.items.map(item => `<a class="rail-action" href="${item.href}"><b>${railEsc(item.label)}</b><span class="st ${item.tone}">${railEsc(item.status)}</span></a>`).join("") +
        `</div>`;
    } else if (card.kind === "index") {
      body = `<div class="rail-title">${railEsc(card.title)}</div><div class="rail-map">` +
        card.items.map(item => `<a class="rail-map-item" href="${item.href}"><span class="no">${railEsc(item.no)}</span><span class="body"><b>${railEsc(item.label)}</b><span>${railEsc(item.q)}</span></span><span class="arrow">→</span></a>`).join("") +
        `</div>`;
    } else if (card.kind === "note") {
      body = `<div class="rail-title">${railEsc(card.title)}</div><p class="rail-note-body">${railEsc(card.body)}</p>`;
      if (card.link) body += `<a class="rail-inline-link" href="${card.link.href}">${railEsc(card.link.text)} →</a>`;
    }
    if (card.stage) body += renderSpine(card.stage);
    if (card.deck) body += renderDeck(card.deck);
    body += railMeta(card.meta);
    $("#dash-html").innerHTML = `<div class="rail-card">${head}${body}</div>`;
  }

  function renderDash(key, sectionId) {
    dashStateKey = key;
    const st = key === "conclusion" ? CONCLUSION_DASH : DASH[key];
    if (!st) return;
    const groupIndex = Math.max(0, railGroups.findIndex(g => g.ids.includes(sectionId)));
    const total = railGroups.length;
    const metrics = (st.metrics || []).slice(0, 2);
    const metricsHtml = metrics.map(item =>
      `<div class="rail-metric-row"><span class="v">${escapeHtml(item.v)}</span><span class="l">${escapeHtml(item.l)}</span></div>`
    ).join("");
    const evidence = (st.evidence || []).map(id =>
      `<a class="dash-ev" href="#ev-${id}">${id}</a>`
    ).join("");
    const evidenceHtml = evidence ? `<div class="dash-evidence"><span>证据</span>${evidence}</div>` : "";
    const legend = `
      <div class="rail-block rail-legend" aria-label="图表图例">
        <div class="rail-label">图例</div>
        <div class="rail-legend-row"><i style="background:#A0D0D0"></i>薄荷 · 批次 / 规模</div>
        <div class="rail-legend-row"><i style="background:#DCA7EB"></i>粉 · 2023 / 社内估计</div>
        <div class="rail-legend-row"><i style="background:#A7C0DF"></i>蓝 · 非撤稿对照</div>
        <div class="rail-legend-row"><i style="background:#2F55C8"></i>钴蓝 · 外部治理事件</div>
      </div>`;
    $("#dash-html").innerHTML = `
      <div class="dash-top">
        <div class="dash-eyebrow"><span>§${groupIndex + 1} / ${total}</span><span>${escapeHtml(st.chapter || "")}</span></div>
        <div class="dash-title">${escapeHtml(st.title || "")}</div>
        <div class="dash-role-line">${escapeHtml(st.role || "")}${st.verdict ? " · " + escapeHtml(st.verdict) : ""}</div>
      </div>
      <div class="rail-block rail-metrics">
        <div class="rail-label">核心指标</div>
        ${metricsHtml}
        <div class="rail-denom">分母 ${escapeHtml(st.denom || "")}</div>
      </div>
      <div class="rail-block rail-read">
        <div class="rail-label">阅读提示</div>
        <p>${escapeHtml(st.answer || "")}</p>
        ${st.boundary ? `<p class="rail-boundary">${escapeHtml(st.boundary)}</p>` : ""}
      </div>
      ${legend}
      ${evidenceHtml}
      ${st.source ? `<button class="dash-src" type="button">来源与口径 · ${escapeHtml(st.source)}</button>` : ""}`;
    const b = $("#dash-html .dash-src");
    if (b) b.addEventListener("click", () => openDrill(
      (st.verdict || st.title) + " · " + st.title,
      "<p>" + escapeHtml(st.question) + "</p><p>" + escapeHtml(st.answer) + "</p><p class=\"drill-note\">边界：" + escapeHtml(st.boundary) + "</p>",
      "来源：" + st.source
    ));
  }

  /* ---------------- drill / tooltip ---------------- */
  const drill = $("#drill-overlay");
  const drillCard = $("#drill-card");
  let drillTrigger = null;
  const drillBackground = () => [$("#cover"), $("#era-rail"), $("#dash-rail"), $("#article"), document.querySelector("footer")].filter(Boolean);
  function trapDrillFocus(e) {
    if (e.key !== "Tab" || !drillCard) return;
    const focusables = $$("[href], button, input, select, textarea, [tabindex]:not([tabindex='-1'])", drillCard).filter(el => !el.hasAttribute("disabled") && el.offsetParent !== null);
    if (!focusables.length) return;
    const first = focusables[0];
    const last = focusables[focusables.length - 1];
    if (e.shiftKey && document.activeElement === first) { e.preventDefault(); last.focus(); }
    else if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first.focus(); }
  }
  function openDrill(title, body, source) {
    if (!drill) return;
    drillTrigger = document.activeElement;
    const titleEl = $("#drill-title");
    titleEl.textContent = title;
    titleEl.hidden = !title;
    $("#drill-body").innerHTML = "<p>" + body + "</p>" + (source ? `<div class="drill-src">${source}</div>` : "");
    drillBackground().forEach(el => el.setAttribute("inert", ""));
    drill.removeAttribute("hidden");
    document.body.style.overflow = "hidden";
    $("#drill-close").focus();
  }
  function closeDrill() {
    if (!drill || drill.hasAttribute("hidden")) return;
    drill.setAttribute("hidden", "");
    drillBackground().forEach(el => el.removeAttribute("inert"));
    document.body.style.overflow = "";
    if (drillTrigger && document.contains(drillTrigger)) drillTrigger.focus();
    else if (document.body) document.body.focus();
    drillTrigger = null;
  }
  if (drill) {
    $("#drill-close").addEventListener("click", closeDrill);
    drill.addEventListener("click", e => { if (e.target === drill) closeDrill(); });
    drill.addEventListener("keydown", trapDrillFocus);
    document.addEventListener("keydown", e => { if (e.key === "Escape") { closeDrill(); hideTip(); } });
  }
  function openFigure(key) {
    const f = FIG[key];
    if (!f) return;
    openDrill(
      f.title,
      `<div class="drill-label">分母 / 样本</div><p>${f.denominator}</p>` +
      `<div class="drill-label">缺失与口径</div><p>${f.missing}</p>` +
      `<div class="drill-label">解释边界</div><p>${f.caveat}</p>`,
      "来源：" + f.source
    );
  }
  $$("[data-figure]").forEach(fig => {
    const btn = fig.querySelector(".src-btn");
    if (btn) btn.addEventListener("click", () => openFigure(fig.dataset.figure));
  });
  const tooltip = $("#tooltip");
  function showTip(html, x, y) {
    if (!tooltip) return;
    tooltip.innerHTML = html;
    tooltip.removeAttribute("hidden");
    tooltip.style.left = Math.min(window.innerWidth - 320, x + 12) + "px";
    tooltip.style.top = Math.max(12, y - 16) + "px";
  }
  function hideTip() { if (tooltip) tooltip.setAttribute("hidden", ""); }

  /* ---------------- custom event timeline ---------------- */
  function renderEventChart() {
    const host = $("#event-chart");
    if (!host) return;
    const monthly = D.monthly2023 || [];
    const events = D.externalEvents || [];
    const W = 900, H = 430, left = 68, right = 22, top = 86, bottom = 62;
    const plotW = W - left - right, plotH = H - top - bottom;
    const max = Math.max(...monthly.map(d => d.p)) * 1.18;
    const X = i => left + (i + 0.5) * (plotW / monthly.length);
    const Y = v => top + plotH - (v / max) * plotH;
    const root = svg("svg", { viewBox: `0 0 ${W} ${H}`, role: "group", "aria-label": "2023 年月度撤稿柱状图与外部治理事件" });
    const g = svg("g", {});
    root.appendChild(g);
    const defs = svg("defs", {});
    root.appendChild(defs);
    const grid = svg("g", {});
    [0, 500, 1000, 1500].forEach(v => {
      const y = Y(v);
      grid.appendChild(svg("line", { x1: left, y1: y, x2: W - right, y2: y, stroke: "#edf1f5", "stroke-width": 1 }));
      const t = svg("text", { x: left - 10, y: y + 4, "text-anchor": "end", "font-size": 10, fill: "#5f7080", "font-family": "Menlo, Consolas, monospace" });
      t.textContent = fmt(v); grid.appendChild(t);
    });
    g.appendChild(grid);
    monthly.forEach((row, i) => {
      const x = X(i) - (plotW / monthly.length) * 0.27;
      const w = (plotW / monthly.length) * 0.54;
      const y = Y(row.p);
      const rect = svg("rect", {
        x: x, y: y, width: w, height: top + plotH - y,
        fill: i === 5 ? "#DCA7EB" : "#A0D0D0",
        "fill-opacity": i >= 5 ? 0.9 : 0.65,
        stroke: "#16202C", "stroke-width": 0.45, class: "bar-hit",
        tabindex: 0, role: "button"
      });
      rect.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); openDrill("2023 年 " + row.m, `${row.m}共 ${fmt(row.p)} 篇撤稿通知；月度值来自 P3 本地事件表。月度峰值不等于国家不端率。`, "来源：event_2023_monthly.csv"); } });
      rect.addEventListener("mousemove", e => showTip(`<b>${row.m}</b> · ${fmt(row.p)} 篇`, e.clientX, e.clientY));
      rect.addEventListener("mouseleave", hideTip);
      rect.addEventListener("click", () => openDrill("2023 年 " + row.m, `${row.m}共 ${fmt(row.p)} 篇撤稿通知；月度值来自 P3 本地事件表。月度峰值不等于国家不端率。`, "来源：event_2023_monthly.csv"));
      g.appendChild(rect);
      const lt = svg("text", { x: X(i), y: H - 24, "text-anchor": "middle", "font-size": 10, fill: "#5f7080", "font-family": "Menlo, Consolas, monospace" });
      lt.textContent = row.m; g.appendChild(lt);
    });
    const laneY = 74;
    g.appendChild(svg("line", { x1: left, y1: laneY, x2: W - right, y2: laneY, stroke: "#dbe2e8", "stroke-width": 1 }));
    events.forEach((ev, i) => {
      const m = parseInt(ev.d.slice(0, 2), 10);
      const day = parseInt(ev.d.slice(3, 5), 10);
      const x = left + (m - 1 + day / 31) * (plotW / monthly.length);
      const y = 24 + (i % 3) * 17;
      const dot = svg("circle", { cx: x, cy: y + 6, r: 3.2, fill: "#2F55C8", stroke: "#16202C", "stroke-width": .4, class: "bar-hit", tabindex: 0, role: "button" });
      dot.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); openDrill(ev.d + " · " + ev.label, ev.detail, "外部治理证据表；日期为公开日期。"); } });
      dot.addEventListener("mousemove", e => showTip(`<b>${ev.d}</b> · ${ev.label}<br><span style="color:#5f7080">${ev.detail}</span>`, e.clientX, e.clientY));
      dot.addEventListener("mouseleave", hideTip);
      dot.addEventListener("click", () => openDrill(ev.d + " · " + ev.label, ev.detail, "外部治理证据表；日期为公开日期。"));
      g.appendChild(dot);
      const rightSide = m < 9;
      const text = svg("text", {
        x: rightSide ? x + 7 : x - 7,
        y: y + 3,
        "text-anchor": rightSide ? "start" : "end",
        "font-size": 9.2,
        fill: "#435666",
        "font-family": "Menlo, Consolas, monospace"
      });
      text.textContent = ev.label; g.appendChild(text);
    });
    const jun = monthly[5];
    const jx = X(5);
    const jy = Y(jun.p) - 10;
    const tag = svg("text", { x: jx + 7, y: jy - 4, "font-size": 10, fill: "#0d1f2a", "font-family": "Menlo, Consolas, monospace" });
    tag.textContent = "6/21 · Hindawi 465 篇"; g.appendChild(tag);
    g.appendChild(svg("line", { x1: jx, y1: jy + 4, x2: jx, y2: Y(jun.p) - 2, stroke: "#435666", "stroke-width": .7 }));
    host.appendChild(root);
  }


  /* ---------------- custom batch-size butterfly ---------------- */
  function renderBatchSizeChart() {
    const host = $("#batch-size-chart");
    if (!host || !D.batchSize) return;
    host.innerHTML = "";
    const W = 900, H = 470, left = 12, center = 512, rowTop = 88, rowH = 44;
    const maxShare = 0.75, side = 330;
    const root = svg("svg", { viewBox: `0 0 ${W} ${H}`, role: "group", "aria-label": "批次规模蝶状条形图" });
    const legend = [
      { x: 12, c: "#A0D0D0", t: "批次数占比 ←" },
      { x: 620, c: "#DCA7EB", t: "→ 论文数占比" }
    ];
    legend.forEach(l => {
      root.appendChild(svg("rect", { x: l.x, y: 18, width: 12, height: 12, fill: l.c, stroke: "#16202C", "stroke-width": .4 }));
      const tx = svg("text", { x: l.x + 18, y: 28, "font-size": 10.5, fill: "#435666", "font-family": "Menlo, Consolas, monospace" });
      tx.textContent = l.t; root.appendChild(tx);
    });
    D.batchSize.forEach((row, i) => {
      const y = rowTop + i * rowH;
      const label = svg("text", { x: left, y: y + 4, "font-size": 11, fill: "#0d1f2a", "font-family": "Noto Serif CJK SC, Songti SC, serif" });
      label.textContent = row.bin; root.appendChild(label);
      const lw = row.batch / maxShare * side;
      const rw = row.paper / maxShare * side;
      const lrect = svg("rect", {
        x: center - lw, y: y - 12, width: lw, height: 24,
        fill: "#A0D0D0", "fill-opacity": .86, stroke: "#16202C", "stroke-width": .45,
        tabindex: 0, role: "button"
      });
      const rrect = svg("rect", {
        x: center, y: y - 12, width: rw, height: 24,
        fill: "#DCA7EB", "fill-opacity": .9, stroke: "#16202C", "stroke-width": .45,
        tabindex: 0, role: "button"
      });
      const tip = `<b>${row.bin}</b><br>批次 ${fmt(row.batches)}（${(row.batch * 100).toFixed(1)}%）<br>论文 ${fmt(row.papers)}（${(row.paper * 100).toFixed(1)}%）`;
      [lrect, rrect].forEach(el => {
        el.addEventListener("mousemove", e => showTip(tip, e.clientX, e.clientY));
        el.addEventListener("mouseleave", hideTip);
        el.addEventListener("click", () => openDrill("规模分箱 · " + row.bin, tip + "<br>来源：batch_typology_batches.csv。", "批次类型学；24,974 篇 / 6,794 批。"));
        el.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); openDrill("规模分箱 · " + row.bin, tip, "来源：batch_typology_batches.csv。"); } });
      });
      root.appendChild(lrect); root.appendChild(rrect);
      const lt = svg("text", { x: center - lw - 6, y: y + 4, "text-anchor": "end", "font-size": 10, fill: "#435666", "font-family": "Menlo, Consolas, monospace" });
      lt.textContent = (row.batch * 100).toFixed(row.batch < 0.01 ? 2 : 1) + "%"; root.appendChild(lt);
      const rt = svg("text", { x: center + rw + 6, y: y + 4, "font-size": 10, fill: "#435666", "font-family": "Menlo, Consolas, monospace" });
      rt.textContent = (row.paper * 100).toFixed(row.paper < 0.01 ? 2 : 1) + "%"; root.appendChild(rt);
    });
    root.appendChild(svg("line", { x1: center, y1: 62, x2: center, y2: H - 26, stroke: "#16202C", "stroke-width": .8 }));
    const note = svg("text", { x: center, y: H - 8, "text-anchor": "middle", "font-size": 9.5, fill: "#5f7080", "font-family": "Menlo, Consolas, monospace" });
    note.textContent = "同一规模分箱：左为批次占比，右为论文占比"; root.appendChild(note);
    host.appendChild(root);
  }

  /* ---------------- custom network toggle ---------------- */
  let networkMode = "raw";
  function renderNetworkChart(mode) {
    networkMode = mode;
    $$("[data-network-metric]").forEach(b => b.classList.toggle("on", b.dataset.networkMetric === mode));
    const host = $("#network-chart");
    if (!host || !D.network) return;
    host.innerHTML = "";
    const vals = D.network[mode] || D.network.raw;
    const W = 900, H = 330, left = 150, right = 50, top = 54, plotW = W - left - right;
    const max = mode === "raw" ? 200 : 20;
    const X = v => mode === "raw"
      ? left + Math.log10(v) / Math.log10(max) * plotW
      : left + v / max * plotW;
    const root = svg("svg", { viewBox: `0 0 ${W} ${H}`, role: "group", "aria-label": "撤稿网络与对照网络比较" });
    const ticks = mode === "raw" ? [1, 10, 100] : [0, 5, 10, 15, 20];
    ticks.forEach(t => {
      const x = X(t);
      root.appendChild(svg("line", { x1: x, y1: top - 8, x2: x, y2: H - 54, stroke: "#edf1f5", "stroke-width": 1 }));
      const tx = svg("text", { x: x, y: H - 34, "text-anchor": "middle", "font-size": 10, fill: "#5f7080", "font-family": "Menlo, Consolas, monospace" });
      tx.textContent = mode === "raw" ? fmt(t) + "×" : fmt(t); root.appendChild(tx);
    });
    const labels = ["撤稿网络", "非撤稿对照"];
    labels.forEach((lab, i) => {
      const y = top + 42 + i * 92;
      const v = vals[i];
      const x = X(v);
      const base = mode === "raw" ? X(1) : X(0);
      root.appendChild(svg("line", { x1: base, y1: y, x2: x, y2: y, stroke: "#dbe2e8", "stroke-width": 1.2 }));
      const dot = svg("circle", { cx: x, cy: y, r: 4.2, fill: i === 0 ? "#DCA7EB" : "#A7C0DF", stroke: "#16202C", "stroke-width": .5, tabindex: 0, role: "button" });
      const tip = `<b>${lab}</b> · ${mode === "raw" ? v.toFixed(2) + "×" : v.toFixed(2) + " / 千作者对"}`;
      dot.addEventListener("mousemove", e => showTip(tip, e.clientX, e.clientY));
      dot.addEventListener("mouseleave", hideTip);
      dot.addEventListener("click", () => openDrill(lab + " · 网络指标", tip + "<br>来源：control_network_comparison.csv。", "网络完整子集；H3 判定。"));
      dot.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); openDrill(lab + " · 网络指标", tip, "来源：control_network_comparison.csv。"); } });
      root.appendChild(dot);
      const lt = svg("text", { x: left - 12, y: y + 4, "text-anchor": "end", "font-size": 11, fill: "#0d1f2a", "font-family": "Noto Serif CJK SC, Songti SC, serif" });
      lt.textContent = lab; root.appendChild(lt);
      const vt = svg("text", { x: x + 8, y: y - 8, "font-size": 10.5, fill: "#435666", "font-family": "Menlo, Consolas, monospace" });
      vt.textContent = mode === "raw" ? v.toFixed(2) + "×" : v.toFixed(2); root.appendChild(vt);
    });
    const axis = svg("text", { x: left, y: top - 22, "font-size": 10, fill: "#5f7080", "font-family": "Menlo, Consolas, monospace" });
    axis.textContent = mode === "raw" ? "观察 / 零模型倍数（对数刻度）" : "每千作者对超额"; root.appendChild(axis);
    host.appendChild(root);
  }
  $$("[data-network-metric]").forEach(btn => btn.addEventListener("click", () => renderNetworkChart(btn.dataset.networkMetric)));

  /* ---------------- support steps ---------------- */
  function renderSupport() {
    const host = $("#support-chart");
    if (!host) return;
    (D.supportStages || []).forEach((s, i) => {
      const div = document.createElement("div");
      div.className = "support-step" + (i === 3 ? " on" : "");
      div.tabIndex = 0;
      div.setAttribute("role", "button");
      div.innerHTML = `<div class="n">${s.n}</div><div class="l">${s.label}</div><div class="d">${s.note}</div>`;
      div.addEventListener("keydown", e => {
        if (e.key === "Enter" || e.key === " ") {
          e.preventDefault();
          div.click();
        }
      });
      div.addEventListener("click", () => {
        $$(".support-step", host).forEach(x => x.classList.remove("on"));
        div.classList.add("on");
        openDrill(s.label + " · " + s.n + " 层", "<p>" + s.detail + "</p>", "来源：batch_within_publisher_year_support.csv；support_status.csv。");
      });
      div.addEventListener("mouseenter", e => showTip(`<b>${s.label}</b> · ${s.n} 层<br><span style="color:#5f7080">${s.note}</span>`, e.clientX, e.clientY));
      div.addEventListener("mouseleave", hideTip);
      host.appendChild(div);
    });
  }

  /* ---------------- rail / scroll ---------------- */
  const eraRail = $("#era-rail");
  const badgeEl = $("#era-badge");
  // 11 节正文 + 尾声 + 附录，年代条按此分组
  const railGroups = [
    { label: "§1 问题", ids: ["sec-summary"], badge: "24,974" },
    { label: "§2 数据", ids: ["sec-data"], badge: "4 层分母" },
    { label: "§3 治理", ids: ["sec-methods"], badge: "112 标签" },
    { label: "§4 2023", ids: ["sec-event"], badge: "10,028" },
    { label: "§5 批次", ids: ["sec-batch"], badge: "6,794" },
    { label: "§6 网络", ids: ["sec-network"], badge: "8.13×" },
    { label: "§7 论文", ids: ["sec-paper"], badge: "219 规格" },
    { label: "§8 规矩", ids: ["sec-within"], badge: "2,280" },
    { label: "§9 边界", ids: ["sec-judgment"], badge: "A–D" },
    { label: "§10 管理", ids: ["sec-close"], badge: "5 块" },
    { label: "§11 结论", ids: ["sec-conclusion"], badge: "3 动作" },
    { label: "尾声", ids: ["sec-coda"], badge: "语录" },
    { label: "附录", ids: ["sec-extra", "sec-appendix", "sec-credits"], badge: "A–C" }
  ];
  const track = $("#era-track");
  railGroups.forEach((g, i) => {
    const b = document.createElement("button");
    b.type = "button";
    b.className = "era-seg";
    b.dataset.ids = g.ids.join(",");
    b.innerHTML = `<span class="era-line"></span><span class="era-year">${g.label}</span>`;
    b.addEventListener("click", () => scrollToId(g.ids[0]));
    track.appendChild(b);
  });
  function scrollToId(id) {
    const el = document.getElementById(id);
    if (el) el.scrollIntoView({ behavior: reduced ? "auto" : "smooth", block: "start" });
  }
  function setSection(id) {
    let group = railGroups.findIndex(g => g.ids.includes(id));
    if (group < 0) group = 0;
    $$(".era-seg", track).forEach((s, i) => s.classList.toggle("on", i === group));
    if (badgeEl) badgeEl.textContent = railGroups[group].badge;
    renderRail(id);
  }
  const sections = $$("main section[id]");
  if ("IntersectionObserver" in window) {
    const io = new IntersectionObserver(entries => {
      entries.forEach(en => { if (en.isIntersecting) setSection(en.target.id); });
    }, { rootMargin: "-36% 0px -54% 0px", threshold: 0 });
    sections.forEach(s => io.observe(s));
    const coverIO = new IntersectionObserver(entries => {
      const visible = entries[0] && entries[0].isIntersecting;
      if (eraRail) eraRail.classList.toggle("on", !visible);
      if (dashRail) dashRail.classList.toggle("on", !visible);
      if (!visible) startDash();
      quoteScenes.forEach(scene => {
        if (scene.options.mode === "coda") scene.start();
        else if (visible) scene.start();
        else scene.stop();
      });
      const hint = $(".scroll-hint");
      if (hint) hint.classList.toggle("off", !!visible ? false : hint.classList.contains("off"));
    }, { threshold: 0.08 });
    if (cover) coverIO.observe(cover);
  }
  window.addEventListener("scroll", () => {
    const y = window.pageYOffset || document.documentElement.scrollTop || 0;
    if (y > 80) { const hint = $(".scroll-hint"); if (hint) hint.classList.add("off"); }
  }, { passive: true });
  $$("[data-goto]").forEach(chip => chip.addEventListener("click", () => scrollToId(chip.dataset.goto)));

  /* ---------------- reveal ---------------- */
  document.documentElement.classList.add("js");
  const revealItems = $$(".reveal");
  if ("IntersectionObserver" in window) {
    const rio = new IntersectionObserver(entries => {
      entries.forEach(en => { if (en.isIntersecting) { en.target.classList.add("in"); rio.unobserve(en.target); } });
    }, { rootMargin: "0px 0px -8% 0px", threshold: 0.05 });
    revealItems.forEach(el => rio.observe(el));
  } else {
    revealItems.forEach(el => el.classList.add("in"));
  }

  /* ---------------- bootstrap ---------------- */
  window.ReportKit = {
    svg, fmt, escapeHtml, showTip, hideTip, openDrill, openFigure, scrollToId,
    reduced,
    colors: {
      ink: "#16202C",
      inkMid: "#46586A",
      inkLo: "#52657A",
      line: "#DCE4EC",
      lineLo: "#EEF2F6",
      accent: "#2F55C8",
      accent2: "#DCA7EB",
      neg: "#B4463C",
      pink: "#DCA7EB",
      teal: "#A0D0D0",
      blue: "#A7C0DF",
      rose: "#DCA7EB",
      yellow: "#2F55C8"
    }
  };
  function initModules() {
    const modules = window.ReportCharts || {};
    Object.keys(modules).forEach(name => {
      const mod = modules[name];
      if (!mod || typeof mod.init !== "function") return;
      try {
        mod.init(window.MODULE_DATA || {}, window.ReportKit);
      } catch (err) {
        if (window.console && console.error) console.error("report module failed:", name, err);
      }
    });
  }

  function jumpToHash() {
    const id = decodeURIComponent((location.hash || "").slice(1));
    if (!id) return;
    const el = document.getElementById(id);
    if (!el) return;
    const root = document.documentElement;
    const prev = root.style.scrollBehavior;
    root.style.scrollBehavior = "auto";
    const top = el.getBoundingClientRect().top + (window.pageYOffset || root.scrollTop || 0) - 84;
    window.scrollTo(0, Math.max(0, top));
    root.style.scrollBehavior = prev;
  }

  function bindCoverDetails() {
    $$("#cover [data-detail]").forEach(el => {
      el.setAttribute("role", "button");
      if (!el.hasAttribute("tabindex")) el.tabIndex = 0;
      const open = () => openDrill(
        el.dataset.detailTitle || "说明",
        escapeHtml(el.dataset.detail || ""),
        el.dataset.detailSource || ""
      );
      el.addEventListener("click", open);
      el.addEventListener("keydown", e => {
        if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); }
      });
    });
    $$("#cover [data-detail-target]").forEach(el => {
      if (el.tagName !== "BUTTON") {
        el.setAttribute("role", "button");
        el.tabIndex = 0;
      }
      const open = () => {
        const target = $(el.dataset.detailTarget);
        if (target) target.click();
      };
      el.addEventListener("click", open);
      el.addEventListener("keydown", e => {
        if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); }
      });
    });
  }

  function boot() {
    initLeafScenes();
    resetDash(); startDash();
    renderRail("sec-summary");
    renderEventChart();
    renderBatchSizeChart();
    renderNetworkChart("raw");
    renderSupport();
    initModules();
    bindCoverDetails();
    jumpToHash();
    if (reduced) {
      if (eraRail) eraRail.classList.add("on");
      if (dashRail) dashRail.classList.add("on");
    }
  }
  window.addEventListener("hashchange", jumpToHash);
  window.addEventListener("resize", () => {
    quoteScenes.forEach(scene => scene.resize(false));
    resetDash();
    if (reduced) drawDash(0);
  });
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) {
      quoteScenes.forEach(scene => scene.stop());
      if (dashRaf) { cancelAnimationFrame(dashRaf); dashRaf = 0; }
    } else {
      quoteScenes.forEach(scene => scene.start());
      if (dashRail && dashRail.classList.contains("on")) startDash();
    }
  });
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", boot, { once: true });
  else boot();
})();
