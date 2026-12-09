/* Classroom deck runtime: classic script, no modules, no network requests. */
(function () {
  'use strict';

  var DATA = window.DECK_DATA || { meta: {}, values: {}, sources: {} };
  var stage = document.getElementById('stage');
  var deck = document.getElementById('deck');
  var slides = Array.prototype.slice.call(document.querySelectorAll('.slide'));
  var total = slides.length;
  var current = 0;

  var overview = document.getElementById('overview');
  var overviewGrid = document.getElementById('overview-grid');
  var help = document.getElementById('help');
  var notesPanel = document.getElementById('notes-panel');
  var notesText = document.getElementById('notes-text');
  var live = document.getElementById('live');
  var progress = document.getElementById('progress');

  function announce(message) {
    if (!live) return;
    live.textContent = '';
    window.setTimeout(function () { live.textContent = message; }, 30);
  }

  function formatValue(value, format) {
    var number = Number(value);
    if (!isFinite(number)) return String(value);
    switch (format) {
      case 'int':
        return new Intl.NumberFormat('en-US').format(number);
      case 'pct1':
        return number.toFixed(1) + '%';
      case 'pp1':
        return number.toFixed(1);
      case 'signed1': {
        var abs = Math.abs(number).toFixed(1);
        if (number > 0) return '+' + abs;
        if (number < 0) return '−' + abs;
        return abs;
      }
      case 'raw2':
        return number.toFixed(2);
      case 'num':
        return String(value);
      default:
        return String(value);
    }
  }

  function bindData() {
    Array.prototype.forEach.call(document.querySelectorAll('[data-key]'), function (node) {
      var key = node.getAttribute('data-key');
      if (!Object.prototype.hasOwnProperty.call(DATA.values, key)) return;
      var value = DATA.values[key];
      if (Array.isArray(value)) return;
      node.textContent = formatValue(value, node.getAttribute('data-format'));
    });

    Array.prototype.forEach.call(document.querySelectorAll('[data-meta]'), function (node) {
      var key = node.getAttribute('data-meta');
      var value = DATA.meta ? DATA.meta[key] : '';
      node.textContent = value && String(value).trim() ? value : '〔待填〕';
    });
  }

  function fitStage() {
    var scale = Math.min(window.innerWidth / 1600, window.innerHeight / 900);
    document.documentElement.style.setProperty('--deck-scale', String(scale));
  }

  function parseHash() {
    var match = window.location.hash.match(/^#s(\d{2})$/i);
    if (!match) return 0;
    var index = Number(match[1]) - 1;
    return index >= 0 && index < total ? index : 0;
  }

  function updatePageNumbers() {
    Array.prototype.forEach.call(document.querySelectorAll('[data-page-current]'), function (node) {
      node.textContent = String(current + 1);
    });
    Array.prototype.forEach.call(document.querySelectorAll('[data-page-total]'), function (node) {
      node.textContent = String(total);
    });
  }

  function updateProgress() {
    if (!progress) return;
    Array.prototype.forEach.call(progress.children, function (segment, index) {
      segment.classList.toggle('is-current', index === current);
    });
  }

  function updateOverviewCurrent() {
    if (!overviewGrid) return;
    Array.prototype.forEach.call(overviewGrid.children, function (card, index) {
      card.classList.toggle('is-current', index === current);
    });
  }

  function updateNotes() {
    if (!notesText) return;
    var notes = slides[current] ? slides[current].querySelector('.notes') : null;
    notesText.textContent = notes ? notes.textContent.trim() : '';
  }

  function show(index, options) {
    options = options || {};
    index = Math.max(0, Math.min(total - 1, index));
    current = index;

    slides.forEach(function (slide, slideIndex) {
      var active = slideIndex === index;
      slide.classList.toggle('is-active', active);
      slide.setAttribute('aria-hidden', active ? 'false' : 'true');
    });

    updatePageNumbers();
    updateProgress();
    updateOverviewCurrent();
    updateNotes();

    if (options.updateHash !== false) {
      var hash = '#s' + String(index + 1).padStart(2, '0');
      try {
        window.history.replaceState(null, '', hash);
      } catch (error) {
        /* file:// in some browsers refuses replaceState; hash routing still works on load. */
      }
    }

    if (options.focus !== false) {
      var title = slides[index].querySelector('h1, h2');
      if (title) title.focus({ preventScroll: true });
    }
  }

  function next() {
    show(Math.min(total - 1, current + 1));
  }

  function prev() {
    show(Math.max(0, current - 1));
  }

  function firstBackup() {
    for (var i = 0; i < total; i += 1) {
      if (slides[i].getAttribute('data-kind') === 'backup') return i;
    }
    return total - 1;
  }

  function buildProgress() {
    if (!progress) return;
    slides.forEach(function (slide) {
      var segment = document.createElement('span');
      segment.className = 'progress-seg ' +
        (slide.getAttribute('data-kind') === 'backup' ? 'is-backup' : 'is-main');
      progress.appendChild(segment);
    });
  }

  function buildOverview() {
    if (!overviewGrid) return;
    slides.forEach(function (slide, index) {
      var card = document.createElement('button');
      card.type = 'button';
      card.className = 'overview-card';
      card.setAttribute('data-index', String(index));

      var number = document.createElement('span');
      number.className = 'ov-no';
      number.textContent = (slide.getAttribute('data-kind') === 'backup' ? '备份 · ' : '主片 · ') +
        String(index + 1).padStart(2, '0');

      var title = document.createElement('span');
      title.className = 'ov-title';
      var heading = slide.querySelector('h1, h2');
      title.textContent = heading ? heading.textContent.trim() : '';

      card.appendChild(number);
      card.appendChild(title);
      card.addEventListener('click', function () {
        show(index);
        closeOverlays();
      });
      overviewGrid.appendChild(card);
    });
  }

  function openOverview() {
    if (!overview) return;
    overview.hidden = false;
    updateOverviewCurrent();
    announce('总览已打开');
    var card = overviewGrid ? overviewGrid.children[current] : null;
    if (card && card.focus) card.focus();
  }

  function toggleOverview() {
    if (!overview) return;
    if (overview.hidden) openOverview();
    else {
      overview.hidden = true;
      announce('总览已关闭');
    }
  }

  function toggleHelp() {
    if (!help) return;
    help.hidden = !help.hidden;
    announce(help.hidden ? '帮助已关闭' : '帮助已打开');
  }

  function toggleNotes() {
    if (!notesPanel) return;
    notesPanel.hidden = !notesPanel.hidden;
    updateNotes();
    announce(notesPanel.hidden ? '备注已关闭' : '备注已打开');
  }

  function closeOverlays() {
    var closed = false;
    if (overview && !overview.hidden) { overview.hidden = true; closed = true; }
    if (help && !help.hidden) { help.hidden = true; closed = true; }
    if (closed) {
      announce('浮层已关闭');
      var title = slides[current].querySelector('h1, h2');
      if (title) title.focus({ preventScroll: true });
    }
  }

  function toggleFullscreen() {
    if (!document.fullscreenElement) {
      var request = document.documentElement.requestFullscreen || document.documentElement.webkitRequestFullscreen;
      if (request) {
        var result = request.call(document.documentElement);
        if (result && result.catch) result.catch(function () {});
      }
    } else {
      var exit = document.exitFullscreen || document.webkitExitFullscreen;
      if (exit) {
        var closing = exit.call(document);
        if (closing && closing.catch) closing.catch(function () {});
      }
    }
  }

  function toggleFlow() {
    var funnel = document.querySelector('.funnel');
    if (!funnel) return;
    funnel.classList.toggle('is-open');
    var open = funnel.classList.contains('is-open');
    var button = document.querySelector('[data-action="toggle-flow"]');
    if (button) button.textContent = open ? '收起辅助样本' : '展开辅助样本';
    announce(open ? '辅助样本已展开' : '辅助样本已收起');
  }

  function initMonthlyChart() {
    var frame = document.querySelector('[data-chart="event2023-monthly"]');
    var values = DATA.values['event2023.monthly'];
    if (!frame || !Array.isArray(values) || !values.length) return;
    var max = Math.max.apply(null, values.map(Number));
    values.forEach(function (value, index) {
      var bar = document.createElement('span');
      bar.className = 'monthly-bar';
      bar.style.setProperty('--h', Math.max(4, (Number(value) / max) * 100) + '%');
      bar.setAttribute('data-month', (index + 1) + '月');
      bar.title = (index + 1) + '月：' + value + ' 篇';
      frame.appendChild(bar);
    });
    frame.setAttribute('aria-label', '2023 年十二个月撤稿数量柱状图；峰值出现在七月、八月与十二月');
  }

  function initBatchBars() {
    Array.prototype.forEach.call(document.querySelectorAll('.batch-bar, .stacked-bar'), function (bar) {
      Array.prototype.forEach.call(bar.querySelectorAll('[data-key]'), function (segment) {
        var value = Number(DATA.values[segment.getAttribute('data-key')]);
        if (isFinite(value)) segment.style.setProperty('--v', String(value));
      });
    });
  }

  function initNetworkChart() {
    var values = DATA.values;
    var maxMulti = Math.max(
      Number(values['network.multiYearMultiplierCase']),
      Number(values['network.multiYearMultiplierControl'])
    );
    var maxExcess = Math.max(
      Number(values['network.excessPer1000Case']),
      Number(values['network.excessPer1000Control'])
    );
    var setWidth = function (series, value, max) {
      var bar = document.querySelector('[data-series="' + series + '"]');
      if (bar && isFinite(value) && max > 0) {
        bar.style.width = Math.max(2, (value / max) * 100) + '%';
      }
    };
    setWidth('multi-case', Number(values['network.multiYearMultiplierCase']), maxMulti);
    setWidth('multi-control', Number(values['network.multiYearMultiplierControl']), maxMulti);
    setWidth('excess-case', Number(values['network.excessPer1000Case']), maxExcess);
    setWidth('excess-control', Number(values['network.excessPer1000Control']), maxExcess);
  }

  function initThreshold() {
    var bar = document.querySelector('[data-chart="threshold"]');
    if (!bar) return;
    var low = Number(DATA.values['batch.thresholdShareLow']);
    var high = Number(DATA.values['batch.thresholdShareHigh']);
    var marker = Number(DATA.values['batch.megaShare']);
    var position = function (value) {
      return Math.max(0, Math.min(100, ((value - 50) / 20) * 100)) + '%';
    };
    bar.style.setProperty('--low', position(low));
    bar.style.setProperty('--high', position(high));
    bar.style.setProperty('--marker', position(marker));
  }

  function initCharts() {
    initMonthlyChart();
    initBatchBars();
    initNetworkChart();
    initThreshold();
  }

  function wireControls() {
    Array.prototype.forEach.call(document.querySelectorAll('[data-action]'), function (button) {
      button.addEventListener('click', function (event) {
        event.stopPropagation();
        switch (button.getAttribute('data-action')) {
          case 'prev': prev(); break;
          case 'next': next(); break;
          case 'overview': toggleOverview(); break;
          case 'notes': toggleNotes(); break;
          case 'fullscreen': toggleFullscreen(); break;
          case 'help': toggleHelp(); break;
          case 'close-overview': overview.hidden = true; break;
          case 'close-help': help.hidden = true; break;
          case 'close-notes': notesPanel.hidden = true; break;
          case 'toggle-flow': toggleFlow(); break;
          default: break;
        }
      });
    });
  }

  function wireKeyboard() {
    document.addEventListener('keydown', function (event) {
      if (event.metaKey || event.ctrlKey || event.altKey) return;
      var tag = (event.target && event.target.tagName ? event.target.tagName : '').toLowerCase();
      if (tag === 'input' || tag === 'textarea' || tag === 'select') return;
      if ((tag === 'button' || tag === 'a') && (event.key === ' ' || event.key === 'Enter')) return;

      switch (event.key) {
        case 'ArrowRight':
        case 'PageDown':
          next();
          event.preventDefault();
          break;
        case ' ':
          next();
          event.preventDefault();
          break;
        case 'ArrowLeft':
        case 'PageUp':
          prev();
          event.preventDefault();
          break;
        case 'Home':
          show(0);
          event.preventDefault();
          break;
        case 'End':
          show(total - 1);
          event.preventDefault();
          break;
        case 'b':
        case 'B':
          show(firstBackup());
          event.preventDefault();
          break;
        case 'f':
        case 'F':
          toggleFullscreen();
          event.preventDefault();
          break;
        case 'o':
        case 'O':
          toggleOverview();
          event.preventDefault();
          break;
        case 'n':
        case 'N':
          toggleNotes();
          event.preventDefault();
          break;
        case '?':
          toggleHelp();
          event.preventDefault();
          break;
        case 'Escape':
          closeOverlays();
          if (notesPanel && !notesPanel.hidden) notesPanel.hidden = true;
          event.preventDefault();
          break;
        default:
          break;
      }
    });
  }

  function wirePointer() {
    if (!deck) return;

    deck.addEventListener('click', function (event) {
      if (event.target.closest('button, a, [data-interactive], input, textarea, select')) return;
      if (event.clientX < window.innerWidth / 2) prev();
      else next();
    });

    var touchStart = null;
    deck.addEventListener('touchstart', function (event) {
      if (event.touches.length === 1) touchStart = event.touches[0].clientX;
    }, { passive: true });

    deck.addEventListener('touchend', function (event) {
      if (touchStart === null || !event.changedTouches.length) return;
      var delta = event.changedTouches[0].clientX - touchStart;
      touchStart = null;
      if (Math.abs(delta) < 40) return;
      if (event.target.closest('button, a, [data-interactive]')) return;
      if (delta < 0) next();
      else prev();
    }, { passive: true });
  }

  function init() {
    bindData();
    fitStage();
    buildProgress();
    buildOverview();
    initCharts();
    wireControls();
    wireKeyboard();
    wirePointer();
    updatePageNumbers();
    show(parseHash(), { updateHash: false });
    window.addEventListener('resize', fitStage);
    window.addEventListener('hashchange', function () {
      show(parseHash(), { updateHash: false });
    });
    if (stage) stage.setAttribute('aria-live', 'off');
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
}());
