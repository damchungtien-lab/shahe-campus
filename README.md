# 沙河 · 风的来信（Shahe: Letters from the Wind）

《沙河 · 风的来信》把北京航空航天大学沙河校区按 1:1 尺度重建为一段可以走、可以骑、也可以低空飞过的校园漫游，时间设定在 2026 年秋季。工程由 `src/` 的离线构建管线（Python）与 `game/` 的 Godot 4.8 Forward+ 运行时（10 个 GDScript + 7 个着色器）组成：世界不是手工摆放的场景，而是由代码生成后打进自定义二进制包。

- **校园重建**：1 单位 = 1 米，正 X 向东、正 Z 向南；3429 个盒体碰撞、60 盏点光源、110 块标牌、84 个建筑地块。
- **低空飞行**：滑翔机可在任意室外位置放飞，上方上限 178 米；飞出 |x| > 520 或 |z| > 485 会自动转向校园。
- **程序化生成实验**：几何全部由 `src/` 生成，仓库里没有建模软件工程文件，改一个参数就要重跑管线。

> An unofficial, MIT-licensed Godot 4.8 reconstruction of Beihang University's Shahe campus (autumn 2026). Walk, cycle, drive or fly a glider over a playable world whose geometry is generated entirely from code. Only open data and CC0 assets are shipped.

## 下载试玩

不想配环境？直接下载 Windows x64 发布包：

