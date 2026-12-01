class_name Story
extends RefCounted
## 剧情与局内互动台词（纯文案与轻剧情，不影响任何数值与战斗节奏）。
## 包含：
##   1. 四流派专属「进村开场」（老村长托付救铁匠）
##   2. 局内入场独白 / 小 Boss 叫阵 / 大 Boss 现身一唱一和 / 二阶段怒喝 / 绝境独白 / 合璧顿悟
##   3. 通关各关回村后的小村庆功与下关线索 + 江湖名号
##   4. 茶馆老包「列传」：四位主角的三章身世小传

const SCHOOL_TITLES := {
	"fist": "拳震山河",
	"sword": "白衣剑仙",
	"blade": "破岳刀皇",
	"spear": "忠烈枪魂",
}


static func honorific(school: String, cleared_th: bool) -> String:
	return str(SCHOOL_TITLES.get(school, "大侠")) if cleared_th else "少侠"


## 1. 新角色首次进村：老村长托付救铁匠（按流派定制性格与对话）
static func chief_intro(school: String) -> Dictionary:
	match school:
		"sword":
			return {
				"text": "这位白衣少侠请留步！见你腰挂酒葫芦、气度不凡，定是江湖剑客。\n\n村里的王铁匠前日去山脚收铁矿，被黑风寨恶贼抓上了山，如今连酒馆修壶的炉火都熄了。还请少侠走一遭黑风寨——只要熬到大当家现身之前，便能趁乱把铁匠救回来！",
				"opt1": "酒喝得不安生，我去去就回！（前往黑风寨）",
				"opt2": "先在村里讨碗酒再说",
			}
		"blade":
			return {
				"text": "戴斗笠的少侠请留步！村里的王铁匠前日去山脚收铁矿，被黑风寨那帮恶贼抓上了山。\n\n听说黑风铁锅王自称刀枪不入，村里无人敢上山。还请少侠前去黑风寨走一遭——只要熬到大当家现身之前，便能把铁匠救回村来！",
				"opt1": "刀枪不入？正好拿他试刀！（前往黑风寨）",
				"opt2": "先在村里看看",
			}
		"spear":
			return {
				"text": "这位少侠……你左肩的银甲与手中红缨枪，莫非是当年杨家军的旧物？！\n\n老朽失态了。村里的王铁匠前日被黑风寨恶贼掳上了山，乡亲们束手无策。恳请少侠护佑百姓，前去黑风寨——只要熬到大当家现身之前，便能把铁匠救回村来！",
				"opt1": "贼寇在前，断不退步！（前往黑风寨）",
				"opt2": "容我先整顿行装",
			}
	return {
		"text": "少侠，你可算来了！村里都知道你是附近苦修拳掌的侠义之士。\n\n王铁匠前日去山脚收铁矿，竟被黑风寨那帮恶贼抓上了山！如今打铁铺空荡荡的，兵甲无人锻打。还请少侠前去黑风寨走一遭——只要熬到大当家现身之前，便能趁乱把铁匠救回村来！",
		"opt1": "义不容辞，这就前往黑风寨！",
		"opt2": "先在村里四处转转",
	}


## 2. 局内入场独白（开局 2 秒飘在主角头顶，不暂停）
static func map_entry_line(school: String, map_id: String) -> String:
	match map_id:
		"black_wind":
			match school:
				"sword": return "山风带煞，倒适合醒酒。"
				"blade": return "黑风寨……今日便拿你们开刃。"
				"spear": return "山贼掳民，与边关匪患何异！"
			return "黑风寨，铁匠我今日定要带走！"
		"guangming":
			match school:
				"sword": return "昆仑绝顶群雄聚，正好一试剑心。"
				"blade": return "漫山火气，正合我刀魂之意！"
				"spear": return "赤焰高台，孤枪亦敢独闯！"
			return "赤焰巅上是非多，且以双拳问是非！"
		"taohua":
			match school:
				"sword": return "海风伴花香，这八卦阵倒是有趣。"
				"blade": return "什么奇门八门，一刀劈开便是！"
				"spear": return "沙场布阵我见多了，且看此阵虚实。"
			return "步步机关，正好锤炼气海心境。"
		"tongren":
			match school:
				"sword": return "古刹钟声沉，玄铁铜人阵……今日便以剑破魔！"
				"blade": return "什么金银铜人，正好拿来试我刀锋！"
				"spear": return "玄铁重甲竟藏于少林古刹？今日定要查个水落石出！"
			return "佛门清净地竟成杀阵，让我双拳震碎这玄铁妖风！"
		"yanmen":
			match school:
				"sword": return "风雪满雁门，箭雨滚木齐下……今日便以青锋守此雄关！"
				"blade": return "北疆玄铁霸主？正愁没够硬的骨头磨刀！"
				"spear": return "雁门关……先祖浴血之地！今日杨家枪重临北疆！"
			return "烽烟起，寒风紧，护我中原山河，寸步不退！"
	return ""


