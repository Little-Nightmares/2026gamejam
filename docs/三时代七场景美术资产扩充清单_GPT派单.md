# 《永昌刻痕》三时代七场景街区美术资产海量扩充派单（GPT 执行版）

> **任务目标**：批量生产高复用、可模块化拼装的 **2.5D 侧视正交美术资产（大、中、小、微四级全覆盖）**，用于极大丰富《永昌刻痕》三个时代、七大核心场景的街区层次与烟火气。  
> **数量原则**：**不设上限，宁多勿少**（本清单共规划 **210+ 项**独立图元，鼓励同类型做 2–3 个变体），彻底告别「空旷街区」与「重复贴图感」。  
> **职责边界**：本单**只负责生成与校验美术资产（PNG + 资产清单）**，**不要修改**任何场景 `.tscn`、着色器 `.gdshader` 或 UI 排版代码（后续由主程/美术统一摆景与打光）。

---

## 一、统一美术与工程硬规范（每张图必须遵守）

1. **视角与投影（极其重要）**
   - 严格 **正侧视正交立面（2D Side-View Orthographic Elevation）**，水平基线完全平直，**严禁**广角透视畸变、**严禁**斜俯视 3/4 视角导致贴在 2.5D 街道上像歪掉的纸片。
   - 人物与建筑比例基准：主角站姿高 `68` 设计单位（约 `1.7m`），单层建筑檐高约 `3.85m`（`154` 设计单位）。
2. **色彩与质感风格（统一瓯越水乡 HD-2D 像素绘）**
   - 精细手绘像素/低噪点 painterly pixel 风格（与仓库现有 `art/cosart/env_01_ancient_shops`、`env_02_modern_watergate`、`env_03_future_waterfront_1f` 保持一致）。
   - **明季·古代**：青瓦白墙、深褐杉木、潮湿青石、暖橘油纸灯笼光、水墨青灰远景。
   - **现代·旧渡（2000–2020s 温州老城河岸）**：褪色马赛克瓷砖、防盗网、绿铁皮雨棚、蓝白铁皮招牌、红塑料凳、暖黄白炽灯与冷白日光灯管交错。
   - **未来·河湾（温润生态水乡未来，非冷硬赛博朋克）**：再生竹木复合立面、温润浅灰清水混凝土、通透弧形玻璃、垂直绿植墙、柔青色生态导视光带与暖色传统鱼灯元素共存。
3. **透明通道与去边规范**
   - **100% 透明底 PNG（RGBA）**，物体外围完全抠净，**严禁**白色/棋盘格/杂色背景残留，**严禁**在贴图底部画大块地面阴影（阴影由 Godot 3D 灯光实时投射）。
   - 建筑与落地道具的**底部基线统一紧贴画布最下缘（或留固定 `4px` 安全底边）**，方便程序按脚底一键对齐地面。
   - 贴图四周边缘**不可被画布裁切**（屋檐、树冠、招牌支架必须完整保留）。
4. **分级分辨率标准**
   - **XL 超大型（建筑立面 / 天桥段 / 远景天际线 / 大树）**：宽度 `512–1024px`，高度 `384–768px`
   - **L 大型（独立店铺门面 / 凉亭 / 船只 / 桥段 / 围墙段）**：`256–512px`
   - **M 中型（摊位 / 路灯 / 招牌 / 树灌木 / 车辆 / 长桌 / 展柜）**：`128–256px`
   - **S 小型（生活道具 / 椅凳 / 盆栽 / 篮筐 / 垃圾桶 / 消防栓 / 电表箱）**：`64–128px`
   - **XS 微型（墙面贴花 / 门牌 / 青苔 / 挂灯 / 晾衣 / 井盖 / 标语 / 落叶）**：`32–96px`
5. **存放路径与命名规范**
   - 全部输出到 `art/cosart/pack_street_<era>/` 下（`<era>` 为 `ancient` / `modern` / `future` / `common`），按大小分级建子目录：
     - `art/cosart/pack_street_ancient/{xl_buildings, l_structures, m_props, s_clutter, xs_decals}/`
     - `art/cosart/pack_street_modern/{xl_buildings, l_structures, m_props, s_clutter, xs_decals}/`
     - `art/cosart/pack_street_future/{xl_buildings, l_structures, m_props, s_clutter, xs_decals}/`
     - `art/cosart/pack_street_common/{foliage, water_edge, lighting, sky_far}/`
   - 文件名统一小写蛇形：`{era}_{scene}_{name}_v{01..03}.png`（例：`anc_street_teahouse_facade_v01.png`）。
   - 每完成一个时代，同步生成或追加清单 `art/cosart/pack_street_manifest.json`（含 `path, era, scenes[], tier, width, height, anchor_bottom_px, has_emissive_parts, notes`）。

