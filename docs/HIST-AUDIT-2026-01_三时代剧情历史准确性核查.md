# 《永昌刻痕》三时代剧情历史准确性核查

**派单 HIST-AUDIT-2026-01 · 2026-12-06**

按当前工作树核查。行号指实际源文件行，不采用 `story.json` 内的 `source_line` 值。检查范围包括 `data/ancient/story.json` 的 47 个剧情键和 `scripts/ancient/` 的 84 个 GDScript 文件，按年代、地名、人名、官职、器物、风物和剧情互证筛查硬编码文本，再回读命中台词、分支和显示入口。项目当前没有 `nw_cards.gd`，卡牌名称实际来自 `night_watch/card_spec_v13.json` 与 `nw_defs.gd`，还需结合 `nw_card_catalog.gd`、敌方意图、奇遇、奖励及提示文案。刻痕簿、解谜数据、存档校验与三时代回显都纳入交叉核对。

建议先处理刻款、十三进士、敌船归属，以及现代篇的船期与联署矛盾。史料可以给三个时代提供共同的地点和年代锚点。阿囡扎灯、沈安守闸、末班渡船、未来灯景仍可沿原剧情推进。以下均为审查建议，尚未实施。

## 一、硬伤 / 史实错误

### A01 · 嘉靖三十八年与「丙寅水记」作为年款不一致

