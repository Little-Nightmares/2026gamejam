# 《永昌刻痕》AI 美术资产生成与替换提示词清单（V1.0 · 2.5D Codixel 管线）

> **版本升级说明（替代原 V0.5 纯 2D 提示词）**：原 V0.5 中基于《王国：两位君主》的纯 2D、`16:9`、`Parallax2D` 及“禁止 2.5D/体积光/景深”规则已全面废止。本清单服务于现行 **2:1 宽银幕 `960×480` + Codixel 粗像素（`12.2 px/m`）+ Godot 4.7 Forward+ 2.5D 三维光影与多频段法线管线**。所有提示词均生成**高精非像素透明底正立面母版**，再交由 Codixel 脚本降采样与 `generate_pixel_normals.py` 烘焙法线（最终光影、景深、体积雾、水面碎金全部由引擎实时生成）。

---

## 1. 通用生成硬规矩（所有资产必遵守）

1. **只画中性柔和环境光下的正立面/侧身孤立物件**：绝不画斜向透视街景、绝不画地面/天空背景、绝不把暖灯发光或水面倒影画死在贴图里。
2. **严格平直水平基线**：建筑底部墙脚与门坎必须在同一条水平线上（对应引擎 `y = 0`），屋檐与柱子保持竖直/水平正交。
3. **真透明 RGBA 背景**：留出干净透明边缘，方便 `measure_opaque_wall_bounds()` 自动扫描墙体边界生成 6 面封闭 3D 盒壳。
4. **母版后处理流水线**：
   ```powershell
   # 1) Codixel 降采样至 ~12.2 px/m（参考 tools/cinematic/export_codixel_frontage.cjs）
   # 2) 多频段法线烘焙并导入 Godot
   python tools/cinematic/generate_pixel_normals.py
   $env:APPDATA = (Resolve-Path .runtime).Path
   & ".\.runtime\godot-bin\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import
   ```

### 通用排除项（Negative Prompt）
```text
perspective street, vanishing point, 3/4 view, isometric, top-down, ground pavement, sky background, people, signs with readable text, baked glow, bloom, cast shadows on ground, realistic photo grain, checkerboard transparency background, watermark, frame, cropped roof
```

---

## 2. 古代大场景待替换核心资产提示词

### A. 连排沿街商铺组（扩展大场景通用立面，对标 `186×69 px / 15.3m`）
*适用：替换或扩充 `ConnectedShops`、`JoinedMiddleShops`、`EastJoinedShops` 超过 55m 的大场景沿街立面。*

```text
Create one continuous row of three adjoining timber-and-lime-plaster shops in an old Chinese canal town, straight-on human eye level, flat orthographic front elevation. Frontage widths about 4.5 m, 6.0 m, and 4.8 m, sharing a strictly flat horizontal foot baseline, visible height about 5.6 m. Doors 2.1 m high and 1.05–1.25 m wide, separated by sturdy timber posts and masonry plinths. All three facades touch cleanly at party walls. Mix closed timber shutters, slatted tea-house windows, paper lattice upper lofts, and dark recessed doorway openings. Muted tobacco timber, weathered cool grey lime plaster, dark slate roof tiles, blue-grey stone plinth. High-resolution non-pixel painted architectural illustration with crisp structural edges, soft neutral flat ambient lighting for later 3D normal-map baking and relighting. Strictly perpendicular camera, no visible building side returns, no ground, no sky, no people, no text, no baked glow. Genuine transparent RGBA background, original architecture.
```

### B. 古代水门正式地标立面（替换 `opening/watergate.png` 代理，目标 `~82×68 px / 6.7m`）
```text
Create one flat straight-on architectural front elevation of a historic Chinese stone canal watergate bastion, human eye-level orthographic view, strictly horizontal bottom baseline. Total width about 6.7 m, height about 5.6 m. Center features a sturdy blue-grey ashlar stone archway with thick timber sluice gate planks recessed inside, flanked by weathered lime-plaster guard walls, stone corbels, and a hipped dark slate tile roof with subtle upturned eaves. Rich stone masonry joints, iron rivets on the wooden gate, damp moss stains near the base. High-resolution non-pixel painted illustration, soft neutral flat ambient lighting for later 3D normal-map baking and relighting. Strictly perpendicular front view, no side perspective, no water, no ground, no sky, no people, no baked glow. Genuine transparent RGBA background, original design.
```