---

## 二、时代一：明季 · 永昌水门（古代四景）

对应场景：
- **场景 1：`road`（序章 · 城外官道，宽 2400）** — 暮色官道、田埂河渠、远望永昌堡城垛与水门。
- **场景 2：`ancient`（古代 · 水门关上前，宽 4800）** — 临河主街、商铺茶坊、工匠屋、古石桥、城墙水门与敌楼。
- **场景 3：`workshop`（陈家临水院落，宽 1120）** — 鱼灯竹篾作坊室内外、天井、工作台、晒架。
- **场景 4：`alley` & `dock`（临水后巷 1600 + 低埠头 1440）** — 窄巷马头墙、青石台阶、系船低埠头、湿滑青苔驳岸。

### 2.1 XL / L 建筑与街景骨架（24 项）
1. `anc_road_distant_fort_wall_v01..02`：远景城墙与敌楼剪影（低饱和水墨青灰，无缝拼接）
2. `anc_road_milepost_pavilion`：官道歇脚凉亭（四柱青瓦木亭）
3. `anc_road_stone_culvert_bridge`：官道小石拱涵桥
4. `anc_street_teahouse_2f_v01..02`：二层临水木构茶楼（带雕花栏杆、挑檐、二楼窗格）
5. `anc_street_grocery_shop_v01..02`：明清米粮/杂货铺立面（可拆卸排门板、柜台）
6. `anc_street_apothecaries_shop`：老药铺立面（黑底金字匾额、药柜隐约可见）
7. `anc_street_cloth_dyer_house`：染坊立面（高挑木晒布架 + 垂挂靛蓝粗布）
8. `anc_street_residential_house_v01..03`：三款不同宽度的瓯越白墙黛瓦民居（高低错落马头墙）
9. `anc_street_stone_arch_bridge_side`：中景单孔青石拱桥立面（带石狮望柱）
10. `anc_street_gatehouse_battlement_ext`：水门两侧延伸城墙段（斑驳条石、排水石槽、箭垛）
11. `anc_alley_high_gable_wall_v01..02`：后巷高耸封火马头墙（带雨水冲刷痕、石库门框）
12. `anc_alley_covered_corridor`：骑楼过街过道/过街楼拱门
13. `anc_workshop_courtyard_screen_wall`：陈家院落照壁墙（青砖瓦顶、水墨影壁）
14. `anc_workshop_open_shed`：院内竹木敞棚（用来晾晒鱼灯骨架）
15. `anc_dock_stone_steps_tier`：临水三级青石洗衣/上下船埠头台阶
16. `anc_dock_wooden_jetty`：老旧木桩伸水小栈桥
17. `anc_dock_cargo_warehouse`：码头砖木货栈（厚重木大门、吊货滑轮梁）
18. `anc_water_wupeng_boat_v01..03`：三款乌篷船（停泊空船、载竹筐货船、挂船头灯笼夜航船）
19. `anc_water_fishing_raft`：竹筏（带竹篙与鱼篓）

### 2.2 M 中型街区设施与商贩元素（22 项）
20. `anc_prop_pancake_cart`：传统砖灶麦饼摊车（带油纸伞顶）
21. `anc_prop_noodle_stall`：河边挑担面摊/馄饨摊（带热气陶锅与长条凳）
22. `anc_prop_lantern_rack_v01..02`：挂满未上色/已上色鱼灯与圆灯笼的竹晒架
23. `anc_prop_fabric_drying_frame`：后巷晾衣/晾布高竹架
24. `anc_prop_wood_handcart`：独轮/双轮木推车（装米袋或竹捆）
25. `anc_prop_stone_well`：街角青石井台（带木辘轳与麻绳水桶）
26. `anc_prop_fire_water_vat`：门前防火太平大水缸（青苔陶缸，可放莲叶）
27. `anc_prop_shop_banner_pole_v01..04`：四款酒旗/茶幡/鱼灯幌子/布庄竖招
28. `anc_prop_stone_lantern_pillar_v01..02`：路边青石灯柱/木架防风灯笼杆
29. `anc_prop_bamboo_fence_v01..02`：院落篱笆与竹编护栏（可拼接）
30. `anc_prop_stone_railing_seg_v01..02`：临河青石矮栏杆段（完整款 + 残缺青苔款）
31. `anc_prop_workshop_bench`：作坊刨木/扎竹长木案（放竹篾与浆糊碗）
32. `anc_prop_bamboo_bundle_stack`：倚墙堆放的新鲜毛竹捆与柴垛
33. `anc_prop_dock_mooring_bollard_v01..02`：青石系船桩（缠粗麻绳）
34. `anc_prop_shrine_niche`：巷口小小土地/水神石龛（带香炉）

