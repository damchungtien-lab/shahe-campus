# 第三方素材与数据来源

本仓库的代码与原创素材以 MIT 协议发布。下列第三方资源按其自身协议分发，使用时请遵守对应条款。

## 字体（SIL Open Font License 1.1）

| 字体 | 版本/来源 | 协议 | 许可证全文 |
| --- | --- | --- | --- |
| LXGW WenKai Medium（霞鹜文楷） | [lxgw/LxgwWenKai](https://github.com/lxgw/LxgwWenKai) v1.530 | OFL-1.1 | `game/art/fonts/WenKai-OFL.txt` |
| Barlow Condensed SemiBold | [google/fonts/ofl/barlowcondensed](https://github.com/google/fonts/tree/main/ofl/barlowcondensed) | OFL-1.1 | `game/art/fonts/Barlow-OFL.txt` |

字体仅作为游戏界面、标牌与钟体浮雕的渲染资源使用，未单独再分发。

## 地理数据

- **OpenStreetMap** 沙河校区边界、建筑与道路矢量，© OpenStreetMap contributors，ODbL 1.0。
  - 原始抽取：`data/shahe.osm`；投影转换结果：`data/survey.json`（派生数据库，沿用 ODbL 1.0）。
  - 许可与署名：<https://www.openstreetmap.org/copyright>

## 贴图、HDRI 与植被模型

- **[Poly Haven](https://polyhaven.com/license)（CC0）**：混凝土/沥青/草地/石材等表面扫描、7 组 "puresky" HDRI、`tree_small_02`、`shrub_01` 等植被模型。
- 仓库中的 `game/art/albedo.res`、`game/art/surface.res`、`game/art/*.hdr`、`game/art/botany.png`、`game/art/occlusion.png` 为上述 CC0 素材重采样、打包后的运行时格式。
- 下载与校验脚本：`src/assets.py`（记录 URL 与 MD5，构建期使用，运行时不联网）。

## 人物模型

- **MakeHuman 社区版**：基础网格、骨架、权重与系统资产，CC0。
  - 来源：<http://www.makehumancommunity.org/>；获取脚本：`src/people_sources.py`。
  - `game/cast/*` 为基于 CC0 基础网格重新塑形与绘制的虚构角色（六人，无现实原型）。

- [Quaternius, Universal Animation Library，标准版](https://store.godotengine.org/asset/quaternius/universal-animation-library/) 采用 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。从标准版提取 13 段骨骼动画，对六个身形进行关节重定向，调整躯干、手臂和脚步曲线。来源校验及处理脚本为 `src/locomotion_source.py`、`src/motion.py`。纸飞机、鱼、鱼群动画和水下景物为项目自制。

## 人体动作捕捉数据

- [CMU Graphics Lab Motion Capture Database](https://mocap.cs.cmu.edu/) 的 [使用说明](https://mocap.cs.cmu.edu/info.php) 允许用于游戏产品，禁止直接转售数据或转换格式后转售。此部分数据不适用仓库的 MIT 授权。
- 游戏内的 `game/cast/captured.dat` 为骨架重定向和动作剪辑的产物，配合六套角色使用。原始采集文件不随游戏或源码提供。源片段编号为 07_01、09_01、141_16、90_18、140_09、90_16 和 140_01。
- The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.

## 引擎与工具

- **Godot Engine 4.8**（MIT），<https://godotengine.org>，`src/get_engine.py` 在构建期下载并校验 SHA-256。
- `meshoptimizer` Python 绑定（MIT）用于网格简化。

## 0.13.0 装备与第一人称表现

本版的装备网格、材质和合成音效由本项目制作。生成脚本见 `src/armory_art.py`。制作时查阅过以下项目的目录、资源组织和交互实现，未将这些项目的模型、贴图、动画、音效或源码打入游戏包。

- [GDQuest · Godot 4 FPS Arms](https://github.com/gdquest-demos/godot-4-FPS-arms/tree/c76bc362b488e71c375837226eebdb15f5e4e5b2)
- [Kenney · Starter Kit FPS](https://github.com/KenneyNL/Starter-Kit-FPS/tree/185fd2326d74a5cf858cffc616f87cf9696f9cc0)
- [MilkAndBanana01 · Godot FPS Template](https://github.com/MilkAndBanana01/godot-fps-template/tree/c754afb661b4d3f5a64ef12b1c6e772987e6fe2a)
- [twestpha · FirstPersonEngine](https://github.com/twestpha/FirstPersonEngine/tree/0d4c19667fbc46129220e7dacd208afe1a36aa54)

## 参考但未入库的资料

以下资料仅用于人工核对现实事实与外观，**不随仓库分发**，也未作为游戏贴图或矢量采集底图：

- 校方公开平面图、总务部与新闻网页面、留学生手册、720° 全景截帧、Esri World Imagery 卫星影像、Wikimedia Commons 校园照片等，逐条来源见 `docs/RESEARCH.md`。
- 未公开的建筑内部、施工记录与人物形象不在重建范围内，游戏内均为艺术化虚构重建。

如权利人认为某项使用不当，请开 Issue 联系，我们会在核实后移除。
## 动物与字体增补

- “Orange Tabby”, “Calico Cat” and “Tuxedo Cat” by [vinish.dev](https://vinish.dev/free-3d-models/cats), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- “Pigeon”, “House Sparrow” and “Mallard Duck” by [vinish.dev](https://vinish.dev/free-3d-models/birds), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- 这些 GLB 在导入 Godot 时进行网格压缩、采样和细节分级，游戏中另行调整比例、动作混合与步速。原文件保留作者信息，逐项来源和 SHA-256 见 data/animals.json。角色名字和剧情为游戏创作。作者与本项目无从属关系。
- Ma Shan Zheng Regular 来自 [Google Fonts](https://github.com/google/fonts/tree/main/ofl/mashanzheng)，采用 SIL Open Font License 1.1，许可全文随附于游戏工程的 game/art/fonts/MaShanZheng-OFL.txt。


### 脚步录音

[Nox Sound Design · Footsteps, Essentials Series](https://nox-sound-design.itch.io/essentials-series-sfx-nox-sound) 采用 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。原始的 48 kHz 单声道录音由 [CC0 Sounds](https://cc0-sounds.exi.software/download/Essentials_Series_NOX_SOUND/) 获取。选用的源文件以无损 FLAC 保存于 data/foley，原始文件名为 Footsteps_ 加对应文件名（扩展名为 wav）。src/shoes.py 进行了裁剪、混合、均衡、早期反射与动态处理，输出游戏独立的脚步音色库。

## 0.4.0 可选联网

天气由 [Open-Meteo](https://open-meteo.com/) 提供，采用 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。客户端换算风速、按天气码与降水量驱动渲染。免费接口仅用于非商业项目，[使用条件](https://open-meteo.com/en/terms)。[北航总务部公告](https://zwb.buaa.edu.cn/xxgg/tzgg.htm) 仅在启用时读取公开列表，游戏包未内置公告正文。校园为非官方建模。Godot 4.8 引擎与第三方组件的许可证见 [Godot License](https://godotengine.org/license/)。

## 0.5.0 校园服务

按玩家选择，客户端直接读取[北航图书馆公开统计](https://lib.buaa.edu.cn/app/custom/bjhkhtdxtsg_sjtj/index.html)、[食堂营业时间表](https://www.buaa.edu.cn/info/1065/1757.htm)及[交通班车](https://www.buaa.edu.cn/info/1065/1762.htm)。游戏提取沙河汇总数，按北京时间计算供餐时段及计划班次。时间表可能变动，查询以校方通知为准。项目与校方无隶属关系，未随安装包分发原网页。
