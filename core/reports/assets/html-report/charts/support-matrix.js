(function () {
  "use strict";
  window.ReportCharts = window.ReportCharts || {};

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text != null) node.textContent = text;
    return node;
  }

  window.ReportCharts.supportMatrix = {
    init(data, kit) {
      const host = document.getElementById("support-matrix");
      if (!host || !data.support) return;
      const support = data.support;
      host.innerHTML = "";

      const matrixTitle = el("div", "module-subtitle", "出版社×通知年支持矩阵：颜色为论文数，黑框为主支持层，星号为敏感性层");
      host.appendChild(matrixTitle);
      const matrix = el("div", "support-matrix");
      host.appendChild(matrix);
      const legend = el("div", "matrix-legend");
      legend.innerHTML =
        '<span><i class="lg-ramp"></i>论文数少 → 多</span>' +
        '<span><i class="lg-primary"></i>主支持层</span>' +
        '<span><i class="lg-sens"></i>敏感性层</span>';
      host.appendChild(legend);

      const publisherTotals = new Map();
      support.strata.forEach(row => {
        publisherTotals.set(row.publisher, (publisherTotals.get(row.publisher) || 0) + row.papersTotal);
      });
      const topPublishers = Array.from(publisherTotals.entries())
        .sort((a, b) => b[1] - a[1])
        .slice(0, 10)
        .map(d => d[0]);
      const years = Array.from(new Set(support.strata.map(d => d.year))).sort();
      const cellMax = Math.max.apply(null, support.strata.map(d => d.papersTotal));

      const table = el("table", "matrix-table");
      const thead = el("thead");
      const headRow = el("tr");
      headRow.appendChild(el("th", "mx-corner", "出版社"));
      years.forEach(y => headRow.appendChild(el("th", "mx-year", String(y))));
      thead.appendChild(headRow);
      table.appendChild(thead);
      const tbody = el("tbody");
      topPublishers.forEach(publisher => {
        const tr = el("tr");
        const th = el("th", "mx-publisher", publisher);
        th.title = publisher;
        tr.appendChild(th);
        years.forEach(year => {
          const row = support.strata.find(d => d.publisher === publisher && d.year === year);
          const td = el("td");
          const cell = el("button", "mx-cell");
          cell.type = "button";
          if (row) {
            const alpha = row.papersTotal ? 0.12 + 0.78 * Math.sqrt(row.papersTotal / cellMax) : 0;
            cell.style.background = "rgba(31,111,120," + alpha.toFixed(2) + ")";
            cell.classList.toggle("primary", row.primary);
            cell.classList.toggle("sensitivity", row.sensitivity && !row.primary);
            cell.textContent = row.primary ? "●" : (row.sensitivity ? "○" : "");
            const open = () => kit.openDrill(
              publisher + " · " + year,
              "<p>论文 " + kit.fmt(row.papersTotal) + " 篇：大规模 " + kit.fmt(row.papersMega) + "、单篇 " + kit.fmt(row.papersSingleton) + "。</p><p>批次：大规模 " + kit.fmt(row.batchesMega) + "、单篇 " + kit.fmt(row.batchesSingleton) + "。</p><p>状态：" + (row.primary ? "主支持层" : (row.sensitivity ? "敏感性层" : "未达门槛")) + "。</p>",
              "来源：batch_within_publisher_year_support.csv"
            );
            cell.addEventListener("click", open);
            cell.setAttribute("aria-label", publisher + " " + year + "，" + row.papersTotal + " 篇，" + (row.primary ? "主支持层" : row.sensitivity ? "敏感性层" : "未达门槛"));
            cell.addEventListener("mousemove", e => kit.showTip("<b>" + publisher + " · " + year + "</b><br>" + kit.fmt(row.papersTotal) + " 篇 · " + (row.primary ? "主支持层" : row.sensitivity ? "敏感性层" : "未达门槛"), e.clientX, e.clientY));
            cell.addEventListener("mouseleave", kit.hideTip);
          } else {
            cell.disabled = true;
            cell.className += " empty";
          }
          td.appendChild(cell);
          tr.appendChild(td);
        });
        tbody.appendChild(tr);
      });
      table.appendChild(tbody);
      matrix.appendChild(table);
      const foot = el("p", "module-note", "显示论文数最多的 10 家出版社；其余 " + (publisherTotals.size - topPublishers.length) + " 家出版社未进入矩阵，但仍在支持层筛选与模型中。");
      host.appendChild(foot);

      const forestTitle = el("div", "module-subtitle", "社级森林图：切换原因族，查看每家出版社与合并估计");
      host.appendChild(forestTitle);
      const forestControls = el("div", "module-toolbar");
      const forestBox = el("div", "forest-box");
      host.appendChild(forestControls);
      host.appendChild(forestBox);
      const familyOrder = ["family_publication_process", "family_image_integrity", "family_plagiarism_authorship"];
      let family = familyOrder[0];
      familyOrder.forEach(f => {
        const label = (support.models.find(m => m.family === f) || {}).label || f;
        const btn = el("button", "filter-chip" + (f === family ? " on" : ""), label);
        btn.type = "button";
        btn.dataset.family = f;
        btn.addEventListener("click", () => {
          family = f;
          Array.from(forestControls.querySelectorAll(".filter-chip")).forEach(c => c.classList.toggle("on", c.dataset.family === family));
          renderForest();
        });
        forestControls.appendChild(btn);
      });

      function renderForest() {
        const merged = support.models.find(m => m.family === family);
        const rows = support.byPublisher
          .filter(d => d.family === family)
          .sort((a, b) => b.estimate - a.estimate);
        const all = [{ publisher: "合并估计", estimate: merged.estimate, lo: merged.lo, hi: merged.hi, merged: true }].concat(rows);
        const W = 900, rowH = 30, top = 26, left = 210, right = 30, bottom = 30;
        const H = top + all.length * rowH + bottom;
        const lo = -50, hi = 70;
        const X = v => left + (v - lo) / (hi - lo) * (W - left - right);
        const root = kit.svg("svg", { viewBox: `0 0 ${W} ${H}`, role: "group", "aria-label": "出版社级风险差森林图" });
        [lo, -25, 0, 25, 50, hi].forEach(t => {
          const x = X(t);
          root.appendChild(kit.svg("line", { x1: x, y1: top - 8, x2: x, y2: H - bottom + 4, stroke: t === 0 ? kit.colors.inkLo : kit.colors.lineLo, "stroke-width": t === 0 ? 1 : 1 }));
          const label = kit.svg("text", { x: x, y: H - 10, "text-anchor": "middle", "font-size": 10.3, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          label.textContent = (t > 0 ? "+" : "") + t + " pp";
          root.appendChild(label);
        });
        all.forEach((row, i) => {
          const y = top + i * rowH + rowH / 2;
          const label = kit.svg("text", { x: left - 10, y: y + 4, "text-anchor": "end", "font-size": 11.2, fill: row.merged ? kit.colors.ink : kit.colors.inkMid, "font-weight": row.merged ? 700 : 400, "font-family": "Noto Serif CJK SC, Songti SC, serif" });
          label.textContent = row.publisher;
          root.appendChild(label);
          const line = kit.svg("line", { x1: X(row.lo), y1: y, x2: X(row.hi), y2: y, stroke: row.merged ? kit.colors.ink : kit.colors.inkMid, "stroke-width": 1.3 });
          root.appendChild(line);
          [row.lo, row.hi].forEach(v => {
            root.appendChild(kit.svg("line", { x1: X(v), y1: y - 4, x2: X(v), y2: y + 4, stroke: row.merged ? kit.colors.ink : kit.colors.inkMid, "stroke-width": 1.1 }));
          });
          const dot = kit.svg("circle", {
            cx: X(row.estimate), cy: y, r: row.merged ? 5 : 4,
            fill: row.estimate < 0 ? kit.colors.pink : kit.colors.teal,
            stroke: kit.colors.ink, "stroke-width": 0.6,
            tabindex: 0, role: "button"
          });
          const open = () => kit.openDrill(
            row.publisher + " · " + merged.label,
            row.merged
              ? "<p>合并风险差 " + row.estimate.toFixed(1) + " pp（95% CI " + row.lo.toFixed(1) + " 至 " + row.hi.toFixed(1) + "）；" + kit.fmt(merged.papers) + " 篇、" + kit.fmt(merged.batches) + " 个批次、" + merged.publishers + " 家出版社、" + merged.strata + " 层。</p>"
              : "<p>风险差 " + row.estimate.toFixed(1) + " pp（95% CI " + row.lo.toFixed(1) + " 至 " + row.hi.toFixed(1) + "）；" + kit.fmt(row.papers) + " 篇、大规模 " + kit.fmt(row.megaPapers) + "、单篇 " + kit.fmt(row.singletonPapers) + "。</p>",
            "来源：batch_within_publisher_models.csv；batch_within_publisher_by_publisher.csv"
          );
          dot.addEventListener("click", open);
          dot.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
          dot.addEventListener("mousemove", e => kit.showTip("<b>" + row.publisher + "</b> · " + row.estimate.toFixed(1) + " pp<br>95% CI " + row.lo.toFixed(1) + " 至 " + row.hi.toFixed(1), e.clientX, e.clientY));
          dot.addEventListener("mouseleave", kit.hideTip);
          root.appendChild(dot);
          const value = kit.svg("text", { x: X(row.hi) + 7, y: y + 3.5, "font-size": 10.3, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          value.textContent = (row.estimate > 0 ? "+" : "") + row.estimate.toFixed(1);
          root.appendChild(value);
        });
        forestBox.innerHTML = "";
        forestBox.appendChild(root);
      }
      renderForest();

      const journalTitle = el("div", "module-subtitle", "期刊构成分解：从全样本到期刊重叠子集，再到期刊固定效应");
      host.appendChild(journalTitle);
      const journalBox = el("div", "journal-bars");
      host.appendChild(journalBox);
      const scenarios = ["full_primary", "journal_overlap_subset", "journal_overlap_fe"];
      const scenarioLabels = { full_primary: "全样本", journal_overlap_subset: "期刊重叠子集", journal_overlap_fe: "期刊 FE" };
      const families = ["family_publication_process", "family_image_integrity", "family_plagiarism_authorship"];
      families.forEach(f => {
        const block = el("div", "journal-block");
        block.appendChild(el("div", "jb-title", (support.models.find(m => m.family === f) || {}).label || f));
        scenarios.forEach(s => {
          const row = support.journal.find(d => d.family === f && d.scenario === s);
          if (!row) return;
          const line = el("button", "jb-row");
          line.type = "button";
          const width = Math.min(100, Math.abs(row.estimate) / 60 * 100);
          line.innerHTML =
            '<span class="jb-label">' + scenarioLabels[s] + "</span>" +
            '<span class="jb-track"><i class="' + (row.estimate < 0 ? "neg" : "") + '" style="width:' + width.toFixed(1) + '%"></i></span>' +
            '<span class="jb-value">' + (row.estimate > 0 ? "+" : "") + row.estimate.toFixed(1) + "</span>";
          line.addEventListener("click", () => kit.openDrill(
            scenarioLabels[s] + " · " + row.familyLabel,
            "<p>风险差 " + row.estimate.toFixed(1) + " pp（95% CI " + row.lo.toFixed(1) + " 至 " + row.hi.toFixed(1) + "）；" + kit.fmt(row.papers) + " 篇、" + kit.fmt(row.journals) + " 个期刊。</p>",
            "来源：batch_within_publisher_journal_decomposition.csv"
          ));
          block.appendChild(line);
        });
        journalBox.appendChild(block);
      });
    }
  };
})();