**[Windows 最新版](https://github.com/damchungtien-lab/shahe-campus/releases/latest)** · 下载版本号结尾为 `win64.zip` 的文件。图书馆开放八层，E 使用电梯，W / S 选层，Enter 确定。[操作和存档](docs/PLAY.txt) · [图书馆版本说明](docs/releases/v0.3.1.md)

解压后双击 `Shahe.exe` 即可游玩。需要 Windows 10 / 11 64 位与支持 Vulkan 的显卡（NVIDIA GTX 900+ / AMD RX 400+ / Intel Iris Xe+）。压缩包内附 `README.txt`（运行方法与操作说明）、`LICENSE` 与 SHA-256 校验值；其他平台请按下方「本地运行」从源码构建。

## 画面

![世纪之钟](docs/screenshots/01-century-bell.png)

*世纪之钟 · 钟体轮廓放样，铭文由字体轮廓栅格化后挤出成几何，不是贴图*

![图书馆](docs/screenshots/02-library.png)

*图书馆 · 按 2025 年 10 月开馆状态重建（32 米高、25.2 米直径穹顶）*

![低空飞行](docs/screenshots/03-low-altitude-flight.png)

*低空飞行 · 滑翔机掠过教学区与秋季树冠*

![夜景](docs/screenshots/04-night.png)

*夜间 · 天空之镜倒影，石材积水与窗内灯光*

![角色](docs/screenshots/05-cast.png)

*六名虚构角色 · 共用一套 2048² 衣橱图集与 17 骨骼骨架*

## 玩法与操作

| 按键 | 行为 |
| --- | --- |
| W / A / S / D | 步行：沿视角前后左右移动；载具：油门与转向；滑翔机：W 压杆、S 拉杆 |
| 鼠标 | 转头；拍照模式下灵敏度乘以 0.53 |
| 滚轮 | 镜头吊臂 0.54–1.82 倍；拍照模式下改为调 FOV（16°–84°） |
| Shift | 冲刺：步行 6.7、自行车 12.35、电动车 24、滑翔机 32 m/s |
| Ctrl | 慢走 1.46 m/s（仅步行） |
| Space | 跳跃（步行）；手刹（自行车/电动车）；减速到 8.6 m/s（滑翔机） |
| Q / E | 下降 / 上升（滑翔机与拍照相机） |
| 1 / 2 / 3 | 自行车 / 电动车 / 滑翔机 |
| F | 上/下最近的停放载具（3.6 米内），或收起当前载具 |
| V | 第一人称（仅步行） |
| P | 拍照模式 |
| T | 时间 +2 小时 |
| Home | 回到起点（钟塔南侧） |
| Esc | 退出 |

**模式切换**。四种模式互斥：切换前先收起当前载具，自行车与电动车下车后会停在原地（最多保留 5 辆，走近按 F 再骑）。三种限制：室内不能放飞滑翔机或上车（向上 68 米射线检测顶棚）；空间太窄时无法上车（1.92 × 1.47 × 4.39 米的探测盒放不下）；滑翔机收起后回到放飞位置。步行与载具的碰撞体分别是胶囊、自行车胶囊、车体盒和半径 0.65 米的球。

**相机**。第三人称吊臂按模式取 3.94 / 4.85 / 6.58 / 7.76 米，遇到几何体自动缩短（最短 0.05 米），FOV 随速度从 59° 升到约 69°。按 V 切第一人称，按 P 进入拍照模式：物理与角色冻结，相机可在 24 米内自由平移，滚轮调焦，用于构图；截图由 QA 模式生成。

**昼夜**。太阳方位由钟点解析计算（方位 `(12 − clock) × 14.55° − 16°`，高度 `sin((clock − 6)/12 · π) × 52°`），天空、雾色、曝光、灯光跟着重算；T 键一次推进 2 小时。云量、湿润、降雪、雨四个参数已打通到天空、雾密度、石材积水、水面波纹、树叶与积雪，当前由 QA 任务 JSON 注入，而不是玩家按键切换。

**人物（NPC）**。人物系统由 17 骨骼 + 手足解析两连杆 IK 组成，动作状态包含 walk / cycle / sit / jump / wave / camera / pet / pickup，行走与奔跑共用一套步态（步幅随速度从 1.47 米拉到 3.62 米）。目前场景里没有自主漫游的 NPC：这套人物只服务玩家化身与 `--cast` 检视，坐下、招手等状态已实现但未绑定按键。

**范围**。工程没有 HUD、音频与存档系统；提示信息通过 `print("INFO", …)` 输出到控制台，`--playtest` 的结果写在 `<任务>.result.json` 里。

## 特色功能

1. **2026 年秋季的时间切片**：图书馆按 2025 年 10 月开馆状态建（32 米高、五层环廊绕圆庭、25.2 米直径穹顶），西区五至七号楼按封顶在建状态建，带两台塔吊与"建设中"标牌，而不是做成已完成。
2. **四种出行方式**：步行、自行车、电动车、滑翔机共用一套 `CharacterBody3D` 状态机；载具可停放、再拾取，滑翔机撞墙会改向、降到低空被托住、出界自动回旋。
3. **三个材质槽撑起整座校园**：石材、玻璃、水各一个 ShaderMaterial，负数码位表示金属、漆面、自发光、夜间灯、暗金属、橡胶与防护网，不占纹理层。
4. **共享世界的镜像水面**：天空之镜与南湖共用一台镜像相机与一张 900×506 起的 SubViewport，水面不参与自身的反射。
5. **分级植被与人物**：3267 棵树、21784 丛地被，36 个树模 + 3 个地被模，25 米分箱按距离换 LOD；六名角色共用 2048² 衣橱图集，可换衣色、发色。
6. **可复现管线与双通道 QA**：下载带哈希校验，世界包是自定义二进制，`--qa` 固定机位出图、`--playtest` 回放按键并断言位移/速度/模式。

## 技术管线

```mermaid
flowchart LR
    OSM["data/shahe.osm<br/>© OpenStreetMap contributors · ODbL"] --> SV["src/survey.py<br/>投影 + 要素分类"]
    DOC["校方总图 / 实拍 / 卫星影像<br/>只做考据，不入库"] -.-> SV
    SV --> SJ["data/survey.json"]
    SJ --> BW["src/build_world.py"]
    AR["architecture.py · districts.py"] --> BW
    GD["ground.py · planting.py"] --> BW
    SP["sports.py · sculpture.py"] --> BW
    BW --> BIN["game/world/campus.bin<br/>SH02 网格批"]
    BW --> META["game/world/campus.json<br/>碰撞 / 灯 / 标牌 / 树"]
    BW --> AO["game/art/occlusion.png<br/>烘焙地面遮蔽"]
    CV["canopy.py"] --> FL["world/flora + art/botany.png"]
    TR["transport.py"] --> MD["world/models"]
    AC["actors.py ← MakeHuman CC0"] --> CA["game/cast"]
    PH["assets.py → surfaces.py<br/>Poly Haven CC0"] --> TX["art/*.hdr + albedo.res / surface.res"]
    BIN --> RUN["Godot 运行时<br/>main.gd · blocks.gd · grove.gd · lake.gd"]
    META --> RUN
    AO --> RUN
    FL --> RUN
    MD --> RUN
    CA --> RUN
    TX --> RUN
```

### src/ 模块职责

| 模块 | 负责什么 |
| --- | --- |
| `survey.py` | 解析 OSM XML，投影到校园局部米制坐标，按 building/highway/leisure/natural/landuse/amenity/barrier/area 分类，输出 `data/survey.json` 与 `.cache/survey.png` 预览。 |
| `mesh.py` | 网格厨房：三角面、盒体、管线、球、环、路径与标注的公共实现，按材质与 88 米网格分桶，写 SH02 与元数据。 |
| `architecture.py` | 手工标注的地标立面：主楼 A–F 塔、两段高空连廊、门廊、图书馆（柱廊、圆庭、五层露台、穹顶、书架与书桌）；`Face` 类提供局部 u/v 坐标系下的开窗与构件。 |
| `districts.py` | 九类立面族（academy / lab / old / new / forum / west / salon / utility / glass）与 `wing()`、`bridge()` 组装器，铺满教学、实验、公寓、西区与在建区。 |
| `ground.py` | 从 `survey.json` 取路网与地块，用 shapely 做缓冲、并集、差集，铺草地、车行道、步道、广场、花坛与两片水面，并沿边界生成碰撞。 |
| `planting.py` | 行道树、树阵、湖边林与灌木的布点（避让建筑与运动场、最小间距检查），并烘焙 `art/occlusion.png`。 |
| `canopy.py` | 从 CC0 扫描图裁叶片、程序化生成枝条喷雾图集 `art/botany.png`，再拼出 6 种树 × 2 变体 × 3 LOD 与 3 种地被网格。 |
| `sports.py` | 400 米田径场（看台、跑道、七段式道次数字）、篮球/网球/排球/单杠区、体育馆与咏曼剧场（内场为虚构游戏场景）。 |
| `sculpture.py` | 世纪之钟：钟体轮廓放样、云纹与铭文浮雕；铭文由字体栅格化取轮廓后挤出成几何，不是贴图。 |
| `transport.py` | 自行车、四种车漆的电动车、滑翔机与背包的手工网格；车轮、曲柄拆成独立模型供运行时转动。 |
| `aviation.py` | 东侧航空展坪的运输机、滑翔机与展牌（放样 + 翼型截面）；当前 `build_world.py` 未调用，属于未接入模块。 |
| `actors.py` | 用 MakeHuman CC0 的 base mesh、体型 target 与服装 `.mhclo` 拟合六名角色，剔除被衣服遮住的身体面，输出三档 LOD、2048² 衣橱图集与 17 骨骼数据。 |
| `surfaces.py` | 把 Poly Haven 的 Diffuse / nor_gl / arm 重采样成 1024² 的 albedo 与 packed normal，并输出五张 HDR 天空。 |
| `assets.py` | 按 Poly Haven 文件清单并发下载材质、天空与植物源，带 md5 校验，缓存到 `.cache/haven/`。 |
| `fonts.py` | 拉取 LXGW WenKai v1.530（SHA-256 校验）、Barlow Condensed 与两份 OFL 文本。 |
| `people_sources.py` | 拉取 MakeHuman 的 base mesh、骨架、权重与 CC0 资产包到 `.cache/people/`。 |
| `get_engine.py` | 下载 Godot 4.8 编辑器与 Windows 发布模板，硬编码 SHA-256 校验并解包到 `.tools/`。 |
| `build_world.py` | 只做编排：`main_complex` / `library` / `districts` / `bell` / `sports`，再用 `ground()` 的几何跑 `planting()`，最后 dump `campus.bin` 与 `campus.json`。 |

### 坐标与投影

`survey.py` 以 (116.2643°E, 40.1524°N) 为原点，经度乘 85205、纬度乘 111038 得到米制偏移，再整体旋转 17.58° 对齐校园主轴（真北在平面图上指向右上），校园边界取 OSM way 353022942，只保留与该边界 17 米缓冲相交的要素。OSM 只提供平面要素（路网、地块、水面），楼高与立面由 `architecture.py` / `districts.py` 按考据尺寸手工标注，因此重建的偏差主要来自立面而不是路网。

### 世界包 SH02

`campus.bin` 53.3 MiB、282 批，小端序：

| 偏移 | 类型 | 内容 |
| --- | --- | --- |
| 0 | 4s | `"SH02"` |
| 4 | u32 | 批次数 |
| 每批 +0 | u32 | 材质槽：0 石材 / 1 玻璃 / 2 水 |
| 每批 +4 | u32 | 可见距离，0 表示不裁剪 |
| 每批 +8 | i32 ×2 | 88 米网格坐标 (cx, cz) |
| 每批 +16 | u32 ×2 | 顶点数、索引数 |
| 顶点数组 | f32 ×3 ×N | 位置 |
| | f32 ×3 ×N | 法线 |
| | f32 ×2 ×N | UV |
| | f32 ×2 ×N | UV2（x = 材质层号，y = 层内参数） |
| | f32 ×4 ×N | 顶点色（sRGB） |
| 索引数组 | u32 ×I | 三角形索引 |

数组是 SoA 排列，`blocks.gd` 对每个数组只调一次 `get_buffer(n × size)` 再做 `to_vector3_array()` 之类的转换，没有逐顶点循环；`main.gd` 一次 `read_into()` 就挂出全部批次。`campus.json` 存同一世界的语义数据：`hit`（3429 个盒体碰撞）、`ramps`、`lights`、`signs`、`plots`、`track`、`piano`、`roads`、`lake`、`trees`、`undergrowth`；运行时读取碰撞、灯、标牌与植被，其余键随 JSON 一起发布。

### 合批、可见距离与实例化

网格按（材质槽, 可见距离, 88 米网格）三键分桶，一个桶一个 draw；可见距离直接写进 `visibility_range_end`（7 米淡出边距），空调机组、书脊、钟体铭文用更近的裁剪距离，水批次额外切到 layer 2 且不投影。工程关掉了引擎遮挡剔除，全靠这套显式距离裁剪。植被走另一条路：`grove.gd` 把树与地被按 25 米网格分箱，相机移动超过约 6.5 米才重算，重算时按距离把实例分到近/中/远三档，默认近 59 米、中 139 米、半径 505 米再加离地高度的加成；近/中 LOD 投影，远 LOD 不投影；地被只在约 103 米与 38 米内出现。每棵树用 `MultiMesh` 的自定义数据携带 0–1 的秋色系数。

### 着色器

| 着色器 | 作用 |
| --- | --- |
| `stone.gdshader` | 20 层 BC7 纹理数组；`UV2.x` 选层，按层号分派草地、沥青、墙面三类噪声；湿度与积水、积雪、夜间自发光、地面 AO（读 `art/occlusion.png`，仅 y < 8 米生效），法线贴图在 22–102 米外淡出。 |
| `glass.gdshader` | 程序化窗内视差：虚拟房间深度绑定视线方向，走路时窗内会错动；框料与百叶由 UV 与哈希生成，夜间按 `darkness` 点亮，不建真实室内。 |
| `water.gdshader` | 四组正弦波叠加 + 屏幕空间扰动 + 菲涅耳；反射来自镜像相机的 `reflection_tex`，`use_reflection` 关闭时反射项归零。 |
| `leaves.gdshader` | 顶点风场（三组正弦，幅度随高度与叶尖增长）；alpha scissor 阈值随距离放宽以压过绘制；实例自定义数据给秋色；背面 `BACKLIGHT` 补透光。 |
| `sky.gdshader` | 五张 HDR 全景按方位/仰角采样，按 `hour` 在星光、蓝调、日落、白昼间混合，云量混入阴天，太阳盘另用解析高光叠加。 |
| `people.gdshader` | 2048² 衣橱图集按 `UV2.x` 分区（皮肤/衣物/头发/鞋/眼/眉），实例 uniform 换衬衫、裤子、发色，双面渲染。 |
| `contact.gdshader` | 不投影的径向渐变面片，垫在角色、自行车与电动车脚下做接地阴影。 |

### 水面镜像相机

`lake.gd` 只维护一台镜像相机：`cull_mask = 1`，因此水面所在的 layer 2 不会进反射；相机基底取 `R · basis · R`（R 为绕 X 轴 180°），位置 y 关于水面高度 0.152 米翻折；SubViewport 尺寸按屏幕 ×0.59（画质档 2）并限制宽度不超过 1536 像素。相机高于 82 米、离水面水平距离超过约 155 米，或画质档为 0 时整个 Viewport 停更。

## 目录结构

```text
shahe-campus/
├── data/                 # shahe.osm 与投影结果 survey.json
├── docs/                 # PRODUCTION.md 制作日志、RESEARCH.md 考据笔记、screenshots/
├── src/                  # 离线构建管线，18 个 Python 文件
├── game/                 # Godot 4.8 工程，用编辑器打开这一层
│   ├── main.tscn         # 唯一场景，只挂 main.gd
│   ├── project.godot     # Forward+ / Jolt / 1600×900 / TAA
│   ├── scripts/          # 10 个运行时脚本
│   ├── shaders/          # 7 个着色器
│   ├── tools/            # 离线工具：纹理数组打包、渲染设备能力探测
│   ├── world/            # campus.bin + campus.json + flora/ + models/
│   ├── cast/             # 六名角色的 bin / json / 2048² 图集
│   └── art/              # 天空 HDR、albedo.res / surface.res、植被图集、字体
├── qa/                   # QA 截图输出目录（raw/ 不入库）
└── build/                # 导出产物（不入库）
```

`reference/`（校方资料、实拍与截图）、`.cache/`、`.tools/`、`build/`、`qa/raw/`、`game/.godot/` 都不入库，见 `.gitignore`。

## 本地运行

用 Godot 4.8 打开 `game/project.godot` 即可。如果跑过 `src/get_engine.py`，`.tools/` 里就有官方编辑器与导出模板：

```bash
# 编辑器
.tools/Godot_v4.8-stable_win64.exe --path game -e

# 直接运行（首次启动要把 art 下约 130 MiB 的 HDR 与 BC7 纹理数组导入完）
.tools/Godot_v4.8-stable_win64.exe --path game
```

需要 Vulkan 显卡；工程按 Forward+ 渲染，物理用 Jolt，60 Hz 并开启物理插值。

命令行参数放在 `--` 之后（Godot 的用户参数）：

| 参数 | 作用 |
| --- | --- |
| `--qa <task.json>` | 逐条摆相机（`eye` / `target` / `fov`）、设钟点与云量湿度（`time` / `cloud` / `wet`），等若干帧后存 PNG，并打印 draw call、三角形数与帧率，完成后退出。 |
| `--playtest <task.json>` | 用 `InputEventKey` 走真实输入分发回放按键序列，按 `expect` 断言模式、位移、速度、是否着地，写 `<task>.result.json`，有失败时退出码为 1。 |
| `--cast` | 在起点列队展示六名角色。 |
| `--quit-on-start` | 世界加载完立即退出，用来验证资源导入与 `campus.bin` 完整性。 |

任务文件是对象数组，两条通道都按顺序执行：

```json
[{"id":"driving","pos":[25,0.18,265],"key":"2","ticks":52,"expect":{"mode":2},
  "path":"qa/raw/driving.png"},
 {"id":"cruising","keys":["W"],"ticks":119,"expect":{"move":[9,20]},
  "path":"qa/raw/cruising.png"},
 {"id":"car_side","keys":["D","W"],"ticks":44,"yaw":53,"pitch":-11,"zoom":0.94,
  "path":"qa/raw/car_side.png"}]
```

```json
[{"eye":[6,1.92,265],"target":[58.5,5,218],"time":14.45,"fov":61,
  "cloud":0,"wet":0,"frames":28,"path":"qa/raw/teach.png"}]
```

## 从零重建世界

```bash
python -m pip install numpy shapely scipy opencv-python pillow requests
```

```bash
python src/get_engine.py      # .tools/：编辑器与 Windows 发布模板（SHA-256 校验）
python src/assets.py          # .cache/haven/：材质、天空、植物源（CC0）
python src/surfaces.py        # .cache/maps/*.png 与 game/art/*.hdr
.tools/Godot_v4.8-stable_win64_console.exe --headless --path game \
  --script res://tools/pack_surfaces.gd   # game/art/albedo.res、surface.res
python src/fonts.py           # game/art/fonts/
python src/survey.py          # data/survey.json（读 data/shahe.osm）
python src/people_sources.py  # .cache/people/
python src/actors.py          # game/cast/
python src/canopy.py          # game/art/botany.png、game/world/flora/
python src/transport.py       # game/world/models/
python src/build_world.py     # game/world/campus.bin、campus.json、art/occlusion.png
```

必须从仓库根目录运行：脚本里的路径都是相对根目录写的，`build_world.py` 还要求 `data/survey.json` 已生成。`actors.py` 依赖装在 `.tools/modules/` 里的 meshoptimizer（pip 装到该目录）做 LOD 简化，缺了它只会输出最高档网格。

- `.cache/` 是全部下载源与中间产物（`haven/` 材质天空、`people/` MakeHuman、`maps/` 中间 PNG），也放 QA 任务 JSON、截图与构建日志；可以整体删除，重跑管线会重建。
- `.tools/` 放 Godot 编辑器、Windows 发布模板与约 1.3 GB 的导出模板压缩包，不随仓库分发。

导出只有 Windows x86_64 预设，`export_presets.cfg` 会排除 `tools/*`，产物落到 `build/Shahe/`。

## 数据与素材来源

| 素材 / 数据 | 来源 | 协议 | 是否入库 |
| --- | --- | --- | --- |
| 沙河校区 OSM 矢量 | [OSM way 353022942](https://www.openstreetmap.org/way/353022942)，© OpenStreetMap contributors | ODbL 1.0 | 入库：`data/shahe.osm`、`data/survey.json`（派生数据同 ODbL） |
| 材质扫描、HDR 天空、植物贴图 | [Poly Haven](https://polyhaven.com/) | CC0 1.0 | 源文件在 `.cache/haven/` 不入库；派生的 `art/*.hdr`、`albedo.res`、`surface.res`、`botany.png` 入库 |
| 人体 base mesh、服装、发型、眉 | [MakeHuman Community](http://www.makehumancommunity.org/) CC0 资产包 | CC0 1.0 | 源在 `.cache/people/` 不入库；`game/cast/*` 入库 |
| 霞鹜文楷 LXGW WenKai | [lxgw/LxgwWenKai](https://github.com/lxgw/LxgwWenKai) v1.530 | SIL OFL 1.1 | 入库：`game/art/fonts/` 与 OFL 文本 |
| Barlow Condensed | [google/fonts](https://github.com/google/fonts) | SIL OFL 1.1 | 入库；当前脚本未引用 |
| 校方平面图、实拍、全景、招生视频 | 见 `docs/RESEARCH.md` 的链接表 | 仅考据 | 不入库，也不做贴图 |
| Esri World Imagery | ArcGIS World Imagery | 仅观察 | 不入库 |
| Godot 4.8 | [godotengine.org](https://godotengine.org/) | MIT | `.tools/` 不入库 |

## 免责声明

- 非官方项目，与北京航空航天大学及校内任何单位无关，未获授权或背书。
- 不收录校园照片、航拍、卫星影像或他人游戏资产；`reference/` 中的考据素材不入库，游戏内纹理一律来自 CC0 扫描与程序化烘焙，未使用这些资料的画面。
- 场景中的六名角色为虚构人物，姓名、外形与服装不对应任何真人。
- 建筑内部、剧情与展陈为游玩需要而虚构；地图是游戏场景，不是测绘成果，不得用于导航、施工或任何工程用途。
- 与现实不符之处（新建与改建片区、楼高、立面开间数、树木个体位置、未公开的建筑内部）以现实为准。

## 许可

- 本项目代码以 MIT 协议发布，见 [`LICENSE`](LICENSE)。
- `data/survey.json` 及由它派生的地理数据按 ODbL 1.0 提供，署名 © OpenStreetMap contributors。
- 第三方素材保留各自协议：Poly Haven 与 MakeHuman 资产为 CC0 1.0，字体为 SIL OFL 1.1（许可全文随字体放在 `game/art/fonts/`）。逐项清单见 [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md)。
