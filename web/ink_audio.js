// 網頁版配樂與環境聲。用瀏覽器自己的解碼器播放，手機不會因為解碼音樂而卡住，
// 而且音樂等要用到才下載。遊戲端由 src/systems/audio_manager.gd 呼叫。
window.InkAudio = (function () {
  "use strict";
  var AC = window.AudioContext || window.webkitAudioContext;
  var HEAD = 0.1;                       // 檔案前面多接了 0.15 秒，從 0.1 秒處開始循環
  var V = window.INK_BUILD || "dev";

  // 遊戲音效很多同時響時不要爆音：所有聲音出口前都加一個壓限器
  function limiter(c) {
    if (!c.__ink) {
      var d = c.createDynamicsCompressor();
      d.threshold.value = -4; d.knee.value = 4; d.ratio.value = 14; d.attack.value = 0.002; d.release.value = 0.12;
      c.__ink = d; rawConnect.call(d, c.destination);
    }
    return c.__ink;
  }
  var rawConnect = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function (dst) {
    if (dst && dst === this.context.destination && this !== this.context.__ink) {
      arguments[0] = limiter(this.context);
    }
    return rawConnect.apply(this, arguments);
  };

  if (navigator.audioSession) { try { navigator.audioSession.type = "playback"; } catch (e) {} }   // iPhone 靜音鍵開著也有聲音
  var ctx = AC ? new AC() : null, music, amb, bufs = {}, order = [], cur = { m: null, a: null }, want = { m: "", a: "" };
  if (ctx) {
    music = ctx.createGain(); amb = ctx.createGain();
    music.connect(ctx.destination); amb.connect(ctx.destination);
  }

  function load(id) {
    if (!bufs[id]) {
      bufs[id] = fetch("audio/" + id + ".mp3?v=" + V).then(function (r) {
        if (!r.ok) throw new Error(id + " " + r.status);
        return r.arrayBuffer();
      }).then(function (b) {
        return new Promise(function (ok, no) { ctx.decodeAudioData(b, ok, no); });
      }).catch(function (e) { delete bufs[id]; throw e; });
      order.push(id);
      while (order.length > 4) {        // 只留最近幾首，省手機記憶體
        var old = order.shift();
        if (old !== id && old !== want.m && old !== want.a) delete bufs[old];
      }
    }
    return bufs[id];
  }

  function fadeOut(slot, sec) {
    var v = cur[slot]; cur[slot] = null;
    if (!v) return;
    var t = ctx.currentTime; sec = Math.max(sec, 0.03);
    v.g.gain.cancelScheduledValues(t); v.g.gain.setValueAtTime(v.g.gain.value, t);
    v.g.gain.linearRampToValueAtTime(0, t + sec);
    try { v.s.stop(t + sec + 0.05); } catch (e) {}
  }

  function play(slot, bus, id, fade) {
    if (!ctx) return;
    want[slot] = id;
    fadeOut(slot, fade);
    if (!id) return;
    load(id).then(function (b) {
      if (want[slot] !== id) return;    // 下載期間又換了別首
      var s = ctx.createBufferSource(), g = ctx.createGain(), len = (window.INK_LOOPS || {})[id], t = ctx.currentTime;
      s.buffer = b;
      if (len) { s.loop = true; s.loopStart = HEAD; s.loopEnd = HEAD + len; }
      g.gain.setValueAtTime(fade > 0.05 ? 0 : 1, t);
      if (fade > 0.05) g.gain.linearRampToValueAtTime(1, t + fade);
      s.connect(g); g.connect(bus);
      s.start(0, len ? HEAD : 0);
      cur[slot] = { s: s, g: g, id: id };
    }).catch(function (e) { console.warn("配樂載入失敗", e); });
  }

  function wake() { if (ctx && ctx.state !== "running" && !document.hidden) ctx.resume(); }
  ["pointerdown", "touchend", "keydown", "click"].forEach(function (n) { window.addEventListener(n, wake, true); });
  document.addEventListener("visibilitychange", function () {
    if (!ctx) return;
    if (document.hidden) ctx.suspend(); else wake();
  });

  return {
    ctx: ctx, state: function () { return { m: cur.m && cur.m.id, a: cur.a && cur.a.id, ctx: ctx && ctx.state }; },
    wake: wake,
    playMusic: function (id, fade) { play("m", music, id, fade); },
    playAmbience: function (id) { play("a", amb, id, 0.9); },
    setVolumes: function (m, a) { if (ctx) { music.gain.value = m; amb.gain.value = a; } }
  };
})();
