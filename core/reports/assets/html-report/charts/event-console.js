(function () {
  "use strict";
  window.ReportCharts = window.ReportCharts || {};

  const MONTHS = ["1月", "2月", "3月", "4月", "5月", "6月", "7月", "8月", "9月", "10月", "11月", "12月"];

  function parseDate(value) {
    const parts = value.split("-").map(Number);
    return new Date(Date.UTC(parts[0], parts[1] - 1, parts[2]));
  }

  function publisherBucket(name, filter) {
    if (filter === "all") return true;
    if (filter === "other") return !/^(Hindawi|Wiley|Elsevier)/i.test(name);
    return new RegExp("^" + filter, "i").test(name);
  }

  window.ReportCharts.eventConsole = {
    init(data, kit) {
      const host = document.getElementById("event-console");
      if (!host || !data.event2023) return;
      const ev = data.event2023;
      let filter = "all";

      host.innerHTML = "";
      const toolbar = document.createElement("div");
      toolbar.className = "module-toolbar";
      toolbar.innerHTML = '<span class="toolbar-label">批次日历筛选</span>';
      [
        ["all", "全部出版社"], ["Hindawi", "Hindawi"], ["Wiley", "Wiley"],
        ["Elsevier", "Elsevier"], ["other", "其他"]
      ].forEach(pair => {
        const chip = document.createElement("button");
        chip.type = "button";
        chip.className = "filter-chip" + (pair[0] === filter ? " on" : "");
        chip.dataset.filter = pair[0];
        chip.textContent = pair[1];
        chip.addEventListener("click", () => {
          filter = pair[0];
          Array.from(toolbar.querySelectorAll(".filter-chip")).forEach(c => {
            c.classList.toggle("on", c.dataset.filter === filter);
          });
          renderCalendar();
          renderClaims();
        });
        toolbar.appendChild(chip);
      });
      host.appendChild(toolbar);

      const monthlyBox = document.createElement("div");
      monthlyBox.className = "event-monthly";
      host.appendChild(monthlyBox);

      const calendarTitle = document.createElement("div");
      calendarTitle.className = "module-subtitle";
      calendarTitle.textContent = "2023 同日批次日历：每个方格是一天，颜色越深表示当日撤稿论文越多";
      host.appendChild(calendarTitle);

      const calendarBox = document.createElement("div");
      calendarBox.className = "event-calendar";
      host.appendChild(calendarBox);

      const claimsBox = document.createElement("div");
      claimsBox.className = "event-claims";
      host.appendChild(claimsBox);

      function renderMonthly() {
        const W = 900, H = 180, left = 54, right = 16, top = 20, bottom = 34;
        const plotW = W - left - right, plotH = H - top - bottom;
        const max = Math.max.apply(null, ev.monthly.map(d => d.papers)) * 1.1;
        const X = i => left + (i + 0.5) * (plotW / ev.monthly.length);
        const Y = v => top + plotH - (v / max) * plotH;
        const root = kit.svg("svg", { viewBox: `0 0 ${W} ${H}`, role: "group", "aria-label": "2023 年月度撤稿柱状图" });
        [0, 500, 1000, 1500].forEach(v => {
          const y = Y(v);
          root.appendChild(kit.svg("line", { x1: left, y1: y, x2: W - right, y2: y, stroke: kit.colors.lineLo, "stroke-width": 1 }));
          const t = kit.svg("text", { x: left - 8, y: y + 4, "text-anchor": "end", "font-size": 10.8, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          t.textContent = kit.fmt(v);
          root.appendChild(t);
        });
        ev.monthly.forEach((row, i) => {
          const bw = (plotW / ev.monthly.length) * 0.54;
          const x = X(i) - bw / 2;
          const y = Y(row.papers);
          const rect = kit.svg("rect", {
            x: x, y: y, width: bw, height: top + plotH - y,
            fill: i >= 5 && i <= 7 ? kit.colors.pink : kit.colors.teal,
            "fill-opacity": i >= 5 && i <= 7 ? 0.92 : 0.72,
            stroke: kit.colors.ink, "stroke-width": 0.4,
            tabindex: 0, role: "button"
          });
          const detail = row.label + "共 " + kit.fmt(row.papers) + " 篇；涉及 " + row.publishers + " 家出版社、" + row.journals + " 个期刊。";
          const open = () => kit.openDrill("2023 年 " + row.label, "<p>" + detail + "</p>", "来源：event_2023_monthly.csv");
          rect.addEventListener("click", open);
          rect.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
          rect.addEventListener("mousemove", e => kit.showTip("<b>" + row.label + "</b> · " + kit.fmt(row.papers) + " 篇", e.clientX, e.clientY));
          rect.addEventListener("mouseleave", kit.hideTip);
          root.appendChild(rect);
          const label = kit.svg("text", { x: X(i), y: H - 12, "text-anchor": "middle", "font-size": 10.3, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          label.textContent = MONTHS[i];
          root.appendChild(label);
        });
        monthlyBox.innerHTML = "";
        monthlyBox.appendChild(root);
      }

      function calendarAggregate() {
        const byDate = new Map();
        ev.dailyBatches.forEach(row => {
          if (!publisherBucket(row.publisher, filter)) return;
          const entry = byDate.get(row.date) || { papers: 0, batches: 0, publishers: new Map() };
          entry.papers += row.papers;
          entry.batches += 1;
          entry.publishers.set(row.publisher, (entry.publishers.get(row.publisher) || 0) + row.papers);
          byDate.set(row.date, entry);
        });
        return byDate;
      }

      function colorFor(value) {
        if (!value) return "#f1f4f6";
        if (value < 10) return "#d7e8e8";
        if (value < 50) return "#9fcaca";
        if (value < 200) return "#e3b9d6";
        return "#b57ba6";
      }

      function renderCalendar() {
        const agg = calendarAggregate();
        const cell = 14, gap = 2, left = 30, top = 26;
        const W = left + 53 * (cell + gap) + 8;
        const H = top + 7 * (cell + gap) + 22;
        const root = kit.svg("svg", { viewBox: `0 0 ${W} ${H}`, role: "group", "aria-label": "2023 年同日批次日历热图" });
        const months = ["1月", "2月", "3月", "4月", "5月", "6月", "7月", "8月", "9月", "10月", "11月", "12月"];
        months.forEach((label, i) => {
          const d = new Date(Date.UTC(2023, i, 1));
          const dayIndex = Math.floor((d - new Date(Date.UTC(2023, 0, 1))) / 86400000);
          const week = Math.floor(dayIndex / 7);
          const t = kit.svg("text", { x: left + week * (cell + gap), y: 14, "font-size": 10.3, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          t.textContent = label;
          root.appendChild(t);
        });
        const weekdays = ["日", "一", "二", "三", "四", "五", "六"];
        weekdays.forEach((label, i) => {
          if (i % 2 !== 0) return;
          const t = kit.svg("text", { x: 4, y: top + i * (cell + gap) + 10, "font-size": 10.3, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          t.textContent = label;
          root.appendChild(t);
        });
        for (let day = 0; day < 365; day++) {
          const date = new Date(Date.UTC(2023, 0, 1) + day * 86400000);
          const key = date.toISOString().slice(0, 10);
          const entry = agg.get(key);
          const week = Math.floor(day / 7);
          const weekday = day % 7;
          const x = left + week * (cell + gap);
          const y = top + weekday * (cell + gap);
          const cellNode = kit.svg("rect", {
            x: x, y: y, width: cell, height: cell, rx: 2,
            fill: colorFor(entry ? entry.papers : 0),
            stroke: entry && entry.papers >= 200 ? kit.colors.ink : "transparent",
            "stroke-width": entry && entry.papers >= 200 ? 0.8 : 0,
            tabindex: 0, role: "button"
          });
          const topPublisher = entry ? Array.from(entry.publishers.entries()).sort((a, b) => b[1] - a[1])[0] : null;
          const detail = entry
            ? key + "：" + kit.fmt(entry.papers) + " 篇，" + entry.batches + " 个同日批次；主要出版社 " + topPublisher[0] + "（" + kit.fmt(topPublisher[1]) + " 篇）。"
            : key + "：当前筛选下没有同日批次。";
          const open = () => kit.openDrill("2023-" + key.slice(5), "<p>" + detail + "</p>", "来源：event_2023_same_day_batches.csv");
          const tip = entry
            ? "<b>" + key + "</b> · " + kit.fmt(entry.papers) + " 篇<br><span style=\"color:" + kit.colors.inkLo + "\">" + entry.batches + " 个批次 · " + topPublisher[0] + "</span>"
            : "<b>" + key + "</b> · 无同日批次";
          cellNode.addEventListener("mousemove", e => kit.showTip(tip, e.clientX, e.clientY));
          cellNode.addEventListener("mouseleave", kit.hideTip);
          cellNode.addEventListener("click", open);
          cellNode.addEventListener("keydown", e => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
          root.appendChild(cellNode);
        }
        const legendY = H - 8;
        [["1–9", "#d7e8e8"], ["10–49", "#9fcaca"], ["50–199", "#e3b9d6"], ["200+", "#b57ba6"]].forEach((pair, i) => {
          const x = left + i * 84;
          root.appendChild(kit.svg("rect", { x: x, y: legendY - 8, width: 10, height: 10, fill: pair[1], rx: 2 }));
          const t = kit.svg("text", { x: x + 14, y: legendY, "font-size": 10.3, fill: kit.colors.inkLo, "font-family": "Menlo, Consolas, monospace" });
          t.textContent = pair[0];
          root.appendChild(t);
        });
        calendarBox.innerHTML = "";
        calendarBox.appendChild(root);
      }

      function renderClaims() {
        claimsBox.innerHTML = "";
        const title = document.createElement("div");
        title.className = "module-subtitle";
        title.textContent = "外部治理事件：" + ev.claims.length + " 条可定位声明（日期为公开日期）";
        claimsBox.appendChild(title);
        const list = document.createElement("div");
        list.className = "claim-list";
        ev.claims.forEach(claim => {
          const chip = document.createElement("button");
          chip.type = "button";
          chip.className = "claim-chip" + (claim.tier === "tier1_primary" ? " primary" : "");
          chip.innerHTML = '<span class="cc-date">' + claim.date + "</span><span class=\"cc-org\">" + kit.escapeHtml(claim.org) + "</span>";
          chip.addEventListener("click", () => kit.openDrill(
            claim.date + " · " + claim.org,
            "<p>" + kit.escapeHtml(claim.summary) + "</p><p class=\"drill-note\">本地对应：" + kit.escapeHtml(claim.alignment) + "</p><p class=\"drill-note\">解释边界：" + kit.escapeHtml(claim.limit) + "</p>",
            "来源：event_2023_external_evidence.csv；" + claim.tier
          ));
          chip.addEventListener("mousemove", e => kit.showTip("<b>" + claim.date + " · " + claim.org + "</b><br>" + kit.escapeHtml(claim.summary), e.clientX, e.clientY));
          chip.addEventListener("mouseleave", kit.hideTip);
          list.appendChild(chip);
        });
        claimsBox.appendChild(list);
      }

      renderMonthly();
      renderCalendar();
      renderClaims();
    }
  };
})();
