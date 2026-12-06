(function () {
  "use strict";
  window.ReportCharts = window.ReportCharts || {};

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text != null) node.textContent = text;
    return node;
  }

  window.ReportCharts.thresholdLab = {
    init(data, kit) {
      const host = document.getElementById("threshold-lab");
      if (!host || !data.thresholdLab) return;
      const lab = data.thresholdLab;
      let current = (lab.scenarios.find(s => s.isPrimary) || lab.scenarios[0]).id;
      host.innerHTML = "";

      const controls = el("div", "module-toolbar");
      controls.appendChild(el("span", "toolbar-label", "批次定义"));
      lab.scenarios.forEach(scenario => {
        const btn = el("button", "filter-chip" + (scenario.id === current ? " on" : ""), scenario.label);
        btn.type = "button";
        btn.dataset.id = scenario.id;
        btn.addEventListener("click", () => {
          current = scenario.id;
          Array.from(controls.querySelectorAll(".filter-chip")).forEach(c => {
            c.classList.toggle("on", c.dataset.id === current);
          });
          render();
        });
        controls.appendChild(btn);
      });
      const why = el("button", "text-btn", "为什么主口径是同日 10？");
      why.type = "button";
      why.addEventListener("click", () => kit.openDrill(
        "批次定义与主口径",
        "<p>主口径在估计前冻结：同一出版社、同一撤稿通知日的通知量 ≥10 篇记为大规模批次，2–9 篇为小规模批次，1 篇为单篇通知。</p><p>阈值 5 会把更多小批次并入大规模；阈值 20 只剩 93 个大规模批次、457 篇论文，支持层不足；3 日窗口把“近三日”当成同一批，图像完整性族翻为 +2.6，说明定义会改变方向。</p>",
        "来源：batch_typology_sensitivity.csv；batch_within_publisher_batch_definitions.csv；ADR 0012"
      ));
      controls.appendChild(why);
      host.appendChild(controls);

      const metrics = el("div", "threshold-metrics");
      host.appendChild(metrics);
      const bars = el("div", "threshold-bars");
      host.appendChild(bars);
      const note = el("p", "module-note");
      host.appendChild(note);

      function render() {
        const scenario = lab.scenarios.find(s => s.id === current);
        metrics.innerHTML = "";
        [
          ["大规模批次占比", (scenario.megaShare * 100).toFixed(1) + "%", scenario.megaBatches + " 个批次"],
          ["大规模论文", kit.fmt(scenario.megaPapers), "全部批次 " + kit.fmt(scenario.batches)],
          ["中位撤稿时滞", kit.fmt(scenario.medianLag) + " 天", "大规模批次"],
          ["中位团队人数", scenario.medianTeam + " 人", "逐篇作者数"]
        ].forEach(item => {
          const card = el("div", "metric-card");
          card.innerHTML = '<div class="mc-value">' + item[1] + '</div><div class="mc-label">' + item[0] + '</div><div class="mc-note">' + item[2] + "</div>";
          metrics.appendChild(card);
        });

        bars.innerHTML = "";
        const defs = lab.withinDefinitions.filter(d => d.id === current);
        const maxAbs = 90;
        defs.forEach(def => {
          const row = el("div", "bar-row");
          const label = el("div", "bar-label", def.familyLabel);
          const track = el("div", "bar-track");
          const zero = 50 / 100 * 100;
          const lo = Math.min(def.estimate, def.lo);
          const hi = Math.max(def.estimate, def.hi);
          const pos = v => Math.max(0, Math.min(100, (v + maxAbs) / (2 * maxAbs) * 100));
          const fillLeft = pos(Math.min(0, def.estimate));
          const fillWidth = Math.abs(pos(def.estimate) - pos(0));
          const bar = el("span", "bar-fill" + (def.estimate < 0 ? " neg" : ""));
          bar.style.left = fillLeft + "%";
          bar.style.width = fillWidth + "%";
          const whisker = el("span", "bar-whisker");
          whisker.style.left = pos(lo) + "%";
          whisker.style.width = Math.max(0.5, pos(hi) - pos(lo)) + "%";
          const zeroLine = el("span", "bar-zero");
          zeroLine.style.left = zero + "%";
          track.appendChild(bar);
          track.appendChild(whisker);
          track.appendChild(zeroLine);
          const value = el("div", "bar-value", (def.estimate > 0 ? "+" : "") + def.estimate.toFixed(1) + " pp");
          value.title = "95% CI " + def.lo.toFixed(1) + " 至 " + def.hi.toFixed(1);
          row.appendChild(label);
          row.appendChild(track);
          row.appendChild(value);
          row.tabIndex = 0;
          row.setAttribute("role", "button");
          const open = () => kit.openDrill(
            def.label + " · " + def.familyLabel,
            "<p>风险差 " + def.estimate.toFixed(1) + " 个百分点（95% CI " + def.lo.toFixed(1) + " 至 " + def.hi.toFixed(1) + "）。</p><p>样本 " + kit.fmt(def.papers) + " 篇论文、" + kit.fmt(def.batches) + " 个批次；大规模 " + kit.fmt(def.megaPapers) + " 篇，单篇 " + kit.fmt(def.singletonPapers) + " 篇。</p>",
            "来源：batch_within_publisher_batch_definitions.csv"
          );
          row.addEventListener("click", open);
          row.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
          bars.appendChild(row);
        });
        note.textContent = "纵轴为出版社×通知年固定效应下的风险差（百分点）；同一阈值下三族方向与量级可直接对照。主口径为同日阈值 10。";
      }

      render();
    }
  };
})();
