# 《永昌刻痕》美术资产交付库

以 [v1.0.0 美术工作簿](../docs/永昌刻痕_美术资产清单_v1.0.0.xlsx) 的资产 ID 为索引。按场景与建筑、角色与 NPC、道具与交互、小游戏与 UI 分类，分类内按时代与资产 ID 查找。 [全量资产索引](资产索引.md)

同一资产包内保存制作母版、透明游戏 PNG、所需法线或发光图层、组装说明及验收图。场景出图使用已确认的 Codixel 像素风格，中性光正立面保留水平基线，必要时按前景、中景、远景和楼层拆件。角色逐帧资料记录脚底、道具挂点和动画帧顺序。跨图可见的文字按清单由运行时文字层呈现，交互状态作为独立贴图或组装状态记录。像素验收图以成品及等倍率对照为主。

资产库使用 `.gdignore`，便于为 Godot 按生产规格选择性导入游戏贴图，保留制作母版与预览供美术核对。阶段以每项的实际产物和验证记录为准。 [像素资产制作规范](../docs/像素资产制作规范.md) · [角色精灵美术制作规范](../docs/角色精灵美术制作规范.md)

## 静态资产重建

从项目根目录执行，`<资产>` 为含有 `recipe.json` 的资产目录，`<Codixel核心>` 为本机的 `core/pixel.js`。在需要精确刻字的资产上按配方生成文字，再烘法线。

```sh
node tools/cinematic/export_cosart_components.cjs <Codixel核心> <资产>/recipe.json
python tools/cinematic/engrave_cosart_text.py <资产>/recipe.json --font <中文字体文件>
python tools/cinematic/bake_cosart_normals.py <资产>/recipe.json
node tools/cinematic/preview_cosart_components.cjs <Codixel核心> <资产>
python tools/cinematic/validate_cosart_textures.py --godot <Godot可执行文件> <资产>
python tools/cinematic/update_cosart_index.py
```

`验收.json` 记录成品尺寸、文件哈希和导入结果。主线布景的视角、楼层遮挡、运行时文字、自发光及交互状态另做场景联调。部分目标地图以 V3.3 白盒为准，导入检查在独立 Godot 工程完成。

## 多楼层和可变化构件

- 现代新食集的 1F、2F 与层间檐带保持独立。`recipe.json` 记录共同横向基准、47 像素楼层高差以及装配锚点。渡船远岸、水面与桥墩各自循环，复用前核对两端 RGBA 完全一致。
- 未来天桥与光梯各自交付半透明独立玻璃。井道三站及双井的白盒坐标、轿厢脚底锚点由 `recipe.json` 记录。发光灯景五组单独出图，配方可切换关灯、点亮与拆空，电火花按三帧取用。
- 已保存的原生母版可直接重建贴图。需要从基础构件重新派生时，先生成静态构件，再运行对应制作脚本。 [共用水门遗址制作](../tools/cinematic/generate_cosart_watergate_ruin.cjs) · [玻璃与光梯制作](../tools/cinematic/generate_cosart_future_glass.cjs) · [灯景状态制作](../tools/cinematic/generate_cosart_monument_states.cjs)

## 角色与 NPC 重建

具名 NPC 和动物通过 `poses.json` 保存跨姿态共用调色板、裁切区和脚底线。群演制作时先运行同一姿态脚本，再生成换色图和对应法线。

```sh
node tools/cinematic/build_cosart_character_poses.cjs <Codixel核心> <资产>
node tools/cinematic/generate_cosart_citizen_palettes.cjs <Codixel核心> <群演资产>
python tools/cinematic/bake_cosart_normals.py <资产>/recipe.json
python tools/cinematic/validate_cosart_textures.py --godot <Godot可执行文件> <资产>
```

旅人 `rig.json` 保存部件裁切和帧数。用 `node tools/cinematic/build_cosart_traveler.cjs <Codixel核心> <旅人资产>` 重建。逐帧画布按动作表保留 116 张 320×384 母版，按清单导出 102 张 160×192 游戏帧。`recipe.json` 同时记录两种分辨率的逐帧挂点。围巾、布包、头部与衣装保留独立部件，肢体姿态由制作脚本重建。

用实际场景验收旅人时，将贴图与 `recipe.json` 复制到测试工程的 `traveler_qa` 目录，导入贴图后运行 `tools/cinematic/check_cosart_traveler.gd`。将 `COSART_CAPTURE_ROOT` 设为可写的绝对路径。命令末尾传 `-- 1080` 抓取动作及光影序列，传 `-- 1440` 核对分辨率及输入。脚本按逐帧裁切区为现有三维材质提供独立纹理。现场录像在本地 `预览` 目录。

## 古代道具装配

麦饼摊的铁板和热气按 `recipe.json` 的安装点定位，热气按标记顺序循环。鱼灯三个状态共享画布和挂点，点亮状态叠加独立发光遮罩。跨状态切换木船使用同一水面锚点。热气帧与鱼灯遮罩随母版保留，可用 `generate_cosart_ancient_prop_effects.cjs` 从点亮贴图和制作参数重新生成。

## 现代与未来道具装配

渡口停运告示和人数由运行时按字号矩形绘制，纸船成品留有手写字。竹架两态共用落地锚点，三盏桌灯独立挂到长桌安装点。`generate_cosart_modern_props.cjs` 根据竹架、灯和纸船的基础贴图生成这些派生状态的原生母版。

未来取餐格口和博物馆展柜分别保留半透明玻璃与框体。取餐计时、展牌文字、灯柱亮度和接线盒故障由游戏按配方控制。`generate_cosart_future_props.cjs` 读取母版目录内的玻璃拆分前像素稿、已导出的基础贴图和古代点亮鱼灯，生成可重建的框体、玻璃及状态图。

## 小游戏与 UI

走动气泡、专注对话、光梯选择和尾声浮钮以带边距的九宫格底图交付。中文和楼层选项由游戏绘制，`界面排版示意.png` 记录布局及关键状态。小游戏各包记录组装锚点、逐帧顺序和复用关系。搭配现成纹理时，先生成古代麦饼摊、现代竹架及各包的基础贴图，再生成状态、序列和棋盘文字。

```sh
node tools/cinematic/build_cosart_ui.cjs <Codixel核心> COSArt/小游戏与UI
node tools/cinematic/build_cosart_minigames.cjs <Codixel核心> COSArt
python tools/cinematic/engrave_cosart_chess.py <象棋资产>/recipe.json --font <中文字体文件>
node tools/cinematic/preview_cosart_components.cjs <Codixel核心> <资产目录>
```

清单 73 项都留有母版、贴图、预览及验收记录。Godot 4.7.2 独立工程复验了全部 611 张贴图。主角另在主线测试副本完成 1080p 和 1440p 验收。各地图的交互状态、小游戏和菜单接入仍待联调。