### 2.3 S / XS 小型生活烟火道具与微细节（26 项）
35. `anc_clutter_tea_table_set`：临河八仙桌 + 两条长凳 + 粗陶茶壶碗
36. `anc_clutter_ceramic_jars_v01..03`：腌菜坛、酱油缸、酒坛组合（大中小三组）
37. `anc_clutter_bamboo_baskets_v01..03`：装鱼/装菜/装竹篾的各式竹筐与笸箩
38. `anc_clutter_fish_net_hang`：晾在栏杆上的渔网与鱼叉
39. `anc_clutter_wooden_buckets`：杉木提水桶 + 扁担
40. `anc_clutter_oil_paper_umbrella`：倚墙半开的桐油纸伞
41. `anc_clutter_stone_roller`：墙角石磨盘/石磙
42. `anc_clutter_potted_bonsai_v01..02`：窗台/门墩青陶盆栽（石菖蒲、老梅桩）
43. `anc_clutter_broom_dustpan`：竹扫帚与竹簸箕
44. `anc_decal_hanging_lantern_v01..04`：檐下悬灯（红纸灯、白纱灯、鱼形灯、六角宫灯）
45. `anc_decal_wooden_plaque_v01..03`：空心/题字风格老木匾额
46. `anc_decal_wall_moss_v01..03`：青石墙根青苔、水渍、剥落白灰补丁
47. `anc_decal_water_mark_plaque`：嵌墙水位石碑/刻痕特写贴花
48. `anc_decal_window_lattice_v01..02`：可叠放在墙面的雕花木窗（微开/暖光透出）
49. `anc_decal_stone_door_drum`：门口抱鼓石/门墩
50. `anc_decal_fallen_willow_leaves`：青石路面散落柳叶与湿水洼贴花

---

## 三、时代二：现代 · 最后一渡（现代两景）

对应场景：
- **场景 5：`modern`（现代 · 最后一渡，宽 3840，2 层立体街区）**
  - **1F**：旧渡轮码头候船区、古水门文保保护区、老市集（周阿婆摊位）、新食集玻璃食廊、河岸长桌晚饭区。
  - **2F**：老城居民二楼外走廊、铁艺阳台、过街钢构天桥、社区公告与志愿者活动区。
- **场景 6：`ferry_deck`（现代 · 末班渡船甲板，宽 860）** — 渡船驾驶舱、木条候船长凳、锈迹栏杆、救生圈、船尾浪花与夜航对岸灯火。

### 3.1 XL / L 建筑与街景骨架（24 项）
51. `mod_street_old_apartment_v01..03`：三款 80–90 年代马赛克瓷砖/水刷石居民楼（1F 卷帘门商铺 + 2F 凸窗防盗网阳台）
52. `mod_street_ferry_terminal_booth`：旧渡码头售票亭与铁皮遮雨候船棚（带「永昌渡口」锈字牌）
53. `mod_street_foodhall_glass_facade`：现代「新食集」改造立面（老砖墙嵌套黑框落地玻璃 + 暖光吊灯）
54. `mod_street_market_canopy_row`：老市集连排蓝绿波浪彩钢瓦/帆布雨棚
55. `mod_street_heritage_wall_glass`：古水门文保区玻璃护栏与青石文物保护碑亭
56. `mod_street_community_center_2f`：社区便民服务中心二楼立面（蓝底白字牌、推拉铝合金窗）
57. `mod_bridge_steel_pedestrian_seg`：二楼过街人行天桥主梁与栏杆段（可拼接）
58. `mod_bridge_staircase_side`：连接 1F 与 2F 的水泥/钢构室外楼梯立面
59. `mod_balcony_corridor_seg_v01..02`：二楼外挂开放式走廊栏杆段（带水管与电线）
60. `mod_far_city_skyline_v01..03`：远景温州现代住宅楼群、塔吊、跨江斜拉桥剪影（分近中远三层）
61. `mod_ferry_wheelhouse_ext`：渡船驾驶舱外壳（绿白油漆剥落、雨刮器、顶部探照灯与雷达架）
62. `mod_ferry_deck_railing_seg`：渡船甲板白漆铁栏杆与防滑花纹钢板边沿
63. `mod_ferry_cabin_wall_windows`：客舱侧面圆角铝合金舷窗与救生衣柜

