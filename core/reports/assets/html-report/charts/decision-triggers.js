(function () {
  "use strict";
  window.ReportCharts = window.ReportCharts || {};

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text != null) node.textContent = text;
    return node;
  }

  window.ReportCharts.decisionTriggers = {
    init(data, kit) {
      const host = document.getElementById("decision-matrix");
      if (host && data.decisions) {
        host.innerHTML = "";
        const controls = el("div", "module-toolbar");
        controls.appendChild(el("span", "toolbar-label", "判断层级"));
        const levels = [["all", "全部"], ["main", "主判断"], ["secondary", "次判断"], ["boundary", "边界"]];
        let level = "all";
        levels.forEach(pair => {
          const chip = el("button", "filter-chip" + (pair[0] === level ? " on" : ""), pair[1]);
          chip.type = "button";
          chip.dataset.level = pair[0];
          chip.addEventListener("click", () => {
            level = pair[0];
            Array.from(controls.querySelectorAll(".filter-chip")).forEach(c => c.classList.toggle("on", c.dataset.level === level));
            renderDecisions();
          });
          controls.appendChild(chip);
        });
        host.appendChild(controls);
        const grid = el("div", "decision-grid");
        host.appendChild(grid);

        function renderDecisions() {
          grid.innerHTML = "";
          data.decisions.filter(d => level === "all" || d.level === level).forEach(d => {
            const card = el("article", "decision-card " + d.level);
            const ids = Array.isArray(d.evidenceIds) ? d.evidenceIds : [d.evidenceIds];
            const evidence = ids.map(id => '<a class="ev-link" href="#ev-' + id + '">' + id + "</a>").join(" ");
            card.innerHTML =
              '<div class="dc-top"><span class="dc-id">' + d.id + '</span><span class="dc-verdict">' + kit.escapeHtml(d.verdict) + "</span></div>" +
              "<h4>" + kit.escapeHtml(d.claim) + "</h4>" +
              '<p class="dc-evidence">' + kit.escapeHtml(d.evidence) + "</p>" +
              '<p class="dc-failure"><strong>失效条件：</strong>' + kit.escapeHtml(d.failure) + "</p>" +
              '<div class="dc-evidence-ids">证据 ' + evidence + "</div>";
            card.tabIndex = 0;
            card.setAttribute("role", "button");
            const open = () => kit.openDrill(
              d.id + " · " + d.claim,
              "<p>" + kit.escapeHtml(d.evidence) + "</p><p class=\"drill-note\">判定：" + kit.escapeHtml(d.verdict) + "；失效条件：" + kit.escapeHtml(d.failure) + "。</p>",
              "证据编号：" + ids.join("、")
            );
            card.addEventListener("click", e => {
              if (e.target.closest(".ev-link")) return;
              open();
            });
            card.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
            grid.appendChild(card);
          });
        }
        renderDecisions();
      }

      const triggerHost = document.getElementById("trigger-registry");
      if (triggerHost && data.triggers) {
        triggerHost.innerHTML = "";
        const title = el("div", "module-subtitle", "触发器登记表：看到什么就改判什么");
        triggerHost.appendChild(title);
        const controls = el("div", "module-toolbar");
        ["全部", "正常", "观察"].forEach((label, i) => {
          const chip = el("button", "filter-chip" + (i === 0 ? " on" : ""), label);
          chip.type = "button";
          chip.dataset.status = i === 0 ? "all" : (i === 1 ? "normal" : "watch");
          controls.appendChild(chip);
        });
        triggerHost.appendChild(controls);
        const table = el("table", "trigger-table");
        table.innerHTML =
          "<thead><tr><th>编号</th><th>观察指标</th><th>当前读数</th><th>失效阈值</th><th>意味着什么</th><th>状态</th></tr></thead><tbody></tbody>";
        triggerHost.appendChild(table);
        const tbody = table.querySelector("tbody");
        let status = "all";
        function renderTriggers() {
          tbody.innerHTML = "";
          data.triggers.filter(t => status === "all" || t.status === status).forEach(t => {
            const tr = el("tr");
            tr.tabIndex = 0;
            tr.setAttribute("role", "button");
            tr.innerHTML =
              "<td class=\"tt-id\">" + t.id + "</td>" +
              "<td>" + kit.escapeHtml(t.name) + "</td>" +
              '<td class="num">' + kit.escapeHtml(t.current) + "</td>" +
              "<td>" + kit.escapeHtml(t.threshold) + "</td>" +
              "<td>" + kit.escapeHtml(t.meaning) + "</td>" +
              '<td><span class="status-badge ' + t.status + '">' + (t.status === "watch" ? "观察" : "正常") + "</span></td>";
            const open = () => kit.openDrill(
              t.id + " · " + t.name,
              "<p>当前读数：" + kit.escapeHtml(t.current) + "；失效阈值：" + kit.escapeHtml(t.threshold) + "。</p><p>解释：" + kit.escapeHtml(t.meaning) + "。</p>",
              "来源：" + t.source
            );
            tr.addEventListener("click", open);
            tr.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
            tbody.appendChild(tr);
          });
        }
        controls.querySelectorAll(".filter-chip").forEach(chip => {
          chip.addEventListener("click", () => {
            status = chip.dataset.status;
            Array.from(controls.querySelectorAll(".filter-chip")).forEach(c => c.classList.toggle("on", c === chip));
            renderTriggers();
          });
        });
        renderTriggers();
      }
    }
  };
})();
