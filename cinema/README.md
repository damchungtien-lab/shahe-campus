# 《沙河 · 风的来信》实机预告片

放映母版为 build/Film/WindLetters-Trailer.mp4。另提供标准 16∶9 黑边版、校验值和署名文件。影片拍摄自 0.6.0 的校园世界，使用独立摄影机取景，角色动作来自游戏控制器。引擎录制采用固定时钟。人物活动和交通会随状态发生变化，重新拍摄可能出现不同路人或不同天气相位。

## 从已烘焙的游戏工程重拍

1. 在工程根目录准备 Python 3.11、Godot 4.8 Windows 控制台版、Vulkan 显卡和至少 10 GB 可用空间。
2. 安装 numpy scipy Pillow opencv-python soundfile imageio-ffmpeg。各项素材均已随项目提供。
3. 从项目根运行以下 PowerShell 命令。默认路径为 .tools 下的 Godot 控制台版，也可传入 -Engine 指定路径。

```powershell
python -m pip install numpy scipy Pillow opencv-python soundfile imageio-ffmpeg
.\cinema\record.ps1
```

用 -Proof 只出调色预览。已有胶片缓存时用 -SkipRecord 跳过重拍，用 -SkipMix 复用配乐。开发者录制使用单独的测试存档。原始连续帧和预览在 .cache 中，只读当前游戏项目。成片和字幕授权说明保存在 build/Film。

## 剪辑与核对

- shots.py 以 96 BPM 记录配乐和摄影计划。第一卷从世纪之钟到南湖，第二卷是校道、飞行与归来。angles 卷用于补拍，保留电动自行车、野鸭和三段连续驾驶。单帧为 2560 × 1440，逐镜头裁成宽银幕。轨道控制见 game/scripts/director.gd。
- music.py 生成钢琴、弦乐、铜管、低频、打击及拟音分轨，混音在 .cache/film/score.wav。剧场镜头使用实际游戏内的钢琴音。没有使用第三方录音或商业音乐。
- edit.py 与 titles.py 按镜头调色、制作字标和动作片尾。使用 imageio-ffmpeg 提供的 FFmpeg 编码，避免依赖特定系统路径。
- check.py 逐帧解码，校验帧数、长度、音频电平、黑帧及定格，并保存两份取样图供人工复核。重拍后需要检查行人和车辆的遮挡。
- 对外分享时请保留 CREDITS.txt 和视频元数据。具体模型、数据和字体来源另见工程根目录 THIRD-PARTY-NOTICES.md。

