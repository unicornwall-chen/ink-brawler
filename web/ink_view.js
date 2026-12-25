// 畫面大小與方向：手機不管直拿橫拿，都把遊戲鋪滿整個螢幕。
// 直拿時把整個遊戲轉 90 度；瀏海與手勢列的寬度交給遊戲，讓按鈕往內讓開。
window.InkView = (function () {
  var root = document.documentElement;
  var touch = window.matchMedia("(pointer: coarse)").matches;
  var standalone = !!(navigator.standalone || window.matchMedia("(display-mode: fullscreen), (display-mode: standalone)").matches);
  var v = { w: window.innerWidth, h: window.innerHeight, rot: false, touch: touch, standalone: standalone };
  var probe = null, inset = [0, 0, 0, 0];

  function px(s) { return parseFloat(s) || 0; }
  function layout() {
    var W = window.innerWidth, H = window.innerHeight;
    if (!probe && document.body) {
      probe = document.createElement("div");
      probe.style.cssText = "position:fixed;left:0;top:0;width:0;height:100vh;visibility:hidden;pointer-events:none;" +
        "padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)";
      document.body.appendChild(probe);
    }
    if (probe) {
      var c = getComputedStyle(probe);
      inset = [px(c.paddingTop), px(c.paddingRight), px(c.paddingBottom), px(c.paddingLeft)];
      // 從主畫面開啟的 iPhone，innerHeight 會少算狀態列那一條
      if (standalone && touch) H = Math.max(H, Math.round(px(c.height)));
    }
    v.rot = touch && H > W;
    v.w = v.rot ? H : W;
    v.h = v.rot ? W : H;
    root.classList.toggle("rot", v.rot);
    root.style.setProperty("--w", v.w + "px");
    root.style.setProperty("--h", v.h + "px");
    root.style.setProperty("--sw", W + "px");
  }
  // 螢幕座標換成遊戲座標（直拿時遊戲的上緣在手機右側）
  v.map = function (x, y) { return v.rot ? [y, v.h - x] : [x, y]; };
  // 左、上、右、下各佔畫面多少比例
  v.safe = function () {
    var t = inset[0], r = inset[1], b = inset[2], l = inset[3];
    var g = v.rot ? [t, r, b, l] : [l, t, r, b];
    return [g[0] / v.w, g[1] / v.h, g[2] / v.w, g[3] / v.h].map(function (n) { return n.toFixed(4); }).join(",");
  };
  v.layout = layout;
  function later() { layout(); setTimeout(layout, 120); setTimeout(layout, 450); }   // iPhone 轉向後尺寸會晚一點才更新
  window.addEventListener("resize", later);
  window.addEventListener("orientationchange", later);
  document.addEventListener("fullscreenchange", later);
  if (window.visualViewport) window.visualViewport.addEventListener("resize", later);
  document.addEventListener("DOMContentLoaded", later);
  layout();
  return v;
})();
