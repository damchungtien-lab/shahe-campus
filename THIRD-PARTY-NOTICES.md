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

- **MakeHuman 社区版**：基础网格、骨架、权重、步行动画与系统资产，CC0。
  - 来源：<http://www.makehumancommunity.org/>；获取脚本：`src/people_sources.py`。
  - `game/cast/*` 为基于 CC0 基础网格重新塑形与绘制的虚构角色（六人，无现实原型）。

## 引擎与工具

- **Godot Engine 4.8**（MIT），<https://godotengine.org>，`src/get_engine.py` 在构建期下载并校验 SHA-256。
- `meshoptimizer` Python 绑定（MIT）用于网格简化。

## 参考但未入库的资料

以下资料仅用于人工核对现实事实与外观，**不随仓库分发**，也未作为游戏贴图或矢量采集底图：

- 校方公开平面图、总务部与新闻网页面、留学生手册、720° 全景截帧、Esri World Imagery 卫星影像、Wikimedia Commons 校园照片等，逐条来源见 `docs/RESEARCH.md`。
- 未公开的建筑内部、施工记录与人物形象不在重建范围内，游戏内均为艺术化虚构重建。

如权利人认为某项使用不当，请开 Issue 联系，我们会在核实后移除。