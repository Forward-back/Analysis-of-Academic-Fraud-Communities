(function () {
  "use strict";
  window.ReportCharts = window.ReportCharts || {};

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text != null) node.textContent = text;
    return node;
  }

  window.ReportCharts.auditGalaxy = {
    init(data, kit) {
      const host = document.getElementById("audit-galaxy");
      if (!host || !data.network) return;
      const network = data.network;
      host.innerHTML = "";

      const scenarioBox = el("div", "galaxy-scenarios");
      network.scenarios.forEach(sc => {
        const card = el("button", "scenario-card");
        card.type = "button";
        const labels = {
          all_papers: "全部论文",
          exclude_top_publisher: "剔除头部出版社",
          exclude_2023: "剔除 2023",
          exclude_top_publisher_and_2023: "剔除头部出版社与 2023"
        };
        card.innerHTML =
          '<span class="sc-label">' + (labels[sc.scenario] || sc.scenario) + "</span>" +
          '<span class="sc-value">' + sc.enriched + "/" + sc.clusters + "</span>" +
          '<span class="sc-note">富集簇 · 中位倍数 ' + sc.medianEnrichment.toFixed(2) + "</span>";
        card.addEventListener("click", () => kit.openDrill(
          (labels[sc.scenario] || sc.scenario) + " · 审计簇场景",
          "<p>" + sc.clusters + " 个固定审计簇中，" + sc.withRepeatEdges + " 个含重复边，" + sc.enriched + " 个富集；跨年重复边 " + kit.fmt(sc.multiYearEdges) + " 条，中位富集倍数 " + sc.medianEnrichment.toFixed(2) + "。</p><p>场景汇总只描述簇整体筛选后的结果，不把单个簇升级为责任人。</p>",
          "来源：audit_cluster_scenario_summary.csv"
        ));
        scenarioBox.appendChild(card);
      });
      host.appendChild(scenarioBox);

      const controls = el("div", "module-toolbar");
      controls.appendChild(el("span", "toolbar-label", "簇筛选"));
      const filters = [
        ["all", "全部 25 个"],
        ["low2023", "2023 占比 ≤ 25%"],
        ["stable", "稳定性 ≥ 0.95"]
      ];
      let filter = "all";
      filters.forEach(pair => {
        const chip = el("button", "filter-chip" + (pair[0] === filter ? " on" : ""), pair[1]);
        chip.type = "button";
        chip.dataset.filter = pair[0];
        chip.addEventListener("click", () => {
          filter = pair[0];
          Array.from(controls.querySelectorAll(".filter-chip")).forEach(c => c.classList.toggle("on", c.dataset.filter === filter));
          renderGalaxy();
        });
        controls.appendChild(chip);
      });
      host.appendChild(controls);

      const canvas = el("div", "galaxy-canvas");
      host.appendChild(canvas);
      const legend = el("div", "galaxy-legend");
      legend.innerHTML = '<span>气泡大小 = 作者数</span><span>颜色越深 = 2023 占比越高</span><span>纵轴 = 平均 bootstrap 稳定性</span>';
      host.appendChild(legend);

      function renderGalaxy() {
        const clusters = network.clusters.filter(c => {
          if (filter === "low2023") return c.share2023 <= 0.25;
          if (filter === "stable") return c.stability >= 0.95;
          return true;
        });
        const W = 900, H = 400, left = 56, right = 24, top = 22, bottom = 42;
        const minYear = Math.min.apply(null, network.clusters.map(c => c.firstYear));
        const maxYear = Math.max.apply(null, network.clusters.map(c => c.lastYear));
        const X = y => left + (y - minYear) / Math.max(1, maxYear - minYear) * (W - left - right);
        const Y = v => top + (1 - (v - 0.75) / 0.25) * (H - top - bottom);
        const maxAuthors = Math.max.apply(null, network.clusters.map(c => c.authors));
        const root = kit.svg("svg", { viewBox: `0 0 ${W} ${H}`, role: "group", "aria-label": "审计簇星系图" });
        [0.75, 0.8, 0.85, 0.9, 0.95, 1].forEach(v => {
          const y = Y(v);
          root.appendChild(kit.svg("line", { x1: left, y1: y, x2: W - right, y2: y, stroke: kit.colors.lineLo, "stroke-width": 1 }));
          const t = kit.svg("text", { x: left - 8, y: y + 4, "text-anchor": "end", "font-size": 9.8, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          t.textContent = v.toFixed(2);
          root.appendChild(t);
        });
        for (let y = minYear; y <= maxYear; y++) {
          root.appendChild(kit.svg("line", { x1: X(y), y1: top, x2: X(y), y2: H - bottom, stroke: kit.colors.lineLo, "stroke-width": 0.6 }));
          const t = kit.svg("text", { x: X(y), y: H - 18, "text-anchor": "middle", "font-size": 9.8, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          t.textContent = String(y);
          root.appendChild(t);
        }
        clusters.forEach(c => {
          const x = X((c.firstYear + c.lastYear) / 2);
          const y = Y(c.stability);
          const r = 4 + 12 * Math.sqrt(c.authors / maxAuthors);
          const color = c.share2023 > 0.25 ? kit.colors.pink : (c.share2023 > 0.1 ? kit.colors.rose : kit.colors.teal);
          const circle = kit.svg("circle", {
            cx: x, cy: y, r: r, fill: color, "fill-opacity": 0.72,
            stroke: kit.colors.ink, "stroke-width": 0.7,
            tabindex: 0, role: "button", "aria-label": c.id + "，" + c.authors + " 位作者，" + c.papers + " 篇论文"
          });
          const familyText = [
            ["出版流程", c.families.publication], ["图像完整性", c.families.image],
            ["剽窃/署名", c.families.plagiarism], ["数据完整性", c.families.data]
          ].filter(d => d[1] > 0).map(d => d[0] + " " + d[1]).join("、");
          const detail =
            "<p>" + c.authors + " 位去重作者、" + c.papers + " 篇论文；年份 " + c.firstYear + "–" + c.lastYear + "；" + c.publishers + " 家出版社。</p>" +
            "<p>重复边 " + kit.fmt(c.repeated) + " 条，其中跨年 " + kit.fmt(c.multiYear) + " 条；2023 占比 " + (c.share2023 * 100).toFixed(1) + "%；稳定性 " + c.stability.toFixed(3) + "（剔除 2023 后 " + c.excluding2023.toFixed(3) + "）。</p>" +
            "<p>族构成：" + (familyText || "未归类") + "。</p><p>审计簇是聚合线索，不是责任主体。</p>";
          const open = () => kit.openDrill(c.id + " · 审计簇画像", detail, "来源：audit_clusters_final_25.csv");
          circle.addEventListener("click", open);
          circle.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
          circle.addEventListener("mousemove", e => kit.showTip("<b>" + c.id + "</b> · " + c.authors + " 作者 · " + c.papers + " 篇<br>2023 占比 " + (c.share2023 * 100).toFixed(0) + "%", e.clientX, e.clientY));
          circle.addEventListener("mouseleave", kit.hideTip);
          root.appendChild(circle);
          if (c.rank <= 6 || c.authors >= 15) {
            const label = kit.svg("text", { x: x, y: y - r - 4, "text-anchor": "middle", "font-size": 9.4, fill: kit.colors.inkMid, "font-family": "Menlo, Consolas, monospace" });
            label.textContent = c.id.replace("audit_cluster_", "C");
            root.appendChild(label);
          }
        });
        const note = kit.svg("text", { x: left, y: 14, "font-size": 10.3, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
        note.textContent = "显示 " + clusters.length + " / " + network.clusters.length + " 个固定审计簇";
        root.appendChild(note);
        canvas.innerHTML = "";
        canvas.appendChild(root);
      }
      renderGalaxy();
    }
  };
})();
