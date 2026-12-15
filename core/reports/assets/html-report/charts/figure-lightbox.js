(function () {
  "use strict";
  window.ReportCharts = window.ReportCharts || {};

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text != null) node.textContent = text;
    return node;
  }

  window.ReportCharts.figureLightbox = {
    init(data, kit) {
      const figures = Array.from(document.querySelectorAll(".chart-body img"))
        .filter(img => /\.svg(?:[?#]|$)/i.test(img.getAttribute("src") || ""));
      if (!figures.length) return;

      let overlay = document.getElementById("figure-lightbox");
      if (!overlay) {
        overlay = el("div");
        overlay.id = "figure-lightbox";
        overlay.hidden = true;
        overlay.innerHTML =
          '<div class="fl-panel" role="dialog" aria-modal="true" aria-labelledby="fl-title" tabindex="-1">' +
          '<div class="fl-toolbar">' +
          '<div class="fl-title" id="fl-title"></div>' +
          '<div class="fl-actions">' +
          '<button class="fl-btn" type="button" data-fl="out" aria-label="缩小">−</button>' +
          '<span class="fl-scale" data-fl="scale">100%</span>' +
          '<button class="fl-btn" type="button" data-fl="in" aria-label="放大">+</button>' +
          '<button class="fl-btn fl-reset" type="button" data-fl="reset">1:1</button>' +
          '<button class="fl-btn fl-close" type="button" data-fl="close" aria-label="关闭">×</button>' +
          "</div></div>" +
          '<div class="fl-stage" data-fl="stage"><img alt=""></div>' +
          '<div class="fl-hint">滚轮缩放 · 拖动平移 · + / − 缩放 · 0 复位 · Esc 关闭</div>' +
          "</div>";
        document.body.appendChild(overlay);
      }

      const panel = overlay.querySelector(".fl-panel");
      const titleEl = overlay.querySelector("#fl-title");
      const stage = overlay.querySelector(".fl-stage");
      const image = stage.querySelector("img");
      const scaleEl = overlay.querySelector('[data-fl="scale"]');
      const closeBtn = overlay.querySelector('[data-fl="close"]');
      const background = () => [
        document.querySelector("#cover"),
        document.querySelector("#era-rail"),
        document.querySelector("#dash-rail"),
        document.querySelector("#article"),
        document.querySelector("footer")
      ].filter(Boolean);

      let trigger = null;
      let scale = 1;
      let panX = 0;
      let panY = 0;
      let dragging = false;
      let dragStart = null;
      const minScale = 0.5;
      const maxScale = 8;

      function apply() {
        image.style.transform = "translate(" + panX + "px," + panY + "px) scale(" + scale + ")";
        scaleEl.textContent = Math.round(scale * 100) + "%";
      }
      function reset() {
        scale = 1;
        panX = 0;
        panY = 0;
        apply();
      }
      function zoom(factor) {
        scale = Math.max(minScale, Math.min(maxScale, scale * factor));
        apply();
      }
      function open(img) {
        trigger = img;
        const figure = img.closest("figure");
        const heading = figure && figure.querySelector(".chart-title");
        titleEl.textContent = heading ? heading.textContent : (img.getAttribute("alt") || "图像查看");
        image.src = img.currentSrc || img.src;
        image.alt = img.getAttribute("alt") || "";
        reset();
        background().forEach(node => node.setAttribute("inert", ""));
        overlay.removeAttribute("hidden");
        document.body.style.overflow = "hidden";
        panel.focus();
      }
      function close() {
        if (overlay.hasAttribute("hidden")) return;
        overlay.setAttribute("hidden", "");
        background().forEach(node => node.removeAttribute("inert"));
        document.body.style.overflow = "";
        image.removeAttribute("src");
        if (trigger && document.contains(trigger)) trigger.focus();
        trigger = null;
      }

      overlay.querySelectorAll("[data-fl]").forEach(btn => {
        btn.addEventListener("click", () => {
          const action = btn.dataset.fl;
          if (action === "in") zoom(1.25);
          else if (action === "out") zoom(0.8);
          else if (action === "reset") reset();
          else if (action === "close") close();
        });
      });
      overlay.addEventListener("click", e => { if (e.target === overlay) close(); });

      stage.addEventListener("wheel", e => {
        if (overlay.hasAttribute("hidden")) return;
        e.preventDefault();
        zoom(e.deltaY < 0 ? 1.12 : 0.89);
      }, { passive: false });

      stage.addEventListener("pointerdown", e => {
        if (e.button !== 0) return;
        dragging = true;
        dragStart = { x: e.clientX - panX, y: e.clientY - panY };
        stage.setPointerCapture(e.pointerId);
        stage.classList.add("dragging");
      });
      stage.addEventListener("pointermove", e => {
        if (!dragging) return;
        panX = e.clientX - dragStart.x;
        panY = e.clientY - dragStart.y;
        apply();
      });
      function endDrag(e) {
        if (!dragging) return;
        dragging = false;
        stage.classList.remove("dragging");
        if (e && e.pointerId != null && stage.hasPointerCapture(e.pointerId)) {
          stage.releasePointerCapture(e.pointerId);
        }
      }
      stage.addEventListener("pointerup", endDrag);
      stage.addEventListener("pointercancel", endDrag);

      overlay.addEventListener("keydown", e => {
        if (e.key === "Escape") { e.preventDefault(); close(); }
        else if (e.key === "+" || e.key === "=") { e.preventDefault(); zoom(1.25); }
        else if (e.key === "-" || e.key === "_") { e.preventDefault(); zoom(0.8); }
        else if (e.key === "0") { e.preventDefault(); reset(); }
        else if (e.key === "Tab") {
          const focusables = Array.from(panel.querySelectorAll("button"));
          if (!focusables.length) return;
          const first = focusables[0];
          const last = focusables[focusables.length - 1];
          if (e.shiftKey && document.activeElement === first) { e.preventDefault(); last.focus(); }
          else if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first.focus(); }
        }
      });

      figures.forEach(img => {
        img.classList.add("zoomable");
        img.tabIndex = 0;
        img.setAttribute("role", "button");
        img.setAttribute("aria-label", "放大查看：" + (img.getAttribute("alt") || "图像"));
        img.addEventListener("click", () => open(img));
        img.addEventListener("keydown", e => {
          if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(img); }
        });
      });
    }
  };
})();
