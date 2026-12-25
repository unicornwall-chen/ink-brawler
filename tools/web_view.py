#!/usr/bin/env python3
"""把 Godot 匯出的 index.js 接到 web/ink_view.js：畫布大小與觸控座標改由 InkView 決定。
找不到要改的地方就停下來，避免換 Godot 版本後悄悄失效。"""
import sys

CHANGES = [
    ("width=window.innerWidth*scale;height=window.innerHeight*scale",
     "width=Math.round(InkView.w*scale);height=Math.round(InkView.h*scale)"),
    ("computePosition:function(evt,rect){const canvas=GodotConfig.canvas;",
     "computePosition:function(evt,rect){const canvas=GodotConfig.canvas;"
     "if(InkView.rot){const p=InkView.map(evt.clientX,evt.clientY);return[p[0]*canvas.width/InkView.w,p[1]*canvas.height/InkView.h]}"),
]
path = sys.argv[1]
js = open(path, encoding="utf8").read()
for old, new in CHANGES:
    if js.count(old) != 1:
        sys.exit("web_view.py：在 %s 找不到唯一的「%s」" % (path, old[:48]))
    js = js.replace(old, new)
open(path, "w", encoding="utf8").write(js)
print("web_view.py：畫布大小與觸控座標已接到 ink_view.js")
