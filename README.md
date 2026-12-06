<a href="https://2026gamejam.osgame.org/"><img src="https://atompie.osgame.org/api/v1/promotions/9/revisions/14/image?file_id=2963" alt="2026 开源游戏开发大赛" width="100%" /></a>

# 永昌刻痕 · Marks of Yongchang

![Dora SSR 1.10.2](https://img.shields.io/badge/Dora%20SSR-1.10.2-526D82?style=for-the-badge) ![Godot 4.7](https://img.shields.io/badge/Godot-4.7-478CBF?style=for-the-badge)

[![代码许可 AGPL-3.0-only](https://img.shields.io/badge/License-AGPL--3.0--only-527A35?style=for-the-badge)](LICENSE) [![原创资产 CC BY 4.0](https://img.shields.io/badge/Assets-CC%20BY%204.0-647B36?style=for-the-badge)](https://creativecommons.org/licenses/by/4.0/)

## 游戏介绍

《永昌刻痕》是一款以温州永昌堡四百年河岸变迁为舞台的 **2.5D 像素叙事冒险 × 海湾战术卡牌肉鸽** 游戏。

玩家扮演一名提灯行走于时间长河中的旅人，从明嘉靖三十八年的城外官道出发，途经**古代水门**、**现代旧渡口**与**未来鱼灯河湾**三个时代。四百年间街巷更迭，唯独同一座青石古水门始终屹立在河口。你在白日市井中的举手之劳会驰援当夜的**「永昌堡 · 五更守城」**，而你在石壁上亲手凿下的水线、守夜留下的灯火与焦痕，都会穿过四百年岁月，在现代的《永昌刻痕簿》与未来的鱼灯河湾里一一回响。

---

## 核心特色

- **三时代 2.5D 像素光影世界**
  - 共 **8 张可探索场景**：城外官道、古代永昌河街、陈家鱼灯院、老后巷、低埠头、现代双层老街（新食集 / 社区阳台 / 旧渡口）、末班渡船甲板、未来三层鱼灯河湾（背风静角 / 智能街区 / 玻璃天桥与光梯）。
  - 基于 Godot 4.7 Forward+ 构建横向 2.5D 管线：像素立面搭配真实 3D 建筑厚度、切线空间实时法线光照、独立像素化水面实时倒影相机，以及实拍水墨笔触转场。
  - 主角旅人采用 **3D 骨骼模型 → `80×96` 严格 `2×2` 像素块 + 真实 3D 法线** 双通道烘焙，16 帧平滑步行循环与全游戏 NPC 像素粒度完全对齐。
- **深度因果耦合的「永昌堡 · 五更守城」海湾卡牌肉鸽**
  - 内嵌于古代主线（三更剧情战），同时在主菜单与水门旁提供独立可重复游玩的完整**五更守城**模式。
  - 独立 3D 海湾视角搭配 **4×5 航道棋盘**（北/中北/中南/南四路 × 外海至门前五格），支持击退、换道、铁索连环、借刀偏舵、船体互撞打断、暗礁破甲、暗流推移、潮信筒与挑灯加注、火海灼烧、落雷预判，以及 5 种海面可部署装置（木桩、火雷、鱼灯筏、拦网、草船借箭）。
  - 收录 **195+ 主卡与衍生牌**、**60 件常规遗物 + 12 件破局奇物**、**4 位水门主将**、**6 条自选「永昌军令状」契约**、工坊**「水门拓印台」词条嫁接**，以及城头鱼灯架联动与**「百鱼游江」**演出。
  - **双向因果闭环**：古代白日市井行动可转化为当夜主将「白日结缘 · 驰援」加成；守城战果、未抢修街区焦痕、拓印代表牌与八星真结局均写入存档，直接改变古代清晨、现代文保牌与《永昌刻痕簿》第五页「水门守夜」，并在未来终局四百年回望中回收。
- **跨时代轻解谜与 20+ 生活交互**
  - **古代**：稳竹骨、系船绳、吹旺湿柴、阿秀烙麦饼、望台打白灯、青石壁凿刻水线、垂钓、踢毽子。
  - **现代**：末班渡船 `67 → 40` 人情分流推理、古水门拱洞回声调频、河岸录河声、折纸船、锯短竹架、船票打孔、跳房子、残局象棋。
  - **未来**：二楼/一楼五组鱼灯供电拓扑排查与功率分配、听水静角声/光/风平衡调优、老吴烙麦饼、扫码取餐、灯船配重、贴灯纸、喂胖狗、打水漂、遥控小灯船。
- **随场景和战况变化的声音**。古琴与夜河配乐、守城双轨混音、实录雨声和分层雷暴会随场景与战斗阶段交接。

![未来鱼灯河湾实机画面](.dora/banner.jpg)

## 操作说明

### Windows 10/11 x64 启动与退出

- **Godot 4.7.2**。获取完整仓库，用 Godot 打开根目录 `project.godot`，等待资源导入，按 `F5` 启动。原生运行使用 Forward+，需要支持 Vulkan 或 Direct3D 12 的显卡与驱动。
- **Dora SSR 1.10.2**。使用包含 Godot 4.7.2 运行时的 [Windows x64 默认 D3D12 版](https://github.com/IppClub/Dora-SSR/releases/tag/v1.10.2)。把完整项目放在 Dora 工作区的一个子目录，先用 Godot 4.7.2 打开该目录的 `project.godot` 完成导入，再从 Dora 项目列表或桌面版的 Web IDE 运行根目录 `init.lua`。
- 标题页选择「开始四百年旅程」或「继续旅程」进入主线，或直接选择「五更守城」。在游玩中按 `Esc` 打开菜单，返回标题后点「离开」并确认。使用 Dora 时也可从宿主工具栏停止游戏。

### 探索与叙事

| 操作 | 键位或方式 |
| --- | --- |
| 横向行走 | `A` / `D` 或 `←` / `→` |
| 交互、进门、登楼或乘光梯 | `E`，需持续完成的交互按屏幕提示长按 |
| 提灯开关 | `L` |
| 刻痕簿、行囊、赠礼 | `J`、`I`、`G`。刻痕簿用 `1–5` 或点击页签翻页 |
| 随身操作速查 | `H` |
| 继续对话、选择选项 | `Space`、`Enter` 或鼠标左键。分支选项按面板提示选择 |
| 暂歇、关闭面板或退出小游戏 | `Esc` |
| 手动保存检查点、切换名字显示 | `F5`、`F2` |
| 原古代目标效果预览 | `0` |

### 永昌堡 · 五更守城

| 阶段 | 操作 | 键位或方式 |
| --- | --- | --- |
| 教学 | 开始 / 跳过 | `Enter`、`Space`、`1` / `Esc`、`2` |
| 布阵与地图 | 移动焦点、确认、选主将 | 方向键、`Enter` / `Space`、`1–4`，或鼠标点击 |
| 战斗 | 选手牌、移动瞄准、巡选敌船、出牌 | `1–9`、方向键、`Q` / `E`、`Enter` / `Space`。支持点牌和点格 |
| 战斗 | 保留、水门调度、挑灯加注、焚牌 | `H`（或右键）、`T`、`B`、`F` |
| 战斗 | 看牌库、看遗物、打开动员 | `Tab`、`I`、`M` |
| 战斗 | 三个装置槽、四个印记槽 | `Z` / `X` / `C`、`U` / `J` / `K` / `L` |
| 战斗 | 解除漩涡、发动「深思蓝鲸」 | `V`、`W` |
| 战斗 | 安渡 / 落闸、结束回合 | `G`（按当前局面触发）、`End`。也可点击对应按钮 |
| 领赏与工坊 | 重掷、城墙拓印、刻碑、选择与翻页 | `R`、`I`、`K`，方向键与 `Enter` / `Space`。按各面板提示用数字键或 `Tab`，支持鼠标点击 |
| 面板与结算 | 返回、重看教学、切换结算选项与确认 | `Esc`，守城暂停菜单用 `T` 重看教学，结算用 `←` / `→` 和 `Enter` / `Space` |

## 开源协议

| 范围 | 适用许可 | 署名 |
| --- | --- | --- |
| 项目原创代码、着色器和工程配置 | [GNU AGPL-3.0-only](LICENSE) | 《永昌刻痕》项目贡献者。再分发时保留版权、许可和相关声明，并遵循许可证的源码提供条款 |
| 团队有权授权的原创非代码资产，包括美术、原创音频、游戏内容和实机封面 | [CC BY 4.0](LICENSES/CC-BY-4.0.txt) | 署名《永昌刻痕》项目贡献者，保留[项目来源](https://github.com/Little-Nightmares/2026gamejam)及许可链接，注明修改 |

第三方素材适用下表的原许可。AIGC 辅助内容的授权以团队依法可授予的权利为限。

## 第三方素材与组件

- **赛前已有内容说明**。现有 Git 履历的初始化提交为 2026 年 11 月 22 日，Godot 项目在 11 月 23 日入库，均在 11 月 21 日公布赛题之后。三时代主线、五更守城、关卡和项目资产在赛题公布后开发。赛前已公开的通用引擎、制作工具与外部录音列于下表。仓库记录未发现沿用的赛前游戏代码或关卡。
- **第三方视听素材占比严格低于 50%**。以提交树中 `art/` 的 1,330 个 PNG、`audio/` 的 79 个 WAV、根图标与赛事实机封面合计 1,411 个视听文件计。已核对下表 13 项外部录音及其 38 个成品音频文件，约占 **2.69%**。把全部 79 个 WAV 都计为第三方的保守比例为 **5.60%**。引擎及操作系统提供的字体、导入配置、制作工具与仅作为链接引用的参考资料单独登记。

| 外部录音作者与来源 | 许可 | 使用位置及处理 |
| --- | --- | --- |
| earthcalling · [Water over rocks as tide recedes](https://commons.wikimedia.org/wiki/File:Water_over_rocks_as_tide_recedes.ogg) | 作者释入公有领域 | `ancient_river_night`，滤波、降低响度并重建循环 |
| Stephan · [Thunderstorm 01](https://commons.wikimedia.org/wiki/File:Thunderstorm_after_hot_summer_day_17_minutes_01_of_04.ogg) | 作者释入公有领域 | `rain_storm_loop`、四个雷声和爆裂混音，截取、滤波及交叉淡化 |
| Stephan · [Thunderstorm 02](https://commons.wikimedia.org/wiki/File:Thunderstorm_after_hot_summer_day_17_minutes_02_of_04.ogg) | 作者释入公有领域 | 另四个 `_2` 雷声，裁切、滤波及音量整形 |
| The Hellcats（资料页具体录音作者未详）· [Salute Cannon / Reveille](https://commons.wikimedia.org/wiki/File:01_Salute_Cannon_Reveille.ogg) | 文件页标注 PD-USGov | `gate_slam`、`boat_crash`，剪辑并与低频和木裂层混合 |
| Stephan · [Knocking on wood or door](https://commons.wikimedia.org/wiki/File:Knocking_on_wood_or_door.ogg) | 作者释入公有领域 | `ui_hover`、`ui_interact`、`ui_pause`、`chess_tap`、`footstep_stairs`、`boat_pole`，剪辑及滤波，参与脚步分层 |
| Gregory Weir · [Dull thud](https://commons.wikimedia.org/wiki/File:Dull_thud.ogg) | 作者释入公有领域 | `sack_thud`、`footstep_modern`、`footstep_brake`、`ferry_dock_bump`，剪辑及变调，参与脚步分层 |
| Stephan · [Bones breaking, wood, fire, ice crackling](https://commons.wikimedia.org/wiki/File:Bones_breaking_wood_fire_ice_crackling.ogg) | 作者释入公有领域 | `paper_fire`、`gas_ignite`、`lantern_off` 与船体木裂、脚步纹理，剪辑及混合 |
| Stephan · [Rusty metal door clasp](https://commons.wikimedia.org/wiki/File:Rusty_metal_door_clasp.ogg) | 作者释入公有领域 | `gate_lift`，剪辑及滤波 |
| Stephan · [Door handle creaking](https://commons.wikimedia.org/wiki/File:Door_handle_creaking.ogg) | 作者释入公有领域 | `door_transition`、`rope_strain`，剪辑及变调 |
| John Rose（planish）· [Turning a page](https://commons.wikimedia.org/wiki/File:Turning_a_page.ogg) | 作者释入公有领域 | `paper_fold`，短切片及淡出 |
| gsb1039 · [Clock chime](https://commons.wikimedia.org/wiki/File:415061_gsb1039_clock-chime-tubebells-handbells-vibes.wav) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | `ui_save`、`lantern_on`、`future_chime`，裁切与均衡 |
| Stephan · [Gong or bell, vibrant](https://commons.wikimedia.org/wiki/File:Gong_or_bell_vibrant.ogg) | 作者释入公有领域 | `crisis_clapper`，由衍生呼吸循环裁成短音 |
| Grzegorz Adam Hankiewicz（gradha）· [Bathtub water splashes](https://commons.wikimedia.org/wiki/File:Bathtub_water_splashes.ogg) | 作者释入公有领域 | `audio/journey/splash.wav`，裁切及响度整形 |

音效线索与当前输出哈希见 [音效清单](audio/sfx/pack_manifest.json)。录音加工见 [音效制作工具](tools/audio/)。

| 字体或组件 | 作者与来源 | 许可 | 用途 |
| --- | --- | --- | --- |
| Noto Serif SC | [Google Inc. / Noto Serif SC](https://github.com/google/fonts/tree/main/ofl/notoserifsc) | [OFL 1.1](LICENSES/OFL-1.1-Noto-Serif-SC.txt) | 设备安装时优先使用，标题、叙事面板、HUD 与街区字牌 |
| Source Han Serif SC | [Adobe](https://github.com/adobe-fonts/source-han-serif) | [OFL 1.1](LICENSES/OFL-1.1-Source-Han-Serif.txt) | 同上，宋体候选 |
| Noto Sans SC | [Adobe / Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) | [OFL 1.1](LICENSES/OFL-1.1-Noto-Sans-SC.txt) | 小游戏与街区无衬线文字的系统候选 |
| Noto Sans CJK SC | [Adobe 与 Google](https://github.com/notofonts/noto-cjk) | [OFL 1.1](LICENSES/OFL-1.1-Noto-Sans-CJK.txt) | 通用 UI 的系统候选 |
| SimSun、Microsoft YaHei、STSong、Songti SC、PingFang SC、Serif、Sans-Serif | Windows / macOS 本机字体与系统通用别名 | 随操作系统授权。仓库与游戏发行资源不附带字体文件 | 由 Godot `SystemFont` 选择，无字形改动。Windows 可选装上述 OFL 字体获得一致字形 |
| Open Sans SemiBold、Droid Sans、Noto Sans 系列及 Vazirmatn | [Godot 4.7.2 字体清单](https://github.com/godotengine/godot/blob/4.7.2-stable/thirdparty/README.md#fonts) | [Godot 4.7.2 完整版权及许可汇编](LICENSES/Godot-4.7.2-COPYRIGHT.txt)，OFL 1.1 或 Apache-2.0 | Open Sans 是项目默认主题字体，其余为引擎内置字形回退，由引擎提供 |
| Godot 4.7.2 | [Godot Engine 贡献者](https://github.com/godotengine/godot/tree/4.7.2-stable) | [MIT](LICENSES/Godot-MIT.txt)及[组件许可证](LICENSES/Godot-4.7.2-COPYRIGHT.txt) | GDScript 运行环境、渲染、物理、输入与资源导入 |
| Dora SSR 1.10.2 | [IppClub / Dora SSR](https://github.com/IppClub/Dora-SSR/tree/v1.10.2) | [MIT](LICENSES/Dora-SSR-MIT.txt) | Windows 宿主，使用 `GodotNode` 显示 Godot 画面并转发输入。Dora 的编辑器字体随宿主安装 |
| Python、NumPy、Pillow、FFmpeg、Node.js 与 Sharp | [Python](https://www.python.org/)、[NumPy](https://numpy.org/)、[Pillow](https://python-pillow.org/)、[FFmpeg](https://ffmpeg.org/)、[Node.js](https://nodejs.org/)、[Sharp](https://sharp.pixelplumbing.com/) | PSF、BSD-3-Clause、HPND、LGPL/GPL（依构建）、MIT、Apache-2.0 | 开发者按需单独安装，用于资源重建、格式转换和回归 |
| Google Gen AI SDK | [Google](https://github.com/googleapis/python-genai) | Apache-2.0 | 仅配乐生成脚本的可选开发依赖，运行游戏无需联网或凭据 |

## AIGC 声明

| 工具或模型 | 生成或辅助的内容 | 人工设计、修改与核对 |
| --- | --- | --- |
| OpenAI Codex / GPT | 辅助实现和修改 GDScript、着色器、资产制作脚本、测试及开发说明 | 团队决定剧情、玩法规则和交互，审阅修改并结合自动回归与实机试玩筛查 |
| OpenAI ImageGen | 旅人原画试作、场景与器物的美术草图和像素化参考 | 团队筛选构图、轮廓和色阶，分帧、压色、清边、重制法线与导入。当前旅人步态按项目的 3D 骨骼烘焙管线校准 |
| Google Gemini | 标题页视觉方案辅助 | 按实机画面复核字样、构图和交互，修改标题过渡与接入逻辑 |
| [Google Lyria 3.5](https://ai.google.dev/gemini-api/docs/music-generation) | 河岸氛围曲、水门夜及钢琴／古琴变体、守城 118 BPM 节奏轨的器乐草稿 | 团队审批提示词，挑选成品，剪辑、去静音、交叉淡化、统一响度并实现动态混音。适用 [Gemini API 生成内容条款](https://ai.google.dev/gemini-api/terms#use-generated) |
| [Stable Audio 3.0 TFLite 量化版](https://huggingface.co/stabilityai/stable-audio-3-optimized) | 24 项剧情、UI、动作及小游戏短音效，由团队用本机算力离线生成，无第三方网站、付费 API 或会员账号 | 团队筛选、裁切、整形端点并校验响度与触发。音效清单保留可核对的来源与输出哈希。原始文件名中的 `w8a8` 标记 INT8 量化，末尾数字标记本地推理脚本为随机种子生成的哈希值 |

Stable Audio 3.0 模型权重适用 [Stability AI Community License](https://huggingface.co/stabilityai/stable-audio-3-optimized/blob/c3aa6e00d257d8f380a47487aee9bacb070d80db/LICENSE.md)。该许可允许符合条件且年收入低于 100 万美元的个人或实体免费商用。生成者在适用法律允许的范围内拥有输出，Stability AI 允许按协议分发和商用输出。仓库仅随附处理后的 WAV。

## 自动化回归与验证

在 Windows 的仓库根目录运行以下命令。`verify.py` 优先使用 `.runtime/godot-bin/` 中的 Godot 4.7.2，Python 用于工程检查。

```powershell
$env:APPDATA = (Join-Path $PWD '.runtime')
.\.runtime\godot-bin\Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
python tools/ancient/verify.py
```

验收读取实际退出码、9 套回归结果、资源 `missing=0` 及 46 项基础音效与 3 项风暴音效检查。

## 项目文档导航

- **核心设计与规格**
  - [三时代主线与五更守城深度整合规格书](docs/三时代主线与五更守城深度整合规格书.md)
  - [五更守城 v13 规格整合](docs/五更守城v13规格整合.md) · [五更守城视听制作](docs/五更守城视听制作.md) · [卡牌肉鸽现有机制](docs/卡牌肉鸽现有机制.md)
  - [玩家游玩流程与白盒施工总图 V3.3](docs/永昌刻痕_玩家游玩流程与白盒施工总图_V3.3.md)
  - [游戏剧情剧本 V3.3（定稿版）](docs/永昌刻痕_游戏剧情剧本_V3.3_定稿版.md)
  - [V3.3 玩法与轻解谜交互设计](docs/永昌刻痕_玩法与轻解谜交互设计_V3.3.md)
- **工程、渲染与资产规范**
  - [工程交接](docs/工程交接.md) · [运行与重建说明](docs/古代篇重建与运行.md) · [古代地图统一渲染](docs/古代地图统一渲染.md)
  - [像素资产制作规范](docs/像素资产制作规范.md) · [角色精灵美术制作规范](docs/角色精灵美术制作规范.md)
  - [美术资产清单 v1.0.0](docs/永昌刻痕_美术资产清单_v1.0.0.xlsx) · [音乐音效清单 v1.0.0](docs/永昌刻痕_音乐音效清单_v1.0.0.xlsx)
- **协作与记录**
  - [开发日志](docs/开发日志.md) · [废案归档索引](docs/废案归档索引.md) · [仓库协作约定](AGENTS.md)