### 3.2 M 中型街区设施与市井元素（24 项）
64. `mod_prop_ferry_schedule_board`：蓝白铁皮「停运告示 / 末班船时刻表」立牌
65. `mod_prop_heritage_sign_stand`：不锈钢/黑石「永昌堡古水门文物保护单位」解说牌
66. `mod_prop_street_lamp_v01..02`：现代双头/单头河岸路灯（暖黄钠灯款 + 复古仿古改造款）
67. `mod_prop_utility_pole_wires`：水泥电线杆（带变压器箱、杂乱弱电线束与路灯臂）
68. `mod_prop_newsstand_kiosk`：老城绿皮报刊亭/烟酒小卖部窗台
69. `mod_prop_market_stall_veg`：老市集蔬菜/海鲜泡沫箱摊位（带电子秤与手写纸板价签）
70. `mod_prop_pancake_modern_stall`：周阿婆现代不锈钢/红砖麦饼炉摊位（带红色灯箱）
71. `mod_prop_folding_long_table`：可推到河边的折叠长桌 + 红白条纹塑料桌布
72. `mod_prop_ebike_parked_v01..03`：三款停在街边的电动自行车/老式二八大杠/三轮货运车
73. `mod_prop_shared_bikes_row`：一排停放的共享单车（蓝/黄配色，克制饱和度）
74. `mod_prop_bus_stop_shelter`：老城公交/渡口接驳站牌候车亭
75. `mod_prop_community_notice_board`：玻璃罩社区宣传栏（贴满红纸通知与老照片）
76. `mod_prop_vending_machine`：河岸饮料自动售货机（微发光）
77. `mod_prop_dumpster_green`：老街绿色分类垃圾桶与环卫三轮车
78. `mod_prop_ferry_wooden_bench`：渡船甲板木条铁架候船长凳
79. `mod_prop_ferry_tire_fender`：船舷/码头悬挂的黑色废旧橡胶轮胎防撞垫

### 3.3 S / XS 小型市井道具与微细节（28 项）
80. `mod_clutter_plastic_stools_v01..02`：叠放的红/蓝塑料圆凳与小方凳
81. `mod_clutter_ac_outdoor_unit_v01..02`：生锈的空调外机（带滴水塑料管与铁支架）
82. `mod_clutter_foam_boxes_crates`：堆叠的白色海鲜泡沫箱与蓝红塑料周转筐
83. `mod_clutter_potted_plants_balcony_v01..03`：泡沫箱种葱、塑料桶绿萝、红陶盆月季（放二楼阳台与窗台）
84. `mod_clutter_laundry_line_v01..02`：二楼防盗网伸出的晾衣竿（挂 T 恤、床单、毛巾）
85. `mod_clutter_gas_cylinder_stove`：岸边简易煤气罐灶台与大铝锅
86. `mod_clutter_portable_lamp_stand`：临时架设的工地/夜市三脚架暖光灯
87. `mod_clutter_traffic_cones_barrier`：红白反光雪糕筒与「码头维护」铁马护栏
88. `mod_clutter_fire_hydrant`：红色铸铁消防栓
89. `mod_clutter_lifebuoy_orange`：橙白条纹渡船救生圈（挂架款 + 绳索）
90. `mod_clutter_folding_chair_fishing`：河边折叠钓鱼椅 + 鱼护桶
91. `mod_clutter_cardboard_stack`：捆扎好的废纸箱与快递袋
92. `mod_decal_shop_lightbox_v01..04`：四款竖/横小店灯箱（理发旋转灯、修鞋、五金、瓯菜馆）
93. `mod_decal_electric_meter_box`：外墙电表箱、弱电箱与缠绕黑电缆
94. `mod_decal_street_number_plate`：蓝底白字门牌号与消防提示牌
95. `mod_decal_poster_flyers`：电线杆/墙面小广告、手写招租纸、褪色横幅
96. `mod_decal_manhole_drain`：路面铸铁井盖与雨水篦子
97. `mod_decal_string_bulbs_warm`：横跨老市集与长桌的暖黄串灯（可平铺）