## 3. 小 Boss 现身时的简短叫阵（不暂停）
static func mini_boss_banter(school: String, boss_id: String) -> String:
	match boss_id:
		"mini_boss_1":
			return "哪来的毛头小子，敢闯黑风寨！" if school != "spear" else "这杆红缨枪……莫非是官军？！"
		"mini_boss_2":
			return "让我算算你的命值几两银子！"
		"mini_boss_3":
			return "好久没见这么耐打的肉了！" if school != "blade" else "比比谁的刀更重！"
		"s2_mini_1":
			return "擅闯赤焰宗总坛者，留命！"
		"s2_mini_2":
			return "五行烈焰，岂容外人放肆！"
		"s2_mini_3":
			return "敢上昆仑巅，先过我这一关！"
		"th_mini_1":
			return "误入海棠阵，且试我奇门机关！"
		"th_mini_2":
			return "阵眼已动，少侠看清脚下了吗？"
		"th_mini_3":
			return "想见仙子，先破我这一关！"
		"tr_mini_1":
			return "铜墙铁壁，擅闯罗汉巷者寸步难行！"
		"tr_mini_2":
			return "银链锁魂，看你躲不躲得开！"
		"tr_mini_3":
			return "金刚护体，凡夫俗子安敢放肆！"
		"ym_mini_1":
			return "北疆铁浮屠在此，谁敢越雷池一步！"
		"ym_mini_2":
			return "区区中原武夫，也想破我黑狼军阵？"
	return ""


## 4. 最终 Boss 现身一唱一和（返回 [Boss 台词, 主角回呛]）
static func final_boss_exchange(school: String, map_id: String, dugu_awakened: bool = false) -> Array:
	match map_id:
		"black_wind":
			match school:
				"sword": return ["白衣书生，提着酒葫芦也敢闯我黑风寨？", "酒还未凉，足够斩你！"]
				"blade": return ["哼，你的破刀劈得开老子的玄铁大锅吗？", "一刀破岳，连人带锅一起劈！"]
				"spear": return ["杨家枪？！你不是早该埋在边关了吗！", "故军未绝，今日先拿你祭旗！"]
			return ["敢在黑风寨撒野，先尝尝我的铁锅！", "空手双拳，照样掀翻你这贼窝！"]
		"guangming":
			match school:
				"sword":
					if dugu_awakened:
						return ["好凌厉的九变剑意……你究竟师出何门？！", "无迹可寻，请掌门赐教！"]
					return ["区区白衣剑客，也配在赤焰巅与我论剑？", "剑在手中，何须多言！"]
				"blade": return ["好凶猛的刀魂！正好用你祭我赤焰神功！", "谁祭谁，刀下见分晓！"]
				"spear": return ["边关余孽也敢孤身闯我昆仑总坛？", "一枪一棍，足破你满山烈焰！"]
			return ["好纯正的内家拳劲，可惜今日要折在此处！", "气海盈满，正要领教掌门高招！"]
		"taohua":
			match school:
				"sword": return ["白衣持剑破八门，倒真有几分剑仙气象。", "阵法精妙，请仙子再赐一招！"]
				"blade": return ["以蛮力破我奇门八阵，刀客果然狂傲！", "刀魂所指，万阵皆虚！"]
				"spear": return ["以沙场军阵破我海棠迷阵，好一位杨家将！", "兵法奇门本同源，请仙子指教！"]
			return ["拳意通明，竟能踏破我海棠八卦阵！", "承让了，请仙子亮出真本事！"]
		"tongren":
			match school:
				"sword": return ["阿弥陀佛……竟敢毁我三阶玄铁阵眼，今日便让你长眠古刹！", "假借佛门行魔道，我剑下绝不留情！"]
				"blade": return ["狂徒！连我十八金银铜人都挡不住你的杀气？", "玄铁重甲又如何，一刀斩碎便是！"]
				"spear": return ["边关杨家余孽，竟一路追查玄铁账册到了少林？！", "勾结北疆图谋不轨，今日拿你问罪！"]
			return ["区区血肉双拳，也想撼动我玄铁金刚阵？", "邪不压正，今天就破了你这魔佛大阵！"]
		"yanmen":
			match school:
				"sword": return ["孤身白衣也敢闯我北疆大营？本王给你两分钟单挑的机会！", "两分钟？足够斩断你这杆玄铁火戟！"]
				"blade": return ["好狂的刀客！今日便让你见识北疆玄铁霸主的厉害！", "废话少说，接我霸刀破岳！"]
				"spear": return ["杨家枪？！正好，当年没斩尽的账，今日在雁门关一并算清！", "先祖忠魂在此，今日定取你首级！"]
			return ["赤手空拳也敢挑衅本王？且看你撑不撑得过三合！", "为守家国，双拳亦能碎山河！"]
	return []


## 5. 最终 Boss 二阶段怒喝（不暂停）
static func phase2_line(school: String, map_id: String) -> String:
	match map_id:
		"black_wind":
			return "气煞我也！真当我黑风铁锅王是泥捏的？！"
		"guangming":
			return "竟逼出我护体真气……赤焰焚天！" if school != "blade" else "好重的刀势！看你破不破得开我护体罡气！"
		"taohua":
			return "有点意思……八门齐转，真阵方始！"
		"tongren":
			return "执迷不悟！金银铜三尊归位，魔佛降世！"
		"yanmen":
			return "全军听令！一拥而上，踏平雁门关！"
	return ""


## 胜利收尾时守关首领的落败台词（华山之巅由台边观战的千机仙子宣布胜负）：[说话人, 台词]
static func defeat_line(map_id: String) -> Array:
	match map_id:
		"black_wind":
			return ["黑风铁锅王", "哎哟我的锅……服了服了，这寨子归你了！"]
		"guangming":
			return ["赤焰剑尊", "好本事……赤焰一脉，今日认输。"]
		"taohua":
			return ["千机仙子", "八门尽破，是我输了。少侠好手段。"]
		"tongren":
			return ["戒怒魔僧", "怒火一散，方知回头……阿弥陀佛。"]
		"yanmen":
			return ["铁戟霸王", "本王纵横北疆半生，今日败得不冤！"]
		"huashan":
			return ["千机仙子", "胜负已分！少侠这一战，我们都看在眼里。"]
	return ["", ""]


