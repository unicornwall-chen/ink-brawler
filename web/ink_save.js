// 存檔匯出、匯入。遊戲端由 src/systems/save_game.gd 呼叫。
window.InkSave = {
  exportFile: function (name, text) {
    var blob = new Blob([text], { type: "application/json" });
    var file = window.File ? new File([blob], name, { type: "application/json" }) : null;
    // iPhone 加到主畫面後不能直接下載，改用分享選單「儲存到檔案」
    if (file && /iPhone|iPad|iPod/.test(navigator.userAgent) && navigator.canShare && navigator.canShare({ files: [file] })) {
      navigator.share({ files: [file] }).catch(function () {});
      return;
    }
    var a = document.createElement("a");
    a.href = URL.createObjectURL(blob); a.download = name;
    document.body.appendChild(a); a.click(); a.remove();
    setTimeout(function () { URL.revokeObjectURL(a.href); }, 10000);
  },
  importFile: function (cb) {
    var i = document.createElement("input");
    i.type = "file"; i.accept = ".json,application/json"; i.style.display = "none";
    i.onchange = function () {
      if (i.files[0]) i.files[0].text().then(function (t) { cb(t); });
      i.remove();
    };
    document.body.appendChild(i); i.click();
  }
};
