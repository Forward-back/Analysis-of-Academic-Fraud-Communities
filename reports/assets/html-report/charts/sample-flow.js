(function () {
  "use strict";
  window.ReportCharts = window.ReportCharts || {};

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text != null) node.textContent = text;
    return node;
  }

  window.ReportCharts.sampleFlow = {
    init(data, kit) {
      const host = document.getElementById("sample-flow");
      if (!host || !data.sampleFlow) return;
      const flow = data.sampleFlow;
      host.innerHTML = "";
      const max = Math.max.apply(null, flow.pipeline.map(d => d.value));
      const list = el("div", "flow-pipeline");
      flow.pipeline.forEach((node, index) => {
        const row = el("button", "flow-node" + (index === flow.pipeline.length - 1 ? " on" : ""));
        row.type = "button";
        row.setAttribute("aria-label", node.label + " " + kit.fmt(node.value) + " 篇");
        const width = Math.max(4, Math.sqrt(node.value / max) * 100);
        row.innerHTML =
          '<span class="flow-rank">' + String(index + 1).padStart(2, "0") + "</span>" +
          '<span class="flow-label">' + kit.escapeHtml(node.label) + "</span>" +
          '<span class="flow-bar"><span style="width:' + width.toFixed(1) + '%"></span></span>' +
          '<span class="flow-value">' + kit.fmt(node.value) + "</span>";
        row.addEventListener("click", () => kit.openDrill(
          node.label + " · " + kit.fmt(node.value),
          "<p>" + kit.escapeHtml(node.detail) + "</p>",
          "来源：" + node.source
        ));
        list.appendChild(row);
      });
      host.appendChild(list);

      const branchHead = el("div", "flow-branch-head", "主样本的五条分支：不同问题使用不同分母");
      host.appendChild(branchHead);
      const branches = el("div", "flow-branches");
      flow.branches.forEach(branch => {
        const card = el("button", "flow-branch" + (branch.id === "zero_control" ? " muted" : ""));
        card.type = "button";
        card.innerHTML =
          '<span class="fb-value">' + kit.fmt(branch.value) + "</span>" +
          '<span class="fb-label">' + kit.escapeHtml(branch.label) + "</span>" +
          '<span class="fb-detail">' + kit.escapeHtml(branch.detail) + "</span>";
        card.addEventListener("click", () => kit.openDrill(
          branch.label + " · " + kit.fmt(branch.value),
          "<p>" + kit.escapeHtml(branch.detail) + "</p>",
          "来源：" + branch.source
        ));
        branches.appendChild(card);
      });
      host.appendChild(branches);
      const note = el("p", "flow-note", "点击任一层查看排除规则与分母。分支数字不相加：它们回答不同问题，不是同一条漏斗。");
      host.appendChild(note);
    }
  };
})();