## 6. 局内高光 / 绝境独白（每局各最多 1 次，绝不刷屏）
static func low_hp_line(school: String) -> String:
	match school:
		"sword": return "酒未凉，剑未钝……还能再战！"
		"blade": return "这点伤，正好养刀！"
		"spear": return "杨家儿郎，宁折不弯！"
	return "气沉丹田，绝处逢生！"


static func harmony_line(school: String, harmony_name: String) -> String:
	match school:
		"sword": return "「%s」成，剑意更添三分！" % harmony_name
		"blade": return "「%s」既成，刀魂沸腾！" % harmony_name
		"spear": return "「%s」贯通，枪棍如臂使指！" % harmony_name
	return "「%s」融会贯通，气海澄明！" % harmony_name


## 7. 王铁匠获救后首次在村里对话的专属感谢
static func smith_thanks(school: String) -> String:
	match school:
		"spear": return "恩公回来了！当年我也曾替杨家军打过枪头，今日能再为恩公锻兵，老王死而无憾！"
		"blade": return "恩公！那日见你一刀劈开山贼，真是痛快！以后打铁锻刀，老王定拿出压箱底的手艺！"
		"sword": return "恩公！酒馆的铜酒壶我也顺手修好了。今后但凡得了好兵甲，尽管拿来找老王淬火！"
	return "恩公总算平安回村了！那日被绑在黑风寨柴房里可吓坏老王了，今后锻打装备尽管交给我！"


## 8. 首通各关回村后的庆功剧情（自然引出下一张地图，零数值影响）
static func town_milestone(flag: String, school: String) -> Dictionary:
	var title := str(SCHOOL_TITLES.get(school, "大侠"))
	match flag:
		"bw_clear":
			return {
				"speaker": "老村长", "title": "小村村长", "tex": "res://assets/town/npc/chief.png",
				"text": "少侠凯旋！黑风铁锅王伏诛的消息已经传遍十里八乡，王铁匠的打铁铺也重新红火起来了！\n\n对了，方才过路的商队说起，昆仑山「赤焰巅」如今正被五派联军围攻，赤焰剑尊更是放言邀天下群雄上山。少侠若想再攀武道高峰，不妨去驿站看看。",
				"opt": "昆仑赤焰巅？我去会会他们！",
			}
		"gm_clear":
			return {
				"speaker": "茶馆老包", "title": "茶馆万事通", "tex": "res://assets/town/npc/sage.png",
				"text": "好家伙！少侠在赤焰巅连挫赤焰三堂主、力压赤焰剑尊的事，茶馆里都传疯了！\n\n老包刚收到东海飞鸽传书——终年大雾的「海棠屿」近日雾散阵开，岛主千机仙子摆下八卦迷阵，专候能破阵的当世奇才。少侠可敢去东海走一遭？",
				"opt": "东海八卦迷阵，正合我意！",
			}
		"th_clear":
			return {
				"speaker": "掌柜", "title": "客栈掌柜", "tex": "res://assets/town/npc/innkeeper.png",
				"text": "满堂喝彩！连东海海棠屿的千机仙子都对你心服口服，如今整个江湖都尊称你一声「%s」！\n\n对了，千机仙子托快船捎来一封星象密函——大批玄铁重甲已暗中运入少林古刹，少林十八铜人阵已变作金银铜杀阵。快去茶馆翻阅密卷，再到驿站出征少林古刹吧！" % title,
				"opt": "玄铁阴谋直指少林？我这就去破阵！",
			}
		"tr_clear":
			return {
				"speaker": "老村长", "title": "小村村长", "tex": "res://assets/town/npc/chief.png",
				"text": "好一位「%s」！你连少林古刹的十八金银铜阵与戒怒魔僧都一举荡平，还从古刹密室缴获了《少林玄铁录》！\n\n竹溪村的老少听得热血沸腾——如今线索已全部指向北疆雁门关，先在村里好好休整、精炼神兵与仙丹，静候北疆终局之战！" % title,
				"opt": "北疆雁门关，来日必亲手了结这场风波！",
			}
		"hs_clear":
			return {
				"speaker": "老村长", "title": "小村村长", "tex": "res://assets/town/npc/chief.png",
				"text": "「%s」登顶华山的消息传回来了！听说还来了一位神秘高人，问你「何为武、何为侠」？\n\n他让你先沉淀心境。小村里藏着一个你从未留意的人，等你想明白了，去找他吧。" % title,
				"opt": "何为武，何为侠……我会想明白的。",
			}
		"ym_clear":
			return {
				"speaker": "千机仙子", "title": "海棠屿岛主", "tex": "res://assets/maps/taohua/portrait_th_boss.png",
				"text": "雁门烽烟既息，「%s」之名已传遍天下。\n\n华山论武，自古便是习武之人心中的「朝圣地」。以少侠如今的修为与声望，已有资格登上华山之巅。我代天下同道，送上这封邀请函，邀你赴华山之约。\n\n（邀请函已收入茶馆《密卷六》。华山之巅已开，去驿站即可赴约。）" % title,
				"opt": "华山之约，我必赴会！",
			}

	return {}


