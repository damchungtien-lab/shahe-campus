# 沙河 · 风的来信

以北京航空航天大学沙河校区为蓝本的非官方 3D 校园漫游游戏。可以从世纪之钟骑车去南湖，在图书馆看穹顶，傍晚到咏曼剧场弹钢琴，或放飞滑翔机俯瞰校园。

**Windows x64** · **Godot 4.8** · [下载 Windows 游戏包 v0.15.0](https://github.com/damchungtien-lab/shahe-campus/releases/download/v0.15.0/Shahe-v0.15.0-win64.zip) · [更新内容](https://github.com/damchungtien-lab/shahe-campus/releases/tag/v0.15.0) · [完整操作说明](docs/运行说明.txt) · [开发协作规则](AGENTS.md)

![雨中的世纪之钟，0.12.0 Windows 实机画面](docs/screenshots/rain-012.png)

## 从哪里开始

| 你想做什么 | 操作 |
| --- | --- |
| 直接玩 | [下载 Shahe-v0.15.0-win64.zip](https://github.com/damchungtien-lab/shahe-campus/releases/download/v0.15.0/Shahe-v0.15.0-win64.zip)。完整解压后双击 `Shahe.exe`，保留同目录的 `Shahe.pck`。 |
| 找其他版本或校验下载 | [全部发行版](https://github.com/damchungtien-lab/shahe-campus/releases) · [v0.15.0 校验文件](https://github.com/damchungtien-lab/shahe-campus/releases/download/v0.15.0/SHA256SUMS.txt) |
| 继续开发 | [从源码运行](#从源码运行)。也可下载[含完整世界数据的源码包](https://github.com/damchungtien-lab/shahe-campus/releases/download/v0.15.0/Shahe-v0.15.0-source.zip)。 |
| 已有本地构建 | 双击根目录的 `启动沙河.cmd`，优先启动 `build/WindLetters-0.15.0/`，其次检查 `build/WindLetters/`。 |

Windows 10 / 11 64 位，需要支持 Vulkan 的显卡。首次启动会编译着色器。按 Esc 调整画质，卡顿时试试“均衡”和 85% 渲染比例。普通漫游可离线游玩。

## v0.15.0 背包、地面补给与巡警出勤

**收好装备，腾出双手**　手持装备时直接按 **0** 收进背包，或按 **O** 查看「武器与弹药」。用 **Q / E / Tab** 切换分栏，上下键或装备键选中，**Enter** 取出或收起，**M** 查找同类装备箱。武器与弹药计入负重，日用品仍有六格。

**在路上捡到补给**　室外新增 1,072 组、室内 501 组地面物资。走近按 **E** 拾取提示中的一件，按 **U** 收取身旁能装下的物资。可以先存弹药，装不下的余量留在原处。拾取后经过 180 秒旅程时间并离开 35 米范围，或到了游戏内次日，地面物资会补充。**M → G** 仍可查找 21 处装备箱。

**巡警从南门外出勤**　地图「校园生活」里可以找到虚构的南风巡警局。四名巡警分批骑车到场，下车步行接近，结束后返程。普通通缉以二星为主，严重或反复事件可到三星。四、五星需要持续发生多次严重事件。同一名巡警示停并持续接触约 4.47 秒才会完成强制登记，拉开距离会中断进度。也可按住 **F4** 配合。

| 地面物资 | 武器与弹药 |
| --- | --- |
| ![地面装备和独立弹药包](docs/screenshots/ground-015.png) | ![在背包查看手中装备和备弹](docs/screenshots/kit-015.png) |
| ![南风巡警局与四个固定车位](docs/screenshots/station-015.png) | ![巡警骑行通过南门](docs/screenshots/gate-015.png) |

[本版操作、升级与已知问题](docs/releases/v0.15.0.md) · [问题记录](docs/BUGS.md)。可选的装备玩法含虚构战斗、受伤和血迹表现，物资、巡警局及相关情节均为游戏创作，与现实校园无关。

## v0.14.0 新增玩法

**飞行社训练**　在室外步行按 **F3** 参加飞行社训练，或在 M 地图里选择航空展坪，抵达后按 E。按住 E 加满油门，约 80 km/h 时按住 S 抬头，离地约 12 米后松开。A / D 转弯，V 切座舱，B 练着陆，X 重来，F 离开。数字 3 仍可玩遥控滑翔机。

**自由篮球**　M 地图里按 O 找东篮球场的篮球。U 捡球，按住 Y 运球，松开收球，K 传球。按住左键瞄准篮圈，在绿色区间松开投篮，失手后可追篮板。

**校园巡查**　通缉时巡警按视线和最后目击位置搜索。步行站稳，放下物品、收伞，靠近巡警按住 **F4** 举手配合。可在手记查看记录。

**碰撞与起身**　下车、离开座位和起身前会检查地面与净空。骑车时前后轮会碰墙，纸箱可推到墙边。[查看本版更新与已知限制](docs/releases/v0.14.0.md) · [校园行动计划与验证](docs/校园行动计划.md)

| 飞行社座舱 | 自由篮球 | 校园巡查 |
| --- | --- | --- |
| ![飞行社座舱](docs/screenshots/flight-014.png) | ![自由篮球](docs/screenshots/basketball-014.png) | ![校园巡查](docs/screenshots/patrol-014.png) |

## v0.13.0 新增玩法

**装备探索**　按 **M → G** 查看 21 处装备箱。按下表中的键筛选同一种装备的三个箱子，按 G 恢复全部。方向键选点，F 标记，Enter 前往。步行空手靠近按 E 搜查。每个箱子在游戏内次日补给，满载时保留箱中物品。原有的 11 处日用品仍在 M → O。

| 5 | 6 | 7 | 8 | 9 | - | = |
| --- | --- | --- | --- | --- | --- | --- |
| 玄鸟手枪 | 风隼短卡宾枪 | 余烬投掷弹 | 长风霰弹枪 | 雨燕冲锋枪 | 岚烟雾弹 | 星轨脉冲步枪 |

获得后按对应键切换，V 切换视角，X 检视，右键瞄准，左键使用，R 换弹，数字 0 收起。此玩法包含虚构战斗、受伤及血迹表现。触发通缉后，巡警可能发出预警并使用脉冲装置。装备、地点设置和剧情均为虚构，与现实校园无关。

| 星轨检视 | 长风检视 | 装备地图 |
| --- | --- | --- |
| ![星轨](docs/screenshots/nova-013.png) | ![长风](docs/screenshots/gale-013.png) | ![装备地图](docs/screenshots/cases-013.png) |

[观看实机录制（无声 MP4）](https://github.com/damchungtien-lab/shahe-campus/releases/download/v0.13.0/Shahe-v0.13.0-armory.mp4) · [本版更新与已知问题](docs/releases/v0.13.0.md)

**碰撞与照护**　人物步态接入动捕，受撞后可能失衡、倒地再起身。走近按 E 可照看伤者，也可对受损路灯和倒地的垃圾桶发起报修。车身会在碰撞位置变形，停车按 Y 检修。

### 带游客看沙河

**J → Q → Q** 打开「观光车票」，选择站台并按 Enter。到站按 E 后，1 搭乘日常接驳，2 自己带团，3 车窗观光，4 查阅校方日常班次。观光途中可以手动接管或在停靠时拍照。两条游览线路为游戏创作。

## 第一次进校园

按 **Home** 回到世纪之钟。面向钟楼，右前方有篮球、快递箱和水壶。拿起水壶喝一口，再收进背包。打开地图找最近的饮水机，接满水后沿中轴向北走到南湖。想看雪夜，先按 **F7**，再按 **F8**。

| 常用操作 | 按键 |
| --- | --- |
| 移动、跑步、跳跃、切换视角 | WASD、Shift、空格、V |
| 查看操作、恢复小地图和按键提示、保存 | F1、Tab、F5 |
| 拿起或放下、使用、松手 | U、左键或 K、X |
| 查看身体状态和随身物品、收纳或取出 | O 打开背包，选中物品按 Enter |
| 找物品、训练区、饮水点 | M 打开地图，再按 O、Y 或 F3。F 标记，Enter 前往。传送前先收好手中物品。 |
| 交谈、坐下、接水、翻越敞开的窗户 | 靠近后按 E |
| 骑车、开车、滑翔、骑电动自行车 | 室外空地按 1、2、3、4。空格制动，F 停稳后下车，再按 F 可取消刹停。 |
| 白天、夜晚、雪景、雨季、放晴 | F6、F7、F8、F9、F10。F2 开合雨伞。 |
| 相机、手记、计时挑战 | P、J、G |

### 0.12.0 的校园日常

[查看从 v0.9.0 到 v0.12.0 的更新](docs/releases/v0.12.0.md)

跑步、攀爬、游泳和蹬车会消耗体力。负重和湿衣增加消耗，坐下休息恢复得更快。雨雪会改变车辆的制动距离，行驶中按 F 会先刹停，再寻找落脚点。六处饮水点支持空手喝水和接满水壶，水量也会改变随身重量。[查看操作和测试记录](docs/日常体验.md)

| 雪地脚印 | 取壶接水 | 背包与体力 |
| --- | --- | --- |
| ![雪地脚印](docs/screenshots/snow-tracks-012.png) | ![水壶接水](docs/screenshots/refill-012.png) | ![随身背包](docs/screenshots/backpack-012.png) |

### 还可以去哪里

- **田径场西侧训练区**　正对墙沿按空格抓住，A / D 横移，空格攀上，X 松手。拳靶前点左键或 K 出拳，按住 Y 格挡。[物品与训练区](docs/物品与训练区.md) · [翻窗与碰撞](docs/动作与碰撞.md)
- **图书馆和体育馆**　M → Q → Q 查看楼宇入口。靠近电梯按 E，W / S 选层，Enter 确认。M → E → E 可找球场和游泳馆。[楼宇入口](docs/screenshots/entrances.png) · [图书馆穹顶](docs/screenshots/dome.png) · [篮球场](docs/screenshots/basket-live.png) · [泳池](docs/screenshots/pool.png)
- **咏曼剧场和天空之镜**　靠近钢琴按 E，R 录奏，P 回放。J 选一封来信，Enter 前往参考机位，P 举机，取景框变青后按空格。收齐八封信可在天空之镜南岸看毕业放映。[钢琴](docs/screenshots/theatre-live.png) · [毕业放映](docs/screenshots/graduation-live.png)

### 联网功能

**L → Enter** 同步北京时间、天气和校园公告。按 G 前往每日机位。手动切景会退出天气同步。**I → Enter** 单独启用校园查询。[此刻沙河](docs/此刻沙河.md) · [接口及数据来源](docs/校园服务.md)

| 项目 | 数据范围 |
| --- | --- |
| 图书馆 | 公开接口可用时显示沙河预约余位、在馆人数、空闲研讨间和寄存柜。预约余位不能代表现场空椅数。 |
| 食堂 | 依据营业时间判断供餐状态，未接入实时拥挤度。 |
| 校车 | 按时刻表推算下一班，未接入车辆定位。 |

建筑以 2026 年秋季为参考。室内布局、人物、训练区、饮水点与部分活动为游戏创作。出行和场馆开放安排请以校方通知为准。

## 从源码运行

在 Windows PowerShell 或 PowerShell 7 中执行。需要 Git、Git LFS、Python 3.11+ 和 `requests`。以下命令检出本次发行标签。已下载完整源码包的玩家，解压后在含 `game` 的目录从 `python src/get_engine.py` 开始。

```powershell
git lfs install
git clone https://github.com/damchungtien-lab/shahe-campus.git
Set-Location shahe-campus
git switch --detach v0.15.0
git lfs pull
python src/get_engine.py
$godot = (Resolve-Path .tools/Godot_v4.8-stable_win64_console.exe).Path
& $godot --headless --path game --import
& $godot --path game
```

`src/get_engine.py` 下载并校验项目使用的 Godot 4.8 及 Windows 导出模板。已有同版编辑器也可直接打开 `game/project.godot`。如果场景加载失败，确认 `game/world/campus.bin` 是 Git LFS 完整文件，当前大小为 120,076,928 字节。修改玩法通常不需要重建世界。

装备模型与音效已随工程提供。如需重新生成，安装 Python 包 `numpy`、`scipy`、`soundfile`，执行 `python src/armory_art.py` 并重新导入 Godot。

地面物资表与巡警路线也已随工程提供。重新烘焙需要 `numpy`、`Pillow`、`opencv-python` 和 `scipy`。在工程根目录依次运行 `python src/field_items.py` 和 `python src/patrol_routes.py`。

### 导出与验证

在上面的 PowerShell 会话中退出游戏后执行。导出命令生成 EXE 和 PCK，发行包还需附带运行说明和许可。

```powershell
& $godot --headless --path game --script "$PWD/qa/wanted_scale.gd"
python tools/playtest.py --headless --name check_015 field_audit field_pickup field_reload field_partial field_remaining kit_pocket patrol_support patrol_breakaway fiveStars
& $godot --headless --path game --script "$PWD/qa/test_now.gd"
& $godot --headless --path game --script "$PWD/qa/test_services.gd"
New-Item -ItemType Directory -Force build/WindLetters | Out-Null
& $godot --headless --path game --export-release "Windows Desktop" "$PWD/build/WindLetters/Shahe.exe"
.\qa\replay.ps1 -DailyLife
```

| 路径 | 内容 |
| --- | --- |
| `game/scripts/`、`game/shaders/` | 运行逻辑和着色器，入口为 `game/scripts/main.gd` |
| `src/`、`data/`、`game/world/` | 场景生成、数据和已烘焙的世界包 |
| `qa/`、`tools/` | 自动回放、检查与开发工具 |
| `docs/` | [校区考据](docs/RESEARCH.md)、[制作记录](docs/PRODUCTION.md)、[早期构建流程](docs/README-legacy.md) |

<details>
<summary>历史合并与验收记录（0.6.0 至 0.9.1）</summary>

2026 年 12 月 15 日，本地 0.9.1 合入上游 0.9.0 的 8 个提交。新增四项球类、88 键演奏与 MIDI 录制、校门和窗户通行、车辆接手、路面互动、挥手、脚步录音、图书馆改造及新水幕影展。游戏使用上游放映系统，保留本地照片、邮戳、校园服务和天气同步。演奏和球场操作优先占用 L 键，退出活动后可用 L 查询天气。

0.9.1 的本机验收包括四项运动、录奏、车辆接手、图书馆、毕业放映和校园查询。88 键的基频均已核对，导出的 MIDI 与测试演奏的 20 个事件一致。用 0.6.0 测试存档副本读入了图书馆六层的位置、照片和邮戳。2026 年 12 月 15 日测试时，图书馆、天气、公告正常，食堂及班车页面两次未能连接，联网测试中此项未通过。旧页面样本仍可解析。服务中断时保留失败提示，不用模拟数据补齐。

本地 0.6.0 合入上游 0.4.0 的建筑、游泳馆、活动和图书馆更新。90 个建筑单元含相连楼翼，共 502 个新增室内楼层。室内空间与活动为游戏创作，实际开放安排以校方为准。[上游制作记录](docs/PRODUCTION.md) 记录了各部分的考据与推演范围。游戏内的点餐、走访和泳池成绩只保存在本地。

合并时保留了图书馆预约余位、每日邮戳、毕业放映和手动切景。睡觉和等待会退出时钟同步，室外风雨不会直接作用于室内泳池水面。新增的六层天窗碰撞面曾遮挡第四封信的识别点，已将拍摄目标移到天窗下沿。

2026 年 12 月 14 日 Windows 合并验收覆盖楼宇地图 8 步、图书馆 55 步、游泳馆 13 步、活动牌 25 步和原有 105 步。修复穹顶后重新导出并复跑 36 步来信及 8 步地图测试。另用 0.5.0 的隔离测试存档验证读入、六层存盘、重启、照片与邮戳。未在本地逐个复测全部建筑和楼梯。

</details>

## 许可与来源

[项目许可](LICENSE) · [第三方素材和数据许可](THIRD-PARTY-NOTICES.md) · 地图数据 © OpenStreetMap contributors · 天气由 [Open-Meteo](https://open-meteo.com/) 提供，免费接口限非商业用途。
