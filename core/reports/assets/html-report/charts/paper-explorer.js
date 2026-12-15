(function () {
  "use strict";
  window.ReportCharts = window.ReportCharts || {};

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text != null) node.textContent = text;
    return node;
  }

  window.ReportCharts.paperExplorer = {
    init(data, kit) {
      const host = document.getElementById("paper-explorer");
      if (!host || !data.paperLayer) return;
      const layer = data.paperLayer;
      const families = ["family_publication_process", "family_image_integrity", "family_plagiarism_authorship"];
      const outcomes = ["cross_tier", "domestic_cross_province", "international", "positive_distance"];
      const familyLabels = {};
      const outcomeLabels = {};
      layer.effects.forEach(row => {
        familyLabels[row.family] = row.familyLabel;
        outcomeLabels[row.outcome] = row.outcomeLabel;
      });

      host.innerHTML = "";

      const heatTitle = el("div", "module-subtitle", "论文层矩阵：条件 logistic 主模型的 OR 与 95% CI；OR < 1 表示案例低于匹配对照");
      host.appendChild(heatTitle);
      const heat = el("div", "effect-heat");
      host.appendChild(heat);

      function orColor(or) {
        if (or >= 1.5) return "rgba(220,167,235,.72)";
        if (or >= 1) return "rgba(220,167,235,.34)";
        if (or >= 0.8) return "rgba(31,111,120,.18)";
        return "rgba(31,111,120,.38)";
      }

      const table = el("table", "effect-table");
      const thead = el("thead");
      const hr = el("tr");
      hr.appendChild(el("th", "eh-corner", "原因族"));
      outcomes.forEach(o => hr.appendChild(el("th", "eh-outcome", outcomeLabels[o])));
      thead.appendChild(hr);
      table.appendChild(thead);
      const tbody = el("tbody");
      families.forEach(f => {
        const tr = el("tr");
        tr.appendChild(el("th", "eh-family", familyLabels[f]));
        outcomes.forEach(o => {
          const row = layer.effects.find(d => d.family === f && d.outcome === o);
          const td = el("td");
          if (row) {
            const cell = el("button", "eh-cell");
            cell.type = "button";
            cell.style.background = orColor(row.or);
            cell.innerHTML = '<span class="eh-or">' + row.or.toFixed(2) + '</span><span class="eh-ci">' + row.lo.toFixed(2) + "–" + row.hi.toFixed(2) + "</span>";
            const open = () => kit.openDrill(
              row.familyLabel + " · " + row.outcomeLabel,
              "<p>OR " + row.or.toFixed(3) + "（95% CI " + row.lo.toFixed(3) + " 至 " + row.hi.toFixed(3) + "）；p = " + row.p + "，BH FDR = " + row.fdr + "。</p><p>模型：" + row.model + "；判定：" + row.decision + "；推断层级：" + row.tier + "。</p><p>样本 " + kit.fmt(row.cases) + " / " + kit.fmt(row.denominator) + "（" + (row.share * 100).toFixed(1) + "%）。</p><p class=\"drill-note\">" + kit.escapeHtml(row.gate) + "</p>",
              "来源：data/outputs/final/tables/primary_effects_frozen.csv"
            );
            cell.addEventListener("click", open);
            cell.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
            td.appendChild(cell);
          }
          tr.appendChild(td);
        });
        tbody.appendChild(tr);
      });
      table.appendChild(tbody);
      heat.appendChild(table);
      const heatNote = el("p", "module-note", "12 个机构/地理主效应全部标记为探索性：完整匹配案例 12,373/22,198 = 55.7%，低于 70% 冻结门槛。");
      host.appendChild(heatNote);

      const specTitle = el("div", "module-subtitle", "规范曲线探索器：选择原因族与结局，查看 219 个冻结规格的估计分布");
      host.appendChild(specTitle);
      const controls = el("div", "module-toolbar spec-controls");
      host.appendChild(controls);
      const specBox = el("div", "spec-box");
      host.appendChild(specBox);
      const summaryBox = el("div", "spec-summary");
      host.appendChild(summaryBox);

      let family = families[0];
      let outcome = outcomes[0];
      let crossingOnly = false;
      const familyChips = el("div", "chip-group");
      families.forEach(f => {
        const chip = el("button", "filter-chip" + (f === family ? " on" : ""), familyLabels[f]);
        chip.type = "button";
        chip.dataset.family = f;
        chip.addEventListener("click", () => {
          family = f;
          Array.from(familyChips.querySelectorAll(".filter-chip")).forEach(c => c.classList.toggle("on", c.dataset.family === family));
          renderSpecs();
        });
        familyChips.appendChild(chip);
      });
      controls.appendChild(familyChips);
      const outcomeChips = el("div", "chip-group");
      outcomes.forEach(o => {
        const chip = el("button", "filter-chip" + (o === outcome ? " on" : ""), outcomeLabels[o]);
        chip.type = "button";
        chip.dataset.outcome = o;
        chip.addEventListener("click", () => {
          outcome = o;
          Array.from(outcomeChips.querySelectorAll(".filter-chip")).forEach(c => c.classList.toggle("on", c.dataset.outcome === outcome));
          renderSpecs();
        });
        outcomeChips.appendChild(chip);
      });
      controls.appendChild(outcomeChips);
      const toggle = el("label", "check-chip");
      toggle.innerHTML = '<input type="checkbox" id="spec-crossing"> 只看 CI 跨 1';
      controls.appendChild(toggle);
      toggle.querySelector("input").addEventListener("change", e => {
        crossingOnly = e.target.checked;
        renderSpecs();
      });

      function renderSpecs() {
        let rows = layer.specs.filter(d => d.family === family && d.outcome === outcome);
        const summary = layer.summaries.find(d => d.family === family && d.outcome === outcome);
        if (crossingOnly) rows = rows.filter(d => d.lo <= 1 && d.hi >= 1);
        summaryBox.innerHTML = "";
        if (summary) {
          const item = el("div", "spec-summary-row");
          item.innerHTML =
            "<span>" + summary.specifications + " 个规格</span>" +
            "<span>中位 OR " + summary.median.toFixed(2) + "</span>" +
            "<span>CI < 1：" + (summary.below * 100).toFixed(1) + "%</span>" +
            "<span>CI > 1：" + (summary.above * 100).toFixed(1) + "%</span>" +
            "<span>跨 1：" + (summary.crossing * 100).toFixed(1) + "%</span>";
          summaryBox.appendChild(item);
        }
        if (!rows.length) {
          specBox.innerHTML = '<p class="module-note">当前筛选下没有规格。</p>';
          return;
        }
        const W = 900, H = 300, left = 56, right = 24, top = 18, bottom = 42;
        const values = rows.flatMap(d => [d.lo, d.hi, d.estimate]);
        const minV = Math.max(0.3, Math.min.apply(null, values) * 0.9);
        const maxV = Math.min(3.2, Math.max.apply(null, values) * 1.1);
        const X = v => left + (Math.log(v) - Math.log(minV)) / (Math.log(maxV) - Math.log(minV)) * (W - left - right);
        const lanes = Array.from(new Set(rows.map(d => d.model)));
        const laneH = (H - top - bottom) / Math.max(1, lanes.length);
        const root = kit.svg("svg", { viewBox: `0 0 ${W} ${H}`, role: "group", "aria-label": "规范曲线估计分布" });
        [0.5, 0.75, 1, 1.25, 1.5, 2, 2.5].filter(v => v >= minV && v <= maxV).forEach(v => {
          const x = X(v);
          root.appendChild(kit.svg("line", { x1: x, y1: top, x2: x, y2: H - bottom, stroke: v === 1 ? kit.colors.inkLo : kit.colors.lineLo, "stroke-width": v === 1 ? 1 : 1 }));
          const t = kit.svg("text", { x: x, y: H - 24, "text-anchor": "middle", "font-size": 10.3, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          t.textContent = v;
          root.appendChild(t);
        });
        lanes.forEach((lane, i) => {
          const y = top + i * laneH + laneH / 2;
          const label = kit.svg("text", { x: left - 8, y: y + 3, "text-anchor": "end", "font-size": 9.8, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          label.textContent = lane;
          root.appendChild(label);
        });
        rows.forEach((row, i) => {
          const lane = lanes.indexOf(row.model);
          const y = top + lane * laneH + laneH / 2 + Math.sin(i * 1.7) * Math.min(10, laneH * 0.3);
          const color = row.estimate >= 1 ? kit.colors.pink : kit.colors.teal;
          root.appendChild(kit.svg("line", { x1: X(row.lo), y1: y, x2: X(row.hi), y2: y, stroke: color, "stroke-width": 0.9, "stroke-opacity": 0.72 }));
          const dot = kit.svg("circle", {
            cx: X(row.estimate), cy: y, r: 3.1, fill: color, stroke: kit.colors.ink, "stroke-width": 0.4,
            tabindex: 0, role: "button"
          });
          const open = () => kit.openDrill(
            row.spec,
            "<p>OR " + row.estimate.toFixed(3) + "（95% CI " + row.lo.toFixed(3) + " 至 " + row.hi.toFixed(3) + "）。</p><p>原因族：" + row.familyLabel + "；结局：" + row.outcomeLabel + "；模型：" + row.model + "。</p><p>来源：" + kit.escapeHtml(row.source) + "。</p>",
            "来源：specification_curve_specs.csv；规范曲线只描述分析选择敏感性。"
          );
          dot.addEventListener("click", open);
          dot.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
          dot.addEventListener("mousemove", e => kit.showTip("<b>" + row.spec + "</b><br>OR " + row.estimate.toFixed(2) + "（" + row.lo.toFixed(2) + "–" + row.hi.toFixed(2) + "）", e.clientX, e.clientY));
          dot.addEventListener("mouseleave", kit.hideTip);
          root.appendChild(dot);
        });
        const axis = kit.svg("text", { x: W - right, y: H - 8, "text-anchor": "end", "font-size": 9.8, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
        axis.textContent = "OR（对数刻度）";
        root.appendChild(axis);
        specBox.innerHTML = "";
        specBox.appendChild(root);
      }
      renderSpecs();
    }
  };
})();