## 8a. 剑侠首次通关任意关卡回村：竹林夜悟，自行领悟「无迹九变剑」三幕剧情
static func sword_dugu_step(step: int) -> Dictionary:
	var tex := "res://assets/char_select/sword.png"
	match step:
		1:
			return {
				"speaker": "剑侠", "title": "竹林夜悟 · 一", "tex": tex,
				"text": "凯旋回村，夜色渐沉。竹溪畔晚风穿林，竹叶沙沙作响。\n\n你独坐青石，以布拭去剑锋尘血，回味方才一战——无论疾影快剑，抑或凌霜劲剑，招式再精妙，终究逃不过起手、收势与换气的定式破绽。\n\n「倘若世间万招皆有定式……那便意味着，万招皆有可破之处。」",
				"opt": "凝视溪面落叶，继续参悟", "action": "sword_dugu_2",
			}
		2:
			return {
				"speaker": "剑侠", "title": "竹林夜悟 · 二", "tex": tex,
				"text": "山风骤起，九片竹叶飘落溪面，随急流盘旋却互不相撞。\n\n你下意识并指为剑，随手虚划——没有固定剑谱，也不拘起手架势，只顺着风势、水势与敌势瞬息生变：分锋、贯甲、掠空、折锋、滞步、震浪、落矢、化劲、总纲……\n\n胸中剑意轰然贯通！原来绝顶剑道并非死记千招，而是「剑无定式，一念生九变」！",
				"opt": "拔剑试演九变剑意！", "action": "sword_dugu_3",
			}
		3:
			return {
				"speaker": "剑侠", "title": "九变自悟 · 绝学已成", "tex": tex,
				"text": "一道清越剑鸣划破竹林夜空，九道无形剑气掠过竹梢，飘叶尽数一分为二，竹身却毫发无损！\n\n你收剑入鞘，嘴角微扬——独门剑道「无迹九变剑」已由你自行领悟成型。\n\n★ 已解锁剑侠专属隐藏起手：【无迹九变剑】！前往驿站出征时即可选用（前期潜修甚弱，只悟九变，大成后一念破万法）。",
				"opt": "收剑归鞘，去驿站一试九变剑！", "action": "close",
			}
	return {}


## 8a-2. 剑侠专属 2.5D 水墨电影剧场分镜（配合 assets/cutscenes/sword_dugu_1~3 与 CutscenePlayer）
static func sword_dugu_cutscene() -> Array:
	return [
		{
			"title": "竹林夜悟 · 一　月夜拭剑",
			"image": "res://assets/cutscenes/sword_dugu_1",
			"text": "凯旋回村，夜色渐沉。竹溪畔晚风穿林，你独坐青石拭去剑锋尘血。\n「无论疾影快剑，抑或凌霜劲剑，皆有定式……万招皆有定式，便意味着万招皆有可破之处。」",
			"duration": 7.0,
			"scale0": 1.02, "scale1": 1.12,
			"pan0": Vector2(-18, 6), "pan1": Vector2(18, -6),
		},
		{
			"title": "竹林夜悟 · 二　九叶浮溪",
			"image": "res://assets/cutscenes/sword_dugu_2",
			"text": "山风骤起，九片竹叶飘落急流盘旋而不相撞。你并指为剑，随风势水势瞬息生变——\n分锋、贯甲、掠空、折锋、滞步、震浪、落矢、化劲、总纲……「剑无定式，一念生九变！」",
			"duration": 7.5,
			"scale0": 1.04, "scale1": 1.15,
			"pan0": Vector2(16, -8), "pan1": Vector2(-16, 10),
		},
		{
			"title": "竹林夜悟 · 三　一剑破空",
			"image": "res://assets/cutscenes/sword_dugu_3",
			"text": "清越剑鸣划破竹林夜空！九道无形剑气掠过竹梢，飘叶尽数一分为二，竹身却毫发无损。\n★ 剑侠隐藏起手【无迹九变剑】已自悟解锁，前往驿站出征即可选用！",
			"duration": 7.0,
			"scale0": 1.14, "scale1": 1.02,
			"pan0": Vector2(0, 12), "pan1": Vector2(0, -4),
			"climax": true,
			"seal": "无迹九变剑 · 已悟",
		},
	]