### C. 工匠屋正式室内立面（替换 `workshop_interior.gd` 复用素材，目标 `~90×68 px / 7.4m`）
```text
Create one flat straight-on interior back wall elevation of an old Chinese joinery workshop at night, orthographic eye-level view, strictly horizontal floor baseline. Width about 7.4 m, height about 5.6 m. Exposed dark tobacco timber beams and plaster wall panels; left side with tool racks (saws, chisels, wooden planes) and stacked timber planks; center with a solid wooden worktable holding a ceramic oil lamp, wooden watergate scale model, and folded letter; right side with a tall wooden lattice window and storage shelves with clay jars. High-resolution non-pixel painted illustration, soft neutral flat ambient lighting for later 3D lighting in Godot. Strictly perpendicular front view, no floor plane, no side walls, no characters, no baked glow. Genuine transparent RGBA background, original design.
```

### D. 市井成簇地面道具表（扩展大场景聚落，目标单件高 `0.62~0.91m` / `10~42 px`）
```text
Create a sprite sheet of six isolated old Chinese canal-town street props arranged in one horizontal row with wide transparent gaps, straight-on orthographic eye-level view, same scale: (1) two glazed earthen wine jars with cloth lids, (2) stacked weathered wooden cargo crates with rope, (3) a short joiner's wooden workbench, (4) coiled hemp mooring rope beside a low stone bollard, (5) two burlap grain sacks and a woven bamboo basket, (6) a dark wooden canal skiff boat seen straight-on from the side. Muted earthy wood, slate olive, damp grey, restrained warm ochre. High-resolution non-pixel illustration, soft neutral ambient lighting for 3D normal baking. No ground shadow, no background, no text. Genuine transparent RGBA background.
```

---

## 3. 现代与未来大场景资产提示词（统一 2.5D 3D 管线）

### E. 现代江南旧城街区立面（2.5D 3D 统一管线，目标 `~186×69 px / 15.3m`）
```text
Create one continuous flat straight-on architectural front elevation of a preserved 1990s–2000s Chinese riverside neighborhood street (width about 15.3 m, height about 5.7 m), strictly horizontal foot baseline. Mix restored lime-plaster and timber shopfronts with modest red-brick two-story dwellings, iron balcony railings, wooden and aluminum-framed shop windows, rolled canvas awnings, and a community rehearsal hall doorway. Muted desaturated grey-blue plaster, weathered brick, dark timber, restrained slate. High-resolution non-pixel architectural illustration, soft neutral flat ambient lighting for later 3D normal-map baking and relighting in Godot. No perspective, no ground, no sky, no people, no readable brand text, no baked neon glow. Genuine transparent RGBA background.
```

### F. 未来温和滨水社区立面（2.5D 3D 统一管线，目标 `~186×69 px / 15.3m`）
```text
Create one continuous flat straight-on architectural front elevation of a calm near-future Chinese canal-side cultural street (width about 15.3 m, height about 5.7 m), strictly horizontal foot baseline. Historic blue-grey stone arches and warm timber joinery thoughtfully integrated with clean matte-slate steel canopies, warm wooden community seating alcoves, quiet glass-and-lattice workshop windows, and subtle vertical planter trellises. Restrained cool slate, warm cedar wood, aged stone, muted teal accents. High-resolution non-pixel architectural illustration, soft neutral flat ambient lighting for later 3D normal baking and relighting. No perspective, no ground, no sky, no people, no baked glow, no sci-fi clutter. Genuine transparent RGBA background.
```

---

## 4. 验收核查（每替换一批资产必做）

1. 用 `export_codixel_frontage.cjs` / `export_opening_assets.cjs` 导出并检查在 `12.2 px/m` 下窗棂、瓦楞与轮廓是否清晰可辨；
2. 用 `generate_pixel_normals.py` 生成对应 `*_normal.png` 后在预览图确认屋顶偏蓝紫偏青（`G < 0.5` 朝天）、挑檐偏黄绿（`G > 0.5` 朝下）；
3. 接入 Godot 运行 `check_opening.gd` 与 `skeleton_smoke.gd`，实机核查 `at_*.png` 接地、封闭盒壳转角与灯光法线转折。
