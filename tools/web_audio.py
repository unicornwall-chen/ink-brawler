#!/usr/bin/env python3
"""把聲音轉成網頁用的 mp3。用法：python3 tools/web_audio.py build/web/audio      （需要 ffmpeg）
・配樂、環境聲：一首一檔，頭尾各多接一小段，瀏覽器循環時沒有縫。
・音效、語音：全部接成 sfx.mp3、voice.mp3 兩個長檔，用 sounds.js 記錄每段的位置，手機只要各下載一次。
換聲音時只要蓋掉 assets/audio 裡的檔案，發佈時會自動重新轉檔。"""
import array, glob, json, math, os, subprocess, sys

PAD, RATE, GAP, MARK = 0.15, 44100, 0.06, 0.5
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
FF = ["ffmpeg", "-v", "error", "-y"]

loops = {}
for src in sorted(glob.glob(root + "/assets/audio/bgm/*.ogg") + glob.glob(root + "/assets/audio/amb/*.ogg")):
    name = os.path.basename(src)[:-4]
    rate, n = (int(x) for x in subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "stream=sample_rate,duration_ts", "-of", "csv=p=0", src], text=True).strip().split(","))
    length = n / rate
    cmd = FF + ["-i", src]
    if not name.startswith("jingle"):
        loops[name] = round(length, 6)
        cmd += ["-filter_complex", f"[0:a]asplit=3[a][b][c];[a]atrim=start={length - PAD:.6f},asetpts=PTS-STARTPTS[t];[c]atrim=end={PAD},asetpts=PTS-STARTPTS[h];[t][b][h]concat=n=3:v=0:a=1"]
    subprocess.check_call(cmd + ["-c:a", "libmp3lame", "-b:a", "96k" if name.startswith("amb") else "128k", os.path.join(out, name + ".mp3")])

sounds = {}
for sheet, pattern, rate in (("sfx", "/assets/audio/sfx/*.wav", "96k"), ("voice", "/assets/audio/voice/*.ogg", "80k")):
    pcm = array.array("h", bytes(int(MARK * RATE) * 2))
    # 開頭放一聲記號。各家瀏覽器解 mp3 會差幾十毫秒，播放器找到記號就能校正到準
    for i in range(int(0.004 * RATE)):
        pcm.append(int(29000 * math.sin(2 * math.pi * 3000 * i / RATE)))
    pcm.extend(array.array("h", bytes(int(MARK * RATE) * 2)))
    for src in sorted(glob.glob(root + pattern)):
        raw = array.array("h", subprocess.check_output(FF[:-1] + ["-i", src, "-ac", "1", "-ar", str(RATE), "-f", "s16le", "-"]))
        sounds[os.path.basename(src).rsplit(".", 1)[0]] = [0 if sheet == "sfx" else 1, round(len(pcm) / RATE, 5), round(len(raw) / RATE, 4)]
        pcm.extend(raw)
        pcm.extend(array.array("h", bytes(int(GAP * RATE) * 2)))
    p = subprocess.Popen(FF + ["-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libmp3lame", "-b:a", rate, os.path.join(out, sheet + ".mp3")], stdin=subprocess.PIPE)
    p.communicate(pcm.tobytes())
    if p.returncode:
        sys.exit("轉檔失敗：" + sheet)

with open(os.path.join(out, "sounds.js"), "w") as f:
    f.write("window.INK_LOOPS=" + json.dumps(loops) + ";\nwindow.INK_MARK=" + str(MARK) + ";\nwindow.INK_SOUNDS=" + json.dumps(sounds, separators=(",", ":")) + ";\n")
print(len(loops), "首循環曲、", len(sounds), "個音效與語音完成")