## 8b. 村口老村长常驻闲聊：随救匠 / 通关进度动态变化
static func chief_chat(school: String, rescued: bool, cleared_bw: bool, cleared_gm: bool, cleared_th: bool, cleared_tr: bool = false, cleared_ym: bool = false, cleared_hs: bool = false) -> Dictionary:
	var h := honorific(school, cleared_th)
	if not rescued:
		return {
			"text": "%s还在村里吗？王铁匠被黑风寨那帮山贼关在柴房里，怕是要吃苦头啊！\n\n只要在黑风寨撑到大头目黑风铁锅王现身前，就能趁乱把王铁匠救下山。救回他之后，村西的铁匠铺就能重新开炉打铁了！" % h,
			"opts": [{"label": "立刻动身去黑风寨救人", "action": "map:black_wind"},
				{"label": "先逛逛小村", "action": "close"}],
		}
	if not cleared_bw:
		return {
			"text": "多亏%s把王铁匠平安救了回来，铁匠铺的炉火又旺起来啦！记得常去村西找他穿戴、强化装备，还能洗练装备词条。\n\n不过黑风铁锅王还没伏诛，山贼们仍不时下山骚扰，还得劳烦%s彻底平了黑风寨。" % [h, h],
			"opts": [{"label": "再去黑风寨斩除铁锅王", "action": "map:black_wind"},
				{"label": "去铁匠铺整备装备", "action": "gear"},
				{"label": "告辞", "action": "close"}],
		}
	if not cleared_gm:
		return {
			"text": "%s平了黑风寨，全村老少总算能睡个安稳觉了！\n\n前日过路的镖师说起，昆仑「赤焰巅」如今正被五派联军围攻，赤焰剑尊更是声势骇人。%s若觉得身手精进了，不妨去北边驿站看看，顺道也在茶馆老包那儿翻翻《江湖手札》。" % [h, h],
			"opts": [{"label": "前往驿站选关出征", "action": "depart"},
				{"label": "翻阅江湖手札", "action": "guide"},
				{"label": "告辞", "action": "close"}],
		}
	if not cleared_th:
		return {
			"text": "了不得啊，%s连昆仑赤焰巅的赤焰剑尊都压下去了！如今十里八乡的娃儿们，个个都在学你练功呢。\n\n听说东海「海棠屿」的奇门八卦迷阵已经雾散阵开，岛主千机仙子难得现身，那里必定藏着更上乘的珍稀兵甲！" % h,
			"opts": [{"label": "前往驿站挑战海棠屿", "action": "depart"},
				{"label": "翻阅江湖手札", "action": "guide"},
				{"label": "告辞", "action": "close"}],
		}
	if not cleared_tr:
		return {
			"text": "%s破了东海海棠屿后，茶馆老包抄录的《东海星象录》里提到：神秘玄铁已暗中运入少林古刹，改铸成了「十八金银铜阵」！\n\n这关凶险异常，出发前务必去村东药铺带足出征丹与药葫芦，再到铁匠铺把词条洗练妥当！" % h,
			"opts": [{"label": "前往驿站挑战少林十八阵", "action": "depart"},
				{"label": "翻阅密卷与图鉴", "action": "guide"},
				{"label": "告辞", "action": "close"}],
		}
	if cleared_hs:
		return {
			"text": "华山之巅一战，连神秘高人都现了身……老朽虽不懂武，也看得出，那位前辈对「%s」寄予厚望。\n\n他让你沉淀好之后，去找村里的「那个人」。小村里藏着一位你从未留意的人——想明白了，自会找到。" % str(SCHOOL_TITLES.get(school, "一代大侠")),
			"opts": [{"label": "去驿站再闯江湖", "action": "depart"},
				{"label": "翻阅列传与密卷", "action": "guide"},
				{"label": "告辞", "action": "close"}],
		}
	if cleared_ym:
		return {
			"text": "雁门大捷！北疆烽烟暂息，「%s」的威名传遍天下！\n\n千机仙子与三派群侠驰援雁门的故事，茶馆老包已写进《雁门残卷》。竹溪村永远是你的家，千机仙子的华山邀请函也已送到，华山之约就在眼前！" % str(SCHOOL_TITLES.get(school, "一代大侠")),
			"opts": [{"label": "去驿站再闯江湖", "action": "depart"},
				{"label": "翻阅列传与密卷", "action": "guide"},
				{"label": "告辞", "action": "close"}],
		}
	return {
		"text": "哈哈，如今整个江湖谁人不知「%s」大破少林十八金银铜阵的威名！\n\n竹溪村虽小，却永远是你歇脚的地方。四份玄铁密卷均已齐聚茶馆老包处，不妨常去翻阅，也别忘了在药铺炼些洗髓仙丹，静候北疆雁门关的决战！" % str(SCHOOL_TITLES.get(school, "一代大侠")),
		"opts": [{"label": "去驿站再闯江湖", "action": "depart"},
			{"label": "翻阅列传与密卷", "action": "guide"},
			{"label": "告辞", "action": "close"}],
	}


