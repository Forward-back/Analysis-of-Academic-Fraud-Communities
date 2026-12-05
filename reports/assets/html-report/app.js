(function () {
  "use strict";

  const D = window.REPORT_DATA || {};
  const FIG = window.FIGURES || {};
  const DASH = window.DASH_STATES || {};
  const SECTION_TO_DASH = window.SECTION_TO_DASH || {};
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
      this.options = Object.assign({ count: 12, xMin: 0.04, xMax: 0.96, baseOpacity: 0.9 }, options || {});
      this.leaves = [];
      this.raf = 0;
      this.running = false;
      this.build();
    }
    build() {
      this.stage.innerHTML = "";
      this.leaves = [];
      const count = window.innerWidth < 820 ? Math.min(7, this.options.count) : this.options.count;
      const source = this.quotes.slice().sort(() => Math.random() - 0.5).slice(0, count);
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
      this.leaves.forEach(p => {
        if (initial || p.x > w || p.y > h) {
          p.x = w * (this.options.xMin + Math.random() * (this.options.xMax - this.options.xMin));
          p.y = initial ? Math.random() * h : -p.height - Math.random() * 60;
        }
        p.x = Math.max(4, Math.min(w - p.width - 4, p.x));
      });
      if (reduced) this.drawStatic();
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
        count: 11, xMin: 0.02, xMax: 0.92, baseOpacity: 0.95, mode: "coda"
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
  const dashPalette = { summary: "#1f6f78", methods: "#7b4f8a", event: "#7b4f8a", network: "#1f6f78", batch: "#A7C0DF", within: "#DCA7EB", coda: "#7b4f8a", extra: "#A0D0D0", limits: "#D5AABE", close: "#1f6f78", data: "#1f6f78" };

  function resetDash() {
    if (!dashCanvas) return;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    dashW = dashCanvas.clientWidth;
    dashH = dashCanvas.clientHeight;
    dashCanvas.width = Math.round(dashW * dpr);
    dashCanvas.height = Math.round(dashH * dpr);
    dashCtx = dashCanvas.getContext("2d");
    dashCtx.setTransform(dpr, 0, 0, dpr, 0, 0);
    dashNodes = Array.from({ length: 78 }, (_, i) => ({
      x: 22 + (i % 13) * ((dashW - 44) / 12),
      y: 150 + Math.floor(i / 13) * ((dashH - 330) / 5) + (Math.random() - 0.5) * 28,
      r: 1.1 + Math.random() * 1.8,
      ph: Math.random() * Math.PI * 2
    }));
  }
  function drawDash(ts) {
    if (!dashCtx) return;
    dashT = ts || 0;
    const ctx = dashCtx;
    ctx.clearRect(0, 0, dashW, dashH);
    const accent = dashPalette[dashStateKey] || "#1f6f78";
    const t = reduced ? 0 : dashT / 1000;
    ctx.lineWidth = 0.6;
    for (let i = 0; i < dashNodes.length; i++) {
      const a = dashNodes[i];
      for (let j = i + 1; j < dashNodes.length; j++) {
        const b = dashNodes[j];
        const d = Math.hypot(a.x - b.x, a.y - b.y);
        if (d < 72) {
          ctx.strokeStyle = "rgba(31,111,120," + (0.055 * (1 - d / 72)).toFixed(3) + ")";
          ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
        }
      }
      ctx.beginPath();
      ctx.fillStyle = accent + "66";
      ctx.arc(a.x, a.y + Math.sin(t + a.ph) * 2, a.r, 0, Math.PI * 2);
      ctx.fill();
    }
    const n = dashNodes[Math.floor((t * 8) % dashNodes.length)];
    if (n) {
      ctx.beginPath(); ctx.strokeStyle = accent + "88"; ctx.lineWidth = 1;
      ctx.arc(n.x, n.y, 8 + 2 * Math.sin(t * 2), 0, Math.PI * 2); ctx.stroke();
    }
  }
  function loopDash(ts) {
    if (!dashRail || !dashRail.classList.contains("on")) { dashRaf = 0; return; }
    drawDash(ts);
    if (!reduced) dashRaf = requestAnimationFrame(loopDash);
  }
  function startDash() {
    if (reduced) { drawDash(0); return; }
    if (!dashRaf) dashRaf = requestAnimationFrame(loopDash);
  }

  /* ---------------- dashboard HTML ---------------- */
  function miniSvg(series, accent) {
    if (!series || !series.length) return "";
    const w = 340, h = 92, pad = 8;
    const xs = series.map(d => Number(d[0])), ys = series.map(d => Number(d[1]));
    const xmin = Math.min(...xs), xmax = Math.max(...xs);
    const ymin = Math.min(0, ...ys), ymax = Math.max(...ys);
    const X = v => pad + (v - xmin) / ((xmax - xmin) || 1) * (w - pad * 2);
    const Y = v => pad + (1 - (v - ymin) / ((ymax - ymin) || 1)) * (h - pad * 2);
    const pts = series.map(d => X(Number(d[0])) + "," + Y(Number(d[1]))).join(" ");
    const zero = ys.some(v => v < 0) ? `<line x1="${pad}" y1="${Y(0)}" x2="${w - pad}" y2="${Y(0)}" stroke="#dbe2e8" stroke-width="1"/>` : "";
    const dots = series.map(d => `<circle cx="${X(Number(d[0]))}" cy="${Y(Number(d[1]))}" r="2.2" fill="${accent}"/>`).join("");
    return `<svg viewBox="0 0 ${w} ${h}" role="img" aria-label="迷你趋势图">${zero}<polyline points="${pts}" fill="none" stroke="${accent}" stroke-width="1.6"/>${dots}</svg>`;
  }
  function renderDash(key) {
    dashStateKey = key;
    const st = DASH[key];
    if (!st) return;
    const accent = dashPalette[key] || "#1f6f78";
    const mini = st.mini;
    const last = st.big != null ? st.big : (mini && mini.series && mini.series.length ? mini.series[mini.series.length - 1][1] : "");
    const stages = Array.from({ length: 6 }, (_, i) => {
      const wins = { summary: 0, data: 0, methods: 1, event: 2, batch: 3, within: 4, network: 5, extra: 5, limits: 5, close: 5, coda: 5, appendix: 5 };
      return `<span class="${i === (wins[key] || 0) ? "on" : ""}"></span>`;
    }).join("");
    const metrics = (st.metrics || []).map(m => `<div class="dash-metric"><div class="v">${m.v}</div><div class="l">${m.l}</div></div>`).join("");
    const badgeHtml = st.badge ? `<div class="dash-badge">${st.badge}</div>` : "";
    const metricsHtml = metrics ? `<div class="dash-metrics">${metrics}</div>` : "";
    const srcHtml = st.source ? `<button class="dash-src" type="button">来源与口径 · ${st.source}</button>` : "";
    const miniHtml = mini ? `
        <div class="dash-mini">
          <div class="dash-mini-title">${mini.title || ""}${mini.unit ? "（" + mini.unit + "）" : ""}</div>
          <div class="dash-mini-big">${typeof last === "number" ? fmt(last) : last}</div>
          ${miniSvg(mini.series, accent)}
          <div class="dash-mini-read">${mini.note || ""} · 当前章节</div>
        </div>` : "";
    $("#dash-html").innerHTML = `
      <div class="dash-top">
        ${badgeHtml}
        <div class="dash-title">${st.title}</div>
        <div class="dash-stage">${st.stage}</div>
        <div class="dash-stages" role="list">${stages}</div>
      </div>
      <div class="dash-spacer" aria-hidden="true"></div>
      <div class="dash-bottom">${miniHtml}${metricsHtml}${srcHtml}
      </div>`;
    const b = $("#dash-html .dash-src");
    if (b) b.addEventListener("click", () => openDrill(st.badge + " · " + st.title, st.source, "面板指标来自冻结审计表；以报告正文与表后备为准。"));
    if (reduced) drawDash(0);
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
        stroke: "#24343A", "stroke-width": 0.45, class: "bar-hit",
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
      const dot = svg("circle", { cx: x, cy: y + 6, r: 3.2, fill: "#EAE936", stroke: "#24343A", "stroke-width": .4, class: "bar-hit", tabindex: 0, role: "button" });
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
      root.appendChild(svg("rect", { x: l.x, y: 18, width: 12, height: 12, fill: l.c, stroke: "#24343A", "stroke-width": .4 }));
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
        fill: "#A0D0D0", "fill-opacity": .86, stroke: "#24343A", "stroke-width": .45,
        tabindex: 0, role: "button"
      });
      const rrect = svg("rect", {
        x: center, y: y - 12, width: rw, height: 24,
        fill: "#DCA7EB", "fill-opacity": .9, stroke: "#24343A", "stroke-width": .45,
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
    root.appendChild(svg("line", { x1: center, y1: 62, x2: center, y2: H - 26, stroke: "#24343A", "stroke-width": .8 }));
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
      const dot = svg("circle", { cx: x, cy: y, r: 4.2, fill: i === 0 ? "#DCA7EB" : "#A7C0DF", stroke: "#24343A", "stroke-width": .5, tabindex: 0, role: "button" });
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
  // collapse sections into 7 rail segments
  const railGroups = [
    { label: "结论", ids: ["sec-summary", "sec-data"], badge: "24,974" },
    { label: "方法", ids: ["sec-methods"], badge: "3 层" },
    { label: "2023", ids: ["sec-event"], badge: "10,028" },
    { label: "批次", ids: ["sec-batch"], badge: "6,794" },
    { label: "社内", ids: ["sec-within"], badge: "2,280" },
    { label: "网络", ids: ["sec-network"], badge: "8.1×" },
    { label: "边界", ids: ["sec-limits", "sec-close", "sec-coda", "sec-extra", "sec-appendix", "sec-credits"], badge: "边界" }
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
    const key = SECTION_TO_DASH[id];
    if (key) renderDash(key);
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
  $$(".chip").forEach(chip => chip.addEventListener("click", () => scrollToId(chip.dataset.goto)));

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
  function boot() {
    initLeafScenes();
    resetDash(); startDash();
    renderDash("summary");
    renderEventChart();
    renderBatchSizeChart();
    renderNetworkChart("raw");
    renderSupport();
    if (reduced) {
      if (eraRail) eraRail.classList.add("on");
      if (dashRail) dashRail.classList.add("on");
    }
  }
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
