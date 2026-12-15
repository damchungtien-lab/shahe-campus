# 沙河 · 风的来信 0.12.0

Windows x64 校园漫游游戏。基于 [上游主分支 9574bc5](https://github.com/damchungtien-lab/shahe-campus/tree/9574bc51036f904d7425cf14369fa0ea89bf4b7a) 在本地继续开发。校区建筑以 2026 年秋季为基准，时间、天气、校园公告和校园服务可选联网。非校方产品。

[运行与按键说明](docs/运行说明.txt) · [校园服务与接口核对](docs/校园服务.md) · [0.4 开发与验收](docs/此刻沙河.md) · [校区考据](docs/RESEARCH.md) · [素材许可](THIRD-PARTY-NOTICES.md)

## 开始玩

本机双击根目录的 **启动沙河.cmd** 或打开 build/WindLetters/Shahe.exe，或把 build/Shahe-0.12.0-win64.zip 完整解压后运行。exe 与 pck 放在一起。初次启动会花时间编译着色器。普通漫游无需联网。建议从“高”画质开始，掉帧可改“均衡”或用 Low.cmd。Esc 暂停，F1 查操作，F5 保存。

- **天气与出行**。F9 雨季，F8 雪景，F10 放晴。空手在室外步行会自动撑伞，F2 手动开合。雨雪天留出更长的制动距离。在自行车或汽车上按 F，停稳后自动下车，刹停中再按 F 取消。
- **途中补给**。O 查看体力、水分、饱腹、衣物湿度和随身重量。M → F3 → Enter 前往最近的游戏饮水点，面对出水口站稳按 E，空手捧水喝，手持水壶就接满。想带水出发，先把水壶收进背包再传送。[日常体验与测试](docs/日常体验.md)
- **攀爬与拳击**。按 M 再按 Y，选翻墙、攀台或拳击后按 Enter。空格抓沿，再按攀上，A / D 横移，X 松手。拳靶前点左键或 K，按住 Y 练习格挡。[物品与训练区](docs/物品与训练区.md)
- **背包**。按 M 再按 O 找物品。U 拿起，O 打开背包，Enter 收纳或取出，F5 保存。Home 回到世纪之钟，右前方有篮球、快递箱和水壶。靠近按 U 拿起或放下，X 松手，左键或 K 使用。Tab 可恢复小地图和按键提示。
- **徒手与翻越**。空手时轻点左键或 K 出拳，击中行人会触发巡查。E 翻越敞开的金色窗框，高处落地可能受伤。详见[动作与碰撞验证](docs/动作与碰撞.md)。
- **球场对抗**。M 打开地图，按两次 E 找到「校园生活」里的球场。到场按 E，按住左键或 K，绿区松开。Q 切换单练和对抗，X 离场，J 查看运动纪录。
- **弹钢琴和录奏**。在咏曼剧场靠近钢琴按 E，Z / X 切换音区，R 录奏，P 回放。MIDI 存在存档的 Music 目录。
- **探索楼宇**。M 打开地图，按一次 Q 进入「楼宇入口」，用 Page Up / Page Down 翻页，Enter 前往。靠近电梯按 E，用 W / S 选层，Enter 确认。图书馆可从 B2 走到 6F。楼内活动牌提供问答、点餐、休息等互动。
- **游泳计时**。M 打开地图，按两次 E 切到「校园生活」，选择游泳馆。下水后按 H 进入 50 米往返计时，W 出发，Shift 加速。
- **查校园服务**。标题或漫游时按 I，再按 Enter 启用。图书馆显示沙河校区预约余位、在馆人数、空闲研讨间和寄存柜。食堂按日常营业时间判断供餐，校车按日常时刻表推算下一班，尚无实时客流或车辆定位。I 页按 1 / 2 / 3 标记图书馆、东区食堂、西区食堂。
- **切换场景**。F6 白天，F7 夜晚，F8 雪景，F9 雨季，F10 放晴。先按 F7 再按 F8 就能看雪夜。按键会退出天气同步，校园查询继续按北京时间更新。
- **看看此刻的沙河**。在标题画面按 L，用 Enter 开启同步，再按 L 回到校园。按 T 快进或 R 换天气会退出同步。公告栏前按 E 能读到公开标题。L 页面按 O 可打开原网站查详细时间。
- **拍下今天**。L 页面按 G 前往今日机位，P 举机，取景框变青且显示目标地标后按空格。再按 P 收起相机。每日一个邮戳，北京时间零点换地点，八处机位轮换。J 打开手记，E 切到相册，O 打开原图目录。
- **第一条路线**。先拍世纪之钟，沿中轴向北到南湖看鸭子，再去天空之镜拍主楼倒影，向东进图书馆仰拍穹顶。J 来信页选中任一封，Enter 前往参考机位，F 只做标记。收齐八封信后在天空之镜南岸按 E 看自己的毕业放映。
- **换个玩法**。WASD 移动，Shift 冲刺，V 切视角。空地按 1、2、3、4 分别骑自行车、开轿车、放飞滑翔机、骑电动自行车。F 上下车，滑翔时 E/Q 升降。M 地图，G 计时挑战，X 取消。靠近人物、猫、公告栏或剧场钢琴按 E。南湖游泳时 H 唤鱼，Q 下潜，E 上浮。

[上游发行页](https://github.com/damchungtien-lab/shahe-campus/releases/latest) · [上游操作说明](docs/PLAY.txt) · [图书馆版本说明](docs/releases/v0.3.1.md)

[楼宇入口地图](docs/screenshots/entrances.png) · [图书馆电梯](docs/screenshots/lift.png) · [穹顶拍摄](docs/screenshots/dome.png) · [六层庭院](docs/screenshots/library-roof.png)

![图书馆内查看沙河预约系统余位，截图记录的是测试时的历史数据](docs/screenshots/library-live.png)

![游泳馆五条泳道](docs/screenshots/pool.png)

![校园服务，2026 年 12 月 14 日 Windows 独立版实测，数值随时间变化](docs/screenshots/services.png)

![天空之镜雪夜，游戏内手动切景](docs/screenshots/snow-night.png)

![此刻沙河，Windows 独立版截图](docs/screenshots/shahe-now.png)

![雨后蓝调时刻，手动天气与光追实机画面](docs/screenshots/blue.png)

[篮球练习](docs/screenshots/basket-live.png) · [剧场钢琴](docs/screenshots/theatre-live.png)

![八封来信后的毕业放映，画面取自玩家相册](docs/screenshots/graduation-live.png)

## 合并记录

2026 年 12 月 15 日，本地 0.9.1 合入上游 0.9.0 的 8 个提交。新增四项球类、88 键演奏与 MIDI 录制、校门和窗户通行、车辆接手、路面互动、挥手、脚步录音、图书馆改造及新水幕影展。游戏使用上游放映系统，保留本地照片、邮戳、校园服务和天气同步。演奏和球场操作优先占用 L 键，退出活动后可用 L 查询天气。

0.9.1 的本机验收包括四项运动、录奏、车辆接手、图书馆、毕业放映和校园查询。88 键的基频均已核对，导出的 MIDI 与测试演奏的 20 个事件一致。用 0.6.0 测试存档副本读入了图书馆六层的位置、照片和邮戳。2026 年 12 月 15 日测试时，图书馆、天气、公告正常，食堂及班车页面两次未能连接，联网测试中此项未通过。旧页面样本仍可解析。服务中断时保留失败提示，不用模拟数据补齐。

本地 0.6.0 合入上游 0.4.0 的建筑、游泳馆、活动和图书馆更新。90 个建筑单元含相连楼翼，共 502 个新增室内楼层。室内空间与活动为游戏创作，实际开放安排以校方为准。[上游制作记录](docs/PRODUCTION.md) 记录了各部分的考据与推演范围。游戏内的点餐、走访和泳池成绩只保存在本地。

合并时保留了图书馆预约余位、每日邮戳、毕业放映和手动切景。睡觉和等待会退出时钟同步，室外风雨不会直接作用于室内泳池水面。新增的六层天窗碰撞面曾遮挡第四封信的识别点，已将拍摄目标移到天窗下沿。

2026 年 12 月 14 日 Windows 合并验收覆盖楼宇地图 8 步、图书馆 55 步、游泳馆 13 步、活动牌 25 步和原有 105 步。修复穹顶后重新导出并复跑 36 步来信及 8 步地图测试。另用 0.5.0 的隔离测试存档验证读入、六层存盘、重启、照片与邮戳。未在本地逐个复测全部建筑和楼梯。

## 继续开发

本机已放好 .tools 下的 Godot 4.8 stable 编辑器与 Windows x64 模板。在新电脑上需另备同版引擎，可用 Python 3.11+ 和 requests 执行 python src/get_engine.py。用 Git 克隆时需启用 Git LFS 并执行 git lfs pull，确认 game/world/campus.bin 为完整文件。随附源码压缩包已包含实际场景数据。仓库含可运行的世界包，修改玩法时可以跳过素材下载与烘焙。

```powershell
$godot = (Resolve-Path .tools/Godot_v4.8-stable_win64_console.exe).Path
& $godot --headless --path game --import
& $godot --path game
& $godot --headless --path game --script "$PWD/qa/test_now.gd"
& $godot --headless --path game --script "$PWD/qa/test_services.gd"
New-Item -ItemType Directory -Force build/WindLetters | Out-Null
& $godot --headless --path game --export-release "Windows Desktop" "$PWD/build/WindLetters/Shahe.exe"
```

- Godot 编辑器打开 game/project.godot。场景入口为 game/main.tscn，运行逻辑在 game/scripts/main.gd。修改图形相关资源后重新导入。上面最后一条命令只导出 exe 与 pck，说明、许可和压缩包需另行打包。
- [旧 README](docs/README-legacy.md) 保留早期生成管线和素材背景。旧版的包名、键位、场景统计和玩法限制均已过期。上游发布页没有这份本地 0.12.0。复测独立版可用 qa/replay.ps1 -Interiors -Connected。楼内测试需要 Python，联网测试依赖校方页面、天气接口和本机硬件光追。
- 授权见 [LICENSE](LICENSE) 和第三方说明。地图数据 © OpenStreetMap contributors。天气由 [Open-Meteo](https://open-meteo.com/) 提供，免费接口限非商业用途。游戏内的水深、建筑内部、人物、交通与活动均为创作，不用于实际出行。
