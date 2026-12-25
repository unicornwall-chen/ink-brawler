#!/usr/bin/env python3
"""把配樂與環境聲轉成網頁用 mp3，並在頭尾各多接一小段，讓瀏覽器循環時沒有縫。
用法：python3 tools/web_audio.py build/web/audio      （需要 ffmpeg）
換音樂時只要蓋掉 assets/audio/bgm 裡的 .ogg，發佈時會自動重新轉檔。"""
import glob, json, os, subprocess, sys
PAD = 0.15
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
loops = {}
for src in sorted(glob.glob(root + "/assets/audio/bgm/*.ogg") + glob.glob(root + "/assets/audio/amb/*.ogg")):
    name = os.path.basename(src)[:-4]
    n, rate = (int(x) for x in subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "stream=sample_rate,duration_ts", "-of", "csv=p=0", src], text=True).strip().split(",")[::-1])
    length = n / rate
    cmd = ["ffmpeg", "-v", "error", "-y", "-i", src]
    if not name.startswith("jingle"):
        loops[name] = round(length, 6)
        cmd += ["-filter_complex", f"[0:a]asplit=3[a][b][c];[a]atrim=start={length - PAD:.6f},asetpts=PTS-STARTPTS[t];[c]atrim=end={PAD},asetpts=PTS-STARTPTS[h];[t][b][h]concat=n=3:v=0:a=1"]
    cmd += ["-c:a", "libmp3lame", "-b:a", "96k" if name.startswith("amb") else "128k", os.path.join(out, name + ".mp3")]
    subprocess.check_call(cmd)
with open(os.path.join(out, "loops.js"), "w") as f:
    f.write("window.INK_LOOPS=" + json.dumps(loops) + ";\n")
print(len(loops), "首循環曲完成")
