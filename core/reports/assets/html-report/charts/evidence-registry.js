(function () {
  "use strict";
  window.ReportCharts = window.ReportCharts || {};

  window.ReportCharts.evidenceRegistry = {
    init(data, kit) {
      const host = document.getElementById("evidence-registry");
      if (!host || !data.evidence) return;
      host.innerHTML = "";
      const intro = document.createElement("p");
      intro.className = "module-note";
      intro.textContent = "证据编号把正文判断、冻结表、脚本与内容哈希连在一起。点击编号查看完整哈希。";
      host.appendChild(intro);
      const table = document.createElement("table");
      table.className = "evidence-table";
      table.innerHTML =
        "<thead><tr><th>编号</th><th>证据</th><th>冻结表</th><th>脚本</th><th>表哈希</th></tr></thead><tbody></tbody>";
      const tbody = table.querySelector("tbody");
      data.evidence.forEach(item => {
        const tr = document.createElement("tr");
        tr.id = "ev-" + item.id;
        tr.tabIndex = 0;
        tr.setAttribute("role", "button");
        const hash = item.tableHash ? item.tableHash.slice(0, 12) : "缺少文件";
        tr.innerHTML =
          '<td class="ev-code">' + item.id + "</td>" +
          "<td>" + kit.escapeHtml(item.label) + "</td>" +
          '<td><code>' + kit.escapeHtml(item.table) + "</code></td>" +
          '<td><code>' + kit.escapeHtml(item.script) + "</code></td>" +
          '<td class="mono">' + hash + "</td>";
        const open = () => kit.openDrill(
          item.id + " · " + item.label,
          "<p>冻结表：<code>" + kit.escapeHtml(item.table) + "</code></p>" +
          "<p>生成脚本：<code>" + kit.escapeHtml(item.script) + "</code></p>" +
          "<p>表 SHA-256：<code>" + kit.escapeHtml(item.tableHash || "文件缺失") + "</code></p>" +
          "<p>脚本 SHA-256：<code>" + kit.escapeHtml(item.scriptHash || "文件缺失") + "</code></p>",
          "哈希按文件字节计算；冻结表内容变化必须同时更新本附录与一致性测试。"
        );
        tr.addEventListener("click", open);
        tr.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
        tbody.appendChild(tr);
      });
      host.appendChild(table);
    }
  };
})();