---

## 四、时代三：未来 · 河岸未完（未来一至三层全景）

对应场景：
- **场景 7：`future`（未来 · 河岸未完，宽 4320，3 层立体生态街区）**
  - **1F 滨水层**：亲水生态步道、古水门鱼灯博物馆玻璃展柜区、儿童遥控光船试航湾、配电接线盒与主闸区、夜班运维区。
  - **2F 共享街区层**：老吴智能麦饼铺、共享社区长桌、公共灯景调试台、无障碍坡道与玻璃连廊、垂直电梯厅。
  - **3F 空中连廊层**：跨街生态空中步道、屋顶花园、太阳能微风帆、远景生态水城天际线。

### 4.1 XL / L 建筑与街景骨架（24 项）
98. `fut_1f_museum_pavilion_facade`：古水门鱼灯展馆（老石墙与超白曲面玻璃幕墙共生）
99. `fut_1f_waterfront_stepped_deck`：阶梯式生态亲水木塑/石材看台与试航湾浅池边缘
100. `fut_1f_elevator_shaft_glass`：贯通 1F–3F 的全景观光垂直电梯井（竹木格栅 + 柔青导光条）
101. `fut_2f_wu_pancake_hub`：老吴未来麦饼铺（传统明火视窗 + 极简智能取餐保温格墙）
102. `fut_2f_community_co_living_v01..02`：二层共享社区立面（再生竹木百叶、弧形大窗、室内暖光书架）
103. `fut_2f_accessible_ramp_corridor`：无障碍缓坡连廊（透明防风玻璃 + 暖木扶手）
104. `fut_2f_console_deck_canopy`：公共灯景调试台轻量化膜结构/木构挑檐
105. `fut_3f_skybridge_truss_v01..02`：三层空中生态连廊主体段（轻型弧形木钢桁架 + 两侧种植槽）
106. `fut_3f_rooftop_greenhouse`：屋顶玻璃温室花房与社区菜园棚
107. `fut_3f_wind_solar_canopy`：集成光伏半透玻璃遮阳棚与微风发电叶柱
108. `fut_far_eco_city_skyline_v01..03`：未来温润生态水城远景天际线（立体绿化塔楼、弧形跨河大桥、漂浮鱼灯阵远影）

### 4.2 M 中型未来生态设施与公共装置（24 项）
109. `fut_prop_smart_meal_wall_ext`：智能恒温取餐格与共享餐具回收站
110. `fut_prop_public_console_desk`：周舟公共灯景调试台（弧形人机交互屏 + 实体推子面板）
111. `fut_prop_museum_display_case_v01..02`：恒温低反光鱼灯文物独立展柜（带全息标牌）
112. `fut_prop_smart_light_pole_v01..03`：三款可调光智慧生态路灯（带环境监测微屏与仿鱼灯柔光罩）
113. `fut_prop_breaker_cabinet_row`：1–5 号灯组户外防水智能配电接线箱与主闸柜（带状态灯位）
114. `fut_prop_planter_bench_curved`：一体化曲面水磨石长椅 + 嵌入式雨水花园种植池
115. `fut_prop_vertical_garden_wall`：模块化外墙垂直绿植墙（蕨类、常春藤、自动滴灌管）
116. `fut_prop_micro_mobility_dock`：未来感紧凑轮椅/电动代步车无线充电停靠桩
117. `fut_prop_rc_boat_launch_dock`：试航湾低矮浮桥与遥控光船发船台
118. `fut_prop_wayfinding_totem`：极简亚克力/金属双语生态水文导视立柱（显示实时水位线）
119. `fut_prop_shared_long_table_eco`：未来社区再生木拼接长桌 + 嵌入式无线充电/暖光桌灯
120. `fut_prop_water_mist_arch`：滨水降温微雾拱门/艺术光影装置
121. `fut_prop_delivery_bot_parked`：圆润可爱型社区低速物流/清扫小机器人（停靠充电中）