## 9. 茶馆老包「列传」：四位主角的四章身世小传（随通关进度解锁）
static func bio_entries(school: String, cleared_bw: bool, cleared_gm: bool, cleared_th: bool, cleared_tr: bool = false, cleared_ym: bool = false, cleared_hs: bool = false) -> Array:
	var chapters: Array = []
	match school:
		"sword":
			chapters = [
				["一 · 白衣酒葫芦", true,
					"无人知晓这名白衣青年师承何处。他腰间总挂着一只磨得发亮的棕漆酒葫芦，剑鞘素净无纹，行止随性，唯独出剑时如清风掠影、无迹可寻。\n\n他常说：「招式有尽，剑意无穷。若执着于一招一式，便落了下乘。」"],
				["二 · 黑风解围", cleared_bw,
					"路过无名小村那日，他本只想讨碗热酒，听闻村里王铁匠被黑风寨恶贼掳走，便提剑上山。一战破寨救出铁匠，剑气惊散满山贼众，自此白衣剑客之名传遍十里八乡。"],
				["三 · 昆仑论剑", cleared_gm,
					"黑风寨一役后，他在昆仑赤焰巅的漫天火光中仍从容饮酒，以九变剑意破去赤焰宗重重剑网，令五大派群雄尽皆侧目。\n\n「酒要半醉，剑要忘形，如此方见真意。」"],
				["四 · 白衣剑仙", cleared_th,
					"东海海棠屿雾散之日，他踏着八卦生门直入阵心，与千机仙子论招百合而不乱丝毫。自此江湖盛传「白衣剑仙」之名，而他却仍爱回到无名小村，靠在老柳树下听风小酌。"],
			]
		"blade":
			chapters = [
				["一 · 斗笠狂刀", true,
					"黑衣、竹笠、赤金披风，这名刀客从不报家门。他背负一口寒光凛冽的弯刀，越是绝境越是战意沸腾——旁人畏惧伤痛，他却以伤养魂，待刀魂盈满，一刀便可破岳裂石。\n\n「刀不出鞘则已，出鞘必见分晓。」"],
				["二 · 试刃黑风", cleared_bw,
					"听闻黑风铁锅王自称刀枪不入，他提刀上山，先斩柴房铁链救出王铁匠，再以霸刀破岳一刀劈碎玄铁大锅。自此村里人虽敬畏他的冷面，却都记住了他的恩情。"],
				["三 · 烈焰破盾", cleared_gm,
					"劈碎黑风铁锅王的玄铁巨锅后，他孤身登上昆仑赤焰巅。面对赤焰宗层层护体罡气，他以破岳刀势连斩护盾、血爆十方，连赤焰剑尊也不得不叹一声霸道。\n\n「什么护体神功，劈不开只是刀魂未满。」"],
				["四 · 破岳刀皇", cleared_th,
					"海棠屿的奇门八阵困住了无数好手，他却只凭一股一往无前的狂刀气势硬生生劈开一条血路。江湖从此敬称「破岳刀皇」，唯独小村的王铁匠知道，这位冷面刀客每次回村都会悄悄给村口添一捆干柴。"],
			]
		"spear":
			chapters = [
				["一 · 孤枪旧甲", true,
					"左肩斑驳的银甲、系着褪色红缨的长枪、背上那根陪伴多年的白蜡杆——他是前杨家军最后的生还者。昔日边关血战，袍泽尽没，唯有他带着杨家枪棍绝学活了下来。\n\n「枪守家国，棍护苍生。只要我还站着，贼寇便休想过此一步。」"],
				["二 · 护民救匠", cleared_bw,
					"听闻黑风寨山贼掳走小村铁匠，他二话不说提枪上山。红缨枪如游龙破阵，先将王铁匠平安送下山，再斩黑风铁锅王，守住了一方乡邻的安宁。"],
				["三 · 昆仑问义", cleared_gm,
					"踏平黑风寨后，他听闻昆仑赤焰巅动乱波及山麓百姓，便再度提枪上山。游龙突刺破开烈焰，蟠龙棍势稳如泰山，让江湖中人重新记起了杨家将的威名。\n\n「我非为虚名而战，只为不负故人所托。」"],
				["四 · 忠烈枪魂", cleared_th,
					"在海棠屿八卦迷阵中，他以沙场行军布阵之法反破奇门遁甲，赢得千机仙子由衷敬重。江湖尊其为「忠烈枪魂」，每当夕阳西下，他总会擦净枪尖红缨，遥望北方边关。"],
			]
		_:
			chapters = [
				["一 · 问拳草莽", true,
					"出身无名山野的年轻武者，没有名门秘传，只凭一双铁拳与日复一日打磨出的深厚气海行走江湖。他信奉「刚柔并济、盈虚相生」，越是危难关头越沉得住气。\n\n「拳脚无兵刃之利，却有血肉之诚。」"],
				["二 · 铁拳救匠", cleared_bw,
					"初入小村便闻王铁匠被黑风寨掳走，他赤手空拳闯上山寨，连破三名头目救下铁匠，更以寸劲震爆击碎黑风铁锅王的铁锅，赢得全村交口称赞。"],
				["三 · 寸劲震岳", cleared_gm,
					"从黑风寨救回王铁匠后，他一路打上昆仑赤焰巅。寸劲震爆撕裂赤焰罡气，连山贯日拳硬撼五大派群雄，证明了不借神兵利器，单凭内家拳掌同样能立足武林绝巅。\n\n「气海盈满之时，一拳便是一座山。」"],
				["四 · 拳震山河", cleared_th,
					"东海海棠屿一战，他以从容步法游走八门之间，拳意通明、万法不侵，最终令千机仙子拱手认输。江湖敬称「拳震山河」，而他最常做的事，仍是回到小村与武馆师父切磋到日落。"],
			]
	var sc_key := school if school in ["fist", "sword", "blade", "spear"] else "fist"
	var hero_art := "res://assets/char_select/%s.png" % sc_key
	var weapon_icon := "res://assets/icons/%s_weapons/w1.png" % sc_key
	var ch_meta: Array = [
		{"icon": weapon_icon, "sub": "身世初章 · 门派本色", "gallery": [{"path": hero_art, "label": "主角风姿", "size": 112}]},
		{"icon": "res://assets/maps/black_wind/portrait_boss.png", "sub": "黑风寨 · 破寨救匠", "gallery": [
			{"path": "res://assets/town/npc/chief.png", "label": "老村长求助", "size": 92},
			{"path": "res://assets/town/npc/smith.png", "label": "营救王铁匠", "size": 92},
			{"path": "res://assets/maps/black_wind/portrait_boss.png", "label": "黑风铁锅王", "size": 92},
		]},
		{"icon": "res://assets/maps/guangming/portrait_s2_boss.png", "sub": "昆仑赤焰巅 · 五派联军围攻", "gallery": [
			{"path": "res://assets/maps/guangming/portrait_s2_boss.png", "label": "赤焰剑尊", "size": 100},
			{"path": "res://assets/maps/guangming/portrait_s2_mini_1.png", "label": "焦眉护法", "size": 84},
			{"path": "res://assets/maps/guangming/portrait_s2_mini_2.png", "label": "扇风长老", "size": 84},
		]},
		{"icon": "res://assets/maps/taohua/portrait_th_boss.png", "sub": "东海海棠屿 · 破阵成名", "gallery": [
			{"path": "res://assets/maps/taohua/portrait_th_boss.png", "label": "千机仙子", "size": 100},
			{"path": "res://assets/maps/taohua/portrait_th_mini_1.png", "label": "枯杖疯叟", "size": 84},
			{"path": hero_art, "label": str(SCHOOL_TITLES.get(sc_key, "一代大侠")), "size": 100},
		]},
	]
	var out: Array = []
	for i in chapters.size():
		var ch: Array = chapters[i]
		var unlocked: bool = bool(ch[1])
		var meta: Dictionary = ch_meta[i] if i < ch_meta.size() else {}
		out.append({
			"title": str(ch[0]) + ("" if unlocked else "（未解锁）"),
			"subtitle": str(meta.get("sub", "")) if unlocked else "尚未解锁 · 通关对应关卡开启",
			"text": str(ch[2]) if unlocked else "【尚未解锁】继续在江湖历练、通关更高关卡后，茶馆老包便会为你补全这段列传。",
			"icon_kind": "", "icon_id": "",
			"icon_path": str(meta.get("icon", "")) if unlocked else "res://assets/town/npc/sage.png",
			"gallery": meta.get("gallery", []) if unlocked else [],
		})
	# 贯穿 1~6 关的江湖暗线「玄铁密信」残卷
	var scrolls: Array = [
		["密卷一 · 黑风玄铁单", cleared_bw,
			"【从黑风铁锅王怀中搜出的焦黑账册】\n\n「十月初七，收神秘金主定银三千两，限月底前劫得手艺铁匠一名，赶铸玄铁重甲三十副，交付少林山下接应人。」\n\n王铁匠看后脸色大变——黑风寨这帮山贼原本只敢拦路抢粮，背后竟有神秘势力暗中重金收买军械！",
			"res://assets/maps/black_wind/portrait_boss.png", "暗线残卷 · 黑风寨"],
		["密卷二 · 赤焰焚天令", cleared_gm,
			"【从昆仑赤焰巅赤焰剑尊案头缴获的玄铁令牌】\n\n令牌背面刻着一枚半残的北疆狼头印记，附信只留八字：「搅乱中原五派，牵制江湖。」\n\n原来赤焰巅这场惨烈围攻，竟是幕后黑手故意挑起的烟幕，只为让中原各大门派自相消耗、无暇顾及北疆异动！",
			"res://assets/maps/guangming/portrait_s2_boss.png", "暗线残卷 · 昆仑赤焰巅"],
		["密卷三 · 东海星象录", cleared_th,
			"【千机仙子赠予的八卦星象密函】\n\n「少侠既破我海棠八阵，我亦不再隐瞒。近月有大批玄铁重甲秘密运往中原古刹与北疆雁门，连少林十八铜人阵都已被暗中渗入。若想彻底查清真相，下一站，唯有闯破少林十八金银铜阵，再赴雁门关！」",
			"res://assets/maps/taohua/portrait_th_boss.png", "暗线残卷 · 直指第 4 关"],
		["密卷四 · 少林玄铁录", cleared_tr,
			"【从戒怒魔僧禅房密匣搜出的北疆血书】\n\n「十八金银铜阵已成，中原群雄皆为囊中物。待腊月风雪封山，北疆狼骑即刻南下攻关——雁门关外，静候大功告成！」\n\n真相终于大白！黑风寨劫铁匠、赤焰巅乱五大派、少林古刹铸铜阵，全都是北疆铁骑南下前的层层布局。下一战，北疆雁门关，决战将至！",
			"res://assets/maps/tongren/portrait_tr_boss.png", "暗线残卷 · 直指第 5 关雁门关"],
		["密卷五 · 雁门残卷", cleared_ym,
			"【雁门关城头拾得的断戟与战报】\n\n铁戟霸王狂怒合围之际，千机仙子率三派群侠星夜驰援，阵法与刀枪拳剑并举，终于守住雁门，北疆铁骑折戟而退。\n\n战报末页只有一行：「南疆事了，华山论武在即。」",
			"res://assets/maps/yanmen/portrait_ym_boss.png", "暗线残卷 · 雁门关 · 伏笔指向华山论武"],
		["密卷六 · 华山邀请函", cleared_ym,
			"【千机仙子亲笔邀请函】\n\n「华山论武，乃习武之人的朝圣之地。\n少侠一路破黑风、平赤焰、解海棠、破铜阵、守雁门，修为声望已足以立于华山之巅。\n谨以此函相邀，赴华山之约。——海棠屿千机」\n\n函末附有一行小字：「此去不论胜负，只论本心。」",
			"res://assets/maps/taohua/portrait_th_boss.png", "暗线残卷 · 第 6 关 · 华山之巅"],
		["密卷七 · 神秘武者", cleared_hs,
			"【华山之巅·登顶之后】\n\n四位宗师落败，众人道贺之际，一名神秘武者忽现，一击将你击退，问：「何为武？何为侠？」\n\n他说，你如今总算有资格触碰真正的「群侠」，让你回去沉淀好，再去小村里找那个人，为你开启「群侠千招」。\n\n（群侠千招：敬请期待）",
			"res://assets/maps/huashan/portrait_hs_1.png", "暗线残卷 · 群侠千招 · 敬请期待"],
	]
	for sc_item in scrolls:
		var u: bool = bool(sc_item[1])
		out.append({
			"title": str(sc_item[0]) + ("" if u else "（未解锁）"),
			"subtitle": str(sc_item[4]) if u else "江湖暗线 · 通关对应关卡缴获",
			"text": str(sc_item[2]) if u else "【密卷未解】击败对应关卡的守关大 Boss 后，可缴获这份串联江湖大局的密信残卷。",
			"icon_kind": "", "icon_id": "",
			"icon_path": str(sc_item[3]) if u else "res://assets/pickups/chest.png",
			"gallery": [{"path": str(sc_item[3]), "label": str(sc_item[0]), "size": 92}] if u else [],
		})
	return out


