// 網頁版的聲音全部由這裡播放：配樂、環境聲、音效、語音。
// Godot 內建的網頁音效輸出在部分瀏覽器是無聲的，所以改用瀏覽器自己的播放器。
// 遊戲端由 src/systems/audio_manager.gd 呼叫。
window.InkAudio = (function () {
  "use strict";
  var AC = window.AudioContext || window.webkitAudioContext;
  var HEAD = 0.1, V = window.INK_BUILD || "dev", SOUNDS = window.INK_SOUNDS || {}, MARK = window.INK_MARK || 0;
  if (navigator.audioSession) { try { navigator.audioSession.type = "playback"; } catch (e) {} }   // iPhone 靜音鍵開著也有聲音
  var ctx = AC ? new AC() : null, out, bus = {}, bufs = {}, order = [], cur = { m: null, a: null }, want = { m: "", a: "" };
  var sheets = [null, null], shift = [0, 0], variants = {}, last = {}, live = 0;

  if (ctx) {
    // 很多聲音同時響時不爆音：出口前加壓限器
    out = ctx.createDynamicsCompressor();
    out.threshold.value = -5; out.knee.value = 5; out.ratio.value = 12; out.attack.value = 0.002; out.release.value = 0.14;
    out.connect(ctx.destination);
    ["music", "amb", "sfx", "voice"].forEach(function (n) { bus[n] = ctx.createGain(); bus[n].connect(out); });
  }

  function get(file) {
    return fetch("audio/" + file + ".mp3?v=" + V).then(function (r) {
      if (!r.ok) throw new Error(file + " " + r.status);
      return r.arrayBuffer();
    }).then(function (b) { return new Promise(function (ok, no) { ctx.decodeAudioData(b, ok, no); }); });
  }

  // ---------- 音效與語音 ----------
  Object.keys(SOUNDS).forEach(function (n) {
    var base = n.replace(/_\d+$/, "");
    (variants[n] = variants[n] || []).push(n);
    if (base !== n) (variants[base] = variants[base] || []).push(n);
  });
  function loadSheet(i, file, tries) {
    if (!ctx) return;
    get(file).then(function (b) {
      var d = b.getChannelData(0), end = Math.min(d.length, Math.floor(b.sampleRate * MARK * 1.6));
      for (var k = 0; k < end; k++) if (Math.abs(d[k]) > 0.25) { shift[i] = k / b.sampleRate - MARK; break; }
      sheets[i] = b;
    }).catch(function (e) { if (tries > 0) setTimeout(function () { loadSheet(i, file, tries - 1); }, 1500); else console.warn("聲音載入失敗", e); });
  }
  loadSheet(0, "sfx", 3); loadSheet(1, "voice", 3);

  // 回傳實際長度（秒），沒播成回傳 0
  function playSound(id, vol, pitch, pan) {
    var list = variants[id];
    if (!ctx || !list || ctx.state !== "running" || live > 36) return 0;
    var n = list[Math.floor(Math.random() * list.length)];
    if (list.length > 1 && last[id] === n) n = list[(list.indexOf(n) + 1) % list.length];
    last[id] = n;
    var s = SOUNDS[n], b = sheets[s[0]];
    if (!b) return 0;
    var src = ctx.createBufferSource(), g = ctx.createGain(), node = g;
    src.buffer = b; src.playbackRate.value = pitch; g.gain.value = vol;
    src.connect(g);
    if (pan && ctx.createStereoPanner) { var p = ctx.createStereoPanner(); p.pan.value = Math.max(-1, Math.min(1, pan)); g.connect(p); node = p; }
    node.connect(s[0] ? bus.voice : bus.sfx);
    src.start(0, Math.max(0, s[1] + shift[s[0]]), s[2]);
    live++; src.onended = function () { live--; node.disconnect(); };
    return s[2] / pitch;
  }

  // ---------- 配樂與環境聲 ----------
  function load(id) {
    if (!bufs[id]) {
      bufs[id] = get(id).catch(function (e) { delete bufs[id]; throw e; });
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
  function play(slot, to, id, fade) {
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
      s.connect(g); g.connect(to);
      s.start(0, len ? HEAD : 0);
      cur[slot] = { s: s, g: g, id: id };
    }).catch(function (e) { console.warn("配樂載入失敗", e); });
  }

  function wake() { if (ctx && ctx.state !== "running" && !document.hidden) ctx.resume(); }
  ["pointerdown", "touchstart", "touchend", "keydown", "click"].forEach(function (n) { window.addEventListener(n, wake, true); });
  document.addEventListener("visibilitychange", function () {
    if (!ctx) return;
    if (document.hidden) ctx.suspend(); else wake();
  });

  return {
    ctx: ctx, out: out, wake: wake,
    state: function () { return { m: cur.m && cur.m.id, a: cur.a && cur.a.id, ctx: ctx && ctx.state, sheets: sheets.map(function (b) { return b ? +b.duration.toFixed(1) : 0; }), shift: shift.map(function (x) { return +x.toFixed(4); }) }; },
    playMusic: function (id, fade) { play("m", bus.music, id, fade); },
    playAmbience: function (id) { play("a", bus.amb, id, 0.9); },
    playSound: playSound,
    setVolumes: function (m, s, v) { if (ctx) { bus.music.gain.value = m; bus.sfx.gain.value = s; bus.amb.gain.value = s * 0.8; bus.voice.gain.value = v; } }
  };
})();