### 4.3 S / XS 小型未来生活道具与微细节（24 项）
122. `fut_clutter_modular_crates_v01..02`：可堆叠的浅灰/青白模块化活动物料箱（带提手）
123. `fut_clutter_directional_speaker`：可转向的户外定向声学音箱（带支架）
124. `fut_clutter_ergonomic_chairs_v01..02`：轻量化再生木/网布社区可移动靠背椅
125. `fut_clutter_hydroponic_pot_v01..02`：小型水培植物箱与阳台生态花钵
126. `fut_clutter_smart_recycle_bin`：极简三分类感应回收桶
127. `fut_clutter_rc_light_boats_v01..03`：水面/岸边停放的儿童自制微型遥控光船
128. `fut_clutter_maintenance_toolkit`：夜班维护员便携工具箱与平板电脑
129. `fut_clutter_water_drinking_fountain`：滨水直饮水台（兼顾儿童与轮椅高度）
130. `fut_decal_holo_fish_sign_v01..03`：半透明柔和青/暖白霓虹鱼灯导视贴花
131. `fut_decal_water_level_led_strip`：嵌入老石墙的柔光历史水位刻度灯带
132. `fut_decal_floor_tactile_guide`：地面发光盲道/无障碍导引条
133. `fut_decal_moss_concrete_seam`：清水混凝土接缝、柔光脚灯与生态透水砖细节

---

## 五、三时代通用自然、水岸与氛围组件（26 项）

用于串联三个时代的空间深度（前景遮挡框、中景植被、河岸过渡、远景云雾）：

134. `com_foliage_weeping_willow_v01..03`：三款不同姿态垂柳（前景半遮挡枝条、中景主干大柳、远景柔化柳丛）
135. `com_foliage_banyan_camphor_v01..02`：温州乡土古榕树/大香樟（厚重气根与茂密树冠）
136. `com_foliage_bamboo_grove_v01..02`：临水翠竹丛（高细款 + 矮密款）
137. `com_foliage_reeds_cattail_v01..03`：三款河岸芦苇、香蒲与水葱丛（放岸边破除直线感）
138. `com_foliage_shrub_flower_v01..03`：街角灌木、三角梅/凌霄花攀墙藤蔓
139. `com_water_stone_embankment_v01..03`：不同风化程度的青石驳岸石块与水草边缘
140. `com_water_lily_pads_lotus`：水面浮萍、睡莲叶与水花波纹片
141. `com_sky_distant_hills_v01..03`：瓯越远山层峦剪影（三层渐远雾感）
142. `com_sky_cloud_wisps_v01..03`：水墨/暮色/夜空流云片
143. `com_light_glow_halo_v01..03`：纯黑底加法混合暖黄/柔青/朱砂光晕贴图（可选）

---

## 六、给 GPT 的分批执行与自检流程（防翻车指南）

为避免单次输出质量下滑，请按 **5 个批次** 顺序推进，每完成 1 批必须跑完自检再进下一批：

- **Batch A（通用自然与水岸 26 项）** → 先铺好树、芦苇、藤蔓、远山，立刻解决街区「光秃秃」问题。
- **Batch B（古代四景 XL/L/M/S/XS，约 50 项）** → 优先补齐 `ancient` 主街商铺、马头墙、摊位、乌篷船与作坊烟火气。
- **Batch C（现代两景 XL/L/M/S/XS，约 55 项）** → 优先补齐 1F/2F 老居民楼、雨棚市集、天桥、电动车与市井杂物。
- **Batch D（未来三层 XL/L/M/S/XS，约 50 项）** → 优先补齐 1F 展馆/试航湾、2F 共享街区/麦饼铺、3F 空中连廊与垂直绿化。
- **Batch E（变体扩充与清单汇总）** → 为高频复用件（民居、路灯、摊位、盆栽、招牌、树丛）补足 `v02/v03` 变体，汇总更新 `art/cosart/pack_street_manifest.json`。

### 每批强制自动化校验脚本要求（GPT 自己写一个小 Python 检查脚本跑一遍）
每批生成完后，用 Pillow 校验该批所有 PNG：
1. 模式必须为 `RGBA`，且存在有效透明像素（`alpha == 0` 占比合理，排除不透明白底/黑底废图）；
2. 非透明包围盒不可紧贴顶部/左右边缘（防止屋檐/树冠被裁切）；
3. 边缘 2px 无明显白色亮边（anti-halo 检查）；
4. 尺寸符合所在分级（XL / L / M / S / XS），文件非损坏且可正常解码；
5. 自动写入/更新 `art/cosart/pack_street_manifest.json`，并输出本批通过率报告。