## 10. 竹溪村左上角「当前主线目标」指引条
static func current_quest(rescued: bool, smith_thanked: bool, cleared_bw: bool, cleared_gm: bool, cleared_th: bool, cleared_tr: bool = false, cleared_ym: bool = false, cleared_hs: bool = false) -> Dictionary:
	if not rescued:
		return {"step": "主线 · 一", "text": "前往北边驿站闯黑风寨，在大 Boss 现身前救出王铁匠", "target_npc": "clerk"}
	if not smith_thanked:
		return {"step": "主线 · 二", "text": "王铁匠已平安归来！前往村西铁匠铺探望他", "target_npc": "smith"}
	if not cleared_bw:
		return {"step": "主线 · 三", "text": "整备装备与丹药，击败黑风铁锅王平定黑风寨", "target_npc": "clerk"}
	if not cleared_gm:
		return {"step": "主线 · 四", "text": "追查玄铁密信：前往昆仑赤焰巅力压赤焰剑尊", "target_npc": "clerk"}
	if not cleared_th:
		return {"step": "主线 · 五", "text": "雾散阵开：前往东海海棠屿破阵问剑千机仙子", "target_npc": "clerk"}
	if not cleared_tr:
		return {"step": "主线 · 六", "text": "玄铁现踪：前往少林古刹大破十八金银铜阵，力克戒怒魔僧", "target_npc": "clerk"}
	if not cleared_ym:
		return {"step": "主线 · 七", "text": "四卷密信已齐！整备丹药装备，前往北疆雁门关迎战铁戟霸王", "target_npc": "clerk"}
	if cleared_hs:
		return {"step": "沉淀心境", "text": "神秘武者让你沉淀好之后，去找小村里的「那个人」（群侠千招 · 敬请期待）", "target_npc": "chief"}
	return {"step": "华山之约", "text": "千机仙子已送上华山邀请函！可在茶馆翻阅《密卷六》，可去驿站赴华山之约", "target_npc": "sage"}