- **定位**　`scripts/ancient/hud.gd:328`、`scripts/ancient/three_era_echoes.gd:31`（`wall_inscription` 日期句）；`scripts/ancient/ancient_puzzle_stage.gd:8`（`INSCRIPTIONS[0]`）；`scripts/ancient/minigames/player_trace_data.gd:159`（刻字存档校验）。
- **依据**　嘉靖三十八年对应 1559 年己未，嘉靖四十五年对应 1566 年丙寅。干支也可纪日，但当前刻款没有月日语境，玩家容易把它读成这一夜的年款。 [《中国古籍善本书目》所录两年《大统历》](https://upload.wikimedia.org/wikipedia/commons/f/f1/SSID-13990656_%E4%B8%AD%E5%9C%8B%E5%8F%A4%E7%B1%8D%E5%96%84%E6%9C%AC%E6%9B%B8%E7%9B%AE_%E5%AD%90%E9%83%A8_2.pdf#page=119) · [故宫博物院研究附表中的己未年款](https://www.dpm.org.cn/Uploads/File/2018/06/04/u5b14f22a25042.pdf#page=3) · [故宫博物院嘉靖帝年表](https://www.dpm.org.cn/court/lineage/226241.html)
- **最小改法**　新刻款用「己未水记」。旧档接受两个值，按同一选项读入，跨时代刻痕显示采用新名。若团队确实要保留丙寅纪日，需先给事件定月日并核对相应日干支。

### A02 · 「十三进士」是后来的合称，提前出现在 1559 年守夜

- **定位**　`scripts/ancient/night_watch/nw_defs.gd:316`（`R01` 十三进士青灯）、`:395`（`E22` 十三进士碑廊）。
- **依据**　英桥王氏的十三进士是跨代累计。参与筑堡的王叔杲本人于嘉靖四十一年（1562）登科，已经晚于剧中的 1559 年。 [浙江方志网《永昌堡志》简介](https://dfz.zj.gov.cn/detail.html?id=22&type=special) · [嘉靖四十一年进士登科录](https://www.shidianguji.com/book/NGJ892412000001389215775/chapter/1lqjad8sk8en7) · [江苏文库《嘉靖新修靖江县志》提要](https://www.jiangsuwenku.cn/subLib/fzb/platformBookDetails.jspx?id=zCdOqnQ1664300352068)
- **最小改法**　改成「英桥青灯」「王氏祠前碑廊」，奇遇正文把「旧铜拓」改为「收着一纸筑堡旧图」，保留三个选项与奖励。「英桥王氏后世合称十三进士」可放在现代风物说明里。

### A03 · 「铁甲龟船」将朝鲜战船识别符放进了永昌倭寇船队

- **定位**　`scripts/ancient/night_watch/nw_defs.gd:231`（`THREATS.T28`）、`:272`（`INTENTS.T28` 的「龟阵」「铁舷挤闸」）。
- **依据**　韩国国史编纂委员会引李舜臣《乱中日记》，载 1592 年为龟船备帆；首尔市展陈将其用于朝鲜水师对日作战。百济军事博物馆也列有更早的朝鲜「龟船」记载，所以这里最明确的问题是船队归属，另有借用 1592 年典型形象的年代风险。 [韩国国史编纂委员会史料介绍](https://contents.history.go.kr/mobile/kc/view.do?levelId=kc_r300020) · [首尔市李舜臣展陈](https://english.seoul.go.kr/%E2%80%98the-story-of-chungmugong%E2%80%99-to-open-on-april-28/) · [百济军事博物馆龟船条目](https://www.nonsan.go.kr/museum/html/sub02/02080201.html?mode=V&no=d276dec551b3b90a192232d298bb1f00)
- **最小改法**　`T28` 显示名改「覆棚护卫船」，意图改「并船掩护／挤闸」，保留护甲数值与邻船减伤。若美术进一步做出龟首或尖钉龟背，再去掉该识别特征。

### A04 · 现代末班同时显示 20:00 和 18:40

- **定位**　`data/ancient/story.json:476`（`modern.pier`）、`:624`（`modern.crisis`）；`scripts/ancient/minigames/ticket_desk_game.gd:10–15`（`CASES`）、`:86`、`:103`。
- **依据**　停航告示与船长均说最后一班 20:00，票面、顶部提示与验票规则都写 18:40 末班。票桌还把月票时限写到 19:00，直接改显示时刻会制造新矛盾。此项依据为游戏文本互证。
- **最小改法**　优先保留主线的 20:00。若保留 18:40 票桌谜题，把它标成「常规末班／日票样例」，右下收束改「收好票据」；公告补半句「明晚 20:00 为告别加班船，另核名单」。若票桌需要直接核验剧情同一班，则同步改所有时刻、月票当日例外和「还没过七点」的提示。

### A05 · 文保牌提前揭示本应失载的联署

- **定位**　`data/ancient/story.json:470`（`modern.watergate`）；`scripts/ancient/watergate_investigation.gd:173`、`:255`（提示、现场牌）；`scripts/ancient/modern_puzzle_data.gd:34–44`（证物、问题）；`scripts/ancient/journal_panel.gd:260`、`scripts/ancient/three_era_echoes.gd:117`、`scripts/ancient/future_puzzle_data.gd:86`（解谜后回显）。
- **依据**　初访旁白说牌上仍记守门人和街坊联署，同一调查中的牌却写文献失载、仅余半印，玩法随后要求玩家凭残号辨认名字。结案文案则分别强调联署人和留刻人。此项依据为游戏文本互证。
- **最小改法**　初访改成「牌上只说水线下或有旧刻，石上剩半印，姓名待考」。结案统一一句「沈安守门，旅人与街坊留刻」，若确需定义签押人，放在第三条线索揭晓后。

### A06 · 候船分流的输入人数出现 67 与 74 两套口径

- **定位**　`data/ancient/story.json:588`、`:624`（`modern.crisis`）；`scripts/ancient/modern_puzzle_data.gd:5–6`（`LIMIT`、`START`）。
- **依据**　台词是 67 个已登记，再加 7 个未登记，共 74 人；分流从 67 到 40，现实中的候船总数与谜题输入数没有交代区别。此项依据为游戏文本互证。
- **最小改法**　台词改「外头一共六十七个，还有七个名字没补！多出来这二十七号人怎么安排？」保留 67→40 和岸上长桌收束。

## 二、时代错位 / 称谓失真

### B01 · 建堡、完工与主线守夜需要分别标明

- **定位**　`scripts/ancient/hud.gd:328`；`scripts/ancient/three_era_echoes.gd:31`（「嘉靖三十八年秋夜」）；`scripts/ancient/night_watch/nw_rewards.gd:55–56`、`:137`（「嘉靖三十七年水门记」）；`data/ancient/story.json:2–4`（`road.neighbours`）。
- **依据**　王沛、王德抗倭遇难后，英桥王氏王叔果、王叔杲发动族人筹资。嘉靖三十七年（1558）始筑，三十八年（1559）建成，温博记载工期从十二月至次年十一月。秋夜是否已具备游戏呈现的完整工程状态，现有资料无法确认。 [温州市地方志办公室](https://wzszw.wenzhou.gov.cn/art/2021/8/2/art_1258562_58875662.html) · [温州博物馆永昌堡条目](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx) · [浙江方志网《永昌堡志》](https://dfz.zj.gov.cn/detail.html?id=22&type=special)
- **最小改法**　保留 1559 年，回显删「秋」或写「嘉靖三十八年冬夜」。奖励若纪念筑堡，显示「嘉靖三十七年始筑记」并保留存档旧值的读取；若纪念这次守夜，显示「嘉靖三十八年守夜记」。若要补本地人物，在官道现有闲谈加一句「英桥王家去年召人筑堡，如今才算合围」。

### B02 · 戚继光浙东抗倭有据，1559 年驻永昌水门的「戚家军总旗」无据

- **定位**　`scripts/ancient/night_watch/nw_defs.gd:277–278`（`COMMANDERS[0]`）；`scripts/ancient/night_watch/nw_engine.gd:330`（战斗提示）；`scripts/ancient/three_era_echoes.gd:31`（将所选身份带入回显）。
- **依据**　戚继光 1555 年已调浙江，1559 年在义乌募兵；《乐清县志》还记录了他在馆头、瑞里、磐石一带抗倭。《明史》记 1561 年戚部台州九捷，同段另叙卢镗、牛天锡在宁波、温州破敌。沿海援防、义乌新军和永昌堡这一夜是三个证据层次，现有资料不能落实到 1559 年有该部总旗值守此门。 [《乐清县志》大事记](https://zjjcmspublic.oss-cn-hangzhou-zwynet-d01-a.internet.cloud.zj.gov.cn/jcms_files/jcms1/web1828/site/attach/0/457fb4ef3937481e8b0d2e82c7d075cd.pdf#page=8) · [《明史》卷二一二《戚继光传》](https://hhl.cnkgraph.com/Book/%E5%8F%B2%E9%83%A8/%E6%AD%A3%E5%8F%B2%E9%A1%9E/%E6%98%8E%E5%8F%B2/2403/KR7b0027_0212) · [故宫博物院《戚继光》](https://www.dpm.org.cn/court/figure/104028.html) · [温州博物馆永昌堡条目](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx)
- **最小改法**　选将和战斗提示统一为「水门旗手」「补铳」。数值与角色索引照旧。戚继光、1561 年台州大捷可在现代手记作区域背景。

### B03 · 沈安的「把总」缺乏主线身份铺垫

- **定位**　`data/ancient/story.json:164–168`（`daily.guard`）、`:330–334`（`gate.arrival`）；`scripts/ancient/night_watch/nw_defs.gd:278`（「总旗」）。
- **依据**　明代有卫所「总旗」，戚继光兵书也有「把总」「哨官」。这些是有组织层级的称呼，日常文本只交代沈安轮值水门、记户与落闸。 [《明史·兵志》卷八十九](https://www.shidianguji.com/book/LS0024/chapter/LS0024_128) · [《纪效新书》卷八](https://www.shidianguji.com/book/NGJ892411999026990158521/chapter/1lvmy0u59v9r8) · [《纪效新书》卷九](https://www.shidianguji.com/book/NA05877/chapter/1kcu4j6itbqiy)
- **最小改法**　老兵改喊「沈头儿！得关闸了！」。若团队确认沈安设定为军官，一句值房介绍补清他由哪支队伍派来，再保留「把总」。无需改成「哨官」。

### B04 · 汤和信俗的地域和时日需要落到宁村

- **定位**　`scripts/ancient/night_watch/nw_defs.gd:172`（`tang`）、`:318`（`R03`）、`:338`（`R31`）、`:396`（`E23`）；`scripts/ancient/night_watch/card_spec_v13.json:1420`（正式牌名同步点）。
- **依据**　国家非遗项目记载汤和为明初人物，宁村奉祀，农历七月十五有汤和出巡等传统。宁村田野研究记录了拼字龙灯。现有资料没有证实嘉靖三十八年秋永昌堡有剧中这场抬轿、收鱼灯和铜铃送水门仪式。 [中国非遗网国家级项目](https://www.ihchina.cn/art/detail/id/15146.html) · [宁村汤和信仰田野调查](https://www.ihchina.cn/luntan_details/8171.html)
- **最小改法**　「汤和夜巡」改「奉汤公灯」，「汤和巡游锣」改「汤公祈安锣」，「汤和神像」可保留。`E23` 改「宁村客护灯」，一句「从宁村来的街坊带着祈安的灯，在水门帮着照路」，原选项与数值照用。「汤和出巡」可在现代非遗条注明宁村与七月十五。

### B05 · 水门和水闸有史实基础，双闸调潮与海湾规模应标为演绎

- **定位**　`data/ancient/story.json:4`（`road.neighbours`）、`:164–168`（`daily.guard`）、`:334`（`gate.arrival`）、`:352–356`（`gate.closed`）；`scripts/ancient/story.gd:12`；`scripts/ancient/night_watch/nw_defs.gd:13`、`:152–160`、`:198`。
- **依据**　永昌堡为长方形，四面有护城河，四陆门、四水门；两条城内水道纵贯南北，南、北各两处水门。万历府志同条还列了另一座「永嘉堡」，两堡门数须分开。水门设闸有依据，眼前的外栅／内闸联动、白线灯号、潮位逆转以及巨舰逼近堡内拱门，属于剧中具体设定，缺乏同地点实证。 [万历《温州府志》卷二](https://www.shidianguji.com/book/NA02599/chapter/1kthbz9y9iyh8) · [温州博物馆城址勘探](https://www.wzmuseum.cn/Art/Art_84/Art_84_4022.aspx) · [龙湾水门口述与地理补充](https://culture.66wz.com/system/2022/12/18/105529773.shtml)
- **最小改法**　介绍写「堡内两条水道穿过南北水门，城外护河环堡。本篇写其中一处水门」。落闸戏保留，外栅可写成临时挡船的木栅。独立模式加「守夜推演 · 堡外水道」，大船归外水、闸门仍是玩法终点。温博记载真堡未被攻破，失守、弃城和区坊战果适合留在推演或明确标为虚构分支。 [温州博物馆永昌堡条目](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx)

### B06 · 老周的烟斗与敌舰术语容易带出错误时代印象

- **定位**　`scripts/ancient/night_watch/nw_defs.gd:332`（`R25` 老周的烟斗）、`:196`、`:206`、`:219`、`:221`、`:228`、`:238`、`:248`、`:260`、`:269`、`:409`（`T33`、`T03`、`T16`、`T18`、`T25` 名称和提示）。
- **依据**　明姚旅《露书》记万历时期闽地的吸烟，另有广西合浦嘉靖年间出土器物引发较早传入的讨论。仅凭这些资料不足以将烟斗写成 1559 年温州一个船工的日常旧物。「补给母舰」「快艇编队」「探照」也容易让人联想到近现代舰队和灯具。船种上，福船是明代海船类型，游戏里明确是敌船时，宜避免暗示整支来犯船队使用固定制式。 [澳门大学《澳门研究》所引《露书》](https://cms.um.edu.mo/wp-content/uploads/2022/06/2019_93-%E5%AF%BA%E5%B3%B6%E8%89%AF%E5%AE%89%E3%80%8A%E5%92%8C%E6%BC%A2%E4%B8%89%E6%89%8D%E5%9C%96%E6%9C%83%E3%80%8B%E5%8F%8D%E6%98%A016%EF%BC%8D17%E4%B8%96%E7%B4%80%E5%82%B3%E5%85%A5%E6%97%A5%E6%9C%AC%E7%9A%84%E8%A5%BF%E6%96%B9%E7%9F%A5%E8%AD%98%E5%92%8C%E6%96%87%E5%8C%96_%E6%B9%AF%E9%96%8B%E5%BB%BA-%E5%91%A8%E5%AD%9D%E9%9B%B7.pdf#page=28) · [《敦煌烟草志》关于合浦器物的整理](https://www.gsdfszw.org.cn/zhy/gssjzxynj/dsljdhycz/201707/P020170705652305202519.pdf#page=32) · [《文史台湾学报》福船研究](https://taiwan.ntue.edu.tw/var/file/29/1029/img/692/247020190.pdf#page=18)
- **最小改法**　`R25` 用「老周的系缆木楔」。依次可用「载舟大船」「哨探小舟」「护舷号令船」「快桨夹击」「重护舷领船」，意图中的「探照」改「照灯标记」。保留铁甲作为战斗属性和「福船」作为模拟船型。炮、火攻、草船与三行五列沿用玩法演绎口径。

### B07 · 文保沿革、行政区划、拆迁停航须分别交代

- **定位**　`data/ancient/story.json:470`（文保牌）、`:476`、`:484`（旧渡停航、新桥公交、水上巴士）、`:510–524`（新食集）、`:666`（单位群）、`:706`、`:732`（停运与迁移）；`scripts/ancient/chapter.gd:36`（现代幕标）。
- **依据**　1989 年永昌堡列为第三批省级文物保护单位，公报名址为瓯海县白水乡；2001 年 6 月 25 日列为第五批全国重点文物保护单位。国务院同年批准将瓯海区永中镇划入龙湾区，今址为龙湾区永中街道新城村，属于传统永强地域。古代可用「永嘉县二都英桥里」。温州大桥 1998 年通车，可作区域交通转型参照；它是跨瓯江的交通工程，本次未找到与堡内这一水门直接对应的 11 月 30 日停航、同址架桥或整片河街拆迁档案。城址后世有损毁和修复，不能据现状断言剧中这一拱洞原构始终未动。 [1989年浙江省政府第三批省保通知](https://zh.wikisource.org/zh-hans/%E6%B5%99%E6%B1%9F%E7%9C%81%E4%BA%BA%E6%B0%91%E6%94%BF%E5%BA%9C%E5%85%B3%E4%BA%8E%E5%85%AC%E5%B8%83%E7%AC%AC%E4%B8%89%E6%89%B9%E7%9C%81%E7%BA%A7%E6%96%87%E7%89%A9%E4%BF%9D%E6%8A%A4%E5%8D%95%E4%BD%8D%E7%9A%84%E9%80%9A%E7%9F%A5) · [温博公布日期](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx) · [国务院国函〔2001〕84号](https://zh.wikisource.org/zh/%E5%9B%BD%E5%8A%A1%E9%99%A2%E5%85%B3%E4%BA%8E%E5%90%8C%E6%84%8F%E6%B5%99%E6%B1%9F%E7%9C%81%E8%B0%83%E6%95%B4%E6%B8%A9%E5%B7%9E%E5%B8%82%E5%B8%82%E8%BE%96%E5%8C%BA%E8%A1%8C%E6%94%BF%E5%8C%BA%E5%88%92%E7%9A%84%E6%89%B9%E5%A4%8D) · [温州市自然资源和规划局公开的温州大桥工程报告](https://zrzyj.wenzhou.gov.cn/module/download/downfile.jsp?classid=0&filename=fc465748f6ab448abb4ab3faf534efe3.pdf#page=42) · [永昌堡城址勘探](https://www.wzmuseum.cn/Art/Art_84/Art_84_4022.aspx)
- **最小改法**　现代采用「当代永昌」的架空渡口。保护牌可分成史实行「永昌堡 · 2001 年列为第五批全国重点文物保护单位」和剧情行「此处旧刻考辨」。章节题注补一句「渡口、桥与停航情节取材于温州水陆交通变迁」。若团队坚持 1990 年代现场，牌用「浙江省文物保护单位」，群聊改「同事喊我来的」，记手机改「写进随身小本」，水上巴士可泛称「新客运线」。

### B08 · 五更成立，第三个关卡结束写成「三更报晓」容易误读成半夜天亮

- **定位**　`scripts/ancient/night_watch/nw_defs.gd:3–12`（`WATCHES`、`STORY_MAP`、`STORY_ROUNDS`）；`scripts/ancient/night_watch/nw_stage.gd:1244–1245`（结算标题）；`data/ancient/story.json:380–382`（`morning`）。
- **依据**　古代夜间分五更，三更居夜半，五更近晓；主线三段实际抽取五更表的多个时段。主线三段、独立五更的玩法组合成立。 [北京市东城区政府关于传统报时的资料](https://www.bjdch.gov.cn/zwgk/jytabl/201908/t20190801_3002715.html)
- **最小改法**　结算改「水门报晓」或「守到天明」。有必要时以「三段守夜」称主线关卡，不改变三段与五更的映射。

## 三、可微调润色

### C01 · 「明季」与「明末旧灯样」宜用中性年代

- **定位**　`scripts/ancient/chapter.gd:35`、`scripts/ancient/three_era_echoes.gd:5`、`scripts/ancient/journal_panel.gd:246`；`data/ancient/story.json:826–840`（`future.cabinet`）。
- **依据**　嘉靖三十八年在明代中后期的嘉靖朝语境，章节标明嘉靖可以避免「明季」通常指王朝末期的误会。陈氏后代的图样可能在迁居后重描，文本无纪年可以坐实明末原件。 [浙江方志网《永昌堡志》](https://dfz.zj.gov.cn/detail.html?id=22&type=special)
- **最小改法**　统一「嘉靖水门」；未来展签改「据陈氏家传灯样与家记复原。图样确切年代待考。」保留陈家捐赠与偏接灯骨的叙事。

### C02 · 「鱼灯」用在陈家手艺和引航约定里成立

- **定位**　`data/ancient/story.json:56`（`market`）、`:178`（`dinner`）、`:826–840`（`future.cabinet`）、`:898`（`future.lights`）；`scripts/ancient/modern_puzzle_data.gd:36`（三灯送渡）；`scripts/ancient/night_watch/nw_defs.gd:137`（`fish_lamp`）。
- **依据**　一盏鱼形竹纸灯和一种编排过的「鱼灯舞」是两类东西。官方资料可确认乐清翁垟鱼灯舞与龙湾宁村汤和信俗各有其地域和表演语境。未找到 1559 年永昌堡用鱼灯固定引航或每逢送渡必须点三盏的地方文献。 [文旅部乐清非遗巡游](https://www.mct.gov.cn/wlbphone/wlbydd/xxfb/qglb/zj/202405/t20240507_952700.html) · [中国非遗网汤和信俗](https://www.ihchina.cn/art/detail/id/15146.html)
- **最小改法**　保留「鱼灯」和三盏灯的谜题。在警报前的值房加半句「今晚认这两盏鱼灯」，或在旧渡票写「那晚岸上点了三盏灯」。一次性的守夜约定和送船行动即可支撑跨代照应。

### C03 · 麦饼、姜汤、铜钱可用，保留台词与游戏货币的层次

- **定位**　`data/ancient/story.json:42–56`（`arrival`、`market`）、`:174`（`dinner`）、`:510–524`（周阿婆）、`:770`、`:920`（未来传艺）；`scripts/ancient/night_watch/nw_defs.gd:130`、`:341`、`:378`、`:398`（`ginger`、`egg_doubao`、`E01`、`E25`）；`scripts/ancient/night_watch/nw_menu_view.gd:286`；`scripts/ancient/minigames/river_fish_catalog.gd:21`（`egg_doubao`）。
- **依据**　永嘉麦饼有现代地方传统和非遗记录，能支持地域取材。具体到嘉靖永昌堡的配方、品牌或食用史尚无直接证据，古代的普通麦饼、咸菜、姜汤作为生活描写合理。嘉靖有铜钱实物，「守夜钱」是游戏内计量。「河里捞出的豆包」有现代 AI 彩蛋语义，范围内未发现把它当成明代龙湾特色小吃的正文。 [浙江社科联饮食文化资料](https://www.zjskw.gov.cn/art/2024/11/14/art_1229556977_61566.html) · [温州地方麦饼传承资料](https://www.wzdj.gov.cn/system/2025/11/27/015379697.shtml) · [中国国家博物馆「嘉靖通宝」](https://www.chnmuseum.cn/zp/zpml/hb/202106/t20210608_250169.shtml)
- **最小改法**　古代仍叫「麦饼」「姜汤」，现代与未来可给摊主做法细节。守夜钱在首次显示时释「守夜期间的公账，买船具、灯油用」，对白继续用「钱」「文」。「豆包」在图鉴标为彩蛋即可，保存字段不用改。

### C04 · 跨四百余年可以成立；周舟和陈家是两条传承线

- **定位**　`scripts/ancient/three_era_echoes.gd:51–66`、`scripts/ancient/journal_panel.gd:16`、`:188`、`scripts/ancient/future_echo_stage.gd:16`、`:73`、`:117`；`data/ancient/story.json:56`、`:488–500`、`:568`、`:718–726`、`:770`、`:798`、`:832–840`、`:876`、`:946–970`。
- **依据**　从 1559 到 1990 年代为 431–440 年，到 2020 年代为 461–470 年。按现代后 30 年算，未来分别距 1559 年 461–470 年或 491–500 年。古代陈家女儿与外乡陈氏灯样构成一条线，现代小舟到未来周舟由纸船、外婆、舅舅互证。三十年前的小学生与四十岁出头大致相容；同姓本身不足以把古代老周和现代周家写成直系，太早坐实也会削弱民间手艺可以经多户流传的空间。 [浙江方志网《永昌堡志》建堡时间](https://dfz.zj.gov.cn/detail.html?id=22&type=special)
- **最小改法**　保留页签名「四百年刻痕」，正文跨期时间改「四百余年」；若制作内部定为 1559→2024→2054，未来可说「近五百年」。周舟的身世靠旧纸船就能读出来，陈氏留作灯样捐赠者，王氏只承担有史料的建堡背景。后日的微信和朋友圈是一段跨度多年的回忆，可加「后来有了微信」明确先后。

## 核查结论与交付边界

| 核查维度 | 已确认 | 仍需地方原始资料才能落实 |
| --- | --- | --- |
| 嘉靖海防与堡址 | 1558 始筑、1559 建成；英桥王氏筹建；四陆门四水门、两条南北水道与环堡护河；戚继光调浙、募兵、台州抗倭的先后 | 某夜守闸、戚部驻这一水门、同址舰战的记录 |
| 民俗与器物 | 宁村汤和信俗、翁垟鱼灯舞的地域区别；嘉靖货币实物；地方麦饼传统 | 陈家原灯样、1559 年水门送渡礼、具体闸门启闭规程 |
| 现代过渡 | 1989 省保、2001 国保与永中划入龙湾；区域跨江交通变迁 | 游戏旧渡原型、确切停航日期、桥位及商铺迁移档案 |
| 跨代自洽 | 核出干支、末班、人数、联署和更次问题；两条传承线可成立 | 现代的内部基准年由制作组确认 |

本次为源码与文献核查，未修改对白、资源、存档或游戏流程。报告中的修订若进入制作，优先复核初访与解谜后两个状态，以及旧档刻款、奖励名和实际显示的牌名。