## 11. 小村 NPC 头顶金色「！」提醒判定
static func npc_has_alert(npc_id: String) -> bool:
	var rescued := Save.is_smith_rescued()
	var thanked := Save.story_flag("smith_thanked")
	var lr := Save.last_run()
	var has_unseen_run := not lr.is_empty() and not bool(lr.get("seen", true))
	match npc_id:
		"smith":
			return rescued and not thanked
		"chief":
			return has_unseen_run or (Save.story_flag("feat_bagua_perfect") and not Save.has_qinggong("suodi"))
		"sage":
			return (Save.story_flag("feat_lingshe_trial") and not Save.has_qinggong("lingshe") and not Save.has_qinggong("youlong")) or (Save.has_qinggong("lingshe") and Save.story_flag("feat_tongren_perfect") and not Save.has_qinggong("youlong"))
		"herbalist":
			var al := Save.alchemy()
			return (al["pills"] as Dictionary).is_empty() and Save.silver() >= 60 and not Save.story_flag("herbalist_visited")
		"master":
			return Trials.claimable_count() > 0
		"clerk":
			return not Save.is_cleared("tongren") and (not rescued or thanked)
	return false


## 12. 战后回村动态反应（根据上一局的胜负与击杀者生成鲜活台词）
static func post_run_reaction(school: String, lr: Dictionary) -> String:
	if lr.is_empty():
		return ""
	var h := honorific(school, Save.is_cleared("taohua"))
	var map_name := str(Data.maps.get(str(lr.get("map", "black_wind")), {}).get("name", "险地"))
	var won := bool(lr.get("won", false))
	var timeout := bool(lr.get("timeout", false))
	var killer := str(lr.get("killer", ""))
	if won:
		return "「刚听说%s在%s大获全胜、全身而退，全村老少都为你松了口气！记得去药铺看看收获的草药，再去茶馆老包那儿翻翻刚解开的密卷。」" % [h, map_name]
	if timeout:
		return "「哎呀，听说%s在%s和守关大头目战至最后一刻，只差一口气没能拦下他！不妨去铁匠铺洗练几条顺手词条，或在药铺带颗「龙虎斩妖丹」再去！」" % [h, map_name]
	if killer != "":
		return "「%s没事吧？过路人说你方才在%s险些折在「%s」手里！留得青山在不怕没柴烧，去村东药铺带颗「续命回春丹」、灌满药葫芦再找他算账！」" % [h, map_name, killer]
	return "「%s回来了就好！%s凶险非常，先在竹溪村歇口气、整备好丹药与武艺，咱们从长计议。」" % [h, map_name]
