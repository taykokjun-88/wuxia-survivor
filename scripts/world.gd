class_name GameWorld
extends Node2D
## 游戏世界：模拟 + 绘制。
## 所有实体（敌人/弹体/经验）都是轻量数据，由本节点统一更新并在一次 _draw 中绘制。
## step(dt) 与渲染无关，可在 headless 下做自动化测试。
##
## 技能（scripts/skills/）通过本类提供的服务造成影响：
##   spawn_proj / area_hit / cone_hit / add_zone / stun_enemy / add_shield ...

signal player_died
signal victory

const PLAYER_RADIUS := 12.0
const SPAWN_DIST := 780.0
const RELOCATE_DIST := 1300.0
const MAX_GEMS := 400
const VACUUM_SPEED := 1100.0       # 海纳百川：道具飞向主角的速度
const MAX_EFFECTS := 110
const MAX_TEXT_FX := 44            # 同屏飘字上限（小伤害数字超限跳过，重要大字提示优先保留）
const CELL := 64.0
const MAX_SKILLS := 4
const LITE_ENEMIES := 65           # 画面里怪物超过这个数：普通怪用快速画法（零变换，Web / iPad 流畅）
const MAX_XINFA := 2
# 气海三境：盈（真气外放，伤害加成、可催动招式）/ 平 / 虚（回气加快）。数值见 data 的 tuning。
enum Realm { XU, PING, YING }

const INK := Color("#1d2a35")
const VERMILION := Color("#b33a2a")
const JADE := Color("#2a7f7a")
const GOLD := Color("#c9a227")

# ---- 输入（由 Main 或测试 bot 写入）----
var input_move := Vector2.ZERO
var input_dash := false
var input_ult := false
var burst_used := 0                # 本局已用的真气爆发次数
var atk_buff_t := 0.0              # 阴性爆发：攻速提升的剩余时间
var absorb_items: Array = []         # 「海纳百川」道具：[{pos, age}]（同时最多一个）
var vacuum_t := 0.0                 # 海纳百川生效的剩余时间：期间所有宝石 / 还丹飞向主角
var absorb_gap := 0.0               # 距离上次掉落海纳百川的时间
var pills: Array = []              # 掉落的还丹：[{pos, kind: small|large, age}]
var god := false
var rng_seed := 0
var rng := RandomNumberGenerator.new()

# ---- 装备 ----
var starter_id := "chain_fist"
var reward_comp := 1.0              # 综合难度（1.0 ~ 3.0），决定经验 / 修为 / 装备奖励
var difficulty := {"count": 1.0, "hp": 1.0, "speed": 1.0}   # 开局前选择的难度倍率（1.0 ~ 3.0）
var map_id := "black_wind"       # 当前地图（见 data 的 maps）
var shi: Dictionary = {}            # 无迹九变剑：已领悟的「式」→ 层数（最多 4 种；计入 9 / 18 / 27 层门槛）
var shi_bonus: Dictionary = {}      # 每一式的品质加成（只加威力，不计入门槛）
var _sh_tex: Texture2D = Depth.shadow_texture()
var _rage_tex: Texture2D = _make_rage_texture()
const FRENZY_TINT := Color(1.35, 0.68, 0.66)    # 连斩狂暴时敌人身上泛红
var _lite := false                  # 本帧画面里怪太多：普通怪走快速绘制
var props_enabled := true          # 场景里随机出现可打碎的木箱 / 酒坛 / 火盆
var prop_t := 3.0
var pickup_art: Dictionary = {}    # 掉落物素材（assets/pickups）：id → {tex, w, h}
var hzones: Array = []                # Boss 留下的地面区域：毒雾 / 冰封带（持续伤害 / 减速）
var player_knock := Vector2.ZERO       # Boss 技能击退
var player_slow_t := 0.0           # 银鞭减速
var boss_deadline := -1.0          # 大 Boss 现身后的限时（秒，游戏内时间）；超时 = 寨主逃遁，判负
signal story_event(id: String)
signal banter_emitted(speaker: String, text: String, portrait: String, color: Color)
signal boss_intro_triggered(boss_name: String, subtitle: String, portrait: String, quote: String)
signal ult_cutin_triggered(key: String, title: String, subtitle: String, color: Color)
signal ally_cutin_triggered(key: String, title: String, subtitle: String, color: Color)   # 友军驰援：同一个特写，时长更短
var sword_ult_t := 0.0             # 常规剑侠奥义「剑心通明」冷却 −20% 剩余时间
var burst_bonus := 0               # 稀有奇遇「龙脉聚气坛」额外赠送的本局奥义/真气爆发次数
var qiyu_buff_t := 0.0             # 灵泉秘坛「武魂激荡」剩余时间（冷却 −20%、暴击 +15%）
var qiyu_next_t := 90.0            # 下一次武林随机奇遇刷新时间
var qiyu: Dictionary = {}          # 当前场上活跃的武林奇遇事件
const EP_PICK_R := 24.0            # 收尾阶段掉落飞到这么近就算捡起
var timeout_fail := false
var smith_rescue_triggered := false
var _story_done: Dictionary = {}       # 本局已触发过的轻剧情台词（entry / low_hp / harmony）
var last_attacker_name := ""           # 最近伤到主角的 Boss/敌人名（供回村动态反应）
var sword_break_count := 0           # 统计：「剑破天下」触发次数（测试用）
var dugu_combo_log: Array = []     # 统计：真·无迹九变剑的连击段数（测试用）
var dugu_gate_passed := false      # 九变「剑心破劫」：已斩本关最后一名小 Boss 或过了兜底时间（本局只会从 false 变 true）
var soul := 0.0                    # 刀魂（刀客，0~100）
var soul_idle := 0.0
# ---- 传说武器的独门词条（见 data gear.uniques；stats 里 u_<id> = 1 表示已装备）
var u_any := false
var u_hit_count: Dictionary = {}     # 崩山震脉：敌人 uid → 命中次数
var u_speed_t := 0.0                 # 追月步
var u_crit_t := 0.0                  # 白虹
var u_guard_cd := 0.0                # 金钟自护
var u_guard_buff_t := 0.0            # 守魂
var u_dodge_t := 0.0                 # 无影
var u_thunder_t := 8.0               # 引雷
var u_pulse_t := 4.0                 # 镇岳
var u_kills := 0                     # 追云
var u_depth := 0                     # 防止沉海连环爆炸无限递归
var u_burns: Dictionary = {}         # 焚岳：敌人 uid → {e, n, t, dmg}
var tulong_equipped := false         # 装备了传说「斩蛟宝刀」（赤焰巅彩蛋）
var tulong_on := false               # 彩蛋已触发：无视 50% 防御、护盾双倍伤害、破盾后易伤
var fist_ult_t := 0.0              # 武者「拳掌无敌」剩余时间
var fist_ult_count := 0
var cut_count := 0                 # 本局斩落的敌方投射物数量（无迹九变剑）
var fist_qi := 0.0                 # 武者蓄劲（0~100）
var fist_qi_crit_t := 0.0
var cunjin_count := 0              # 本局寸劲震爆次数
var meta_level := 1                # 局外等级（由 main 在开局前设置；决定「另觅机缘」次数）
var run_id := ""                   # 本局编号（成绩上传用，服务器据此去重）
var rerolls_left := 0              # 另觅机缘：本局剩余次数
var rerolls_used := 0
var ji_haste_until := -1.0          # 极·千锋聚啸剑：冲刺后的加速窗口
var tb_count := 0                  # 本局真·霸刀破岳触发次数
var tb_t := 0.0                    # 真·霸刀破岳：剩余持续时间（>0 = 生效中）
var tb_cd := 0.0                   # 真·霸刀破岳：冷却（状态结束后才开始倒计时）
var baodao := false                # 本次出手是「霸刀破岳」
var baodao_ctx := false            # 弹体 / 区域命中结算时的破岳标记
var dash_end_t := -99.0
var school_id := "fist"           # 创建角色时选定，决定可学的招式池
var qinggong_id := "tashue"
var qg: Dictionary = {}
var skills: Dictionary = {}       # id -> SkillBase（最多 4 个）
var xinfa: Dictionary = {}        # id -> 等级（最多 2 个；修习 = Lv1，之后每次强化 +1，最高 Lv4）
var xinfa_q: Dictionary = {}      # id -> 每次强化的品质（0 普通 … 3 传说）
var enhance_id := ""              # 本局唯一的专属强化所属技能
var enhance_level := 0            # 强化等级 1~3：首个小 Boss 选择强化，之后每个小 Boss 升一级
var deferred_upgrades := 0
var talent_stats: Dictionary = {} # 局外加成合计（属性点 + 天赋 + 装备基础属性），开局前由 main 设置
var talent_skill_mods: Dictionary = {} # 天赋对具体招式的强化：招式 → {项: 值}（targets 为个数）
var gear_skill_mods: Dictionary = {}   # 装备词条：技能 → {方向: 百分数}
var gear_xinfa: Dictionary = {}        # 装备词条：心法 → 额外等级（只对已学会的心法生效）

# ---- 玩家状态 ----
var stats: Dictionary = {}
var stats_raw: Dictionary = {}     # 曲线收敛前的原始汇总属性（用于面板「实际值（堆了多少）」与测试）
var heal_budget := 0.0             # 全局每秒小口回复总闸（1 秒滚动预算池）
var _icd_blade_kill := -9.0        # 刀客饮血/浴血/血魔不死 0.5s 内置冷却
var _icd_ji_spear := -9.0          # 杨家将极意万军辟易格挡回血 1.0s 内置冷却
var _icd_liuying := -9.0           # 传说剑流萤回血 1.0s 内置冷却
var _icd_chunyue_shield := -9.0    # 沉岳铁拳护盾 4.0s 内置冷却
var tag_bonus: Dictionary = {}    # 标签 -> 心法提供的伤害加成
var player_pos := Vector2.ZERO
var facing := Vector2.RIGHT

# 杨家将（长兵）：枪势（靠移动）/ 棍势（近身命中、格挡）/ 连击 / 无名之名增益 / 盘龙守势
var spear_qs := 0.0
var spear_gs := 0.0
var spear_combo := 0
var spear_combo_t := 0.0
var spear_buff_t := 0.0
var spear_guard_t := 0.0           # 横扫千军后短暂的格挡加成
var panlong_t := 0.0
var panlong_blocks := 0
var spear_last_pos := Vector2.ZERO
var hidden_seen := false           # 隐藏武功卡是否已经出现过
var block_count := 0
var _icd_block_heal := -9.0        # 金钟罩格挡回血 1.0s 内置冷却
var meta_alloc: Dictionary = {}    # 局外属性点（福缘 / 身法影响隐藏武功出现几率）
var _spear_ctx := false            # 枪影追击中：不再累计连击
var _spear_aura_t := 0.0

# 奇门遁甲（海棠屿）：八门——地面八卦盘，周期洗牌；吉门有益、凶门有害（玩家和敌人都受影响）
const BAGUA_GATES := {
	"sheng": {"name": "生门", "ch": "生", "good": true, "col": "#f0b429"},
	"kai": {"name": "开门", "ch": "开", "good": true, "col": "#4cc464"},
	"xiu": {"name": "休门", "ch": "休", "good": true, "col": "#4cc464"},
	"jingv": {"name": "景门", "ch": "景", "good": true, "col": "#4cc464"},
	"shang": {"name": "伤门", "ch": "伤", "good": false, "col": "#8a1626"},
	"si": {"name": "死门", "ch": "死", "good": false, "col": "#8a1626"},
	"jings": {"name": "惊门", "ch": "惊", "good": false, "col": "#8a1626"},
	"du": {"name": "杜门", "ch": "杜", "good": false, "col": "#8a1626"},
}
var bagua_cfg: Dictionary = {}
var bagua_on := false
var bagua_center := Vector2.ZERO
var bagua_gates: Array = []        # 8 个门，下标 = 方位扇区（从正东偏 −22.5° 起，顺时针）
var bagua_next: Array = []         # 下一轮的排布（洗牌前 3 秒预警）
var bagua_t := 0.0
var bagua_warn := false
var bagua_here := ""
var bagua_spd := 0.0
var bagua_cd := 0.0
var bagua_dmg := 1.0
var bagua_def := false
var bagua_active := false          # 阵法是否正在生效（生成后 10 秒，冷却 10 秒）
var bagua_si := 0                  # 本轮已经洗过几次牌（3 / 6 / 8 秒各一次）
var bagua_inside_t := 0.0          # 玩家连续待在阵内的时间
var bagua_break := false           # 「唯我破阵」：所有益处 buff 的 50% 持续到下次阵法出现
var bagua_slow := 0.0
var bagua_reshuffles := 0
var bagua_broke_count := 0           # 本局有几轮阵法被「唯我破阵」
var bagua_true_t := 0.0              # 「真·唯我破阵」剩余时间（非杨家将：大 Boss 现身时触发 60 秒）
var bagua_finale_done := false
var _finale_q: Array = []            # 大 Boss 现身的特殊剧情台词（延时出字）
var bagua_taken := 1.0             # 受到的伤害倍率
var bagua_acc := 0.0
var bagua_crit := 0.0              # 景门：暴击率加成
var bagua_noemp := false           # 杜门：封住催动
var bagua_enemy_t := 0.0
var bagua_shuffles := 0
var tr_cfg: Dictionary = {}          # 第 4 关「十八金银铜阵」配置
var tr_on := false
var tr_phase := 0                    # 1=铜阵·铁壁 / 2=银阵·流光 / 3=金阵·金刚
var tr_bell_active := false
var tr_bell_pos := Vector2.ZERO
var tr_bell_prog := 0.0
var tr_bell_cd := 20.0
var tr_shatter_t := 0.0              # 破阵「古钟震邪」剩余时间：全场敌军破甲易伤
var tr_stacks := 0                   # 「破阵禅意」层数（0~5）：每层 +6% 伤害、+3% 移速
var tr_broke_count := 0              # 本局击破阵眼次数
var tr_phases_broken: Dictionary = {} # 本局已击碎佛印金钟的阶段（1=铜 / 2=银 / 3=金，全破触发彻破十八阵）
var tr_finale_done := false
var mini_broken: Dictionary = {}     # 本局已打破罡气的精英头目 type_id
var mini_hit_player := false         # 本局是否曾被任意精英头目击中
var tr_palm_t := 6.5
var tr_palms: Array = []             # 三阶金阵：地面佛掌印预警 [{pos, r, t, dur}]
var tr_chains: Array = []            # 二阶银阵：流光银人之间的银电佛链 [{a, b, cd}]
var dojo_mode := false               # 武馆演武木人桩模式（无波次、不死木桩、实时 5s DPS）
var dojo_preset := "single"          # single=单木桩 / armor=重甲桩(40%甲) / crowd=五连群桩
var dojo_hits: Array = []            # [[time, dmg], ...] 滑动 5 秒窗口
var dojo_dps := 0.0
var dojo_peak_dps := 0.0
var dojo_total_dmg := 0.0
var hp := 100.0
var neili := 100.0
var still_t := 0.0                # 连续站立不动的时间（入定）
var realm_time := [0.0, 0.0, 0.0] # 虚 / 平 / 盈 各停留了多久（测试与平衡用）
var empower_count := 0
var _emp_ctx := -1                # 延迟命中（弹体 / 区域）的催动状态：-1 未设置，0 否，1 是
var enemy_art: EnemyArt            # 怪物立绘；没有素材的怪物画占位图形
var map_art_dir := ""
var map_layout: MapLayout           # 当前地图的固定布局（疆界 / 物件 / 碰撞 / 出入口）；旧的无限地图为 null
var map_nav: MapNav                 # 固定地图的寻路流场（怪被墙挡住时绕路）
var map_art: MapArt                 # 当前地图的像素美术（地面 + 物件）；没有素材时为 null
var vfx: Vfx                       # 招式特效素材（没有素材的特效继续用程序绘制）
var vfx_layer: VfxLayer
var synergies: Array = []          # 当前生效的阴阳组合 / 合璧：[{name, desc, harmony}]
var active_pill := ""              # 本局携带的战前出征丹（如 "xuming" / "xuming_ex"）
var pill_fx: Dictionary = {}       # 本局出征丹的效果字典
var pill_revive_used := false      # 续命回春丹免死是否已触发
var gourd_max := 1                 # 随身药葫芦容量（1~3 口）
var gourd_charges := 1             # 本局剩余口数
var gourd_cd := 0.0                # 饮用冷却（12 秒）
var gourd_brew := "yulu"           # 当前装填的药酒 id
var gourd_hot_t := 0.0             # 回春玉露缓回剩余时间
var gourd_hot_rate := 0.0          # 回春玉露每秒回血量
var gourd_emp_t := 0.0             # 聚气琼浆减催动耗内剩余时间
var gourd_guard_t := 0.0           # 金钟护体饮减伤剩余时间
var gourd_fury_t := 0.0            # 烈火狂暴酒增伤暴击剩余时间
var hitstop_t := 0.0               # 打击微顿帧剩余时间（仅画面表现，不影响无头测试）
var kill_streak := 0               # 当前连斩数（在维持时间内持续击杀递增；挨打会扣）
var kill_streak_t := 0.0           # 连斩维持倒计时（时长随档位缩短）
var max_kill_streak := 0           # 本局最高连斩数
var kill_streak_tier := 0          # 连斩档位：0 / 1~6（门槛与数值见 data 的 tuning.streak，门槛要乘怪物数量倍率）
var streak_linger_t := 0.0         # 断连后敌人狂暴的余怒剩余时间
var streak_linger_tier := 0        # 余怒按哪一档的狂暴算
var streak_charge := 0             # 大招充能进度（击杀数）
var streak_charge_at := -999.0     # 上一次充能成功的时间（两次充能有最短间隔）
var streak_cap_unlocked := false   # 本局进过充能档：大招持有上限提高，断连后保留
var burst_charged := 0             # 连斩充能得来、还没用掉的大招数
var streak_banner: Dictionary = {} # 连斩大字提示（HUD 画）：{text, sub, color, t, life, big}
var rage_draw_count := 0           # 狂暴红光画过的次数（测试用）
var max_hit_dmg := 0.0             # 本局最高单次伤害
var run_herbs: Dictionary = {}     # 本局自动采集的草药：{herb_id: count}
var ym_cfg: Dictionary = {}        # 第 5 关雁门关战场机制配置
# ---- 华山之巅（第 6 关）：小场地、无杂兵、连战四位宗师 + 四人齐上，开局 10 级、每胜一场 +10 级；群侠台边观战
var hs_cfg: Dictionary = {}
var hs_on := false
var hs_started := false
var hs_active := false              # 当前是否有一轮在打
var hs_round := 0                   # 当前 / 即将开始的轮次（0 起）
var hs_wait := 0.0
var hs_bosses: Array[Enemy] = []    # 本轮的宗师
var hs_watchers: Array = []         # 台边观战的群侠（千机仙子 + 其余三职业）
var hs_shout_t := 12.0
var hs_arena_r := 640.0
var hs_end_t := -1.0                # 登顶结局演出计时（-1 = 未开始）
var hs_end_step := 0
var hs_mystic_pos := Vector2.ZERO
var hs_mystic_on := false
var ym_on := false                 # 是否处于雁门关
var ym_true_dmg_grace := 0.0       # 战场真实伤害连击保护：命中后 0.9 秒内不再吃战场真伤
var ym_hazard_cd := 16.0           # 下一次战场袭击倒计时（箭雨/落石/滚木）
var ym_hazards: Array = []         # 当前战场袭击队列（真实伤害，无视防御）
var ym_phase2 := false             # 铁戟霸王是否已进入二阶段「全军合围」
var ym_p2_t := 0.0                 # 二阶段已持续时间
var ym_ally_idx := 0               # 已登场的友军数量（0..4）
const YM_ALLY_LEASH := 380.0       # 友军离主角的最大活动半径（不出屏幕）
var ym_allies: Array = []          # 活跃的友军单位数组
var ym_ally_plan: Array = []       # 4 名友军的出场排期（根据玩家门派动态补齐其余 3 职业 + 千机仙子）
var ym_boss_vuln_bonus := 0.0      # 二阶段友军赋予大 Boss 的永久易伤加成
var ym_array_pos := Vector2.ZERO   # 千机仙子「生门护阵」位置
var ym_array_t := 0.0              # 千机仙子护阵剩余时间
var ym_taunt_pos := Vector2.ZERO   # 坦克友军「铁马嘲讽」聚怪中心
var ym_taunt_t := 0.0              # 嘲讽仇恨牵引剩余时间
var burn_t := 0.0
var break_count := 0              # 打破 Boss 罡气的次数（测试用）
var shield := 0.0
var level := 1
var exp_now := 0
var exp_next := 12
var pending_levels := 0
var pending_chests := 0
var invuln := 0.0
var since_hit := 99.0
var dash_t := 0.0
var dash_dir := Vector2.RIGHT
var dash_charges := 1
var dash_recharge := 0.0
var dash_hit := {}
var stealth_t := 0.0
var stealth_pos := Vector2.ZERO
var buff_t := 0.0
var tal_dr_t := 0.0            # 天赋「不坏金身」：受伤减免（剩余秒数 / 比例）
var tal_dr_v := 0.0
var tal_spd_t := 0.0           # 天赋「太极圆转」：移速加成
var tal_spd_v := 0.0
var palm_stacks := 0           # 天赋「阳回雪归」：掌印击杀后，下一枚掌印的增伤层数
var ying_hold := 0.0           # 天赋「盈而圆满」：盈境持续时间 / 圆满就绪 / 冷却
var yuanman_ready := false
var yuanman_cd := 0.0
var force_crit_t := 0.0        # 圆满出手后的短暂必暴击窗口
var low_seen := false          # 天赋「虚中生盈」：近期到过虚境
var prev_realm := 1
var qihai_cd := 0.0
var was_med := false
var ult_kills := 0             # 拳掌无敌期间的击杀数 / 总伤害 / 返还的内力 / 余威
var ult_dmg := 0.0
var ult_keep := 0.0
var yuwei_t := 0.0
var was_ult := false
var ys_buff := 0.0             # 天赋「影随身动」：闪现后下一次攻击增伤
var ys_t := 0.0
var zhenbian_cd := 0.0         # 天赋「真·九变」：觉醒后真气爆发改为冷却型
var guiyi_ready := false       # 天赋「九变归一」：下一次出剑增伤
var yd_t := 0.0                # 刀客天赋「以血养刀」：耗血后短时增伤
var yd_v := 0.0
var tbw_t := 0.0               # 「余威」：真·霸刀结束后的增伤窗口
var hunbao_t := 0.0            # 「魂爆」：霸刀破岳后刀魂增长加成
var hunbao_v := 0.0
var baodao_skill: SkillBase = null
var baodao_seen: Dictionary = {}     # 本次霸刀破岳已触发过叠层/引爆的敌人（防止多段斩击自爆刚叠的 3 层）
var tiebi_t := 0.0             # 杨家将天赋「铁壁连环」：格挡后的格挡几率加成窗口
var yishou_n := 0              # 「以守为攻」：格挡计数 / 下一击增伤
var yishou_buff := 1.0
var spear_fire_n := 0          # 「枪出如龙」：枪路出手计数
var huima_t := 0.0             # 「回马连环」：游龙突后杨家枪法加速
var spear_since_shadow := 0
var wm_boost := 0.0            # 「无名之名」：击杀后下一次无名枪法增伤
var fenfeng_hits: Dictionary = {}   # 天赋「分锋合流」：敌人 uid → [同一次出手内的命中数, 时间]
var shake := 0.0               # 当前震屏幅度（像素）。大事件直接写它；普通招式 / 挨打走 add_shake()
var _shake_cd := 0.0           # 普通震屏的冷却剩余
var _shake_last := 0.0         # 上一下普通震屏的强度
const SHAKE_DECAY := 30.0      # 震屏幅度每秒衰减
const SHAKE_CD_MIN := 0.5      # 普通震屏两次之间的最短间隔（秒）
const SHAKE_DUTY := 0.35       # 普通震屏大约最多占这么多时间：越强震得越久，间隔跟着拉长
const SHAKE_BREAK_IN := 1.5    # 冷却中，强度达到上一下这么多倍的震屏仍可插进来

# ---- 世界状态 ----
var time := 0.0
var kills := 0
var exp_total := 0          # 统计：本局累计获得的修为
var _exp_frac := 0.0        # 经验的小数余数
var over := false
var won := false
var enemies: Array[Enemy] = []
var projs: Array[Projectile] = []
var zones: Array[Dictionary] = []
var gem_pos: Array[Vector2] = []
var gem_val: Array[int] = []
var gem_age: Array[float] = []     # 宝石落地后的时间（目前只用于统计）
var chests: Array[Vector2] = []
var effects: Array[Dictionary] = []
var bosses: Array[Enemy] = []
var skill_dmg: Dictionary = {}    # 统计：技能 id -> 累计伤害
var boss_log: Array[String] = []   # 统计：Boss 击杀耗时
var grid: Dictionary = {}
var spawn_acc := 0.0
var next_burst := 45.0
var next_elite := 100.0
var next_wave := 120.0
var mini_idx := 0
var boss_spawned := false
var next_uid := 1
var chain_depth := 0
var dash_count := 0
var sprite_anim: SpriteAnim = null   # 角色动画（没有素材时为 null，回退占位图形）
var anim_clock := 0.0
var anim_ovr := ""                   # 出招/大招等一次性动画
var anim_ovr_t := 0.0
var anim_ovr_len := 0.0
var death_t := 0.0
# 胜利收尾（T028）：结算前的几秒表演。只动画面，不改本局经验 / 等级 / 击杀 / 得分
var ep_on := false
var ep_t := 0.0
var ep_title := ""
var ep_boss_pos := Vector2.INF     # 守关首领倒下的位置（华山之巅没有，宝箱放在主角身前）
var ep_loot_pos := Vector2.INF     # 首领宝箱 + 光柱
var ep_loot_color := Color("#f0b429")
var max_enemies := 800


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR      # 高清像素素材缩小显示用线性过滤，避免锯齿
	enemy_art = EnemyArt.new()
	enemy_art.load_dir("res://assets/enemies")
	vfx = Vfx.new()
	vfx.load_dir("res://assets/vfx")
	_load_pickups()
	vfx_layer = VfxLayer.new()
	vfx_layer.world = self
	add_child(vfx_layer)
	sprite_anim = SpriteAnim.new()
	if not sprite_anim.load_dir("res://assets/sprites/player"):
		sprite_anim = null
	if rng_seed != 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	start_run()


func _load_map_art() -> void:
	var cfg: Dictionary = Data.maps[map_id].get("art", {})
	var dir := str(cfg.get("dir", "res://assets/maps/black_wind"))
	if map_art != null and map_art_dir == dir:
		return
	map_art_dir = dir
	map_art = MapArt.new()
	if not map_art.load_dir(dir, cfg.get("weights", {})):
		map_art = null


func _load_map_layout() -> void:
	map_layout = null
	var lp := str(Data.maps[map_id].get("layout", ""))
	if lp != "":
		map_layout = MapLayout.load_file(lp)
		if map_layout == null:
			push_warning("地图布局加载失败：" + lp)
	if map_art != null:
		map_art.set_layout(map_layout)
	map_nav = null
	if map_layout != null:
		map_nav = MapNav.new()
		map_nav.build(map_layout, map_art)


func start_run(p_starter: String = "chain_fist", p_qinggong: String = "tashue", p_map: String = "black_wind", p_diff: Dictionary = {}, p_xinfa: String = "") -> void:
	map_id = p_map
	_load_map_art()
	_load_map_layout()
	set_difficulty(p_diff)
	starter_id = p_starter
	shi.clear()
	shi_bonus.clear()
	dugu_combo_log.clear()
	boss_deadline = -1.0
	timeout_fail = false
	smith_rescue_triggered = false
	_story_done.clear()
	hzones.clear()
	sword_break_count = 0
	qinggong_id = p_qinggong
	qg = Data.qinggong[qinggong_id]
	skills.clear()
	xinfa.clear()
	xinfa_q.clear()
	enhance_id = ""
	enhance_level = 0
	deferred_upgrades = 0
	level = 1
	school_id = str(Data.skills[starter_id]["school"])
	_load_school_sprites()
	add_skill(starter_id)
	if p_xinfa != "" and Data.xinfa.has(p_xinfa):
		xinfa[p_xinfa] = 1
	stats = {}
	recalc()
	hp = float(stats["max_hp"])
	neili = float(stats["max_neili"])
	still_t = 0.0
	realm_time = [0.0, 0.0, 0.0]
	empower_count = 0
	break_count = 0
	_emp_ctx = -1
	burst_used = 0
	soul = 0.0
	soul_idle = 0.0
	tulong_on = false
	baodao = false
	baodao_ctx = false
	fist_qi = 0.0
	fist_qi_crit_t = 0.0
	cunjin_count = 0
	cut_count = 0
	fist_ult_t = 0.0
	fist_ult_count = 0
	tb_t = 0.0
	tb_cd = 0.0
	tb_count = 0
	ji_haste_until = -1.0
	rerolls_left = rerolls_for_level(meta_level)
	run_id = "%d-%d" % [int(Time.get_unix_time_from_system()), randi() % 1000000]
	rerolls_used = 0
	bagua_cfg = Data.maps[map_id].get("bagua", {})
	bagua_on = not bagua_cfg.is_empty()
	bagua_center = map_layout.special.get("bagua", Vector2.ZERO) if map_layout != null else Vector2.ZERO
	bagua_gates = []
	bagua_next = []
	bagua_t = 0.0
	bagua_warn = false
	bagua_here = ""
	bagua_spd = 0.0
	bagua_cd = 0.0
	bagua_dmg = 1.0
	bagua_def = false
	bagua_crit = 0.0
	bagua_noemp = false
	bagua_enemy_t = 0.0
	bagua_shuffles = 0
	bagua_reshuffles = 0
	bagua_broke_count = 0
	bagua_true_t = 0.0
	bagua_finale_done = false
	_finale_q.clear()
	bagua_active = false
	bagua_si = 0
	bagua_inside_t = 0.0
	bagua_break = false
	bagua_slow = 0.0
	bagua_taken = 1.0
	bagua_acc = 0.0
	tr_cfg = Data.maps[map_id].get("tongren_array", {})
	tr_on = not tr_cfg.is_empty()
	tr_phase = 1 if tr_on else 0
	tr_bell_active = false
	tr_bell_pos = Vector2.ZERO
	tr_bell_prog = 0.0
	tr_bell_cd = float(tr_cfg.get("first", 20.0))
	tr_shatter_t = 0.0
	tr_stacks = 0
	tr_broke_count = 0
	tr_phases_broken.clear()
	tr_finale_done = false
	mini_broken.clear()
	mini_hit_player = false
	tr_palm_t = float(tr_cfg.get("palm_cd", 6.5))
	tr_palms.clear()
	tr_chains.clear()
	ym_cfg = Data.maps[map_id].get("yanmen_siege", {})
	ym_on = not ym_cfg.is_empty()
	ym_hazard_cd = float(ym_cfg.get("first", 16.0))
	ym_hazards.clear()
	ym_phase2 = false
	ym_true_dmg_grace = 0.0
	ym_p2_t = 0.0
	u_hit_count.clear()
	u_burns.clear()
	u_speed_t = 0.0
	u_crit_t = 0.0
	u_guard_cd = 0.0
	u_guard_buff_t = 0.0
	u_dodge_t = 0.0
	u_thunder_t = 8.0
	u_pulse_t = 4.0
	u_kills = 0
	u_depth = 0
	ym_ally_idx = 0
	ym_allies.clear()
	ym_ally_plan.clear()
	ym_boss_vuln_bonus = 0.0
	ym_array_pos = Vector2.ZERO
	hs_cfg = Data.maps[map_id].get("huashan_duel", {})
	hs_on = not hs_cfg.is_empty()
	hs_started = false
	hs_active = false
	hs_round = 0
	hs_wait = 0.0
	hs_bosses.clear()
	hs_watchers.clear()
	hs_shout_t = 12.0
	hs_arena_r = float(hs_cfg.get("arena_r", 640.0))
	hs_end_t = -1.0
	hs_end_step = 0
	hs_mystic_on = false
	ym_array_t = 0.0
	ym_taunt_pos = Vector2.ZERO
	ym_taunt_t = 0.0
	dojo_mode = false
	dojo_preset = "single"
	dojo_hits.clear()
	dojo_dps = 0.0
	dojo_peak_dps = 0.0
	dojo_total_dmg = 0.0
	spear_qs = 0.0
	spear_gs = 0.0
	spear_combo = 0
	spear_combo_t = 0.0
	spear_buff_t = 0.0
	spear_guard_t = 0.0
	panlong_t = 0.0
	panlong_blocks = 0
	spear_last_pos = player_pos
	hidden_seen = false
	block_count = 0
	_icd_block_heal = -9.0
	_spear_ctx = false
	_spear_aura_t = 0.0
	dash_end_t = -99.0
	atk_buff_t = 0.0
	pills.clear()
	absorb_items.clear()
	vacuum_t = 0.0
	absorb_gap = 0.0
	shield = 0.0
	player_pos = map_layout.start if map_layout != null else Vector2.ZERO
	facing = Vector2.RIGHT
	player_knock = Vector2.ZERO
	player_slow_t = 0.0
	burn_t = 0.0
	prop_t = 3.0
	_lite = false
	shake = 0.0
	_shake_cd = 0.0
	_shake_last = 0.0
	exp_now = 0
	exp_next = _exp_for(1)
	pending_levels = 0
	pending_chests = 0
	invuln = 0.0
	since_hit = 99.0
	heal_budget = st("max_hp") * Data.T("heal_cap_pct")
	_icd_blade_kill = -9.0
	_icd_ji_spear = -9.0
	_icd_liuying = -9.0
	_icd_chunyue_shield = -9.0
	dash_t = 0.0
	dash_dir = Vector2.RIGHT
	dash_charges = int(qg.get("charges", 1))
	dash_recharge = 0.0
	dash_hit.clear()
	stealth_t = 0.0
	stealth_pos = Vector2.ZERO
	buff_t = 0.0
	# 新天赋树局内状态全部清零，避免多局复用同一 GameWorld 时串局
	tal_dr_t = 0.0
	tal_dr_v = 0.0
	tal_spd_t = 0.0
	tal_spd_v = 0.0
	palm_stacks = 0
	ying_hold = 0.0
	yuanman_ready = false
	yuanman_cd = 0.0
	force_crit_t = 0.0
	low_seen = false
	prev_realm = Realm.PING
	qihai_cd = 0.0
	was_med = false
	ult_kills = 0
	ult_dmg = 0.0
	ult_keep = 0.0
	yuwei_t = 0.0
	was_ult = false
	active_pill = ""
	pill_fx = {}
	pill_revive_used = false
	gourd_max = 1
	gourd_charges = 1
	gourd_cd = 0.0
	gourd_brew = "yulu"
	gourd_hot_t = 0.0
	gourd_hot_rate = 0.0
	gourd_emp_t = 0.0
	gourd_guard_t = 0.0
	gourd_fury_t = 0.0
	hitstop_t = 0.0
	kill_streak = 0
	kill_streak_t = 0.0
	max_kill_streak = 0
	kill_streak_tier = 0
	streak_linger_t = 0.0
	streak_linger_tier = 0
	streak_charge = 0
	streak_charge_at = -999.0
	streak_cap_unlocked = false
	burst_charged = 0
	streak_banner = {}
	max_hit_dmg = 0.0
	sword_ult_t = 0.0
	burst_bonus = 0
	qiyu_buff_t = 0.0
	qiyu_next_t = 90.0
	qiyu.clear()
	run_herbs.clear()
	last_attacker_name = ""
	ys_buff = 0.0
	ys_t = 0.0
	zhenbian_cd = 0.0
	guiyi_ready = false
	yd_t = 0.0
	yd_v = 0.0
	tbw_t = 0.0
	hunbao_t = 0.0
	hunbao_v = 0.0
	baodao_skill = null
	baodao_seen.clear()
	tiebi_t = 0.0
	yishou_n = 0
	yishou_buff = 1.0
	spear_fire_n = 0
	huima_t = 0.0
	spear_since_shadow = 0
	wm_boost = 0.0
	fenfeng_hits.clear()
	time = 0.0
	dugu_gate_passed = false
	kills = 0
	exp_total = 0
	_exp_frac = 0.0
	over = false
	won = false
	enemies.clear()
	projs.clear()
	zones.clear()
	gem_pos.clear()
	gem_val.clear()
	gem_age.clear()
	chests.clear()
	effects.clear()
	bosses.clear()
	skill_dmg.clear()
	boss_log.clear()
	grid.clear()
	next_uid = 1
	chain_depth = 0
	anim_clock = 0.0
	anim_ovr = ""
	anim_ovr_t = 0.0
	anim_ovr_len = 0.0
	death_t = 0.0
	ep_on = false
	ep_t = 0.0
	ep_title = ""
	ep_boss_pos = Vector2.INF
	ep_loot_pos = Vector2.INF
	dash_count = 0
	spawn_acc = 0.0
	next_burst = Data.T("burst_interval")
	next_elite = Data.T("elite_first")
	next_wave = Data.T("wave_first")
	mini_idx = 0
	boss_spawned = hs_on              # 华山之巅没有杂兵与计时 Boss：直接视作「大 Boss 已现身」，关掉刷怪 / 合围 / 精英 / 怪潮
	max_enemies = int(Data.T("max_enemies"))


# =====================================================================
# 装备 / 属性
# =====================================================================

var _sprite_cache: Dictionary = {}


## 每个流派有自己的角色动画（Data.schools[..].sprite_dir）；加载失败时回退占位图形
func _load_school_sprites() -> void:
	var dir := str(Data.schools.get(school_id, {}).get("sprite_dir", "res://assets/sprites/player"))
	if dir == "":
		dir = "res://assets/sprites/player"
	if not _sprite_cache.has(dir):
		var sa := SpriteAnim.new()
		_sprite_cache[dir] = sa if sa.load_dir(dir) else null
	sprite_anim = _sprite_cache[dir]


func add_skill(id: String) -> void:
	var sch := str(Data.skills[id]["school"])
	var s: SkillBase = SwordSkills.create(id) if sch == "sword" else (BladeSkills.create(id) if sch == "blade" else (SpearSkills.create(id) if sch == "spear" else FistSkills.create(id)))
	s.setup(self, id, Data.skills[id])
	s.mods["range"] = float(s.mods["range"]) + float(talent_stats.get("skill_range", 0.0))      # 剑侠天赋：全部招式范围 / 闪现距离
	s.mods["debuff"] = float(s.mods["debuff"]) + float(talent_stats.get("skill_debuff", 0.0))  # 剑侠天赋：破绽 / 中毒 / 定身效果
	var tm: Dictionary = talent_skill_mods.get(id, {})
	for k in tm:
		s.mods[k] = float(s.mods.get(k, 0.0)) + float(tm[k])
	var gm: Dictionary = gear_skill_mods.get(id, {})
	for dir in gm:
		s.mods[dir] = float(s.mods.get(dir, 0.0)) + float(gm[dir]) / 100.0
	if sch == "spear":
		s.mods["range"] = float(s.mods["range"]) + 0.10            # 杨家将通用被动：招式射程 +10%
	skills[id] = s
	if id == "dugu" and float(talent_stats.get("t_chuwu", 0.0)) > 0.0 and shi.is_empty():        # 初悟：开局自带「总纲变」
		add_shi("zong", int(talent_stats["t_chuwu"]))
	if sch == "spear":
		recalc()


func st(key: String) -> float:
	return float(stats.get(key, 0.0))


## 出发时装配战前出征丹与随身药葫芦（main.gd 在 start_run 后调用）
func setup_alchemy(pill_key: String, lv: int, brew: String) -> void:
	active_pill = pill_key
	pill_fx = Alchemy.pill_fx(pill_key)
	pill_revive_used = false
	gourd_max = Alchemy.gourd_charges(lv)
	gourd_charges = gourd_max
	gourd_cd = 0.0
	gourd_brew = brew if brew != "" else "yulu"
	recalc()
	hp = st("max_hp")
	if int(pill_fx.get("start_full_neili", 0)) > 0:
		neili = st("max_neili")


func recalc() -> void:
	stats = Data.player_base.duplicate()
	# 1. 基础值层（不套曲线）：角色基础 + 等级成长 + 流派天生被动（含杨家将枪/棍路天生被动）
	for k in Data.level_growth:
		stats[k] = st(k) + float(Data.level_growth[k]) * (level - 1)
	var sp: Dictionary = Data.schools.get(school_id, {}).get("passive", {})       # 流派特色（剑侠：身法 / 武者：内力 / 刀客：气血）
	for k in sp:
		stats[k] = st(k) + float(sp[k])
	if school_id == "spear":
		if has_route("spear"):
			stats["speed_pct"] = st("speed_pct") + 0.08
		if has_route("staff"):
			stats["crit_chance"] = st("crit_chance") + 0.10
			stats["crit_mult"] = st("crit_mult") + 0.16
			stats["block_chance"] = st("block_chance") + 0.06
	var base_stats := stats.duplicate()

	# 2. 叠加加成层（进指数递减曲线）：心法 / 轻功 / 天赋与装备与属性点 / 杨家将极意与铁壁 / 阴阳合璧 / 丹药 / 药葫芦
	for id in xinfa:
		var def: Dictionary = Data.xinfa[id]
		var per: Dictionary = def["per_level"]
		var pw := xinfa_power(id)
		for k in per:
			stats[k] = st(k) + float(per[k]) * pw
	var qs: Dictionary = qg.get("stats", {})
	for k in qs:
		stats[k] = st(k) + float(qs[k])
	for k in talent_stats:
		stats[k] = st(k) + float(talent_stats[k])
	if starter_id == "dugu":                      # 九变前期加强（方案 A，T043）：温和抬血，保留晚熟定位
		stats["max_hp"] = st("max_hp") + Data.T("dugu_early_hp_bonus")
	if school_id == "spear":
		if has_route("staff") and st("ji_spear") > 0.0:
			stats["block_chance"] = st("block_chance") + 0.10
		for sid in skills:
			stats["block_chance"] = st("block_chance") + float((skills[sid] as SkillBase).mods["block"])
	_apply_synergies()
	# 战前出征丹与随身药葫芦的增益
	if not pill_fx.is_empty():
		if float(pill_fx.get("max_hp_pct", 0.0)) > 0.0:
			stats["max_hp"] = st("max_hp") * (1.0 + float(pill_fx["max_hp_pct"]))
		if float(pill_fx.get("armor", 0.0)) > 0.0:
			stats["armor"] = st("armor") + float(pill_fx["armor"])
		if float(pill_fx.get("neili_regen_pct", 0.0)) > 0.0:
			stats["neili_regen"] = st("neili_regen") * (1.0 + float(pill_fx["neili_regen_pct"]))
		if float(pill_fx.get("luck", 0.0)) > 0.0:
			stats["luck"] = st("luck") + float(pill_fx["luck"])
	if gourd_fury_t > 0.0:
		stats["damage_pct"] = st("damage_pct") + 0.25
		stats["crit_chance"] = st("crit_chance") + 0.15
	# 标签加成：心法每升 1 级，加成 ×(1 + 0.5 × (等级-1))
	tag_bonus.clear()
	for id in xinfa:
		var def2: Dictionary = Data.xinfa[id]
		var scale := xinfa_scale(id)
		var b: Dictionary = def2["bonus"]
		for tg in b:
			tag_bonus[tg] = float(tag_bonus.get(tg, 0.0)) + float(b[tg]) * scale
	stats_raw = stats.duplicate()
	_apply_stat_curves(base_stats)
	_apply_xinfa_links()
	hp = minf(hp, st("max_hp"))
	neili = minf(neili, st("max_neili"))
	heal_budget = minf(heal_budget, st("max_hp") * Data.T("heal_cap_true_blade_pct"))


func st_raw(k: String) -> float:
	return float(stats_raw.get(k, stats.get(k, 0.0)))


## 全属性指数递减曲线：基础值（player_base + 等级成长 + 流派天生被动）不套曲线，只对叠加加成部分套曲线
func _apply_stat_curves(base_stats: Dictionary) -> void:
	for k in Data.stat_caps:
		if not stats.has(k):
			continue
		var cap := float(Data.stat_caps[k])
		var raw := float(stats[k])
		var base_v := float(base_stats.get(k, 0.0))
		var bonus := raw - base_v
		if k == "ying_shift":
			if bonus < 0.0:
				stats[k] = base_v - Data.curve_exp(absf(bonus), absf(cap))
		elif bonus > 0.0:
			stats[k] = base_v + Data.curve_exp(bonus, cap)


## 统一回血入口：pooled=true 走全局每秒小口回复总闸（3%/s，真·霸刀期间 5%/s）；pooled=false 为限量大口急救
func heal_player(amount: float, pooled: bool = true) -> float:
	if amount <= 0.0 or hp <= 0.0:
		return 0.0
	var mhp := st("max_hp")
	var want := amount
	if pooled:
		want = minf(want, heal_budget)
		if want <= 0.0:
			return 0.0
		heal_budget = maxf(0.0, heal_budget - want)
	var before := hp
	hp = minf(mhp, hp + want)
	return hp - before


## 心法强度：修习 = 1 份；每次强化再加（品质 + 1）份（普通 1 / 特别 2 / 优秀 3 / 传说 4）；装备词条每级 +1 份
func xinfa_power(id: String) -> float:
	if not xinfa.has(id):
		return 0.0
	var pw := 1.0 + float(gear_xinfa.get(id, 0))
	for q in xinfa_q.get(id, []):
		pw += float(int(q) + 1)
	return pw


## 标签加成 / 同修联动的强度倍率：1 份 = ×1.0，每多 1 份 +12%
func xinfa_scale(id: String) -> float:
	return 1.0 + 0.12 * (xinfa_power(id) - 1.0)


## 心法联动：1）标签机制（tag_fx）对所有匹配标签的招式生效（含起手招式）；2）同修联动（link）对点名的同修招式（含起手招式）提供大幅专属加成；强度均随心法份数提升
func _apply_xinfa_links() -> void:
	var per_skill: Dictionary = {}       # 技能 id -> {mods: {}, flags: {}}
	for id in xinfa:
		var def: Dictionary = Data.xinfa[id]
		var sc := xinfa_scale(id)
		var tfx: Dictionary = def.get("tag_fx", {})
		var btags: Dictionary = def.get("bonus", {})
		if not tfx.is_empty() and not btags.is_empty():
			for sid in skills:
				var sk0: SkillBase = skills[sid]
				var matched := false
				for tg in sk0.tags():
					if btags.has(tg):
						matched = true
						break
				if not matched:
					continue
				if not per_skill.has(sid):
					per_skill[sid] = {"mods": {}, "flags": {}}
				for k in tfx:
					var v := float(tfx[k]) * sc
					if ["ying", "neili_hit", "vuln", "bleed"].has(k):
						per_skill[sid]["flags"][k] = float(per_skill[sid]["flags"].get(k, 0.0)) + v
					else:
						per_skill[sid]["mods"][k] = float(per_skill[sid]["mods"].get(k, 0.0)) + v
		var lk_all: Dictionary = def.get("link", {})
		for sid in lk_all:
			if not skills.has(sid):
				continue
			if not per_skill.has(sid):
				per_skill[sid] = {"mods": {}, "flags": {}}
			var lk: Dictionary = lk_all[sid]
			for k in lk:
				var v := float(lk[k]) * sc
				if ["ying", "neili_hit", "vuln", "bleed"].has(k):
					per_skill[sid]["flags"][k] = float(per_skill[sid]["flags"].get(k, 0.0)) + v
				else:
					per_skill[sid]["mods"][k] = float(per_skill[sid]["mods"].get(k, 0.0)) + v
	# 心法 per_level / 合璧给的「招式范围」（stats.skill_range）对全部招式生效；天赋那部分在 add_skill 里已经加过，这里扣掉
	var range_extra := st("skill_range") - float(talent_stats.get("skill_range", 0.0))
	if not is_zero_approx(range_extra):
		for sid in skills:
			if not per_skill.has(sid):
				per_skill[sid] = {"mods": {}, "flags": {}}
			per_skill[sid]["mods"]["range"] = float(per_skill[sid]["mods"].get("range", 0.0)) + range_extra
	for sid in skills:
		var sk: SkillBase = skills[sid]
		if per_skill.has(sid):
			sk.apply_link(per_skill[sid]["mods"], per_skill[sid]["flags"])
		else:
			sk.apply_link({}, {})


## 阴阳与合璧：只看当前学会的两个心法。先加数值，再做倍率。
func _apply_synergies() -> void:
	synergies.clear()
	var ids: Array = xinfa.keys()
	if ids.size() < 2:
		return
	var defs: Array = []
	var yy := Data.yinyang_of(ids[0], ids[1])
	if yy != "":
		var d: Dictionary = Data.yinyang[yy]
		defs.append(d)
		synergies.append({"name": d["name"], "desc": d["desc"], "harmony": false})
	var h := Data.harmony_of(ids[0], ids[1])
	if not h.is_empty():
		defs.append(h)
		synergies.append({"name": h["name"], "desc": h["desc"], "harmony": true})
		if time > 1.0 and not _story_done.has("harmony"):
			_story_done["harmony"] = true
			add_fx("ring", player_pos, 0.55, {"r0": 18.0, "r1": 120.0, "color": Color("#ffd866", 0.9)})
			add_fx("text", player_pos + Vector2(0, -118), 1.6, {"text": "★ 合璧 · %s！" % str(h["name"]), "size": 30, "color": Color("#ffe066")})
			banter_emitted.emit(str(Data.schools.get(school_id, {}).get("name", "少侠")), Story.harmony_line(school_id, str(h["name"])), "res://assets/char_select/%s.png" % school_id, Color("#ffe288"))
			if not dojo_mode:
				Save.mark_trial_stat("harmony_seen", 1.0)
			shake = maxf(shake, 6.5)
	for d in defs:
		var sd: Dictionary = d.get("stats", {})
		for k in sd:
			stats[k] = st(k) + float(sd[k])
	for d in defs:
		var md: Dictionary = d.get("mul", {})
		for k in md:
			stats[k] = st(k) * float(md[k])


## 冰火同炉：被定身的敌人持续灼烧（每 0.5 秒结算一次）
func _burn_tick(dt: float) -> void:
	if st("burn") <= 0.0:
		return
	burn_t -= dt
	if burn_t > 0.0:
		return
	burn_t = 0.5
	var dmg := st("burn") * 0.5 * (1.0 + st("damage_pct"))
	for e in enemies:
		if e.alive and e.stun > 0.0:
			damage_enemy(e, dmg * (0.3 if e.is_boss else 1.0), Vector2.ZERO)
			if effects.size() < MAX_EFFECTS and e.weak_fx <= 0.0:
				add_fx("text", e.pos + Vector2(0, -e.radius - 6), 0.6, {"text": "灼", "size": 20, "color": VERMILION})


## 选心法卡片上的提示：这个心法点名的招式里，你现在已有 / 可以领悟到的
func _link_hint(id: String) -> String:
	var have: Array = []
	for sid in Data.xinfa[id].get("skills", []):
		if skills.has(sid):
			have.append(str(Data.skills[sid]["name"]))
	return "\n◆ 你已有的同修招式：%s" % "、".join(have) if not have.is_empty() else ""


## 选心法卡片上的提示：和已学心法搭配会出现什么
func _synergy_hint(new_id: String) -> String:
	if xinfa.size() != 1:
		return ""
	var have: String = xinfa.keys()[0]
	var out := ""
	var yy := Data.yinyang_of(have, new_id)
	if yy != "":
		out += "\n▶ 与「%s」成「%s」：%s" % [Data.xinfa[have]["name"], Data.yinyang[yy]["name"], Data.yinyang[yy]["desc"]]
	var h := Data.harmony_of(have, new_id)
	if not h.is_empty():
		out += "\n★ 合璧「%s」：%s" % [h["name"], h["desc"]]
	return out


## 心法升级卡的具体提升明细（被动属性 / 标签加成 / 已有同修招式），替代抽象的「强度+N」
func _xinfa_upgrade_desc(id: String, add_power: int) -> String:
	var def: Dictionary = Data.xinfa[id]
	var lines: Array[String] = []
	var per_parts: Array[String] = []
	var per: Dictionary = def.get("per_level", {})
	for k in per:
		per_parts.append(_fmt_xinfa_stat(str(k), float(per[k]) * float(add_power)))
	if not per_parts.is_empty():
		lines.append("被动：" + "、".join(per_parts))
	var tag_parts: Array[String] = []
	var bonus: Dictionary = def.get("bonus", {})
	var scale_delta := 0.12 * float(add_power)
	for tg in bonus:
		var dv := float(bonus[tg]) * scale_delta * 100.0
		tag_parts.append("%s +%s%%" % [str(tg), Data._fmt(dv)])
	if not tag_parts.is_empty():
		lines.append("标签：" + "、".join(tag_parts))
	var tfx: Dictionary = def.get("tag_fx", {})
	if not tfx.is_empty():
		var tfx_parts: Array[String] = []
		for k in tfx:
			tfx_parts.append(_fmt_xinfa_link(str(k), float(tfx[k]) * scale_delta))
		lines.append("机制：" + "、".join(tfx_parts))
	var lk_all: Dictionary = def.get("link", {})
	var link_lines: Array[String] = []
	var old_sc := xinfa_scale(id)
	var new_sc := old_sc + scale_delta
	for sid in lk_all:
		if not skills.has(sid):
			continue
		var lk: Dictionary = lk_all[sid]
		var sk_parts: Array[String] = []
		for k in lk:
			var ks := str(k)
			var base_v := float(lk[k])
			if ks == "targets":
				var jump := int(base_v * new_sc) - int(base_v * old_sc)
				sk_parts.append("目标 +%d" % jump if jump > 0 else "目标进度 +%s" % Data._fmt(base_v * scale_delta))
			else:
				sk_parts.append(_fmt_xinfa_link(ks, base_v * scale_delta))
		link_lines.append("同修·%s：%s" % [str(Data.skills[sid]["name"]), "、".join(sk_parts)])
	if not link_lines.is_empty():
		lines.append("\n".join(link_lines))
	else:
		lines.append("同修倍率 +%d%%（尚未领悟对应招式）" % int(roundf(scale_delta * 100.0)))
	lines.append("（已强化 %d/%d）" % [int(xinfa[id]) - 1, int(def["max_level"]) - 1])
	return "\n".join(lines)


func _fmt_xinfa_stat(k: String, v: float) -> String:
	match k:
		"max_hp": return "气血上限 +%s" % Data._fmt(v)
		"max_neili": return "内力上限 +%s" % Data._fmt(v)
		"neili_regen": return "回气 +%s/秒" % Data._fmt(v)
		"hp_regen": return "回血 +%s/秒" % Data._fmt(v)
		"full_hp_regen": return "满内回血 +%s/秒" % Data._fmt(v)
		"ying_shift": return "盈境门槛 −%s%%" % Data._fmt(absf(v) * 100.0)
		"armor": return "防御 +%s" % Data._fmt(v)
		"block_chance": return "格挡 +%s%%" % Data._fmt(v * 100.0)
		"dodge_chance": return "闪避 +%s%%" % Data._fmt(v * 100.0)
		"thorns": return "反震 +%s" % Data._fmt(v)
		"kill_neili": return "击杀回内 +%s" % Data._fmt(v)
		"hit_slow": return "命中减速 +%s%%" % Data._fmt(v * 100.0)
		"skill_debuff": return "控场增强 +%s%%" % Data._fmt(v * 100.0)
		"damage_pct": return "全伤害 +%s%%" % Data._fmt(v * 100.0)
		"cd_reduce": return "冷却 −%s%%" % Data._fmt(v * 100.0)
		"speed_pct": return "移速 +%s%%" % Data._fmt(v * 100.0)
		"pickup_heal": return "拾取回血 +%s" % Data._fmt(v)
		"shield_max": return "护盾上限 +%s" % Data._fmt(v)
		"shield_regen": return "护盾回复 +%s/秒" % Data._fmt(v)
		"skill_range": return "招式范围 +%s%%" % Data._fmt(v * 100.0)
		"crit_chance": return "暴击率 +%s%%" % Data._fmt(v * 100.0)
		"crit_mult": return "暴击伤害 +%s%%" % Data._fmt(v * 100.0)
		"exp_pct": return "经验 +%s%%" % Data._fmt(v * 100.0)
		"pickup_range": return "拾取范围 +%s" % Data._fmt(v)
		"luck": return "福缘 +%s%%" % Data._fmt(v * 100.0)
	return "%s +%s" % [k, Data._fmt(v)]


func _fmt_xinfa_link(k: String, v: float) -> String:
	match k:
		"damage": return "伤害 +%s%%" % Data._fmt(v * 100.0)
		"ying": return "盈境增伤 +%s%%" % Data._fmt(v * 100.0)
		"range": return "范围 +%s%%" % Data._fmt(v * 100.0)
		"empower": return "省内 +%s%%" % Data._fmt(v * 100.0)
		"heal": return "吸血 +%.3f%%" % (v * 100.0)
		"duration": return "持续 +%s%%" % Data._fmt(v * 100.0)
		"cooldown": return "冷却 −%s%%" % Data._fmt(v * 100.0)
		"block": return "格挡 +%s%%" % Data._fmt(v * 100.0)
		"neili_hit": return "命中回内 +%s" % Data._fmt(v)
		"debuff": return "减速 +%s%%" % Data._fmt(v * 100.0)
		"vuln": return "破绽 +%s%%" % Data._fmt(v * 100.0)
		"bleed": return "流血 +%s%%" % Data._fmt(v * 100.0)
		"crit": return "暴击 +%s%%" % Data._fmt(v * 100.0)
		"hits": return "连击 +%s%%" % Data._fmt(v * 100.0)
	return "%s +%s" % [k, Data._fmt(v)]


func _exp_for(l: int) -> int:
	return int(Data.T("exp_mult") * (6 + 4.0 * l + 0.5 * l * l))


func cd_mult() -> float:
	# 这只是「全局」这一层；招式最终冷却还要套下限（SkillBase.final_cd / cd_floor）
	# 剑侠：移速越高攻速越快（speed_cd × 移速加成）
	var sc := st("speed_cd") * maxf(0.0, st("speed_pct"))
	var jc := 0.0
	if st("ji_sword") > 0.0:                      # 极·千锋聚啸剑：冷却 −12%，冲刺 / 闪现后 3 秒再 −20%
		jc = 0.12 + (0.20 if time < ji_haste_until else 0.0)
	return maxf(0.35 if jc > 0.0 else 0.4, 1.0 - st("cd_reduce") - sc - jc - bagua_cd - (0.20 if sword_ult_t > 0.0 else 0.0) - (0.20 if qiyu_buff_t > 0.0 else 0.0) - (Data.T("burst_yin_cd") if atk_buff_t > 0.0 else 0.0))


## 内力充盈（≥50%）时全部伤害 +25%
func dmg_mult() -> float:
	return Data.T("ying_dmg") + st("ying_dmg") if realm() == Realm.YING else 1.0


## 盈境的门槛（煌日真诀等心法可以调低）
func ying_at() -> float:
	return clampf(Data.T("ying_at") + st("ying_shift"), 0.5, 0.95)


func realm() -> int:
	var r := neili / maxf(1.0, st("max_neili"))
	if r >= ying_at():
		return Realm.YING
	if r < maxf(0.05, Data.T("xu_below") - st("ping_widen")):
		return Realm.XU
	return Realm.PING


## 入定：站立不动一小会儿，回气加快并减伤
func meditating() -> bool:
	return st("no_meditate") <= 0.0 and still_t >= Data.T("meditate_after")


## 催动：处于盈境且内力够用时，招式出手会消耗内力并打出灌注版
func can_empower(cost: float) -> bool:
	return realm() == Realm.YING and neili >= cost and not bagua_noemp


func pay_empower(cost: float) -> void:
	neili = maxf(0.0, neili - cost)
	empower_count += 1
	add_fx("ring", player_pos, 0.25, {"r0": 10.0, "r1": 34.0, "color": Color("#4fe0d0"), "vfx": "halo_empower"})


# =====================================================================
# 主循环
# =====================================================================

# =====================================================================
# 胜利收尾：杂兵溃散、掉落全吸过来、首领宝箱与光柱、落败台词（结算由 main 在收尾结束后做）
# =====================================================================

func begin_victory_epilogue() -> void:
	ep_on = true
	ep_t = 0.0
	ep_title = "论武胜" if hs_on else "%s 已破" % str(Data.maps[map_id].get("name", ""))
	# 没打掉的首领（增援等）先从名单里拿掉，免得被算进击杀数
	var done_bosses: Array[Enemy] = []
	for b in bosses:
		if not b.alive:
			done_bosses.append(b)
	bosses = done_bosses
	if not qiyu.is_empty():
		_dismiss_qiyu()
	for e in enemies:
		if e.alive and not e.is_prop:
			e.alive = false
			if _vis(e.pos, 120.0) and effects.size() < MAX_EFFECTS:
				var dk := _enemy_art_key(e) + "_death"
				if enemy_art != null and enemy_art.has(dk):
					add_fx("corpse", e.pos, 1.2, {"art": dk, "flip": player_pos.x < e.pos.x, "fh": enemy_art.height_of(dk)})
				else:
					add_fx("splat", e.pos, 0.5, {"r": e.radius * 1.4, "color": e.color, "vfx": "death_puff", "size": e.radius * 4.0})
	_compact_enemies()
	grid.clear()
	projs.clear()
	zones.clear()
	hzones.clear()
	player_knock = Vector2.ZERO
	dash_t = 0.0
	invuln = 0.0                       # 收尾里没有任何东西会伤人；清零免得主角一直闪烁
	since_hit = 10.0
	ep_loot_pos = ep_boss_pos if ep_boss_pos != Vector2.INF else player_pos + Vector2(0, -110)
	var weights: Array = Data.maps.get(map_id, {}).get("drop_weights", [])
	var best := 0
	for i in weights.size():
		if float(weights[i]) > 0.0:
			best = i
	var rar: Array = Data.gear.get("rarities", [])
	if best < rar.size():
		ep_loot_color = Color(str(rar[best].get("color", "#f0b429")))      # 光柱取本关掉得出的最高品质色；实际掉什么仍看结算
	add_fx("ring", ep_loot_pos, 0.8, {"r0": 20.0, "r1": 260.0, "color": ep_loot_color})
	var dl := Story.defeat_line(map_id)
	if str(dl[1]) != "":
		var fin_id := str((_timeline().get("final", {}) as Dictionary).get("id", ""))
		var portrait := "res://assets/maps/taohua/portrait_th_boss.png" if hs_on else "res://assets/maps/%s/portrait_%s.png" % [map_id, fin_id]
		banter_emitted.emit(str(dl[0]), str(dl[1]), portrait, Color("#ffd88a"))


## 收尾阶段的一帧：局内时间停住，只有主角走动、掉落飞过来、特效播完
func epilogue_step(dt: float) -> void:
	ep_t += dt
	anim_clock += dt
	anim_ovr_t = maxf(0.0, anim_ovr_t - dt)
	since_hit += dt
	tick_shake(dt)
	var move := input_move.limit_length(1.0)
	if move.length() > 0.1:
		facing = move.normalized()
	player_pos += move * st("move_speed") * (1.0 + st("speed_pct")) * dt
	if map_art != null and map_art.has_blockers:
		player_pos = map_art.push_out(player_pos, PLAYER_RADIUS)
	if map_layout != null:
		player_pos = map_layout.clamp_inside(player_pos, PLAYER_RADIUS)
	for i in range(gem_pos.size() - 1, -1, -1):
		gem_pos[i] = _ep_pull(gem_pos[i], dt)
		if gem_pos[i].distance_to(player_pos) < EP_PICK_R:
			gem_pos.remove_at(i)
			gem_val.remove_at(i)
			gem_age.remove_at(i)
	for list: Array in [pills, absorb_items]:
		for i in range(list.size() - 1, -1, -1):
			list[i]["pos"] = _ep_pull(list[i]["pos"], dt)
			if (list[i]["pos"] as Vector2).distance_to(player_pos) < EP_PICK_R:
				list.remove_at(i)
	for i in range(chests.size() - 1, -1, -1):
		chests[i] = _ep_pull(chests[i], dt)
		if chests[i].distance_to(player_pos) < EP_PICK_R:
			chests.remove_at(i)
	_update_effects(dt)
	queue_redraw()


## 掉落飞向主角：越远飞得越快，全图的东西两秒内都能到
func _ep_pull(p: Vector2, dt: float) -> Vector2:
	return p.move_toward(player_pos, maxf(700.0, p.distance_to(player_pos) * 3.0) * dt)


## 首领宝箱 + 光柱
func _draw_ep_loot() -> void:
	if not ep_on or ep_loot_pos == Vector2.INF:
		return
	var grow := clampf(ep_t / 0.6, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(anim_clock * 4.0)
	var at := ep_loot_pos
	for layer in [[34.0, 0.10], [18.0, 0.20], [6.0, 0.55]]:
		var hw: float = float(layer[0]) * (0.9 + 0.1 * pulse)
		var top := 420.0 * grow
		draw_polygon(PackedVector2Array([at + Vector2(-hw, 6), at + Vector2(hw, 6), at + Vector2(hw * 0.6, -top), at + Vector2(-hw * 0.6, -top)]),
			PackedColorArray([Color(ep_loot_color, layer[1]), Color(ep_loot_color, layer[1]), Color(ep_loot_color, 0.0), Color(ep_loot_color, 0.0)]))
	draw_circle(at, 30.0 + 4.0 * pulse, Color(ep_loot_color, 0.22))
	if pickup_art.has("chest"):
		_draw_pickup("chest", at, 56.0)
	else:
		draw_rect(Rect2(at + Vector2(-16, -12), Vector2(32, 24)), Color("#8a5a1f"))
		draw_rect(Rect2(at + Vector2(-16, -12), Vector2(32, 24)), GOLD, false, 2.0)


func step(dt: float) -> void:
	anim_clock += dt
	anim_ovr_t = maxf(0.0, anim_ovr_t - dt)
	if over and not won:
		death_t += dt
	if over:
		_update_effects(dt)
		queue_redraw()
		return
	time += dt
	if boss_deadline > 0.0 and time >= boss_deadline and not over:     # 大 Boss 限时：超时寨主逃遁，判负
		timeout_fail = true
		over = true
		won = false
		add_fx("text", player_pos + Vector2(0, -90), 2.0, {"text": _timeout_text(), "size": 34, "color": VERMILION})
		player_died.emit()
		return
	if not dugu_gate_open() and time >= dugu_gate_time():     # 九变破劫兜底：没斩到末名小 Boss 也不会被永久锁住
		open_dugu_gate()
	tick_shake(dt)
	_update_player(dt)
	_tick_spear(dt)
	_tick_bagua(dt)
	_tick_tongren(dt)
	_tick_qiyu(dt)
	_tick_yanmen(dt)
	_tick_huashan(dt)
	if u_any:
		_u_tick(dt)
	if dojo_mode:
		_tick_dojo(dt)
	_spawn(dt)
	_update_props(dt)
	_rebuild_grid()
	if map_nav != null:
		map_nav.update(player_pos, dt)
	_update_enemies(dt)
	for s: SkillBase in skills.values():
		s.tick(dt)
	_update_projectiles(dt)
	_update_zones(dt)
	_update_hzones(dt)
	_update_gems(dt)
	_update_pills(dt)
	_update_absorb(dt)
	_update_chests()
	_compact_enemies()
	_update_effects(dt)
	_hs_clamp()
	queue_redraw()


## 随身药葫芦（Q 键 / 触屏葫芦键）：消耗 1 口，按装填药酒生效，冷却 12 秒
func use_gourd() -> bool:
	if over or gourd_charges <= 0 or gourd_cd > 0.0:
		return false
	gourd_charges -= 1
	gourd_cd = Alchemy.gourd_cd()
	var bd := Alchemy.brew_def(gourd_brew)
	var col := Color(str(bd.get("color", "#6fe090")))
	var nm := str(bd.get("name", "回春玉露"))
	var detail := ""
	match gourd_brew:
		"qiongjiang":
			var gn := st("max_neili") * 0.65
			add_neili(gn)
			gourd_emp_t = 5.0
			detail = "+%d内" % int(roundf(gn))
		"jinzhong":
			var gs := st("max_hp") * 0.25
			shield = maxf(shield, gs)
			gourd_guard_t = 6.0
			detail = "+%d盾" % int(roundf(gs))
		"liejiu":
			gourd_fury_t = 8.0
			recalc()
			detail = "狂暴8秒"
		_:
			var mhp := st("max_hp")
			var gh := mhp * 0.20 * heal_mult()
			heal_player(gh, false)
			gourd_hot_t = 3.0
			gourd_hot_rate = (mhp * 0.08) / 3.0
			detail = "+%d血" % int(roundf(gh))
	Sfx.play("pickup_heal")
	add_fx("ring", player_pos, 0.50, {"r0": 12.0, "r1": 96.0, "color": Color(col, 0.90)})
	add_fx("ring", player_pos, 0.35, {"r0": 6.0, "r1": 54.0, "color": Color("#fff4cc", 0.85)})
	for k in 6:
		var ang := TAU * float(k) / 6.0 + 0.3
		var off := Vector2(cos(ang) * 28.0, sin(ang) * 18.0 - 12.0)
		add_fx("ring", player_pos + off, 0.42, {"r0": 3.0, "r1": 14.0, "color": Color(col, 0.85)})
	add_fx("text", player_pos + Vector2(0, -68), 1.25, {"text": "%s %s！" % [nm, detail], "size": 25, "color": col})
	shake = maxf(shake, 3.5)
	return true


## 普通震屏（招式 / 挨打 / 场地机关）：所有来源共用一个冷却，连发时屏幕不会一直抖。返回这一下有没有震。
## 大事件（真气爆发 / 剑破天下 / 破罡破盾 / 通关 / Boss 转阶段 / 剧情演出）不走这里，直接写 shake。
func add_shake(strength: float) -> bool:
	if _shake_cd > 0.001 and strength < _shake_last * SHAKE_BREAK_IN:
		return false
	shake = maxf(shake, strength)
	_shake_last = strength
	_shake_cd += maxf(SHAKE_CD_MIN, strength / SHAKE_DECAY / SHAKE_DUTY)      # 插队时把间隔累加上去，总的震动时间照样有上限
	return true


func tick_shake(dt: float) -> void:
	shake = maxf(0.0, shake - SHAKE_DECAY * dt)
	_shake_cd = maxf(0.0, _shake_cd - dt)


func trigger_hitstop(dur: float) -> void:
	if DisplayServer.get_name() == "headless" or not Settings.hitstop_enabled():
		return
	hitstop_t = maxf(hitstop_t, dur)


# =====================================================================
# 连斩「拼刀」：档位增益 / 敌人狂暴 / 大招充能 / 挨打扣连斩 / 断连（数值全在 data 的 tuning.streak）
# =====================================================================

func streak_cfg() -> Dictionary:
	return Data.tuning["streak"]


func streak_tier_count() -> int:
	return (streak_cfg()["tiers"] as Array).size()


## 第 tier 档（1 起）的某项数值；0 档（没到第一档）一律为 0
func streak_val(tier: int, key: String) -> float:
	if tier <= 0:
		return 0.0
	return float(((streak_cfg()["tiers"] as Array)[mini(tier, streak_tier_count()) - 1] as Dictionary)[key])


func streak_title(tier: int) -> String:
	if tier <= 0:
		return ""
	return str(((streak_cfg()["tiers"] as Array)[mini(tier, streak_tier_count()) - 1] as Dictionary)["title"])


func streak_color(tier: int) -> Color:
	if tier <= 0:
		return Color("#dfd4ba")
	return Color(str(((streak_cfg()["tiers"] as Array)[mini(tier, streak_tier_count()) - 1] as Dictionary)["color"]))


## 第 tier 档的连斩门槛 = 基础门槛 × 怪物数量倍率
func streak_need(tier: int) -> int:
	return roundi(streak_val(tier, "kills") * float(difficulty["count"]))


func streak_tier_for(n: int) -> int:
	var t := 0
	for i in range(1, streak_tier_count() + 1):
		if n >= streak_need(i):
			t = i
	return t


## 当前档位下，多久没有击杀就断连
func streak_window() -> float:
	return streak_val(kill_streak_tier, "window") if kill_streak_tier > 0 else float(streak_cfg()["window"])


func kill_streak_speed_bonus() -> float:
	return streak_val(kill_streak_tier, "speed")


func kill_streak_pickup_bonus() -> float:
	return streak_val(kill_streak_tier, "pickup")


## 连击率 / 暴击率 / 暴击伤害 / 冷却速度的连斩加成（绝对值，加在各自的上限和曲线收益之后）
func streak_stat_bonus() -> float:
	return streak_val(kill_streak_tier, "stat")


## 实际拾取范围（含连斩加成）
func pickup_range() -> float:
	return st("pickup_range") * (1.0 + kill_streak_pickup_bonus())


## 敌人当前按哪一档狂暴（0 = 不狂暴）：现在的档位和断连后的余怒取高的
func streak_frenzy_tier() -> int:
	var t := kill_streak_tier if streak_val(kill_streak_tier, "enemy_speed") > 0.0 else 0
	if streak_linger_t > 0.0:
		t = maxi(t, streak_linger_tier)
	return t


## 敌人狂暴数值：enemy_speed / enemy_dmg / enemy_spawn / enemy_taken
func streak_frenzy(key: String) -> float:
	return streak_val(streak_frenzy_tier(), key)


## 当前档位充一个大招要多少击杀（× 怪物数量倍率）；0 = 不在充能模式
func streak_charge_need() -> int:
	return roundi(streak_val(kill_streak_tier, "charge_kills") * float(difficulty["count"]))


func _note_kill_streak(e: Enemy) -> void:
	var charging := streak_charge_need() > 0          # 只有「进了充能档之后的击杀」才算进度
	kill_streak += 1
	if kill_streak > max_kill_streak:
		max_kill_streak = kill_streak
	var new_tier := streak_tier_for(kill_streak)
	if new_tier > kill_streak_tier:
		kill_streak_tier = new_tier
		_streak_tier_up(new_tier)
	kill_streak_t = streak_window()
	if charging:
		streak_charge = mini(streak_charge + 1, streak_charge_need())
		_streak_try_charge()
	if (e.is_boss or e.is_elite) and effects.size() < MAX_EFFECTS - 8:
		for k in 5:
			var ang := rng.randf() * TAU
			var dist := rng.randf_range(10.0, 34.0)
			add_fx("splat", e.pos + Vector2.from_angle(ang) * dist, 0.38, {"r": rng.randf_range(5.0, 11.0), "color": Color(0.08, 0.07, 0.07, 0.85)})


func _tick_streak(dt: float) -> void:
	streak_linger_t = maxf(0.0, streak_linger_t - dt)
	if not streak_banner.is_empty():
		streak_banner["t"] = float(streak_banner["t"]) + dt
		if float(streak_banner["t"]) >= float(streak_banner["life"]):
			streak_banner = {}
	if kill_streak_t > 0.0:
		kill_streak_t = maxf(0.0, kill_streak_t - dt)
		if kill_streak_t <= 0.0:
			_streak_break()
	_streak_try_charge()                       # 进度已满、只是在等间隔或等大招空位时，到点补上


## 超时断连：连斩 / 增益 / 充能进度清零；已经充好的大招和提高后的持有上限保留；敌人狂暴再留一会儿
func _streak_break() -> void:
	var lost := kill_streak
	if streak_val(kill_streak_tier, "enemy_speed") > 0.0:
		streak_linger_tier = maxi(kill_streak_tier, streak_linger_tier if streak_linger_t > 0.0 else 0)
		streak_linger_t = float(streak_cfg()["linger"])
	kill_streak = 0
	kill_streak_t = 0.0
	kill_streak_tier = 0
	streak_charge = 0
	if lost >= streak_need(1):
		var sub := "%d 连斩" % lost
		if streak_linger_t > 0.0:
			sub += "　·　敌军余怒未消"
		_streak_notice("连斩中断", sub, Color("#b8ae98"), 1.6)
		Sfx.play("vuln_break", 0.03, -2.0)


## 挨打扣连斩。lost_hp = 这一下实际掉的血；boss_skill = 被 Boss 技能命中。
## 格挡 / 闪避 / 无敌 / 护盾吸收根本走不到这里；掉血太少（< 最大气血 2%）不扣
func _streak_hurt(lost_hp: float, boss_skill: bool) -> void:
	if kill_streak <= 0:
		return
	var cfg := streak_cfg()
	var max_hp := maxf(1.0, st("max_hp"))
	if lost_hp < max_hp * float(cfg["hurt_ignore_below"]):
		return
	var heavy := boss_skill or lost_hp >= max_hp * float(cfg["hurt_heavy_at"])
	var pct := float(cfg["hurt_heavy_pct" if heavy else "hurt_pct"])
	var least := float(cfg["hurt_min"])
	if (cfg["melee_schools"] as Array).has(school_id):     # 近战职业扣减减半（百分比和保底都减半）
		pct *= float(cfg["melee_mult"])
		least *= float(cfg["melee_mult"])
	var cut := mini(kill_streak, maxi(roundi(least), roundi(float(kill_streak) * pct)))
	kill_streak -= cut
	add_fx("text", player_pos + Vector2(0, -62), 0.9, {"text": "连斩 -%d" % cut, "size": 24, "color": Color("#ff9a6a")})
	var new_tier := streak_tier_for(kill_streak)
	var dropped := new_tier < kill_streak_tier
	kill_streak_tier = mini(kill_streak_tier, new_tier)    # 掉档：增益和敌人狂暴马上一起降
	if kill_streak <= 0:                                   # 扣光了：按中断处理（掉档在前，所以不留余怒）
		kill_streak_t = 0.0
		streak_charge = 0
		_streak_notice("连斩中断", "", Color("#b8ae98"), 1.3)
		return
	kill_streak_t = minf(kill_streak_t, streak_window())
	if dropped:
		_streak_notice("档位跌落", streak_title(new_tier) if new_tier > 0 else "增益尽失", Color("#ff9a6a"), 1.3)
		Sfx.play("vuln_break", 0.03, -2.0)


## 进档：大字 + 音效 + 短顿帧（高档再震屏）
func _streak_tier_up(tier: int) -> void:
	var frenzy := streak_val(tier, "enemy_speed") > 0.0
	var big := streak_val(tier, "stat") > 0.0              # 300 档起用大号演出
	var parts: Array[String] = []
	if frenzy:
		parts.append("敌军移速 / 伤害 / 刷新 +%d%%，敌军受伤 +%d%%"% [roundi(streak_val(tier, "enemy_speed") * 100.0), roundi(streak_val(tier, "enemy_taken") * 100.0)])
	if big:
		parts.append("连击 / 暴击 / 爆伤 / 冷却 +%d%%" % roundi(streak_val(tier, "stat") * 100.0))
	else:
		var sp := "移速 +%d%%" % roundi(streak_val(tier, "speed") * 100.0)
		if streak_val(tier, "pickup") > 0.0:
			sp += "　拾取范围 +%d%%" % roundi(streak_val(tier, "pickup") * 100.0)
		parts.append(sp)
	if streak_val(tier, "charge_kills") > 0.0:
		streak_cap_unlocked = true
		parts.append("大招充能开启")
	_streak_notice("%d 连斩 · %s" % [streak_need(tier), streak_title(tier)], "　|　".join(parts), streak_color(tier), 2.2 if big else 1.4, big)
	if frenzy:
		Sfx.play("boss_warn")
		Sfx.play("burst_break", 0.02, -1.0)
		shake = maxf(shake, 9.0)
		trigger_hitstop(0.09)
		add_fx("ring", player_pos, 0.7, {"r0": 30.0, "r1": 520.0, "color": streak_color(tier)})
	elif big:
		Sfx.play("burst_break")
		shake = maxf(shake, 5.0)
		trigger_hitstop(0.06)
		add_fx("ring", player_pos, 0.55, {"r0": 24.0, "r1": 320.0, "color": streak_color(tier)})
	else:
		Sfx.play("hit_crit", 0.06 * float(tier), -3.0)
		trigger_hitstop(0.025)


func _streak_notice(text: String, sub: String, color: Color, life: float, big: bool = false) -> void:
	streak_banner = {"text": text, "sub": sub, "color": color, "t": 0.0, "life": life, "big": big}


## 充能进度满、离上次充能够久、大招还没持满 → 得一个大招
func _streak_try_charge() -> void:
	var need := streak_charge_need()
	if need <= 0 or streak_charge < need:
		return
	if time - streak_charge_at < float(streak_cfg()["charge_gap"]) or burst_left() >= burst_cap():
		return
	burst_charged += 1
	streak_charge = 0
	streak_charge_at = time
	Sfx.play("level_up")
	add_fx("text", player_pos + Vector2(0, -80), 1.4, {"text": "大招充能 +1", "size": 28, "color": JADE})
	add_fx("ring", player_pos, 0.5, {"r0": 14.0, "r1": 120.0, "color": JADE})


func _update_player(dt: float) -> void:
	invuln = maxf(0.0, invuln - dt)
	player_slow_t = maxf(0.0, player_slow_t - dt)
	if gourd_cd > 0.0:
		gourd_cd = maxf(0.0, gourd_cd - dt)
	if gourd_hot_t > 0.0:
		gourd_hot_t = maxf(0.0, gourd_hot_t - dt)
		heal_player(gourd_hot_rate * heal_mult() * dt, false)
	if gourd_emp_t > 0.0:
		gourd_emp_t = maxf(0.0, gourd_emp_t - dt)
	if gourd_guard_t > 0.0:
		gourd_guard_t = maxf(0.0, gourd_guard_t - dt)
	if gourd_fury_t > 0.0:
		gourd_fury_t = maxf(0.0, gourd_fury_t - dt)
		if gourd_fury_t <= 0.0:
			recalc()
	_tick_streak(dt)
	if sword_ult_t > 0.0:
		sword_ult_t = maxf(0.0, sword_ult_t - dt)
	if qiyu_buff_t > 0.0:
		qiyu_buff_t = maxf(0.0, qiyu_buff_t - dt)
	if player_knock.length() > 8.0:
		player_pos += player_knock * dt
		player_knock *= maxf(0.0, 1.0 - 8.0 * dt)
	since_hit += dt
	stealth_t = maxf(0.0, stealth_t - dt)
	buff_t = maxf(0.0, buff_t - dt)
	tal_dr_t = maxf(0.0, tal_dr_t - dt)
	ys_t = maxf(0.0, ys_t - dt)
	tiebi_t = maxf(0.0, tiebi_t - dt)
	huima_t = maxf(0.0, huima_t - dt)
	yd_t = maxf(0.0, yd_t - dt)
	tbw_t = maxf(0.0, tbw_t - dt)
	hunbao_t = maxf(0.0, hunbao_t - dt)
	zhenbian_cd = maxf(0.0, zhenbian_cd - dt)
	tal_spd_t = maxf(0.0, tal_spd_t - dt)
	if school_id == "fist":                        # 蓄劲：盈境下自然蓄劲
		if fist_ult_t > 0.0:                      # 拳掌无敌：无敌，内力清零且不恢复
			fist_ult_t = maxf(0.0, fist_ult_t - dt)
			if fist_ult_t > 0.0:
				invuln = maxf(invuln, 0.1)
				neili = 0.0
			elif st("ji_fist") > 0.0:                 # 极·天人合一：结束时回复 40% 内力
				neili = st("max_neili") * 0.4
		fist_qi_crit_t = maxf(0.0, fist_qi_crit_t - dt)
		_fist_talent_tick(dt)
		if realm() == Realm.YING:
			fist_qi = minf(100.0, fist_qi + Data.T("fist_qi_ying") * dt * (1.0 + st("qi_gain") + (1.0 if st("ji_fist") > 0.0 else 0.0)))
	if school_id == "blade":
		_tick_true_blade(dt)
		soul_idle += dt
		if soul_idle > Data.T("blade_soul_delay"):
			soul = maxf(0.0, soul - Data.T("blade_soul_decay") * dt)

	# 轻功次数恢复
	var max_charges := int(qg.get("charges", 1))
	if dash_charges < max_charges:
		dash_recharge -= dt
		if dash_recharge <= 0.0:
			dash_charges += 1
			dash_recharge = float(qg["cd"]) * maxf(0.4, 1.0 - st("qg_cd_reduce"))

	var move := input_move
	if move.length() > 1.0:
		move = move.normalized()
	if move.length() > 0.1:
		facing = move.normalized()

	if input_dash and not dash_sealed() and dash_t <= 0.0 and dash_charges > 0 and neili >= float(qg["cost"]):
		_start_dash(move, max_charges)
	input_dash = false

	if dash_t > 0.0:
		dash_t -= dt
		player_pos += dash_dir * float(qg["dash_speed"]) * dt
		add_fx("trail", player_pos, 0.25, {"vfx": "trail_dash", "size": 80.0, "angle": facing.angle()})
		var pd := float(qg.get("path_dmg", 0.0))
		if pd > 0.0:
			for e in _query(player_pos, 36.0):
				if e.alive and not dash_hit.has(e.uid) and e.pos.distance_to(player_pos) < 36.0 + e.radius:
					dash_hit[e.uid] = true
					hit_enemy(e, pd, [], dash_dir * float(qg["path_knock"]), "qinggong")
		if dash_t <= 0.0:
			_end_dash()
	else:
		var spd_pct := st("speed_pct") + bagua_spd + kill_streak_speed_bonus() + 0.03 * float(tr_stacks) + (float(qg.get("buff_speed", 0.0)) if buff_t > 0.0 else 0.0) + (tal_spd_v if tal_spd_t > 0.0 else 0.0) + (0.3 if (fist_ult_t > 0.0 and st("t_jinshen") > 0.0) else 0.0) + (0.15 if st("ji_sword") > 0.0 and time < ji_haste_until else 0.0) + (0.3 if u_speed_t > 0.0 else 0.0)
		player_pos += move * st("move_speed") * (1.0 + spd_pct) * (0.55 if player_slow_t > 0.0 else 1.0) * (1.0 - bagua_slow) * dt
	if map_art != null and map_art.has_blockers:        # 残墙 / 石柱挡人（含冲刺、击退）
		player_pos = map_art.push_out(player_pos, PLAYER_RADIUS)
	if map_layout != null:                                  # 疆界：走不出地图
		player_pos = map_layout.clamp_inside(player_pos, PLAYER_RADIUS)

	# 内力 / 气血 / 护盾
	var max_n := st("max_neili")
	var regen := st("neili_regen") * (1.0 + (float(qg.get("buff_regen", 0.0)) if buff_t > 0.0 else 0.0))
	if nature() == "yang" and st("burst_yang") > 0.0:
		regen *= Data.T("yang_regen_mult")
	var rl := realm()
	realm_time[rl] += dt
	_burn_tick(dt)
	if move.length() < 0.1 and dash_t <= 0.0:
		still_t += dt
	else:
		still_t = 0.0
	if rl == Realm.XU:
		regen *= Data.T("xu_regen") * (1.0 + 0.25 * st("t_xuhui"))
	if meditating():
		regen *= Data.T("meditate_regen") + st("med_regen")
	if rl == Realm.YING:
		regen -= Data.T("ying_leak") * max_n      # 真气外放：盈境每秒外泄一点，防止囤着不用
	neili = clampf(neili + regen * dt, 0.0, max_n) if fist_ult_t <= 0.0 else 0.0     # 拳掌无敌期间不恢复内力
	var hr := (st("hp_regen") + (st("full_hp_regen") if neili >= max_n - 0.01 else 0.0)) * heal_mult()
	var cap_s := st("max_hp") * Data.T("heal_cap_true_blade_pct" if tb_t > 0.0 else "heal_cap_pct")
	heal_budget = minf(cap_s, heal_budget + cap_s * dt)
	heal_player(hr * dt, true)
	if since_hit > Data.T("shield_regen_delay") and shield < st("shield_max"):
		shield = minf(st("shield_max"), shield + st("shield_regen") * dt)

	# 真气爆发：消耗全部内力，消耗越多威力越大；每局只能爆发有限次数（见 burst_max）
	if input_ult and can_burst():
		_burst()
	input_ult = false
	atk_buff_t = maxf(0.0, atk_buff_t - dt)
	# 阳性内力（天赋）：内力满时生成护盾
	if nature() == "yang" and st("burst_yang") > 0.0 and neili >= max_n * 0.97 and since_hit > Data.T("shield_regen_delay"):
		shield = minf(Data.T("yang_shield_frac") * st("max_hp"), shield + Data.T("yang_shield_rate") * st("max_hp") * dt)


func _start_dash(move: Vector2, max_charges: int) -> void:
	Sfx.play("dash_qg")
	dash_count += 1
	neili -= float(qg["cost"])
	var cd_val := float(qg["cd"]) * maxf(0.4, 1.0 - st("qg_cd_reduce"))
	if cd_val > 0.0:
		dash_charges -= 1
		if dash_charges == max_charges - 1:
			dash_recharge = cd_val
	else:
		dash_charges = max_charges
		dash_recharge = 0.0
	var dir := move.normalized() if move.length() > 0.1 else facing
	dash_hit.clear()
	if qg.get("blink", false):
		var from := player_pos
		player_pos += dir * float(qg["blink_dist"])
		for i in 6:
			add_fx("trail", from.lerp(player_pos, i / 5.0), 0.3)
		invuln = maxf(invuln, 0.25)
		var ld := float(qg.get("land_dmg", 0.0))
		if ld > 0.0:
			var lr := float(qg["land_radius"])
			area_hit_raw(player_pos, lr, ld, [], "qinggong", 250.0)
			add_fx("ring", player_pos, 0.3, {"r0": 10.0, "r1": lr, "color": JADE, "vfx": "ring_qinggong"})
		_end_dash()
	else:
		dash_t = float(qg["dash_time"])
		dash_dir = dir
		invuln = maxf(invuln, dash_t + 0.08)
		if u_any and st("u_sword_1") > 0.0:
			u_crit_t = 3.0                                   # 白虹


func _end_dash() -> void:
	dash_end_t = time
	if st("ji_sword") > 0.0:
		ji_haste_until = time + 3.0
	if qg.has("stealth"):
		stealth_t = float(qg["stealth"])
		stealth_pos = player_pos
	if qg.has("buff_time"):
		buff_t = float(qg["buff_time"])


## 内力属性：由两个心法的阴阳决定（见 Data.yinyang_of）。不满两个心法时没有属性。
func nature() -> String:
	var ids: Array = xinfa.keys()
	if ids.size() < 2:
		return ""
	var yy := Data.yinyang_of(ids[0], ids[1])
	return {"harmony": "harmony", "double_yang": "yang", "double_yin": "yin"}.get(yy, "")


## 本局最多能爆发几次：基础 1 次；调和内力 + 天赋「调和归元」再 +1；另有 burst_extra（装备 / 其他来源）
func burst_max() -> int:
	var n := 1 + int(st("burst_extra")) + burst_bonus
	if school_id == "fist":                       # 武者：初始 2 次，局内每 10 级 +1 次
		n += 1 + int(level / 10) + (1 if st("ji_fist") > 0.0 else 0)
	if nature() == "harmony" and st("burst_harmony") > 0.0:
		n += 1
	return n


## 现在最多能持有几次：进过连斩充能档之后，上限至少提到 ult_cap（3）
func burst_cap() -> int:
	return maxi(burst_max(), int(streak_cfg()["ult_cap"])) if streak_cap_unlocked else burst_max()


## 本局自带次数还剩几次（不含连斩充能得来的）
func burst_base_left() -> int:
	if st("t_zhenbian") > 0.0 and dugu_true():             # 天赋「真·九变」：觉醒后真气爆发改为冷却型（每 30 秒一次）
		return 1 if zhenbian_cd <= 0.0 else 0
	return maxi(0, burst_max() - burst_used)


func burst_left() -> int:
	return mini(burst_base_left() + burst_charged, burst_cap())


## 所有「加内力」的来源都走这里（拳掌无敌期间一律无效）
func add_neili(n: float) -> void:
	if fist_ult_t > 0.0 or n <= 0.0:
		return
	neili = minf(st("max_neili"), neili + n)


func can_burst() -> bool:
	return fist_ult_t <= 0.0 and burst_left() > 0 and neili >= maxf(1.0, st("max_neili") * Data.T("burst_min_frac"))


## 真气爆发的威力系数（0~1）：当前内力占上限的比例
func burst_power() -> float:
	return clampf(neili / maxf(1.0, st("max_neili")), 0.0, 1.0)


## 真·无迹九变剑：觉醒、或按「真气爆发」时触发「剑破天下」（九连闪现）
func _trigger_sword_break(delay: float, mult: float) -> void:
	var s: SkillBase = skills.get("dugu")
	if s != null and s.has_method("start_sword_break"):
		s.call("start_sword_break", delay, mult)


var _ult_vfx_tex: Dictionary = {}


func _get_ult_vfx(key: String) -> Texture2D:
	if _ult_vfx_tex.has(key):
		return _ult_vfx_tex[key]
	var p := "res://assets/ui/ult_cutin/ult_vfx_%s.png" % key
	var tex: Texture2D = load(p) as Texture2D if ResourceLoader.exists(p) else null
	_ult_vfx_tex[key] = tex
	return tex


## 自悟奥义大招是否已解锁：九变觉醒（27层）或当前角色已通关任意关卡一次
func ult_unlocked() -> bool:
	if not Entitlements.ult_enabled():            # 正式版没有「奥义」：保留真气爆发（DLC 1 才升级成各职业奥义）
		return false
	return dugu_true() or not Save.cleared().is_empty()


func _burst() -> void:
	for sk_b: SkillBase in skills.values():
		sk_b.on_burst()
	var f := burst_power()
	Sfx.play("burst_ult")
	if burst_base_left() <= 0 and burst_charged > 0:      # 先用自带次数，用完了才扣连斩充能的
		burst_charged -= 1
	else:
		burst_used += 1
		if st("t_zhenbian") > 0.0 and dugu_true():
			zhenbian_cd = 30.0
			burst_used = maxi(0, burst_used - 1)
	ult_keep = neili * 0.5 if (school_id == "fist" and st("t_jinshen") > 0.0) else 0.0      # 无敌金身：只消耗一半内力（无敌结束后返还）
	neili = 0.0                                   # 消耗全部内力
	if dugu_true():
		ult_cutin_triggered.emit("dugu", "无迹九变 · 剑破天下！", "九变归一 · 闪现九连斩", Color("#ff3355"))
		add_fx("ult_vfx", player_pos, 0.95, {"key": "dugu", "r0": 90.0, "r1": 460.0, "spin": 0.9})
		_trigger_sword_break(0.15, 0.7 + 0.8 * f)
		return
	play_anim("ult", 0.5)
	var radius := lerpf(Data.T("burst_radius_min"), Data.T("burst_radius_max"), f)
	var dmg := Data.T("burst_damage") * (0.4 + 4.6 * f)
	var awakened_ult := ult_unlocked()
	if school_id == "fist":                       # 武者：真气爆发 = 6 秒（天赋可延长）「拳掌无敌」；自悟后升级为「混元归宗 · 震岳无极」
		fist_ult_t = Data.T("fist_ult_dur") + st("t_xushi") + (5.0 if st("ji_fist") > 0.0 else 0.0)
		ult_dmg = 0.0
		ult_kills = 0
		fist_ult_count += 1
		invuln = maxf(invuln, 1.2 if awakened_ult else 0.3)
		for p in projs:
			if p.hostile and p.pos.distance_to(player_pos) < radius * (1.35 if awakened_ult else 1.0):
				p.life = 0.0
		if awakened_ult:
			ult_cutin_triggered.emit("fist", "混元归宗 · 震岳无极！", "清屏太极震波 · 拳掌无敌六秒（天赋可延长）", Color("#4fe8c8"))
			add_fx("ult_vfx", player_pos, 0.90, {"key": "fist", "r0": 80.0, "r1": radius * 1.45, "spin": 1.0})
			area_hit_raw(player_pos, radius * 1.25, dmg * 0.9, ["范围"], "ult", 460.0, 1.2)
			add_fx("ring", player_pos, 0.55, {"r0": 18.0, "r1": radius * 1.25, "color": Color("#4fe8c8")})
		else:
			add_fx("text", player_pos + Vector2(0, -90), 1.6, {"text": "拳掌无敌！", "size": 34, "color": Color("#5fe8d0")})
	elif awakened_ult and school_id == "blade":   # 刀客自悟奥义：「霸刀破岳 · 血月斩天！」
		ult_cutin_triggered.emit("blade", "霸刀破岳 · 血月斩天！", "血月五连斩 · 流血双倍引爆", Color("#ff5a28"))
		add_fx("ult_vfx", player_pos, 0.90, {"key": "blade", "r0": 90.0, "r1": radius * 1.48, "spin": -1.2})
		invuln = maxf(invuln, 1.4)
		for k in 5:
			var ang := facing.angle() + (float(k) - 2.0) * 0.58
			add_fx("slash", player_pos, 0.36, {"angle": ang, "arc": 2.4, "r": radius * 1.15, "heavy": true, "color": Color("#ff4520")})
			add_fx("ray", player_pos - Vector2.from_angle(ang) * 140.0, 0.32, {"to": player_pos + Vector2.from_angle(ang) * (radius * 1.25), "width": 20.0, "color": Color("#ffd040")})
		area_hit_raw(player_pos, radius * 1.25, dmg * 1.15, ["近战", "范围"], "ult", 420.0, 1.0, false, true)
		for e in _query(player_pos, radius * 1.35):
			if e.alive and e.bleed_stacks > 0:
				var bpop := maxf(dmg * 0.45, e.bleed_dps * 3.0) * float(e.bleed_stacks) * 2.0
				e.bleed_stacks = 0
				e.bleed_t = 0.0
				hit_enemy(e, bpop, ["范围"], Vector2.ZERO, "bleed", true)
				add_fx("ring", e.pos, 0.32, {"r0": 8.0, "r1": 64.0, "color": Color("#ff3020")})
		soul = 100.0
		tb_t = maxf(tb_t, 6.0)
		for p in projs:
			if p.hostile and p.pos.distance_to(player_pos) < radius * 1.2:
				p.life = 0.0
	elif awakened_ult and school_id == "spear":   # 杨家将自悟奥义：「杨家忠烈 · 龙啸千军！」
		ult_cutin_triggered.emit("spear", "杨家忠烈 · 龙啸千军！", "七骑白马破阵 · 盘龙震晕", Color("#ffd866"))
		add_fx("ult_vfx", player_pos, 0.90, {"key": "spear", "r0": 90.0, "r1": radius * 1.50, "spin": 0.85})
		invuln = maxf(invuln, 1.5)
		var base_a := facing.angle()
		for k in 7:
			var ang := base_a + (float(k) - 3.0) * 0.28
			var to_p := player_pos + Vector2.from_angle(ang) * (radius * 1.35)
			add_fx("horse_dash", player_pos, 0.55, {"to": to_p, "color": Color("#eaf4ff")})
		area_hit_raw(player_pos, radius * 1.30, dmg * 1.1, ["贯穿", "范围"], "ult", 480.0, 2.0, false, true)
		for e in _query(player_pos, radius * 1.30):
			if e.alive:
				apply_vuln(e, 0.25, false)
		spear_qs = 100.0
		spear_gs = 100.0
		panlong_t = maxf(panlong_t, 5.0)
		add_fx("ring", player_pos, 0.55, {"r0": 24.0, "r1": radius * 1.30, "color": Color("#ffd866")})
		for p in projs:
			if p.hostile and p.pos.distance_to(player_pos) < radius * 1.3:
				p.life = 0.0
	elif awakened_ult and school_id == "sword":   # 常规剑侠自悟奥义：「青霜剑影 · 千锋齐啸！」
		ult_cutin_triggered.emit("sword", "青霜剑影 · 千锋齐啸！", "十八飞剑齐发 · 剑心通明", Color("#6eeeff"))
		add_fx("ult_vfx", player_pos, 0.85, {"key": "sword", "r0": 80.0, "r1": radius * 1.42, "spin": 1.1})
		invuln = maxf(invuln, 1.2)
		sword_ult_t = 4.0
		for k in 18:
			var ang := TAU * float(k) / 18.0 + 0.12
			add_fx("ray", player_pos, 0.34, {"to": player_pos + Vector2.from_angle(ang) * (radius * 1.25), "width": 10.0, "color": Color("#6eeeff") if k % 2 == 0 else Color("#e8fbff")})
		area_hit_raw(player_pos, radius * 1.20, dmg * 1.05, ["远程", "范围"], "ult", 360.0, 1.0, false, false)
		for e in _query(player_pos, radius * 1.20):
			if e.alive:
				apply_vuln(e, 0.18, false)
		for p in projs:
			if p.hostile and p.pos.distance_to(player_pos) < radius * 1.2:
				p.life = 0.0
	else:
		area_hit_raw(player_pos, radius, dmg, [], "ult", 300.0 + 500.0 * f, 1.5 if f >= 0.5 else 0.0)
		for p in projs:
			if p.hostile and p.pos.distance_to(player_pos) < radius:
				p.life = 0.0
		if f >= 0.3:
			invuln = maxf(invuln, 0.8)
	# 阴性内力（天赋）：额外回血 + 攻速提升
	if nature() == "yin" and st("burst_yin") > 0.0:
		var heal := st("max_hp") * Data.T("burst_yin_heal") * f
		hp = minf(st("max_hp"), hp + heal)
		atk_buff_t = Data.T("burst_yin_time")
		add_fx("text", player_pos + Vector2(0, -50), 1.2, {"text": "阴柔回春 +%d" % int(heal), "size": 22, "color": JADE})
	add_fx("ring", player_pos, 0.45, {"r0": 20.0, "r1": radius, "color": JADE, "vfx": "burst_ult"})
	add_fx("text", player_pos + Vector2(0, -70), 1.0, {"text": "真气爆发 %d%%" % int(f * 100.0), "size": 26, "color": GOLD})
	shake = 6.0 + 8.0 * f


func add_shield(v: float) -> void:
	shield = minf(maxf(st("shield_max"), 30.0), shield + v)


# =====================================================================
# 刷怪
# =====================================================================

## 难度调节：怪物数量 / 血量 / 移动速度，各 100% ~ 300%（传入的是倍率 1.0 ~ 3.0，越界会被夹住）
func set_difficulty(d: Dictionary) -> void:
	difficulty = {
		"count": clampf(float(d.get("count", 1.0)), 1.0, 3.0),
		"hp": clampf(float(d.get("hp", 1.0)), 1.0, 3.0),
		"speed": clampf(float(d.get("speed", 1.0)), 1.0, 3.0),
	}
	reward_comp = (float(difficulty["count"]) + float(difficulty["hp"]) + float(difficulty["speed"])) / 3.0
	# 怪多了，同屏上限也跟着放宽一些（最多 +50%），否则 300% 的数量会被上限卡住
	max_enemies = int(Data.T("max_enemies") * lerpf(1.0, 1.5, (float(difficulty["count"]) - 1.0) / 2.0))


func _spawn(dt: float) -> void:
	if dojo_mode:
		return
	# 刷怪速度：开局很慢，随时间按曲线提高，到大 Boss 现身时达到 spawn_peak；同屏总数另有上限（max_enemies）
	var span := maxf(60.0, float(_timeline()["final"]["t"]))
	var prog := clampf(time / span, 0.0, 1.3)
	var rate := (Data.T("spawn_base") + (Data.T("spawn_peak") - Data.T("spawn_base")) * pow(prog, Data.T("spawn_pow"))) * float(difficulty["count"])
	if boss_spawned:
		rate = rate * 0.60 if ym_phase2 else 0.0   # 大 Boss 现身后不再刷小怪（雁门关二阶段全军合围除外）
	elif _boss_alive():
		rate *= 0.5
	rate *= 1.0 + streak_frenzy("enemy_spawn")      # 连斩狂暴：刷新更快
	spawn_acc += rate * dt
	while spawn_acc >= 1.0:
		spawn_acc -= 1.0
		if enemies.size() < max_enemies:
			_spawn_enemy(_pick_type(), _ring_pos())
	# 合围：定时在四周刷出一圈敌人
	if time >= next_burst and not boss_spawned:
		next_burst += Data.T("burst_interval")
		var ring_n := int(round(24.0 * float(difficulty["count"])))
		for i in ring_n:
			if enemies.size() < max_enemies:
				_spawn_enemy(_ring_type(), player_pos + Vector2.from_angle(TAU * i / float(ring_n)) * SPAWN_DIST)
	if time >= next_elite and not boss_spawned:
		next_elite += Data.T("elite_interval")
		for i in 1 + int(time / 420.0):          # 越到后面精英越多：每 7 分钟多一只
			_spawn_elite()
	if time >= next_wave and not boss_spawned:                       # 怪潮：从一个方向压过来的一大群
		next_wave += Data.T("wave_interval")
		_spawn_wave()
	if time >= 2.0 and not _story_done.has("entry"):
		_story_done["entry"] = true
		var eline := Story.map_entry_line(school_id, map_id)
		if eline != "":
			banter_emitted.emit(str(Data.schools.get(school_id, {}).get("name", "少侠")), eline, "res://assets/char_select/%s.png" % school_id, Color("#f7eed8"))
	if hp > 0.0 and hp < st("max_hp") * 0.25 and not _story_done.has("low_hp"):
		_story_done["low_hp"] = true
		banter_emitted.emit(str(Data.schools.get(school_id, {}).get("name", "少侠")), Story.low_hp_line(school_id), "res://assets/char_select/%s.png" % school_id, Color("#ff9a6a"))
	var tl := _timeline()
	var minis: Array = tl["minis"]
	if mini_idx < minis.size() and time >= float(minis[mini_idx]["t"]) and not boss_spawned:
		_spawn_boss(str(minis[mini_idx]["id"]), false)
		mini_idx += 1
	var fin: Dictionary = tl["final"]
	if map_id == "black_wind" and not smith_rescue_triggered and not boss_spawned and time >= float(fin["t"]) - 4.0 and not Save.is_smith_rescued():
		smith_rescue_triggered = true
		story_event.emit("rescue_smith")
	if not boss_spawned and time >= float(fin["t"]):
		boss_spawned = true
		_clear_for_final()
		_spawn_boss(str(fin["id"]), true)
		_bagua_finale()


## 当前地图的时间轴（小 Boss 时间 / 大 Boss 现身时间与限时 / 血量倍数）
func _timeline() -> Dictionary:
	return Data.maps[map_id]["timeline"]


## 大 Boss 现身：场上所有还没击杀的小 Boss 和小怪立刻消失（不掉经验 / 装备）；没击杀的小 Boss 也不计入击杀
func _clear_for_final() -> void:
	for e in enemies:
		if e.alive and not e.is_prop:
			e.alive = false
	var keep: Array[Enemy] = []
	for b in bosses:
		if not b.alive and b.hp <= 0.0:
			keep.append(b)          # 已击杀的小 Boss 保留（统计用）
	bosses = keep
	projs = projs.filter(func(p): return not p.hostile)
	zones.clear()
	hzones.clear()
	add_fx("text", player_pos + Vector2(0, -130), 2.2, {"text": "大敌当前，杂兵尽退！", "size": 30, "color": VERMILION})


func _boss_alive() -> bool:
	for b in bosses:
		if b.alive:
			return true
	return false


func _ring_pos() -> Vector2:
	if map_layout != null and map_layout.gate_ratio > 0.0 and rng.randf() < map_layout.gate_ratio:      # 从出入口进场
		var g := map_layout.pick_gate(player_pos, 520.0, SPAWN_DIST + 500.0, rng)
		if g != Vector2.INF:
			return g
	return player_pos + Vector2.from_angle(rng.randf() * TAU) * (SPAWN_DIST + rng.randf() * 60.0)


## 这张地图有自己的怪物时间表（赤焰巅 = 五大派弟子、海棠屿 = 岛上的人）就只刷自己的怪；黑风寨用原来的山贼 / 铁甲 / 刀客
func _map_has_table() -> bool:
	return not (Data.maps[map_id].get("spawn_table", []) as Array).is_empty()


## 合围圈的怪：黑风寨 = 山贼；其它地图 = 当前阶段的本图杂兵
func _ring_type() -> String:
	return _pick_type() if _map_has_table() else "bandit"


## 精英的底子：黑风寨 = 铁甲喽啰 / 刀客；其它地图 = 本图杂兵放大一圈（金圈）
func _elite_type() -> String:
	if _map_has_table():
		return _pick_type()
	return "soldier" if rng.randf() < 0.6 else "blade"


func _pick_type() -> String:
	var tbl: Array = Data.maps[map_id].get("spawn_table", [])
	if not tbl.is_empty():                                # 按门派时间表刷怪：当前阶段的权重 1，已过的阶段留一点（0.3）
		var tot := 0.0
		var ws: Array[float] = []
		for row in tbl:
			var wt := 0.0
			if time >= float(row["t0"]):
				wt = 1.0 if time < float(row["t1"]) else 0.25
			ws.append(wt)
			tot += wt
		var rr := rng.randf() * tot
		for i in tbl.size():
			rr -= ws[i]
			if rr < 0.0:
				return str(tbl[i]["id"])
		return str(tbl[0]["id"])
	var w_blade := clampf((time - 30.0) / 180.0, 0.0, 0.8)
	var w_soldier := clampf((time - 90.0) / 240.0, 0.0, 0.7)
	var w_archer := clampf((time - 140.0) / 220.0, 0.0, 0.45)      # 弓手：保持距离放冷箭（有红线预警）
	var w_charger := clampf((time - 220.0) / 260.0, 0.0, 0.35)     # 蛮兵：预警后直线冲锋
	var r := rng.randf() * (1.0 + w_blade + w_soldier + w_archer + w_charger)
	if r < 1.0:
		return "bandit"
	r -= 1.0
	if r < w_blade:
		return "blade"
	r -= w_blade
	if r < w_soldier:
		return "soldier"
	r -= w_soldier
	if r < w_archer:
		return "archer"
	return "charger"


## 杂兵 / 精英的血量随时间的增幅：1 + 时间 / hp_scale_t；地图时间轴里有自己的 hp_scale_t 就用它
## （赤焰巅 111.43：13 分钟时 ×8；其它地图用全局 hp_scale_t = 200）。大小 Boss 不随时间缩放
func _hp_time_scale() -> float:
	var tl := _timeline()
	return 1.0 + time / float(tl.get("hp_scale_t", Data.T("hp_scale_t")))


func _spawn_enemy(type: String, at: Vector2) -> Enemy:
	var def: Dictionary = Data.enemies[type]
	var e := Enemy.new()
	e.uid = next_uid
	next_uid += 1
	e.born = time
	e.type_id = type
	e.pos = map_layout.spawn_point(at, player_pos) if map_layout != null else at
	e.max_hp = float(def["hp"]) * _hp_time_scale() * float(difficulty["hp"]) * Data.T("enemy_hp_mult")
	e.hp = e.max_hp
	e.speed = float(def["speed"]) * (1.0 + minf(time / 900.0, 0.3)) * rng.randf_range(0.9, 1.1) * float(difficulty["speed"]) * Data.T("enemy_speed_mult")
	e.damage = float(def["damage"]) * (1.0 + time / Data.T("dmg_scale_t"))
	e.radius = float(def["radius"])
	e.exp_value = int(def["exp"])
	e.color = Color(str(def["color"]))
	e.behavior = str(def.get("behavior", ""))
	e.mskill = str(def.get("mskill", ""))
	e.skill_gap = rng.randf_range(0.5, 2.0)
	e.touch_slow = float(def.get("touch_slow", 0.0))
	e.defense = float(def.get("defense", 0.0))
	e.art_key = str(def.get("art", ""))
	if def.has("tint"):
		e.tint = Color(str(def["tint"]))
	if bool(def.get("prop", false)):      # 场景物件：固定血量，不随时间 / 难度变强，不动
		e.is_prop = true
		e.max_hp = float(def["hp"])
		e.hp = e.max_hp
		e.speed = 0.0
		e.damage = 0.0
	enemies.append(e)
	return e


## 怪潮：从随机一个方向压过来的一大群（数量随难度 / 时间增加），提前飘字预警
func _spawn_wave() -> void:
	if _boss_alive():
		return
	var a := rng.randf() * TAU
	var n := int(round(Data.T("wave_size") * float(difficulty["count"]) * (1.0 + time / 480.0)))
	for i in n:
		if enemies.size() >= max_enemies:
			break
		var dir := Vector2.from_angle(a + rng.randf_range(-0.55, 0.55))
		var e := _spawn_enemy(_pick_type(), player_pos + dir * (SPAWN_DIST + rng.randf() * 140.0))
		e.speed *= 1.15
	add_fx("text", player_pos + Vector2.from_angle(a) * 230.0, 2.0, {"text": "怪潮来袭！", "size": 34, "color": VERMILION})
	Sfx.play("boss_warn")


func _spawn_elite() -> void:
	var e := _spawn_enemy(_elite_type(), _ring_pos())
	e.is_elite = true
	e.max_hp *= Data.T("elite_hp")
	e.hp = e.max_hp
	e.radius *= Data.T("elite_radius")
	e.speed *= Data.T("elite_speed")
	e.damage *= Data.T("elite_dmg")
	e.exp_value = int(Data.T("elite_exp"))
	add_fx("text", player_pos + Vector2(0, -80), 1.6, {"text": "精英现身！", "size": 26, "color": GOLD})


func _spawn_boss(id: String, final: bool) -> void:
	var def: Dictionary = Data.enemies[id]
	var e := _spawn_enemy(id, _ring_pos())
	e.is_boss = true
	e.is_final = final
	e.boss_name = str(def["name"])
	var hpm: Dictionary = _timeline().get("hp_mult", {})
	e.max_hp = float(def["hp"]) * float(hpm.get("final" if final else "mini", 1.0)) * float(difficulty["hp"]) * Data.T("final_hp_mult" if final else "mini_hp_mult")   # Boss 不随时间缩放血量，保持固定的战斗时长（难度倍率照样生效）
	e.hp = e.max_hp
	e.speed = float(def["speed"]) * float(difficulty["speed"]) * Data.T("enemy_speed_mult")
	e.damage = float(def["damage"])
	e.boss_bolts = int(def["bolts"])
	e.skills = (def.get("skills", []) as Array).duplicate()
	e.skills2 = (def.get("skills2", []) as Array).duplicate()
	e.phase_hp = float(def.get("phase_hp", 0.0))
	e.phase2_def = (def.get("phase2", {}) as Dictionary).duplicate()
	e.skill_gap = 2.0
	e.guard_max = e.max_hp * Data.T("boss_guard_pct")
	e.guard = e.guard_max
	bosses.append(e)
	if final:
		boss_deadline = time + float((_timeline()["final"] as Dictionary)["limit"])
	Sfx.play("boss_warn")
	var b_portrait := "res://assets/maps/%s/portrait_%s.png" % [map_id, id]
	if not final:
		add_fx("text", player_pos + Vector2(0, -80), 1.8, {"text": "%s 现身！" % e.boss_name, "size": 26, "color": VERMILION})
		var mb := Story.mini_boss_banter(school_id, id)
		if mb != "":
			banter_emitted.emit(e.boss_name.split("·")[-1], mb, b_portrait, Color("#ffd88a"))
	else:
		invuln = maxf(invuln, 1.5)
		var ex := Story.final_boss_exchange(school_id, map_id, skills.has("dugu") and shi_total() >= shi_th(3))
		var b_quote := str(ex[0]) if ex.size() >= 1 else "来得好！"
		var map_nm := str(Data.maps.get(map_id, {}).get("name", "决战"))
		boss_intro_triggered.emit(e.boss_name.split("·")[-1], "%s · 守关首领" % map_nm, b_portrait, b_quote)
		if ex.size() >= 2:
			banter_emitted.emit(str(Data.schools.get(school_id, {}).get("name", "少侠")), str(ex[1]), "res://assets/char_select/%s.png" % school_id, Color("#fff2b8"))


# =====================================================================
# 空间查询
# =====================================================================

func _rebuild_grid() -> void:
	grid.clear()
	for e in enemies:
		if e.warded:
			continue                    # 「镇坛」护体的守卫不进索引：范围招式、弹体都碰不到它
		var k := _key(e.pos)
		if grid.has(k):
			var cell: Array[Enemy] = grid[k]
			cell.append(e)
		else:
			var cell2: Array[Enemy] = [e]
			grid[k] = cell2


func _key(p: Vector2) -> int:
	return int(floorf(p.x / CELL)) * 100003 + int(floorf(p.y / CELL))


func _query(center: Vector2, r: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var rr := r + 66.0  # 留出最大敌人半径（Boss/精英）的余量
	var x0 := int(floorf((center.x - rr) / CELL))
	var x1 := int(floorf((center.x + rr) / CELL))
	var y0 := int(floorf((center.y - rr) / CELL))
	var y1 := int(floorf((center.y + rr) / CELL))
	for cx in range(x0, x1 + 1):
		for cy in range(y0, y1 + 1):
			var k := cx * 100003 + cy
			if grid.has(k):
				out.append_array(grid[k])
	return out


## 自动瞄准：Boss / 精英在射程内时优先（有效距离 ×0.35），否则打最近的
func _target_weight(e: Enemy) -> float:
	if e.is_boss:
		return 0.12
	if e.is_elite:
		return 0.4
	return 1.0


func nearest_enemy(max_dist: float) -> Enemy:
	var best: Enemy = null
	var lim := max_dist * max_dist
	var bd := INF
	for e in enemies:
		if not e.alive or e.is_prop or e.warded:
			continue
		var d2 := player_pos.distance_squared_to(e.pos)
		if d2 >= lim:
			continue
		var score := d2 * _target_weight(e)
		if score < bd:
			bd = score
			best = e
	return best


## 最近的 n 个敌人（按距离升序）
func nearest_n(max_dist: float, n: int) -> Array[Enemy]:
	var best: Array[Enemy] = []
	var dists: Array[float] = []
	var lim := max_dist * max_dist
	for e in enemies:
		if not e.alive or e.is_prop or e.warded:
			continue
		var d2 := player_pos.distance_squared_to(e.pos)
		if d2 >= lim:
			continue
		d2 *= _target_weight(e)
		if best.size() < n or d2 < dists[best.size() - 1]:
			var i := best.size()
			while i > 0 and dists[i - 1] > d2:
				i -= 1
			best.insert(i, e)
			dists.insert(i, d2)
			if best.size() > n:
				best.pop_back()
				dists.pop_back()
	return best


func any_enemy_within(center: Vector2, r: float) -> bool:
	for e in _query(center, r):
		if e.alive and not e.is_prop and e.pos.distance_to(center) < r + e.radius:
			return true
	return false


# =====================================================================
# 敌人
# =====================================================================

func _update_enemies(dt: float) -> void:
	var frenzy_dmg := 1.0 + streak_frenzy("enemy_dmg")      # 连斩狂暴
	var frenzy_spd := 1.0 + streak_frenzy("enemy_speed")
	for e in enemies:
		if not e.alive:
			continue
		e.flash = maxf(0.0, e.flash - dt)
		if e.is_prop:
			continue
		e.frenzy_atk = frenzy_dmg
		e.slow_t = maxf(0.0, e.slow_t - dt)
		e.gate_t = maxf(0.0, e.gate_t - dt)
		e.weak_fx = maxf(0.0, e.weak_fx - dt)
		e.vuln_t = maxf(0.0, e.vuln_t - dt)
		e.def_down_t = maxf(0.0, e.def_down_t - dt)
		e.atk_down_t = maxf(0.0, e.atk_down_t - dt)
		if e.poison_t > 0.0:
			e.poison_t -= dt
			e.poison_acc += dt
			if e.poison_acc >= 0.5:
				var pd := e.poison_dps * e.poison_acc * (1.0 + streak_frenzy("enemy_taken"))
				e.poison_acc = 0.0
				e.hp -= _cap_take(e, pd)
				e.flash = 0.05
				skill_dmg["jinshe"] = float(skill_dmg.get("jinshe", 0.0)) + pd
				if effects.size() < MAX_EFFECTS / 2:
					add_fx("text", e.pos + Vector2(rng.randf_range(-8, 8), -e.radius), 0.7, {"text": str(int(pd)), "size": 17, "color": Color("#9be05a")})
				if e.hp <= 0.0:
					_kill(e)
					continue
			if e.poison_t <= 0.0:
				e.poison_dps = 0.0
		if e.bleed_t > 0.0:                            # 撕裂（刀客）：每 0.5 秒结算一次流血
			e.bleed_t -= dt
			e.bleed_acc += dt
			if e.bleed_acc >= 0.5:
				var bdm := e.bleed_dps * e.bleed_acc * (1.0 + streak_frenzy("enemy_taken"))
				e.bleed_acc = 0.0
				e.hp -= _cap_take(e, bdm)
				e.flash = 0.05
				skill_dmg["bleed"] = float(skill_dmg.get("bleed", 0.0)) + bdm
				if effects.size() < MAX_EFFECTS / 2:
					add_fx("text", e.pos + Vector2(rng.randf_range(-8, 8), -e.radius), 0.7, {"text": str(int(bdm)), "size": 17, "color": Color("#d84a3a")})
				if e.hp <= 0.0:
					_kill(e)
					continue
			if e.bleed_t <= 0.0:
				e.bleed_dps = 0.0
				e.bleed_stacks = 0
		if e.burn_t > 0.0:
			e.burn_t -= dt
		if e.is_boss and not e.phase2 and not e.phase2_def.is_empty() and e.hp <= e.max_hp * float(e.phase2_def["hp"]):
			BossAI.enter_phase2(self, e)
		if e.is_boss:
			if e.weak_t > 0.0:
				e.weak_t = maxf(0.0, e.weak_t - dt)
			elif e.guard <= 0.0 and e.guard_regen > 0.0:
				e.guard_regen = maxf(0.0, e.guard_regen - dt)
		var to := player_pos - e.pos
		var d := to.length()
		if d > RELOCATE_DIST and not e.is_boss and not e.qiyu_guard:
			e.pos = _ring_pos() if map_layout == null else map_layout.spawn_point(_ring_pos(), player_pos)
			continue
		var dir := to / d if d > 0.001 else Vector2.ZERO
		if map_nav != null and d > 120.0 and d < 1800.0:            # 被墙 / 障碍挡住：沿流场绕过去
			e.nav_t -= dt
			if e.nav_t <= 0.0:
				e.nav_t = 0.2 + float(e.uid % 7) * 0.03
				e.nav_use = not map_nav.los_clear(e.pos, player_pos)
			if e.nav_use:
				var nd := map_nav.dir_from(e.pos)
				if nd != Vector2.ZERO:
					dir = nd
		if ym_taunt_t > 0.0 and not e.is_final and e.pos.distance_to(ym_taunt_pos) <= 320.0:
			var to_taunt := ym_taunt_pos - e.pos
			var td := to_taunt.length()
			if td > 18.0:
				dir = to_taunt / td
		var vel := Vector2.ZERO
		var walking := e.cast_id == ""           # 狂暴只加走路速度：招式里的冲刺距离要和红线预警一致
		var staggered := e.stagger_t > 0.0 and not e.is_boss
		if e.stagger_t > 0.0:
			e.stagger_t -= dt
		if e.stun > 0.0:
			e.stun -= dt
		elif e.qiyu_guard:
			vel = _qiyu_guard_move(e, dt, to.normalized()) * (e.slow_mult if e.slow_t > 0.0 else 1.0)
		elif e.is_boss:
			vel = _boss_ai(e, dt, dir)
		elif e.behavior != "":
			vel = BossAI.minion(self, e, dt, dir, d) * (e.slow_mult if e.slow_t > 0.0 else 1.0)
			vel += _separation(e) * 60.0
		else:
			var spd := e.speed * (e.slow_mult if e.slow_t > 0.0 else 1.0) * (e.gate_spd if e.gate_t > 0.0 else 1.0)
			if stealth_t > 0.0:
				# 轻功隐匿：敌人只会慢慢走向玩家消失的位置
				var tp := stealth_pos - e.pos
				vel = tp.normalized() * spd * 0.35 if tp.length() > 8.0 else Vector2.ZERO
			else:
				vel = dir * spd
			vel += _separation(e) * 90.0
		if walking and not e.is_boss:             # 连斩狂暴方案 B：Boss 不吃狂暴移速，只吃狂暴伤害与易伤
			vel *= frenzy_spd
		if staggered:                               # 受击硬直：这一瞬间站住不动（击退照常）
			vel = Vector2.ZERO
		e.pos += (vel + e.knock) * dt
		if map_art != null and map_art.has_blockers and d < 900.0:
			e.pos = map_art.push_out(e.pos, e.radius * 0.8)
		if map_layout != null and not e.is_prop:
			e.pos = map_layout.clamp_inside(e.pos, e.radius * 0.6)
		if e.qiyu_guard:                             # 守坛怪：走路、击退、被挤开都出不了坛周围
			e.pos = e.home + (e.pos - e.home).limit_length(float(qiyu_cfg()["guard_leash"]))
		e.knock *= maxf(0.0, 1.0 - 7.0 * dt)
		if e.melee_t > 0.0:
			e.melee_t -= dt
		if e.stun <= 0.0 and d < e.radius + PLAYER_RADIUS and invuln <= 0.0:
			if e.melee_t <= 0.0:
				e.melee_t = MELEE_ANIM
			if e.is_boss and not e.is_final:
				mini_hit_player = true
			_hurt(e.damage * e.atk_mul() * (e.gate_dmg if e.gate_t > 0.0 else 1.0), false, e.is_boss and BossAI.is_dashing(e))
			if e.touch_slow > 0.0:
				player_slow_t = maxf(player_slow_t, e.touch_slow)
				add_fx("ring", player_pos, 0.35, {"r0": 6.0, "r1": 20.0, "color": Color("#9ad8ff"), "vfx": "fx_minion_frost", "size": 64.0})


## 简易分离：只看自己所在格的少量邻居，避免敌人叠成一团。
func _separation(e: Enemy) -> Vector2:
	var k := _key(e.pos)
	if not grid.has(k):
		return Vector2.ZERO
	var push := Vector2.ZERO
	var cnt := 0
	var cell: Array[Enemy] = grid[k]
	for o in cell:
		if o == e or not o.alive:
			continue
		var delta := e.pos - o.pos
		var min_d := e.radius + o.radius
		var d2 := delta.length_squared()
		if d2 < min_d * min_d:
			if d2 < 0.01:
				push += Vector2.from_angle(rng.randf() * TAU)
			else:
				push += delta / sqrt(d2)
		cnt += 1
		if cnt >= 8:
			break
	return push


func _boss_ai(e: Enemy, dt: float, dir: Vector2) -> Vector2:
	return BossAI.think(self, e, dt, dir)


func _boss_radial(e: Enemy, n: int) -> void:
	Sfx.play("enemy_ranged")
	var offset := time * 0.7
	for i in n:
		var a := offset + TAU * i / n
		var p := Projectile.new()
		p.hostile = true
		p.kind = "bolt"
		p.pos = e.pos
		p.vel = Vector2.from_angle(a) * 240.0
		p.angle = a
		p.radius = 9.0
		p.damage = 14.0 * e.atk_mul()
		p.cuttable = true          # 杂兵的弓箭 / 剑气：无迹九变剑可以斩落
		p.pierce = 1
		p.life = 4.0
		projs.append(p)


## boss_skill：这一下是 Boss 的招式打中的（连斩扣得更多）
func _hurt(amount: float, true_dmg: bool = false, boss_skill: bool = false) -> void:
	if god:
		return
	var was_invuln := invuln > 0.0                 # 无敌期间挨到的（个别场地招式不看无敌帧）不扣连斩
	var dmg := amount
	if not true_dmg:
		# 闪避（游蛇巧步）与免伤（铁布衫）
		var dodge_p := minf(Data.T("dodge_abs_cap"), st("dodge_chance") + (0.4 if u_dodge_t > 0.0 else 0.0))
		if dodge_p > 0.0 and neili >= float(qg.get("dodge_cost", 0.0)) and rng.randf() < dodge_p:
			neili -= float(qg.get("dodge_cost", 0.0))
			invuln = 0.3
			add_fx("text", player_pos + Vector2(0, -24), 0.6, {"text": "闪", "size": 24, "color": JADE})
			return
		if rng.randf() < block_chance():
			invuln = 0.3
			if school_id != "spear":                      # 杨家将的格挡有自己的棍响（见 _on_block）
				Sfx.play("block_shield")
			add_fx("text", player_pos + Vector2(0, -24), 0.6, {"text": "挡", "size": 24, "color": JADE})
			_on_block()
			return
		if school_id == "spear":
			add_gs(5.0)                                                    # 被近身攻击命中也攒棍势
		dmg = amount * bagua_taken                                         # 休门减伤 30%、破阵再减 15%
		for s: SkillBase in skills.values():
			dmg = s.on_hurt(dmg)
		dmg = maxf(maxf(1.0, dmg * 0.25), dmg - st("armor"))
		if tal_dr_t > 0.0:
			dmg *= 1.0 - tal_dr_v
		if u_any and st("u_spear_5") > 0.0:                       # 镇军：伤害 -10%，气血 <30% 再 -20%
			dmg *= 0.9
			if hp < st("max_hp") * 0.3:
				dmg *= 0.8
		if gourd_guard_t > 0.0:                                   # 金钟护体饮：减伤 20%
			dmg *= 0.80
		if tb_t > 0.0 and st("t_bumie") > 0.0:                    # 不灭：真·霸刀期间受伤 −10%/级
			dmg *= 1.0 - 0.1 * st("t_bumie")
		if meditating():
			dmg *= 1.0 - minf(0.6, Data.T("meditate_reduce") + st("med_reduce"))
	since_hit = 0.0
	invuln = 0.5 if true_dmg else 0.6
	if u_any:
		if st("u_sword_5") > 0.0:
			u_dodge_t = 1.5                                   # 无影
		if st("u_fist_5") > 0.0 and u_guard_cd <= 0.0 and not true_dmg:
			u_guard_cd = 10.0                                 # 金钟自护
			shield = maxf(shield, st("max_hp") * 0.15)
			add_fx("ring", player_pos, 0.5, {"r0": 14.0, "r1": 90.0, "color": Color("#ffd866")})
			add_fx("text", player_pos + Vector2(0, -60), 1.0, {"text": "金钟自护", "size": 20, "color": Color("#ffd866")})
	if not true_dmg:
		if st("thorns") > 0.0:
			area_hit_raw(player_pos, 90.0, st("thorns"), [], "thorns", 150.0)
		if shield > 0.0 and nature() == "yang" and st("burst_yang") > 0.0:    # 阳性内力：护盾在时反弹所受伤害的 30%
			area_hit_raw(player_pos, 100.0, dmg * Data.T("yang_reflect"), [], "reflect", 180.0)
		if shield > 0.0:
			var absorbed := minf(shield, dmg)
			shield -= absorbed
			dmg -= absorbed
	if dmg <= 0.0:
		return
	_qiyu_on_hurt()                                # 参悟残碑时挨打：进度倒退
	if school_id == "blade":                       # 刀客：挨打更凶，每损失 1% 气血涨刀魂（单次有上限）
		add_soul(minf(Data.T("blade_soul_hp_cap"), Data.T("blade_soul_hp") * dmg / maxf(1.0, st("max_hp")) * 100.0))
	hp -= dmg
	if not was_invuln:
		_streak_hurt(dmg, boss_skill)
	add_shake(10.0 if true_dmg else 8.0)
	Sfx.play("player_hurt")
	add_fx("text", player_pos + Vector2(0, -24), 0.85 if true_dmg else 0.7, {
		"text": ("真伤 -%d" % int(dmg)) if true_dmg else ("-%d" % int(dmg)),
		"size": 25 if true_dmg else 22,
		"color": Color("#ff3848") if true_dmg else VERMILION,
	})
	if hp <= 0.0 and not over:
		if float(pill_fx.get("revive_hp", 0.0)) > 0.0 and not pill_revive_used:
			pill_revive_used = true
			hp = st("max_hp") * float(pill_fx["revive_hp"])
			invuln = maxf(invuln, float(pill_fx.get("revive_invuln", 2.0)))
			Sfx.play("level_up")
			add_fx("ring", player_pos, 0.6, {"r0": 18.0, "r1": 140.0, "color": Color("#ffe066", 0.92)})
			add_fx("text", player_pos + Vector2(0, -86), 1.8, {"text": "★ 续命回春！", "size": 32, "color": Color("#ffe066")})
			shake = maxf(shake, 10.0)
			return
		for b in bosses:
			if b.alive:
				last_attacker_name = b.boss_name.split("·")[-1]
				break
		if last_attacker_name == "":
			var ne := nearest_enemy(400.0)
			if ne != null:
				last_attacker_name = str(Data.enemies.get(ne.type_id, {}).get("name", ""))
		hp = 0.0
		over = true
		won = false
		player_died.emit()


## 守卫头目每秒掉血有上限（cap_rate）：返回这次实际能扣多少
func _cap_take(e: Enemy, amount: float) -> float:
	if e.cap_rate <= 0.0:
		return amount
	var take := minf(amount, e.cap_budget)
	e.cap_budget -= take
	return take


func damage_enemy(e: Enemy, amount: float, knock_vec: Vector2, crit: bool = false) -> void:
	if not e.alive or e.warded:
		return
	if not e.is_prop:
		amount *= 1.0 + streak_frenzy("enemy_taken")      # 连斩狂暴：敌人也更不经打
	if e.cap_rate > 0.0:
		amount = _cap_take(e, amount)
		if amount < 1.0:                       # 这一瞬间掉血已到上限：只闪一下，不飘「0」
			e.hp -= amount
			e.flash = 0.08
			if e.hp <= 0.0:
				_kill(e)
			return
	e.hp -= amount
	e.flash = 0.08
	e.knock += knock_vec * (0.1 if e.is_boss else (0.4 if e.is_elite else 1.0))
	if e.hp > 0.0 and not e.is_boss and not e.is_elite and not e.is_prop and time - e.stagger_last >= Data.T("stagger_gap"):
		e.stagger_t = Data.T("stagger_crit") if crit else Data.T("stagger_hit")      # 普通敌人受击硬直：0.05 秒（暴击 0.1 秒），0.25 秒内不重复触发
		e.stagger_last = time
	if vfx.has("hit_impact") and effects.size() < MAX_EFFECTS / 2:
		var hid := "hit_crit" if crit and vfx.has("hit_crit") else "hit_impact"
		add_fx("hit", e.pos, 0.2, {"vfx": hid, "size": (46.0 if crit else 34.0) + e.radius, "angle": knock_vec.angle() if knock_vec != Vector2.ZERO else rng.randf() * TAU})
	if effects.size() < MAX_EFFECTS:
		var big := crit
		add_fx("text", e.pos + Vector2(rng.randf_range(-8, 8), -e.radius), 0.9 if big else 0.7,
			{"text": str(int(amount)), "size": 28 if big else 19, "color": Color("#ffd24a") if big else Color("#fff4d6")})
	if e.hp <= 0.0:
		_kill(e)


func _kill(e: Enemy) -> void:
	if e.is_final and map_id == "yanmen" and not ym_phase2:
		_trigger_yanmen_phase2(e)
		return
	Sfx.play("enemy_death")
	e.alive = false
	if e.is_prop:
		_break_prop(e)
		return
	kills += 1
	if u_any:
		_u_on_kill(e)
	_note_kill_streak(e)
	if school_id == "spear" and st("t_wmzm") > 0.0:
		wm_boost = 0.25 * st("t_wmzm")
	if school_id == "blade":
		var mhp := st("max_hp")
		if time - _icd_blade_kill >= 0.5:
			var bkh := 0.0
			if st("t_yinxue") > 0.0:
				bkh += mhp * 0.005 * st("t_yinxue") * heal_mult()
			if tb_t > 0.0 and st("t_yuxue") > 0.0:
				bkh += mhp * 0.005 * st("t_yuxue") * heal_mult()
			if st("t_xuemo") > 0.0 and hp < mhp * 0.5:
				bkh += mhp * 0.01 * heal_mult()
			if bkh > 0.0:
				_icd_blade_kill = time
				heal_player(bkh, true)
		if e.bleed_stacks > 0 and st("t_menghu") > 0.0 and skills.has("wuhu_blade"):      # 猛虎下山·极
			area_hit_raw(e.pos, 100.0, (skills["wuhu_blade"] as SkillBase).p("damage") * 0.8, ["近战", "范围"], "wuhu_blade", 160.0)
			add_fx("ring", e.pos, 0.3, {"r0": 8.0, "r1": 100.0, "color": Color("#ff8a30")})
		if e.burn_t > 0.0 and st("t_zhuoshao") > 0.0 and skills.has("ranmu_blade"):       # 灼烧蔓延
			var rs: SkillBase = skills["ranmu_blade"]
			add_zone({"kind": "fire", "skill": rs, "pos": e.pos, "r": 70.0, "t": 0.0, "life": 2.0, "tick": 0.0, "dmg": rs.p("damage") * 0.25})
	if fist_ult_t > 0.0 and st("t_shafa") > 0.0:                         # 杀伐还元：无敌期间击杀累计，返还真气爆发次数
		ult_kills += 1
		if ult_kills >= [30, 22, 15][clampi(int(st("t_shafa")), 1, 3) - 1]:
			ult_kills = 0
			burst_used = maxi(0, burst_used - 1)
			add_fx("text", player_pos + Vector2(0, -80), 1.0, {"text": "真气爆发 +1", "size": 24, "color": JADE})
	if e.stun > 0.0 and st("t_shuanghen") > 0.0:                       # 天赋「霜痕蔓延」：被定身的敌人死亡，炸出冰晶减速周围敌人
		var sl := int(st("t_shuanghen"))
		for nb in _query(e.pos, 120.0):
			if nb.alive and nb != e and nb.pos.distance_to(e.pos) < 120.0 + nb.radius:
				slow_enemy(nb, 0.7 if sl <= 1 else 0.5, 2.0)
		add_fx("ring", e.pos, 0.4, {"r0": 10.0, "r1": 120.0, "color": Color("#9ad8ff"), "vfx": "burst_break"})
	add_neili(st("kill_neili"))
	if st("kill_hp") > 0.0:
		heal_player(st("kill_hp") * heal_mult(), true)
	_drop_gem(e.pos, e.exp_value)
	if e.is_boss or e.is_elite:
		var tier := "boss" if e.is_final else ("mini" if e.is_boss else "elite")
		var hdrop := Alchemy.roll_herb_drop(map_id, tier, rng)
		var htxt: Array[String] = []
		for hid in hdrop:
			var n := int(hdrop[hid])
			run_herbs[hid] = int(run_herbs.get(hid, 0)) + n
			htxt.append("+%d %s" % [n, Alchemy.herb_name(str(hid))])
		if not htxt.is_empty() and effects.size() < MAX_EFFECTS:
			add_fx("text", e.pos + Vector2(0, -e.radius - 26), 1.2, {"text": "  ".join(htxt), "size": 17, "color": Color("#88f0a8")})
	if not e.is_boss and not e.is_elite:
		_maybe_drop_absorb(e.pos)
	var dk := _enemy_art_key(e) + "_death"
	if enemy_art != null and enemy_art.has(dk) and effects.size() < MAX_EFFECTS:      # 有死亡动作素材（Boss / 小 Boss）：倒地动画
		var life := 18.0 if e.is_final else (1.5 if e.is_boss else 1.0)       # 守关首领倒下后一直躺到收尾结束
		add_fx("corpse", e.pos, life, {"art": dk, "flip": player_pos.x < e.pos.x, "fh": enemy_art.height_of(dk), "play": 0.9 if e.is_final else life * 0.6})
	elif vfx.has("death_puff") and effects.size() < MAX_EFFECTS:
		add_fx("splat", e.pos, 0.35, {"r": e.radius * 1.4, "color": e.color, "vfx": "death_puff", "size": e.radius * 4.0})
	else:
		add_fx("splat", e.pos, 0.6, {"r": e.radius * 1.4, "color": e.color})
	if e.burn_burst > 0.0 and e.burn_t > 0.0:        # 烈焰焚林刀强化：灼烧中的敌人死亡时火焰爆炸
		area_hit_raw(e.pos, e.burn_burst, e.burn_dmg, ["范围"], "ranmu_blade", 140.0)
		add_fx("ring", e.pos, 0.35, {"r0": 10.0, "r1": e.burn_burst, "color": Color("#ff8a30")})
	if e.poison_burst > 0.0 and e.poison_dps > 0.0:
		area_hit_raw(e.pos, e.poison_burst, e.poison_dps * 3.0 * e.poison_burst_f, ["控制", "范围"], "jinshe")
		add_fx("ring", e.pos, 0.4, {"r0": 8.0, "r1": e.poison_burst, "color": Color("#5a8a2a")})
	if e.chain:
		_chain_explode(e)
	if e.is_elite:
		_drop_pill(e.pos, "small")
		if rng.randf() < Data.T("elite_large_pill_chance"):
			_drop_pill(e.pos + Vector2(18, 6), "large")
		add_fx("text", e.pos + Vector2(0, -30), 1.0, {"text": "精英已破", "size": 18, "color": GOLD})
	if e.is_boss:
		boss_log.append("%s %.0fs" % [e.boss_name, time - e.born])
	if e.is_boss and not e.is_final and not e.is_reinf:
		chests.append(e.pos)
		_drop_pill(e.pos + Vector2(-26, 10), "large")
		if _is_last_mini(e.type_id):
			open_dugu_gate()                  # 斩末名小 Boss：九变「剑心破劫」
	if e.is_final and not (over and not won):         # 主角已经倒下就不再改判胜利（同一帧同归于尽）
		boss_deadline = -1.0
		over = true
		won = true
		shake = 14.0
		ep_boss_pos = e.pos
		victory.emit()


func _chain_explode(e: Enemy) -> void:
	var s: SkillBase = skills.get("point_finger")
	if s == null or chain_depth >= 6:
		return
	chain_depth += 1
	var lv := clampi(enhance_level, 1, 3) - 1
	var er: float = [85.0, 110.0, 140.0][lv]
	area_hit(s, e.pos, er, s.p("damage") * [1.2, 1.6, 2.0][lv], 100.0, [0.8, 1.0, 1.2][lv], true)
	add_fx("ring", e.pos, 0.3, {"r0": 10.0, "r1": er, "color": GOLD, "vfx": "burst_gold"})
	chain_depth -= 1


func _compact_enemies() -> void:
	var j := 0
	for e in enemies:
		if e.alive:
			enemies[j] = e
			j += 1
	enemies.resize(j)


func stun_enemy(e: Enemy, t: float, chain: bool = false) -> void:
	if e.warded:
		return
	var f :=0.2 if e.is_boss else (0.4 if e.is_elite else 1.0)
	e.stun = maxf(e.stun, t * f)
	if chain:
		e.chain = true


func slow_enemy(e: Enemy, mult: float, t: float) -> void:
	if e.warded:
		return
	e.slow_mult = mult
	e.slow_t = maxf(e.slow_t, t)


# =====================================================================
# 技能服务
# =====================================================================

## 统一结算一次命中：标签加成 × 内力加成 × 暴击。返回最终伤害。
func hit_enemy(e: Enemy, base: float, tags: Array, knock_vec: Vector2, sid: String, force_crit: bool = false) -> float:
	if e.warded:
		return 0.0                          # 「镇坛」护体：免疫一切伤害和附带效果
	var m := 1.0
	for tg in tags:
		m += float(tag_bonus.get(tg, 0.0))
	m *= dmg_mult() * (1.0 + st("damage_pct")) * Data.T("player_dmg_mult") * bagua_dmg
	if st("ji_blade") > 0.0:
		m *= 1.32                               # 极·霸刀：全伤 +32%（与刀魂/真霸刀合计约 +35% 边际 DPS）
	elif st("ji_fist") > 0.0:
		m *= 1.14                               # 极·天人合一：全伤 +14%（与蓄劲/无敌合计约 +35% 边际 DPS）
	if tr_on:
		if tr_stacks > 0:
			m *= 1.0 + 0.06 * float(tr_stacks)
		if tr_shatter_t > 0.0:
			m *= 1.25
		else:
			if tr_bell_active:
				m *= 0.80
			if e.type_id == "tr_jinren":
				m *= 0.65
	var sk: SkillBase = skills.get(sid)
	var bd := baodao or baodao_ctx
	if school_id == "blade":
		m *= blade_dmg()
		var lh := st("lowhp_dmg")
		if lh > 0.0:
			m *= 1.0 + lh * floorf((1.0 - hp / maxf(1.0, st("max_hp"))) * 10.0)
		if time - dash_end_t < 2.0 and st("dash_dmg") > 0.0:
			m *= 1.0 + st("dash_dmg")
		if (e.shield > 0.0 or e.defense > 0.0) and st("armor_dmg") > 0.0:
			m *= 1.0 + st("armor_dmg")
		if bd:
			m *= Data.T("blade_break_mult")
	if school_id == "spear" and sk != null and str(sk.def.get("school", "")) == "spear":
		if spear_buff_t > 0.0:
			m *= 1.3                                                   # 无名之名：打出无名枪法后一段时间内全部招式 +30%
		if str(sk.def.get("route", "")) == "spear":
			m *= 1.0 + 0.06 * float(mini(5, spear_combo / 5))          # 连击：每 5 连击 +6%（最多 +30%）
	if sk != null:
		m *= sk.hit_mult(e)
		if realm() == Realm.YING and float(sk.link_flags.get("ying", 0.0)) > 0.0:     # 煌日真诀同修：盈境下额外增伤
			m *= 1.0 + float(sk.link_flags["ying"])
	if e.vuln_t > 0.0:
		m *= 1.0 + e.vuln
	if e.is_final and ym_boss_vuln_bonus > 0.0:
		m *= 1.0 + ym_boss_vuln_bonus
	if ys_buff > 0.0 and ys_t > 0.0 and sid != "pixie":               # 影随身动：闪现后的下一次攻击增伤
		m *= 1.0 + ys_buff
		ys_buff = 0.0
	if sid == "dugu":
		if st("t_zhibu") > 0.0 and e.stun > 0.0:                      # 滞步冰封：被定身的敌人受九变剑伤害 +15%/30%
			m *= 1.0 + 0.15 * st("t_zhibu")
		if st("t_fenfeng") > 0.0:                                     # 分锋合流：同一次出手的多柄剑命中同一敌人，每柄再叠伤害（最多叠 5 层）
			var fh: Array = fenfeng_hits.get(e.uid, [0, -9.0])
			if time - float(fh[1]) > 0.3:
				fh[0] = 0
			m *= 1.0 + 0.08 * st("t_fenfeng") * float(mini(5, int(fh[0])))
			fh[0] = mini(5, int(fh[0]) + 1)
			fh[1] = time
			fenfeng_hits[e.uid] = fh
			if fenfeng_hits.size() > 200:
				fenfeng_hits.clear()
	if school_id == "spear":
		if yishou_buff > 1.0 and not _spear_ctx:                                 # 以守为攻（反击 / 枪影不消耗）
			m *= yishou_buff
			yishou_buff = 1.0
		if e.stun > 0.0 and st("t_pozhan") > 0.0:                                # 露出破绽
			m *= 1.0 + 0.15 * st("t_pozhan")
	if school_id == "blade":
		if sid == "xuanxu_blade" and e.stun > 0.0 and st("t_chujue") > 0.0:       # 处决：对被震晕的敌人 +20%/40%
			m *= 1.0 + 0.2 * st("t_chujue")
		if e.bleed_stacks >= 5 and st("t_liexi") > 0.0:                          # 撕裂易伤
			m *= 1.0 + 0.1 * st("t_liexi")
		if yd_t > 0.0:                                                           # 以血养刀
			m *= 1.0 + yd_v
		if tbw_t > 0.0:                                                          # 余威
			m *= 1.0 + 0.08 * st("t_yuweib")
		if tb_t > 0.0 and st("t_hunbumie") > 0.0:                                # 刀魂不灭：真·霸刀期间每一刀带 50% 破岳效果
			m *= 1.0 + 0.5 * (Data.T("blade_break_mult") - 1.0)
	if e.stun > 0.0 and st("t_zhenduan") > 0.0:                      # 天赋「震断筋骨」：被击晕的敌人受到的所有伤害 +8%/级
		m *= 1.0 + 0.08 * st("t_zhenduan")
	if u_any:
		m *= _u_dmg_mult(e)
	if sid == "dugu":
		var qi := shi_lv("po_qi")
		if qi > 0:
			if e.is_boss:
				m *= 1.0 + 0.1 * qi
			add_neili(0.3 * qi)
	var crit_p := st("crit_chance") + (float(sk.mods["crit"]) if sk != null else 0.0)
	if school_id == "spear":
		if spear_gs >= 100.0 and st("t_xsds") > 0.0:                         # 蓄势待扫：棍势满时暴击率 +10%/级
			crit_p += 0.1 * st("t_xsds")
		if spear_combo >= 10 and st("t_chengsheng") > 0.0:                   # 乘胜：连击 ≥10 暴击率 +8%/16%
			crit_p += 0.08 * st("t_chengsheng")
	crit_p += bagua_crit                                                       # 景门
	crit_p += streak_stat_bonus()                                              # 连斩档位
	if (e.stun > 0.0 or e.slow_t > 0.0) and st("t_kongchang") > 0.0:       # 控场易伤：攻击被定身 / 减速的敌人，暴击率 +15%/级
		crit_p += 0.15 * st("t_kongchang")
	# 破绽联动：被定身 / 减速的敌人，特定标签的招式有额外效果
	var weak_hit := false
	if e.stun > 0.0:
		if tags.has("近战") or tags.has("蓄力"):
			crit_p += Data.T("weak_crit")
			weak_hit = true
		if tags.has("范围"):
			m *= Data.T("weak_aoe_mult")
			weak_hit = true
	if e.slow_t > 0.0 and (tags.has("追踪") or tags.has("贯穿")):
		m *= Data.T("weak_slow_mult")
		weak_hit = true
	if weak_hit and e.weak_fx <= 0.0 and effects.size() < MAX_EFFECTS:
		e.weak_fx = 0.8
		Sfx.play("vuln_break")
		add_fx("text", e.pos + Vector2(0, -e.radius - 14), 0.85, {"text": "破绽", "size": 22, "color": JADE})
	var u_force := u_any and u_crit_t > 0.0 and st("u_sword_1") > 0.0                   # 白虹：冲刺后的下一击必暴击
	var crit := force_crit or force_crit_t > 0.0 or bd or u_force or (sk != null and sk.hit_crit(e)) or rng.randf() < crit_p
	if u_force:
		u_crit_t = 0.0
	if crit:
		m *= st("crit_mult") + (float(sk.mods["crit_dmg"]) if sk != null else 0.0) + streak_stat_bonus()
	var emp := (_emp_ctx == 1) if _emp_ctx >= 0 else (sk != null and sk.empowered)
	if emp:
		m *= maxf(0.2, 1.0 + st("emp_power"))
	if crit and st("crit_neili") > 0.0:
		add_neili(st("crit_neili"))
	if yuwei_t > 0.0:                                                # 无敌余威：拳掌无敌结束后 5 秒内全部伤害 +8%/级
		m *= 1.0 + 0.08 * st("t_yuwei")
	var amount := base * m
	if fist_ult_t > 0.0 and school_id == "fist":
		ult_dmg += amount
	if fist_ult_t > 0.0 and school_id == "fist" and sk != null:          # 拳掌无敌：额外造成伤害量 30% 的真伤（无视防御 / 罡气 / 护盾）
		var tdmg := amount * (Data.T("fist_ult_true") + 0.05 * st("t_zhenshang")) * (1.0 + (0.0 if e.is_prop else streak_frenzy("enemy_taken")))
		e.hp -= _cap_take(e, tdmg)
		add_fx("text", e.pos + Vector2(rng.randf_range(-10, 10), -e.radius - 12), 0.7, {"text": str(int(tdmg)), "size": 17, "color": Color("#5fe8d0")})
		if e.hp <= 0.0 and e.alive:
			_kill(e)
			return amount
	var hs := st("hit_slow")
	if sk != null and float(sk.mods["debuff"]) > 0.0:
		hs = maxf(hs, float(sk.mods["debuff"]))
	if hs > 0.0:
		slow_enemy(e, 1.0 - minf(0.6, hs), 1.5)
	if sk != null and float(sk.mods["heal"]) > 0.0:
		heal_player(minf(Data.T("skill_heal_hit_cap") * heal_mult(), amount * float(sk.mods["heal"]) * heal_mult()), true)
	if u_any and st("u_blade_2") > 0.0 and hp < st("max_hp") * 0.5:
		heal_player(minf(0.35 * heal_mult(), amount * 0.05 * heal_mult()), true)
	skill_dmg[sid] = float(skill_dmg.get(sid, 0.0)) + amount
	if amount > max_hit_dmg:
		max_hit_dmg = amount
	if dojo_mode and amount > 0.0:
		dojo_hits.append([time, amount])
		dojo_total_dmg += amount
		e.hp = e.max_hp
	if sid == "dugu" and sk is SwordSkills.Dugu:
		(sk as SwordSkills.Dugu).note_hit(e)
	if crit and school_id == "fist" and sk != null and not sk.free_cast and fist_qi_crit_t <= 0.0:       # 暴击多攒一点（每 0.3 秒最多一次）
		fist_qi = minf(100.0, fist_qi + Data.T("fist_qi_crit") + st("t_xujin") - Data.T("fist_qi_cast"))
		fist_qi_crit_t = 0.3
	if school_id == "blade" and sk != null and not sk.free_cast:
		add_soul(Data.T("blade_soul_crit") if crit else Data.T("blade_soul_hit"))
	if school_id == "spear" and sk != null and not sk.free_cast and not _spear_ctx:
		_spear_on_hit(sk, e)
	if sk != null and not sk.link_flags.is_empty():              # 心法同修的特殊效果
		var lfl: Dictionary = sk.link_flags
		if float(lfl.get("neili_hit", 0.0)) > 0.0:
			add_neili(float(lfl["neili_hit"]))
		if float(lfl.get("vuln", 0.0)) > 0.0 and not e.is_prop:
			apply_vuln(e, float(lfl["vuln"]))
		if float(lfl.get("bleed", 0.0)) > 0.0 and not e.is_prop:
			var bv := float(lfl["bleed"])
			var bn := int(bv) + (1 if rng.randf() < bv - floorf(bv) else 0)
			if bn > 0:
				apply_bleed(e, bn, amount)
	if bd and sid != "bleed" and not e.is_prop and not baodao_seen.has(e):
		baodao_seen[e] = true
		if e.bleed_stacks >= 3:                          # 霸刀破岳引爆 ≥3 层既有流血，爆出范围伤害并留 1 层余血
			bleed_burst(e, true)
			if effects.size() < MAX_EFFECTS:
				add_fx("ring", e.pos, 0.35, {"r0": 12.0, "r1": 68.0, "color": Color("#ff4a3a", 0.85)})
				add_fx("text", e.pos + Vector2(0, -e.radius - 18), 0.85, {"text": "血爆！", "size": 28, "color": Color("#ff6a4a")})
			add_shake(6.5)
			apply_bleed(e, 1, amount)
		else:
			apply_bleed(e, int(Data.T("blade_break_stacks")), amount)
	if school_id == "blade" and sk != null and st("t_xuewu") > 0.0 and hp < st("max_hp") * 0.5 and not e.is_prop:     # 血雾：气血 <50% 时额外叠 1/2 层撕裂
		apply_bleed(e, int(st("t_xuewu")), amount)
	if e.defense > 0.0:
		var dfn := e.defense * (1.0 - e.def_down if e.def_down_t > 0.0 else 1.0)
		if e.bleed_stacks > 0:                          # 撕裂：每层降低目标防御
			dfn = maxf(0.0, dfn - Data.T("bleed_armor") * e.bleed_stacks * (1.0 + st("bleed_pow")))
		amount *= 1.0 - dfn * (1.0 - clampf(st("armor_pierce") + (0.4 if bd else 0.0) + (0.5 if tulong_on else 0.0) + (sk.ignore_def() if sk != null else 0.0), 0.0, 1.0))
	if e.is_boss:
		if float(pill_fx.get("boss_dmg_pct", 0.0)) > 0.0:
			amount *= 1.0 + float(pill_fx["boss_dmg_pct"])
		amount = _boss_guard(e, amount, emp, bd)
		if e.shield > 0.0:                               # 护盾：先吃伤害；Boss 破防（虚弱）时以双倍伤害打掉
			var shm := (Data.T("blade_break_shield") if bd else 1.0) * (sk.shield_mult() if sk != null else 1.0) * (2.0 if tulong_on else 1.0)
			var sd := amount * shm * (2.0 if e.weak_t > 0.0 else 1.0)
			if sd < e.shield:
				e.shield -= sd
				e.flash = 0.08
				add_fx("text", e.pos + Vector2(rng.randf_range(-8, 8), -e.radius), 0.6, {"text": str(int(sd)), "size": 17, "color": Color("#9ae8ff")})
				return amount
			amount = (sd - e.shield) / (shm * (2.0 if e.weak_t > 0.0 else 1.0))
			e.shield = 0.0
			add_fx("text", e.pos + Vector2(0, -e.radius - 30), 1.2, {"text": "护盾破碎！", "size": 28, "color": Color("#9ae8ff")})
			if bd and st("t_podun") > 0.0:                 # 破盾：霸刀破岳击碎护盾时晕眩
				stun_enemy(e, st("t_podun"))
			if tulong_on:                                  # 斩蛟宝刀破盾：兵刃震脱，3 秒易伤
				e.vuln = maxf(e.vuln if e.vuln_t > 0.0 else 0.0, 0.35)
				e.vuln_t = 3.0
				add_fx("ring", e.pos, 0.5, {"r0": 20.0, "r1": 200.0, "color": Color("#ffb030"), "vfx": "fx_tulong_break", "size": 340.0})
				add_fx("text", e.pos + Vector2(0, -e.radius - 62), 1.6, {"text": "兵刃震脱！", "size": 26, "color": Color("#ffb030")})
			add_fx("ring", e.pos, 0.5, {"r0": 20.0, "r1": 140.0, "color": Color("#9ae8ff"), "vfx": "boss_shield_break" if vfx.has("boss_shield_break") else "burst_break", "size": maxf(e.radius * 4.0, 150.0)})
			shake = maxf(shake, 7.0)
	if e.gate_t > 0.0:
		amount *= e.gate_def                                    # 休门里的怪少受 30% 伤害
	damage_enemy(e, amount, knock_vec, crit)
	if u_any and e.alive and not sid.begins_with("u_"):
		_u_on_hit(e, amount, crit)
	Sfx.play("hit_crit" if crit else ("hit_blade" if school_id == "blade" else ("hit_sword" if (school_id == "sword" or school_id == "spear") else "hit_fist")))
	return amount


## Boss 护体罡气：罡气期间减伤 30%，并消耗罡气（催动攻击 ×3；刀客霸刀/真霸刀额外 ×1.5）；罡气被打破后虚弱 8 秒（受伤 ×2），冷却 60 秒后以「聚气凝罡」招式重聚。
func _boss_guard(e: Enemy, amount: float, emp: bool, bd: bool = false) -> float:
	if e.weak_t > 0.0:
		return amount * Data.T("break_dmg")
	if e.guard <= 0.0:
		return amount
	var g_mult := Data.T("guard_empower_mult") if emp else 1.0
	if bd or (school_id == "blade" and tb_t > 0.0):
		g_mult *= Data.T("blade_guard_mult")
	e.guard -= amount * g_mult
	if e.guard <= 0.0:
		e.guard = 0.0
		e.weak_t = Data.T("break_t")
		e.guard_regen = Data.T("guard_regen_t")
		break_count += 1
		if e.is_boss and not e.is_final:
			mini_broken[e.type_id] = true
			if mini_broken.size() >= 3 and not mini_hit_player and not Save.story_flag("feat_lingshe_trial"):
				Save.mark_story_flag("feat_lingshe_trial")
				banter_emitted.emit("江湖奇遇 · 游蛇无伤", "单局破尽三名头目罡气且毫发无伤！身法已具游蛇之灵，回竹溪村寻茶馆老包可获传「游蛇巧步」！", "res://assets/town/npc/sage.png", Color("#ffe47a"))
		if bd and st("t_podun") > 0.0:
			stun_enemy(e, st("t_podun"))
		Sfx.play("armor_break")
		shake = maxf(shake, 9.0)
		trigger_hitstop(0.045)
		for k in 5:
			var ang := TAU * float(k) / 5.0 + 0.25
			add_fx("splat", e.pos + Vector2.from_angle(ang) * 28.0, 0.42, {"r": 12.0, "color": Color(0.07, 0.08, 0.09, 0.88)})
		add_fx("text", e.pos + Vector2(0, -e.radius - 30), 1.4, {"text": "破罡！", "size": 30, "color": Color("#4fe0d0")})
		add_fx("ring", e.pos, 0.5, {"r0": 20.0, "r1": 130.0, "color": Color("#4fe0d0"), "vfx": "burst_break"})
	return amount * Data.T("guard_reduce")


func area_hit_raw(center: Vector2, radius: float, base: float, tags: Array, sid: String,
		knock: float = 0.0, stun: float = 0.0, chain: bool = false, force_crit: bool = false) -> void:
	for e in _query(center, radius):
		if not e.alive:
			continue
		var d := e.pos.distance_to(center)
		if d < radius + e.radius:
			var out := (e.pos - center) / d if d > 0.01 else Vector2.from_angle(rng.randf() * TAU)
			hit_enemy(e, base, tags, out * knock, sid, force_crit)
			if stun > 0.0:
				stun_enemy(e, stun, chain)


func area_hit(s: SkillBase, center: Vector2, radius: float, base: float,
		knock: float = 0.0, stun: float = 0.0, chain: bool = false) -> void:
	area_hit_raw(center, radius, base, s.tags(), s.id, knock, stun, chain)


## 扇形近战判定
func cone_hit(s: SkillBase, origin: Vector2, angle: float, half_arc: float, reach: float,
		base: float, knock: float, force_crit: bool = false) -> void:
	for e in _query(origin, reach):
		if not e.alive:
			continue
		var to := e.pos - origin
		var d := to.length()
		if d >= reach + e.radius:
			continue
		if d > 20.0 and absf(wrapf(to.angle() - angle, -PI, PI)) > half_arc + 0.15:
			continue
		var out := to / d if d > 0.01 else Vector2.from_angle(angle)
		hit_enemy(e, base, s.tags(), out * knock, s.id, force_crit)


func spawn_proj(s: SkillBase, angle: float, o: Dictionary = {}) -> Projectile:
	var pr := Projectile.new()
	var dir := Vector2.from_angle(angle)
	pr.kind = str(s.def.get("proj_kind", "bolt"))
	pr.skill_id = s.id
	pr.vfx_id = s.fxid("proj")
	pr.tags = s.tags()
	pr.angle = angle
	pr.pos = o.get("pos", player_pos + dir * 18.0)
	pr.speed = float(o.get("speed", s.p("speed")))
	pr.vel = dir * pr.speed
	pr.radius = float(o.get("radius", s.p("radius")))
	pr.damage = float(o.get("damage", s.p("damage")))
	pr.pierce = int(o.get("pierce", s.p("pierce")))
	pr.life = float(o.get("life", s.p("life")))
	pr.life0 = pr.life
	pr.knock = float(o.get("knock", s.p("knock")))
	pr.homing = bool(o.get("homing", false))
	pr.turn = float(o.get("turn", 0.0))
	pr.split = int(o.get("split", 0))
	pr.boomerang = bool(o.get("boomerang", false))
	pr.stun = float(o.get("stun", 0.0))
	pr.chain = bool(o.get("chain", false))
	pr.splash = float(o.get("splash", s.def.get("splash_radius", 0.0)))
	pr.splash_frac = float(o.get("splash_frac", s.def.get("splash_frac", 0.0)))
	pr.falloff = float(o.get("falloff", s.def.get("falloff", 1.0)))
	pr.stun_chance = float(o.get("stun_chance", s.def.get("stun_chance", 1.0)))
	pr.bounce = int(o.get("bounce", 0))
	pr.bounce_dmg = float(o.get("bounce_dmg", 0.5))
	pr.pierce_reset = int(o.get("pierce_reset", maxi(1, pr.pierce)))
	pr.poison = float(o.get("poison", 0.0))
	pr.vuln = float(o.get("vuln", 0.0))
	pr.empowered = s.empowered
	pr.baodao = baodao
	pr.bleed = float(o.get("bleed", 0.0))
	pr.slowv = float(o.get("slowv", 0.0))
	projs.append(pr)
	return pr


func add_zone(z: Dictionary) -> void:
	if not z.has("pos"):
		z["pos"] = player_pos
	if z.has("skill") and not z.has("emp"):
		z["emp"] = (z["skill"] as SkillBase).empowered
	z["bd"] = baodao
	if not z.has("t"):
		z["t"] = 0.0
	zones.append(z)


func fx_slash(at: Vector2, angle: float, reach: float, arc: float, heavy: bool, vid: String = "") -> void:
	add_fx("slash", at, 0.2, {"angle": angle, "r": reach, "arc": arc, "heavy": heavy, "vfx": vid if vid != "" else ("slash_heavy" if heavy else "slash_fist")})


# =====================================================================
# 弹体 / 区域
# =====================================================================

## 折锋变弹射：整个画面（不是整张地图）里离 pos 最近的敌人
func _nearest_on_screen(pos: Vector2, exclude: Dictionary) -> Enemy:
	var best: Enemy = null
	var bd := INF
	for e in enemies:
		if not e.alive or e.is_prop or e.warded or exclude.has(e.uid) or not _vis(e.pos, 0.0):
			continue
		var d2 := pos.distance_squared_to(e.pos)
		if d2 < bd:
			bd = d2
			best = e
	return best


func _nearest_from(pos: Vector2, max_dist: float, exclude: Dictionary) -> Enemy:
	var best: Enemy = null
	var bd := max_dist * max_dist
	for e in enemies:
		if not e.alive or e.is_prop or e.warded or exclude.has(e.uid):
			continue
		var d2 := pos.distance_squared_to(e.pos)
		if d2 < bd:
			bd = d2
			best = e
	return best


func _update_projectiles(dt: float) -> void:
	var j := 0
	for p in projs:
		p.life -= dt
		if p.life <= 0.0 and p.boomerang and not p.returning:
			p.returning = true
			p.homing = false
			p.life = 3.0
			p.hit.clear()
			p.pierce = maxi(p.pierce, 2 + enhance_level)
			p.damage *= p.ret_mult if p.ret_mult >= 0.0 else (1.6 + 0.3 * (enhance_level - 1))
		if p.returning:
			var back := player_pos - p.pos
			if back.length() < 22.0:
				p.life = 0.0
			else:
				p.vel = back.normalized() * p.speed * 1.3
				p.angle = p.vel.angle()
		elif p.homing:
			if p.target == null or not p.target.alive or p.hit.has(p.target.uid):
				p.target = _nearest_from(p.pos, 420.0, p.hit)
			if p.target != null:
				var diff := wrapf((p.target.pos - p.pos).angle() - p.vel.angle(), -PI, PI)
				var rot := clampf(diff, -p.turn * dt, p.turn * dt)
				p.vel = p.vel.rotated(rot)
				p.angle = p.vel.angle()
		p.pos += p.vel * dt
		p.trav += p.vel.length() * dt
		if not p.hostile and p.skill_id == "dugu" and dugu_can_cut():
			cut_hostile_projs(p.pos, p.radius + Data.T("dugu_cut_base") + Data.T("dugu_cut_lv") * float(shi.get("po_arrow", 0)))
		var keep := p.life > 0.0
		if keep and map_art != null and map_art.has_blockers and map_art.blocked(p.pos, p.radius * 0.5):
			keep = false                                # 弹体撞上残墙 / 石柱消失
		if keep:
			if p.hostile:
				if invuln <= 0.0 and p.pos.distance_to(player_pos) < p.radius + PLAYER_RADIUS:
					if p.from_mini:
						mini_hit_player = true
					_hurt(p.damage, false, p.from_boss_skill)
					keep = false
			else:
				for e in _query(p.pos, p.radius):
					if not e.alive or p.hit.has(e.uid):
						continue
					if p.pos.distance_to(e.pos) < p.radius + e.radius:
						p.hit[e.uid] = true
						if p.vuln > 0.0:
							apply_vuln(e, p.vuln, true)
						_emp_ctx = 1 if p.empowered else 0
						baodao_ctx = p.baodao
						var pdmg := p.damage * (1.0 + p.far_gain * clampf(p.trav / maxf(1.0, p.speed * p.life0), 0.0, 1.0))      # 掠空疾电：飞得越远伤害越高
						hit_enemy(e, pdmg, p.tags, p.vel.normalized() * p.knock, p.skill_id)
						if p.skill_id == "dugu" and st("t_guanjia") > 0.0 and e.alive:        # 贯甲破甲
							e.def_down = minf(0.5, (e.def_down if e.def_down_t > 0.0 else 0.0) + 0.07 * st("t_guanjia") + 0.01)
							e.def_down_t = 3.0
						baodao_ctx = false
						_emp_ctx = -1
						if p.neili_hit > 0.0:                      # 天赋「归元返照」：每道拳气首次命中回内力
							add_neili(p.neili_hit)
							p.neili_hit = 0.0
						if not e.alive and p.skill_id == "cloud_palm" and st("t_yanghui") > 0.0:     # 天赋「阳回雪归」：掌印击杀 → 下一枚掌印增伤（最多叠 3 层）
							palm_stacks = mini(3, palm_stacks + 1)
						if p.bleed > 0.0:
							apply_bleed(e, int(p.bleed), p.damage)
						if p.slowv > 0.0:
							slow_enemy(e, 1.0 - p.slowv, 1.5)
						if p.stun > 0.0 and (p.stun_chance >= 1.0 or rng.randf() < p.stun_chance):
							stun_enemy(e, p.stun, p.chain)
						if p.poison > 0.0:
							poison_enemy(e, p.poison, p.skill_id)
						if p.splash > 0.0:
							_splash(e, p)
						p.damage *= p.falloff
						if p.split > 0:
							_split(p)
							p.split = 0
						p.pierce -= 1
						if p.pierce <= 0 and p.bounce > 0:
							var nt := _nearest_on_screen(p.pos, p.hit)
							if nt != null:
								p.bounce -= 1
								p.pierce = p.pierce_reset
								p.damage *= p.bounce_dmg
								p.vel = (nt.pos - p.pos).normalized() * p.speed
								p.angle = p.vel.angle()
								p.life = maxf(p.life, p.pos.distance_to(nt.pos) / maxf(p.speed, 1.0) + 0.4)
								add_fx("ring", p.pos, 0.2, {"r0": 4.0, "r1": 26.0, "color": Color("#8ab4d8")})
								break
							p.bounce = 0
						if p.pierce <= 0:
							if p.boomerang and not p.returning:
								p.life = 0.0   # 回旋：穿透耗尽时不消失，转为折返
							else:
								keep = false
							break
		if keep:
			projs[j] = p
			j += 1
		elif not p.hostile:
			_proj_gone(p)
	projs.resize(j)


## 弹体消失时的天赋钩子：惊涛叠浪（飞到尽头炸成一圈浪）/ 归元一气（拳气汇聚）
func _proj_gone(p: Projectile) -> void:
	if p.end_burst_dmg > 0.0 and p.life <= 0.0:
		area_hit_raw(p.pos, 95.0, p.end_burst_dmg, p.tags, p.skill_id, 260.0)
		add_fx("ring", p.pos, 0.35, {"r0": 10.0, "r1": 95.0, "color": Color("#9ad8ff"), "vfx": "fist_yue" if vfx.has("fist_yue") else "burst_wind", "size": 210.0})
	if p.conv:
		var s: SkillBase = skills.get("eight_waste")
		if s is FistSkills.EightWaste:
			(s as FistSkills.EightWaste).conv_gone()


## 小范围溅射：命中点周围的其他敌人受到一部分伤害（掌）
func _splash(center_e: Enemy, p: Projectile) -> void:
	if p.skill_id == "dugu" and st("t_zhenlang") > 0.0 and skills.has("dugu"):    # 震浪叠浪：0.4 秒后再爆一次
		add_zone({"kind": "impact", "skill": skills["dugu"], "pos": center_e.pos, "r": p.splash, "delay": 0.4, "t": 0.0,
			"dmg": p.damage * p.splash_frac * (0.1 + 0.3 * st("t_zhenlang")), "stun": 0.0, "crack": false, "elv": 0})
	for nb in _query(center_e.pos, p.splash):
		if nb == center_e or not nb.alive:
			continue
		if nb.pos.distance_to(center_e.pos) < p.splash + nb.radius:
			hit_enemy(nb, p.damage * p.splash_frac, p.tags, (nb.pos - center_e.pos).normalized() * p.knock * 0.5, p.skill_id)


func _split(p: Projectile) -> void:
	var s: SkillBase = skills.get(p.skill_id)
	if s == null:
		return
	var n := p.split
	for i in n:
		var child := spawn_proj(s, p.angle + (i - (n - 1) * 0.5) * 0.5, {
			"pos": p.pos, "damage": p.damage * (0.7 + 0.1 * enhance_level), "radius": p.radius * 0.7,
			"pierce": 3, "life": 0.65 * (1.0 + 0.3 * st("t_jianzhen")), "speed": p.speed * 0.9, "knock": p.knock * 0.5})
		child.hit = p.hit.duplicate()


func _update_zones(dt: float) -> void:
	var j := 0
	for z in zones:
		var keep := true
		z["t"] = float(z["t"]) + dt
		var zpos: Vector2 = z["pos"]
		var zr: float = z["r"]
		_emp_ctx = 1 if bool(z.get("emp", false)) else 0
		baodao_ctx = bool(z.get("bd", false))
		match str(z["kind"]):
			"impact":
				if z["t"] >= z["delay"]:
					var s: SkillBase = z["skill"]
					area_hit(s, zpos, zr, z["dmg"], 250.0, z["stun"])
					var ifx: String = s.fxid("impact") if s.fxid("impact") != "" else "burst_quake"
					add_fx("ring", zpos, 0.7 if ifx == "fx_blade_tulong" else 0.3, {"r0": 10.0, "r1": zr, "color": VERMILION, "vfx": ifx})
					add_shake(5.0)
					if z["crack"]:
						var cl: int = z["elv"]
						add_zone({"kind": "crack", "skill": s, "pos": zpos, "r": zr * (0.8 + 0.15 * (cl - 1)),
							"t": 0.0, "life": 3.0 + (cl - 1), "tick": 0.0, "dmg": float(z["dmg"]) * (0.5 + 0.2 * (cl - 1))})
					keep = false
			"crack":
				if z["t"] >= z["life"]:
					keep = false
				else:
					z["tick"] = float(z["tick"]) - dt
					if z["tick"] <= 0.0:
						z["tick"] = 0.5
						var s2: SkillBase = z["skill"]
						area_hit(s2, zpos, zr, z["dmg"])
						for e in _query(zpos, zr):
							if e.alive and e.pos.distance_to(zpos) < zr + e.radius:
								slow_enemy(e, 0.6, 0.7)
			"fire":                                        # 烈焰焚林刀的火海：持续灼烧 + 减速
				if z["t"] >= z["life"]:
					keep = false
				else:
					z["tick"] = float(z["tick"]) - dt
					if z["tick"] <= 0.0:
						z["tick"] = 0.5
						var s3: SkillBase = z["skill"]
						area_hit(s3, zpos, zr, z["dmg"])
						for e in _query(zpos, zr):
							if e.alive and e.pos.distance_to(zpos) < zr + e.radius:
								slow_enemy(e, 0.8, 0.7)
								e.burn_t = 0.8
								if bool(z.get("burst", false)):
									e.burn_burst = float(z["burst_r"])
									e.burn_dmg = float(z["burst_dmg"])
			"vortex":
				z["pos"] = player_pos
				zpos = player_pos
				if z["t"] >= z["life"]:
					keep = false
					# 旋涡收束：把聚拢的敌人再轰一次
					if z.has("skill"):
						area_hit(z["skill"], zpos, zr * 0.6, z["dmg"], 200.0)
						add_fx("ring", zpos, 0.3, {"r0": 10.0, "r1": zr * 0.6, "color": INK})
				else:
					if float(z.get("pull", 0.0)) > 0.0:         # 吸拢只留给「远离自身的地面范围招式」；近身招式不吸
						for e in _query(zpos, zr):
							if not e.alive or e.is_boss:
								continue
							var to := zpos - e.pos
							var d := to.length()
							if d > 24.0 and d < zr:
								e.pos += to / d * float(z["pull"]) * dt
		if keep:
			zones[j] = z
			j += 1
	zones.resize(j)
	_emp_ctx = -1


# =====================================================================
# 经验 / 秘籍 / 升级
# =====================================================================

## 还丹：小还丹回 12% 气血，大还丹回 35%（精英必掉小还丹，有几率掉大还丹；小 Boss 必掉大还丹）
func _drop_pill(at: Vector2, kind: String) -> void:
	if pills.size() >= 30:
		pills.pop_front()
	pills.append({"pos": at, "kind": kind, "age": 0.0})


func _update_pills(dt: float) -> void:
	var i := 0
	while i < pills.size():
		var pl: Dictionary = pills[i]
		var d: float = (pl["pos"] as Vector2).distance_to(player_pos)
		pl["age"] = float(pl["age"]) + dt
		if d < 20.0:
			var frac := Data.T("pill_large") if pl["kind"] == "large" else Data.T("pill_small")
			var heal := st("max_hp") * frac
			hp = minf(st("max_hp"), hp + heal)
			Sfx.play("pickup_heal")
			add_fx("text", player_pos + Vector2(0, -34), 1.0, {"text": "%s +%d" % ["大还丹" if pl["kind"] == "large" else "小还丹", int(heal)], "size": 20, "color": VERMILION})
			pills.remove_at(i)
			continue
		if vacuum_t > 0.0:
			pl["pos"] = (pl["pos"] as Vector2) + (player_pos - (pl["pos"] as Vector2)).normalized() * VACUUM_SPEED * dt
		elif d < pickup_range() * 0.7:
			pl["pos"] = (pl["pos"] as Vector2) + (player_pos - (pl["pos"] as Vector2)).normalized() * 300.0 * dt
		i += 1


## 海纳百川：普通击杀 1% 几率掉落（同时只会有一个，且两次掉落至少隔 25 秒）。捡到后 3 秒内全场宝石 / 还丹飞向主角。
func _maybe_drop_absorb(at: Vector2) -> void:
	if not absorb_items.is_empty() or absorb_gap < Data.T("absorb_min_gap"):
		return
	if rng.randf() < Data.T("absorb_chance"):
		absorb_items.append({"pos": at, "age": 0.0})
		absorb_gap = 0.0
		add_fx("text", at + Vector2(0, -30), 1.6, {"text": "海纳百川现世！", "size": 24, "color": Color("#b98cff")})


func _update_absorb(dt: float) -> void:
	absorb_gap += dt
	vacuum_t = maxf(0.0, vacuum_t - dt)
	var i := 0
	while i < absorb_items.size():
		var it: Dictionary = absorb_items[i]
		it["age"] = float(it["age"]) + dt
		if (it["pos"] as Vector2).distance_to(player_pos) < 26.0:
			vacuum_t = Data.T("absorb_vacuum_time")
			absorb_items.remove_at(i)
			add_fx("text", player_pos + Vector2(0, -60), 1.6, {"text": "海纳百川！", "size": 30, "color": Color("#b98cff")})
			add_fx("ring", player_pos, 0.6, {"r0": 20.0, "r1": 420.0, "color": Color("#b98cff")})
			add_shake(5.0)
			continue
		i += 1


func _drop_gem(at: Vector2, value: int) -> void:
	if gem_pos.size() >= MAX_GEMS:
		var i := rng.randi() % gem_pos.size()
		gem_val[i] += value
		return
	gem_pos.append(at)
	gem_val.append(value)
	gem_age.append(0.0)


func _update_gems(dt: float) -> void:
	var pull := pickup_range()
	var i := 0
	while i < gem_pos.size():
		var d := gem_pos[i].distance_to(player_pos)
		if d < 14.0:
			Sfx.play_exp()
			_gain_exp(gem_val[i])
			heal_player(st("pickup_heal"), true)
			var last := gem_pos.size() - 1
			gem_pos[i] = gem_pos[last]
			gem_val[i] = gem_val[last]
			gem_age[i] = gem_age[last]
			gem_pos.pop_back()
			gem_val.pop_back()
			gem_age.pop_back()
			continue
		gem_age[i] += dt
		if vacuum_t > 0.0:
			gem_pos[i] += (player_pos - gem_pos[i]).normalized() * VACUUM_SPEED * dt      # 海纳百川：全场飞来
		elif d < pull:
			gem_pos[i] += (player_pos - gem_pos[i]).normalized() * 420.0 * dt            # 只有走进拾取范围才会被吸过来
		i += 1


func _gain_exp(v: int) -> void:
	# 怪变少了，每只怪给的经验 +30%（enemy_exp_mult）；小数部分累积到下一次，不吃亏也不多给
	# 「怪物数量」拉高后按倍率摊薄单颗经验珠（count_exp_pow），局内升级节奏不随怪量变快；高难回报走修为 / 银两 / 掉宝
	var count_norm := 1.0 / pow(float(difficulty["count"]), Data.T("count_exp_pow"))
	_exp_frac += float(v) * (1.0 + st("exp_pct")) * (1.0 + (reward_comp - 1.0) * float(Data.difficulty["exp_in_run"])) * Data.T("enemy_exp_mult") * count_norm
	var gain := int(_exp_frac)
	_exp_frac -= float(gain)
	exp_now += gain
	exp_total += gain
	var leveled := false
	while exp_now >= exp_next:
		exp_now -= exp_next
		level += 1
		exp_next = _exp_for(level)
		pending_levels += 1
		leveled = true
	if leveled:
		Sfx.play("level_up")
		var old_max := st("max_hp")
		recalc()
		hp += maxf(0.0, st("max_hp") - old_max)


## 小 Boss 掉落「秘籍」：每次拾取都三选一专属强化。三张里必有目前生效的那一本（选它 = 升一级，最高 3 级，满级后改为回复奖励），
## 另外两张是别的招式的强化，选了就替换掉原来的（局内只有一个专属强化生效，新强化从 Lv1 开始）。
func _update_chests() -> void:
	var i := 0
	while i < chests.size():
		if chests[i].distance_to(player_pos) < 30.0:
			var at := chests[i]
			chests.remove_at(i)
			Sfx.play("chest_open")
			pending_chests += 1       # 每本秘籍都是三选一（无迹九变剑：换成「式」卡，层数 +shi_chest_gain、紫 / 金品质）
			continue
		i += 1


func _enhance_upgraded(at: Vector2) -> void:
	var def: Dictionary = Data.skills[enhance_id]
	var en: Dictionary = def["enhance"]
	add_fx("ring", player_pos, 0.8, {"r0": 10.0, "r1": 240.0, "color": GOLD})
	add_fx("text", at + Vector2(0, -40), 2.0, {
		"text": "「%s」升华至 Lv%d" % [en["name"], enhance_level], "size": 26, "color": GOLD})
	shake = maxf(shake, 6.0)


func roll_chest_choices() -> Array:
	if skills.has("dugu"):
		var sc := shi_cards(3, int(Data.T("shi_chest_gain")), "chest")
		if not sc.is_empty():
			return sc
	var out: Array = []
	if enhance_id != "" and skills.has(enhance_id):                  # 目前生效的强化：必出
		var cdef: Dictionary = Data.skills[enhance_id]
		var cen: Dictionary = cdef["enhance"]
		if enhance_level < 3:
			out.append({"kind": "enhance", "id": enhance_id, "tag": "秘籍·升级", "src": "chest",
				"title": "%s · %s（Lv%d→Lv%d）" % [cdef["name"], cen["name"], enhance_level, enhance_level + 1], "desc": cen["desc"] + "　" + str(cen.get("up", ""))})
		else:
			out.append({"kind": "enhance", "id": enhance_id, "tag": "秘籍·圆满", "src": "chest",
				"title": "%s · %s（已圆满）" % [cdef["name"], cen["name"]], "desc": "回复 30% 气血，并获得相当于当前升级所需 40% 的修为"})
	var ids: Array = skills.keys()
	_shuffle(ids)
	for id in ids:
		if out.size() >= 3:
			break
		if id == enhance_id:
			continue
		var def: Dictionary = Data.skills[id]
		var en: Dictionary = def["enhance"]
		var swap := enhance_id != ""
		out.append({
			"kind": "enhance", "id": id, "tag": "秘籍·改修" if swap else "秘籍", "src": "chest",
			"title": "%s · %s" % [def["name"], en["name"]], "desc": en["desc"] + ("　（选它会替换现在的强化，从 Lv1 开始）" if swap else ""),
		})
	_shuffle(out)
	return out


## 升级三选一：已有技能/心法的升级，以及槽位未满时的新技能/新心法。
## 另觅机缘：局外等级每满 5 级，局内多 3 次重抽升级卡
static func rerolls_for_level(lv: int) -> int:
	return int(lv / 5) * 3


func can_reroll() -> bool:
	return rerolls_left > 0


## 消耗一次「另觅机缘」，重新抽 3 张升级卡（尽量避开刚才展示的）；不消耗升级机会
func use_reroll(prev: Array) -> Array:
	if rerolls_left <= 0:
		return prev
	rerolls_left -= 1
	rerolls_used += 1
	var avoid: Array = []
	for c: Dictionary in prev:
		avoid.append(_choice_key(c))
	return roll_choices(3, avoid, true)


func _choice_key(c: Dictionary) -> String:
	return "%s|%s|%s|%s" % [c.get("kind", ""), c.get("id", ""), c.get("dir", ""), c.get("tier", "")]


func roll_choices(n: int = 3, avoid: Array = [], reroll: bool = false) -> Array:
	var pool: Array = []
	var dugu_route := skills.has("dugu")
	var shi_pool: Array = shi_cards(2, int(Data.T("shi_card_gain")), "level") if dugu_route else []
	# 已有技能：每个技能给 2 张升级卡（不同方向，档位随机）
	for id in skills:
		var s: SkillBase = skills[id]
		if dugu_route or s.upgrades.size() >= Data.max_upgrades:
			continue
		var dirs := s.available_dirs()
		_shuffle(dirs)
		for i in mini(2, dirs.size()):
			var tier := Data.roll_tier(rng, st("luck"))
			pool.append({
				"kind": "up_skill", "id": id, "dir": dirs[i], "tier": tier, "src": "level",
				"tag": str(Data.tiers[tier]["name"]), "color": str(Data.tiers[tier]["color"]),
				"title": "%s · %s" % [s.def["name"], Data.directions[dirs[i]]["name"]],
				"desc": "%s　（已升级 %d/%d）" % [s.upgrade_text(dirs[i], tier), s.upgrades.size(), Data.max_upgrades],
			})
	for id in Data.skills:
		var def: Dictionary = Data.skills[id]
		if dugu_route or skills.has(id) or str(def["school"]) != school_id or Data.is_starter(id) or bool(def.get("hidden", false)):      # 起手招式（含无迹九变剑）只能在出发前选，升级时不会出现
			continue
		if skills.size() < MAX_SKILLS:
			var bond_names: Array[String] = []
			for xid in xinfa:
				if (Data.xinfa[xid].get("link", {}) as Dictionary).has(id):
					bond_names.append(str(Data.xinfa[xid]["name"]))
			var desc_ns := "%s　【%s】" % [def["desc"], Data.tags_text(id)]
			if not bond_names.is_empty():
				desc_ns += "\n★ 与「%s」触发同修联动！" % "」「".join(bond_names)
			pool.append({
				"kind": "new_skill", "id": id, "tag": "招式", "src": "level",
				"title": "领悟：%s" % def["name"],
				"desc": desc_ns,
				"_w": 2.5 if not bond_names.is_empty() else 1.0,
			})
	for id in Data.xinfa:
		var def2: Dictionary = Data.xinfa[id]
		if xinfa.has(id):
			if xinfa[id] < int(def2["max_level"]):
				var xt := Data.roll_tier(rng, st("luck"))
				pool.append({
					"kind": "up_xinfa", "id": id, "tier": xt, "src": "level",
					"tag": str(Data.tiers[xt]["name"]), "color": str(Data.tiers[xt]["color"]),
					"title": "%s · 强化（Lv%d→%d）" % [def2["name"], xinfa[id], xinfa[id] + 1],
					"desc": _xinfa_upgrade_desc(id, xt + 1),
					"_w": 1.0,
				})
		elif xinfa.size() < MAX_XINFA:
			var xw := 1.0
			var lk_x: Dictionary = def2.get("link", {})
			for sid in skills:
				if lk_x.has(sid):
					xw *= 2.5
					break
			if xinfa.size() == 1 and not Data.harmony_of(str(xinfa.keys()[0]), id).is_empty():
				xw *= 2.0
			pool.append({
				"kind": "new_xinfa", "id": id, "tag": "心法", "src": "level",
				"title": "修习：%s【%s】" % [def2["name"], "阳" if str(def2.get("yy", "")) == "yang" else "阴"],
				"desc": str(def2["desc"]) + _link_hint(id) + _synergy_hint(id),
				"_w": xw,
			})
	var fresh: Array = []
	var seen: Array = []
	for c: Dictionary in pool:
		if not avoid.is_empty() and avoid.has(_choice_key(c)):
			seen.append(c)
		else:
			fresh.append(c)
	var out: Array = shi_pool.duplicate()    # 无迹九变剑：每次至少两张「式」
	for bucket in [fresh, seen]:
		while out.size() < n and not (bucket as Array).is_empty():
			out.append(_pop_weighted_card(bucket))
	# 前 3 次升级若还未修习任何心法，保底提供 1 张心法卡（方便尽早定好构筑方向）
	if xinfa.is_empty() and level <= 4 and not dugu_route and not out.is_empty():
		var has_xf := false
		for c: Dictionary in out:
			if str(c.get("kind", "")) == "new_xinfa":
				has_xf = true
				break
		if not has_xf:
			var xf_cands: Array = []
			for c: Dictionary in fresh + seen:
				if str(c.get("kind", "")) == "new_xinfa":
					xf_cands.append(c)
			if not xf_cands.is_empty():
				out[out.size() - 1] = _pop_weighted_card(xf_cands)
	var hc := _hidden_card(reroll)
	if not hc.is_empty() and not out.is_empty():
		out[rng.randi() % out.size()] = hc
	var wc := _wuming_up_card(out)                       # 学会无名枪法后：每次升级必有一张它的强化
	if not wc.is_empty() and not out.is_empty():
		var wi := rng.randi() % out.size()
		out[wi] = wc
	if out.is_empty():
		out.append({"kind": "heal", "id": "", "tag": "调息", "src": "level", "title": "运功疗伤", "desc": "回复 40% 气血"})
		out.append({"kind": "elixir", "id": "", "tag": "调息", "src": "level", "title": "凝神静气", "desc": "获得相当于当前升级所需 60% 的修为"})
	return out


func _pop_weighted_card(arr: Array) -> Dictionary:
	var total := 0.0
	for c: Dictionary in arr:
		total += maxf(0.1, float(c.get("_w", 1.0)))
	var r := rng.randf() * total
	for i in arr.size():
		r -= maxf(0.1, float((arr[i] as Dictionary).get("_w", 1.0)))
		if r <= 0.0:
			var picked: Dictionary = arr[i]
			arr.remove_at(i)
			return picked
	return arr.pop_back()


## 学会无名枪法后，每次升级三选一里必定有一张它的强化卡（方向：连击 / 暴击 / 暴击伤害 / 贯穿 / 破绽）；已有就不重复，升满后不再出
func _wuming_up_card(cur: Array) -> Dictionary:
	if not skills.has("wuming_spear"):
		return {}
	var s: SkillBase = skills["wuming_spear"]
	if s.upgrades.size() >= Data.max_upgrades:
		return {}
	for c: Dictionary in cur:
		if str(c.get("kind", "")) == "up_skill" and str(c.get("id", "")) == "wuming_spear":
			return {}
	var dirs := s.available_dirs()
	if dirs.is_empty():
		return {}
	_shuffle(dirs)
	var tier := Data.roll_tier(rng, st("luck"))
	return {
		"kind": "up_skill", "id": "wuming_spear", "dir": dirs[0], "tier": tier, "src": "level",
		"tag": str(Data.tiers[tier]["name"]), "color": str(Data.tiers[tier]["color"]),
		"title": "%s · %s" % [s.def["name"], Data.directions[dirs[0]]["name"]],
		"desc": "%s　（已升级 %d/%d）" % [s.upgrade_text(dirs[0], tier), s.upgrades.size(), Data.max_upgrades],
	}


## 杨家将的隐藏武功「无名枪法」：每次升级 5% 几率出一张卡（福缘每 +10 点 +2%，身法每 +10 点 +1%，无上限）；
## 局内 10 级后仍没出现过，下一次「另觅机缘」必出一次。枪路 / 棍路都能得到，占一个招式槽。
func _hidden_card(reroll: bool) -> Dictionary:
	if school_id != "spear" or skills.has("wuming_spear") or skills.size() >= MAX_SKILLS or not Data.skills.has("wuming_spear"):
		return {}
	var chance := 0.05 + float(int(meta_alloc.get("luk", 0)) / 10) * 0.02 + float(int(meta_alloc.get("agi", 0)) / 10) * 0.01
	var forced := reroll and level >= 10 and not hidden_seen
	if not forced and rng.randf() >= chance:
		return {}
	hidden_seen = true
	var def: Dictionary = Data.skills["wuming_spear"]
	return {"kind": "new_skill", "id": "wuming_spear", "tag": "隐藏武功", "src": "level", "color": "#f0b429",
		"title": "领悟：%s（隐藏武功）" % def["name"], "desc": "%s　【%s】" % [def["desc"], Data.tags_text("wuming_spear")]}


## 八卦阵：生成后持续 on 秒（第 3 / 6 / 8 秒随机重排所有门），然后冷却 off 秒再生成。盘面以生成时玩家所在处为中心，对玩家和怪物都生效。
## 玩家连续待在阵内超过 stay 秒：「阴阳八卦，唯我破阵」——获得所有益处 buff 的 50%，持续到下次阵法出现
func _tick_bagua(dt: float) -> void:
	if not _finale_q.is_empty():
		for q in _finale_q:
			q["t"] = float(q["t"]) - dt
		while not _finale_q.is_empty() and float(_finale_q[0]["t"]) <= 0.0:
			var ln: Dictionary = _finale_q.pop_front()
			add_fx("text", player_pos + Vector2(0, float(ln.get("dy", -120.0))), float(ln.get("life", 3.0)), {"text": str(ln["text"]), "size": int(ln["size"]), "color": ln["color"]})
			if bool(ln.get("shake", false)):
				shake = maxf(shake, 8.0)
	if not bagua_on:
		return
	bagua_true_t = maxf(0.0, bagua_true_t - dt)
	bagua_t += dt
	var on_len := float(bagua_cfg.get("on", 10.0))
	var off_len := float(bagua_cfg.get("off", 10.0))
	var R := float(bagua_cfg.get("radius", 860.0))
	if boss_spawned:                                          # 大 Boss 现身后不再生成八卦阵（正在生效的也立刻收掉）
		if bagua_active:
			_bagua_end()
	elif not bagua_active:
		if bagua_t >= (float(bagua_cfg.get("first", 8.0)) if bagua_shuffles == 0 else off_len):
			_bagua_spawn()
	else:
		var times: Array = bagua_cfg.get("shuffles", [3.0, 6.0, 8.0])
		while bagua_si < times.size() and bagua_t >= float(times[bagua_si]):
			bagua_si += 1
			_bagua_reshuffle()
		if bagua_t >= on_len:
			_bagua_end()
	bagua_spd = 0.0
	bagua_cd = 0.0
	bagua_dmg = 1.0
	bagua_def = false
	bagua_taken = 1.0
	bagua_crit = 0.0
	bagua_noemp = false
	bagua_slow = 0.0
	bagua_here = ""
	var maxhp := st("max_hp")
	var maxn := st("max_neili")
	if bagua_active:
		bagua_here = _bagua_gate_at(player_pos)
		if player_pos.distance_to(bagua_center) <= R:
			bagua_inside_t += dt
			if bagua_inside_t >= float(bagua_cfg.get("stay", 8.0)) and not bagua_break:
				bagua_break = true
				bagua_broke_count += 1
				add_fx("text", player_pos + Vector2(0, -110), 2.4, {"text": "阴阳八卦，唯我破阵", "size": 34, "color": Color("#f0b429")})
				add_fx("ring", player_pos, 0.8, {"r0": 20.0, "r1": 320.0, "color": Color("#f0b429")})
				shake = maxf(shake, 6.0)
		else:
			bagua_inside_t = 0.0
	if bagua_break or bagua_true_t > 0.0:                     # 唯我破阵 / 真·唯我破阵：所有益处 buff 的 50%（跟着玩家，不用站在门里）
		bagua_spd += 0.125
		bagua_cd += 0.125
		bagua_taken *= 0.85
		bagua_dmg *= 1.10
		bagua_crit += 0.10
		heal_player(maxhp * 0.003 * dt, true)
		add_neili(maxn * 0.01 * dt)
	match bagua_here:
		"sheng":                                   # 回血 + 回内力
			heal_player(maxhp * 0.006 * dt, true)
			add_neili(maxn * 0.02 * dt)
		"kai":                                     # 快
			bagua_spd += 0.25
			bagua_cd += 0.25
		"xiu":                                     # 稳
			bagua_def = true
			bagua_taken *= 0.7
			player_knock = Vector2.ZERO
		"jingv":                                   # 凶
			bagua_dmg *= 1.2
			bagua_crit += 0.2
		"shang":
			Sfx.play("bagua_bad", 0.05, -4.0)
			_bagua_hurt(maxhp * 0.05 * dt)
		"si":                                      # 重伤、重度减速、轻功封印
			Sfx.play("bagua_bad", 0.05, -4.0)
			_bagua_hurt(maxhp * 0.08 * dt)
			bagua_slow = 0.3
		"jings":                                   # 减速、招式变慢
			bagua_slow = 0.2
			bagua_cd -= 0.6
		"du":                                      # 耗内力、封住催动
			neili = maxf(0.0, neili - maxn * 0.04 * dt)
			bagua_noemp = true
	# 对怪物同样生效（每 0.1 秒结算一次；小 Boss 吃百分比掉血的一半；没有内力 / 冷却机制的效果不适用）
	bagua_enemy_t += dt
	if bagua_enemy_t >= 0.1:
		var dt2 := bagua_enemy_t
		bagua_enemy_t = 0.0
		if bagua_active:
			for e in _query(bagua_center, R):
				if not e.alive or e.is_prop:
					continue
				var gid := _bagua_gate_at(e.pos)
				if gid == "":
					continue
				e.gate_t = 0.25
				e.gate_spd = 1.0
				e.gate_def = 1.0
				e.gate_dmg = 1.0
				var bf := 0.5 if e.is_boss else 1.0                 # 小 Boss 在凶门里只吃一半的百分比掉血
				match gid:
					"sheng": e.hp = minf(e.max_hp, e.hp + e.max_hp * 0.01 * dt2)
					"kai": e.gate_spd = 1.25
					"xiu":
						e.gate_def = 0.7
						e.knock = Vector2.ZERO
					"jingv": e.gate_dmg = 1.2
					"shang": damage_enemy(e, e.max_hp * 0.05 * dt2 * bf, Vector2.ZERO)
					"si":
						damage_enemy(e, e.max_hp * 0.08 * dt2 * bf, Vector2.ZERO)
						slow_enemy(e, 0.7, 0.3)
					"jings": slow_enemy(e, 0.8, 0.3)


## 整局的八卦阵都触发了「唯我破阵」→ 大 Boss 现身时触发特殊剧情：
## 杨家将：「我已经看破了你的阵法。且看看我的阵法如何」→「阵法·杨家无敌」：Boss 不再生成罡气、防御 −30%、攻击 −20%、移速 −50%；
## 其他职业：「真·唯我破阵」——60 秒的唯我破阵 buff
func _bagua_finale() -> void:
	if not bagua_on or bagua_finale_done or bagua_shuffles < 1 or bagua_broke_count < bagua_shuffles:
		return
	bagua_finale_done = true
	if not Save.story_flag("feat_bagua_perfect"):
		Save.mark_story_flag("feat_bagua_perfect")
		banter_emitted.emit("江湖奇遇 · 完整破阵", "竟将海棠屿八卦迷阵彻头彻尾看破！回竹溪村向老村长告知破阵之悟，或可得传无冷却绝学「缩步移形」！", "res://assets/town/npc/chief.png", Color("#ffe47a"))
	if school_id == "spear":
		_finale_q.append({"t": 0.1, "text": "杨家将：「我已经看破了你的阵法。且看看我的阵法如何」", "size": 26, "color": Color("#f3ead2"), "life": 3.4, "dy": -110.0})
		_finale_q.append({"t": 3.0, "text": "阵法·杨家无敌", "size": 64, "color": Color("#f0b429"), "life": 3.0, "dy": -150.0, "shake": true})
		for b in bosses:
			if b.alive and b.is_final:
				b.guard = 0.0                                   # 不再生成罡气
				b.guard_max = 0.0
				b.defense *= 0.7                                # 防御 −30%
				b.def_down = maxf(b.def_down, 0.3)
				b.def_down_t = 1.0e9
				b.atk_down = 0.2                                # 攻击 −20%
				b.atk_down_t = 1.0e9
				b.speed *= 0.5                                  # 移速 −50%
				add_fx("text", b.pos + Vector2(0, -b.radius - 44), 2.4, {"text": "罡气散尽　防御 −30%　攻击 −20%　移速 −50%", "size": 22, "color": Color("#f0b429")})
	else:
		bagua_true_t = 60.0
		_finale_q.append({"t": 0.1, "text": "真·唯我破阵", "size": 60, "color": Color("#f0b429"), "life": 3.0, "dy": -140.0, "shake": true})
		_finale_q.append({"t": 0.1, "text": "八卦阵的益处加持 60 秒", "size": 24, "color": Color("#f3ead2"), "life": 3.0, "dy": -96.0})


func _bagua_order() -> Array:
	var ids: Array = BAGUA_GATES.keys()
	_shuffle(ids)
	return ids


## 阵法生成：以玩家所在处为中心
func _bagua_spawn() -> void:
	bagua_gates = bagua_next.duplicate() if not bagua_next.is_empty() else _bagua_order()
	bagua_next = []
	bagua_warn = false
	bagua_active = true
	bagua_t = 0.0
	bagua_si = 0
	bagua_inside_t = 0.0
	bagua_break = false                                       # 上一轮的破阵 buff 在新阵法出现时结束
	bagua_center = player_pos
	bagua_shuffles += 1
	Sfx.play("bagua_shift")
	add_fx("text", player_pos + Vector2(0, -90), 1.6, {"text": "八卦阵现", "size": 30, "color": Color("#f0b429")})
	add_fx("ring", player_pos, 0.8, {"r0": 20.0, "r1": float(bagua_cfg.get("radius", 860.0)), "color": Color("#f0b429")})


## 阵法生效期间随机重排所有门（第 3 / 6 / 8 秒；Boss 的「奇门易位」也走这里）
func _bagua_reshuffle() -> void:
	if not bagua_active:
		return
	bagua_gates = bagua_next.duplicate() if not bagua_next.is_empty() else _bagua_order()
	bagua_next = []
	bagua_warn = false
	bagua_reshuffles += 1
	Sfx.play("bagua_shift")
	add_fx("text", bagua_center + Vector2(0, -60), 1.0, {"text": "八门易位", "size": 28, "color": Color("#f0b429")})


func _bagua_shuffle() -> void:
	_bagua_reshuffle()


func _bagua_end() -> void:
	bagua_active = false
	bagua_gates = []
	bagua_t = 0.0
	bagua_inside_t = 0.0


func _bagua_gate_at(pos: Vector2) -> String:
	if bagua_gates.is_empty():
		return ""
	var d := pos - bagua_center
	if d.length() > float(bagua_cfg.get("radius", 860.0)):
		return ""
	var idx := int(floor(wrapf(d.angle() + PI / 8.0, 0.0, TAU) / (PI / 4.0))) % 8
	return str(bagua_gates[idx])


## 门的伤害直接扣血（不触发格挡 / 无敌帧）
func _bagua_hurt(amount: float) -> void:
	if god or over:
		return
	hp -= amount
	if hp <= 0.0:
		hp = 0.0
		over = true
		won = false
		player_died.emit()


func add_gs(x: float) -> void:
	spear_gs = minf(100.0, spear_gs + x * (1.0 + st("gs_gain")))


func has_route(route: String) -> bool:
	for sid in skills:
		if str((skills[sid] as SkillBase).def.get("route", "")) == route:
			return true
	return false


func block_chance() -> float:
	var b := st("block_chance")
	if panlong_t > 0.0:
		b += 0.30
	if spear_guard_t > 0.0:
		b += 0.50
	if tiebi_t > 0.0:
		b += 0.1 * st("t_tiebi")                         # 铁壁连环
	if panlong_t > 0.0:
		b += 0.2 * st("t_longteng")                      # 龙腾九天·极：守势期间格挡几率再 +20%
	return minf(0.70 + 0.05 * st("t_wuxie"), b)          # 格挡几率上限 70%（无懈可击：75 / 80 / 85%）


## 成功格挡：挥棍划半个圈、稍微震退近身的敌人；棍势 +10；盘龙守势中龙影反击
func _on_block() -> void:
	block_count += 1
	if st("block_heal") > 0.0 and time - _icd_block_heal >= 1.0:
		_icd_block_heal = time
		hp = minf(st("max_hp"), hp + st("block_heal") * heal_mult())
	if u_any and st("u_spear_2") > 0.0:
		u_guard_buff_t = 3.0                                   # 守魂
	if school_id != "spear":
		return
	add_gs(10.0)                                           # 枪路 / 棍路都攒棍势
	if st("ji_spear") > 0.0 and time - _icd_ji_spear >= 1.0:
		_icd_ji_spear = time
		heal_player(st("max_hp") * 0.012 * heal_mult(), true)
	var kr := 110.0 * (1.0 + 0.3 * st("t_xieli_b"))                       # 卸力：震退范围 +30%/级
	for e in _query(player_pos, kr):
		if e.alive and not e.is_boss and not e.is_prop:
			e.knock += (e.pos - player_pos).normalized() * 320.0
	var fj := int(st("t_fanji"))                                         # 反击：格挡成功自动反击周围一枪
	if fj > 0:
		for sk0: SkillBase in skills.values():
			if str(sk0.def.get("school", "")) == "spear":
				_spear_ctx = true
				area_hit_raw(player_pos, 120.0, sk0.p("damage") * (0.15 + 0.20 * float(fj)), sk0.tags(), sk0.id, 200.0)
				_spear_ctx = false
				break
	if st("t_tiebi") > 0.0:
		tiebi_t = 1.0
	if st("t_yishou") > 0.0:                                             # 以守为攻：每格挡 4/3 次，下一击增伤
		yishou_n += 1
		if yishou_n >= (4 if st("t_yishou") < 2.0 else 3):
			yishou_n = 0
			yishou_buff = 1.5 if st("t_yishou") < 2.0 else 2.0
	Sfx.play("block_staff", 0.05, 0.0)
	Sfx.play("block_swing", 0.05, -3.0)
	add_fx("slash", player_pos, 0.3, {"angle": facing.angle(), "arc": PI, "r": 80.0, "heavy": true, "color": Color("#e8f2ff"), "vfx": "fx_block_swing" if vfx.has("fx_block_swing") else "", "size": 170.0})
	add_fx("ring", player_pos, 0.3, {"r0": 20.0, "r1": 110.0, "color": Color(1, 1, 1, 0.5), "vfx": "fx_block_wave" if vfx.has("fx_block_wave") else ""})
	if panlong_t > 0.0 and skills.has("panlong_staff"):
		(skills["panlong_staff"] as SpearSkills.PanLong).counter()


func _tick_spear(dt: float) -> void:
	if school_id != "spear":
		return
	var moved := player_pos.distance_to(spear_last_pos)
	spear_last_pos = player_pos
	if moved < 60.0 and has_route("spear"):                # 靠移动攒枪势：每走 100 像素 +10（位移 / 冲刺 / 击退除外的瞬移不算）
		spear_qs = minf(100.0, spear_qs + moved * 0.1 * (1.0 + st("qs_gain")))
	spear_combo_t -= dt
	if spear_combo_t <= 0.0:
		spear_combo = 0
	spear_buff_t = maxf(0.0, spear_buff_t - dt)
	spear_guard_t = maxf(0.0, spear_guard_t - dt)
	_spear_aura_t -= dt
	if _spear_aura_t <= 0.0:
		_spear_aura_t = 0.5
		if spear_gs >= 100.0 and vfx.has("aura_staff_charge"):
			add_fx("ring", player_pos, 0.55, {"r0": 10.0, "r1": 10.0, "color": Color.WHITE, "vfx": "aura_staff_charge", "size": 190.0})
		if spear_qs >= 100.0 and vfx.has("aura_spear_charge"):
			add_fx("ring", player_pos, 0.55, {"r0": 10.0, "r1": 10.0, "color": Color.WHITE, "vfx": "aura_spear_charge", "size": 200.0})
		if panlong_t > 0.0 and vfx.has("fx_panlong"):
			add_fx("ring", player_pos + Vector2(0, 14.0), 0.55, {"r0": 10.0, "r1": 10.0, "color": Color.WHITE, "vfx": "fx_panlong", "size": 120.0, "yscale": 0.45})
	if panlong_t > 0.0:
		panlong_t -= dt
		if panlong_t <= 0.0 and skills.has("panlong_staff"):
			(skills["panlong_staff"] as SpearSkills.PanLong).finale()


## 枪法命中：累计连击（2 秒内），每 10 连击触发「枪影」；棍法近身命中攒棍势
func _spear_on_hit(sk: SkillBase, e: Enemy) -> void:
	if str(sk.def.get("school", "")) != "spear":
		return
	var wf := st("t_wanfa_gui") > 0.0                                 # 万法归宗：任意招式命中都计连击、攒枪势
	if str(sk.def.get("route", "")) == "spear" or wf:
		var add := 1 + (int(st("t_wuban")) if sk.id == "meihua_spear" else 0)
		spear_combo += add
		spear_combo_t = 2.0
		spear_since_shadow += add
		if spear_since_shadow >= [10, 8, 6, 5][clampi(int(st("t_yingying")), 0, 3)]:
			spear_since_shadow = 0
			_spear_shadow(sk, e)
	if wf and str(sk.def.get("route", "")) != "spear":
		spear_qs = minf(100.0, spear_qs + 2.0 * (1.0 + st("qs_gain")))
	if e.pos.distance_to(player_pos) < 120.0:
		add_gs(2.0)                                        # 近身命中攒棍势（枪路也算）


## 枪影：对周围最多 3 个目标各追加一枪（半伤）
func _spear_shadow(sk: SkillBase, from: Enemy) -> void:
	_spear_ctx = true
	var n := 0
	for e in _query(player_pos, 300.0):
		if n >= 3 + int(st("t_yingk")):
			break
		if e.alive and e != from and not e.is_prop:
			hit_enemy(e, sk.p("damage") * 0.5, sk.tags(), (e.pos - player_pos).normalized() * 60.0, sk.id)
			add_fx("ray", player_pos, 0.2, {"to": e.pos, "width": 10.0, "color": Color("#dfe8f5")})
			n += 1
	_spear_ctx = false
	if n > 0:
		add_fx("text", player_pos + Vector2(0, -60), 0.8, {"text": "枪影", "size": 22, "color": Color("#dfe8f5")})


## 枪尖命中：露出破绽 + 飘字
func spear_tip_hit(e: Enemy) -> void:
	if e.is_prop or e.warded or not e.alive:
		return
	apply_vuln(e, 0.12)
	var dx := int(st("t_dianxue"))                                       # 点穴：枪尖命中后追击一枪
	if dx > 0 and not _spear_ctx:
		for sk0: SkillBase in skills.values():
			if str(sk0.def.get("route", "")) == "spear":
				_spear_ctx = true
				hit_enemy(e, sk0.p("damage") * (0.1 + 0.2 * float(dx)), sk0.tags(), Vector2.ZERO, sk0.id)
				_spear_ctx = false
				break
	if vfx.has("fx_spear_tip") and effects.size() < MAX_EFFECTS:
		add_fx("ring", e.pos, 0.3, {"r0": 10.0, "r1": 10.0, "color": Color.WHITE, "vfx": "fx_spear_tip", "size": 110.0})
	if effects.size() < MAX_EFFECTS and rng.randf() < 0.35:
		add_fx("text", e.pos + Vector2(0, -e.radius - 26), 0.7, {"text": "枪尖", "size": 20, "color": Color("#ffd878")})


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t


func apply_choice(c: Dictionary) -> void:
	var old_max := st("max_hp")
	var id: String = c["id"]
	match str(c["kind"]):
		"new_skill":
			add_skill(id)
		"up_skill":
			var s: SkillBase = skills[id]
			s.add_upgrade(str(c["dir"]), int(c["tier"]))
		"shi_new", "shi_up":
			add_shi(id, int(c["gain"]))
			shi_bonus[id] = float(shi_bonus.get(id, 0.0)) + float(c.get("bonus", 0.0))
		"new_xinfa":
			if xinfa.size() >= MAX_XINFA and not xinfa.has(id):      # 局内最多学两种心法：兜底，哪怕有张旧卡被点中也不会多学
				return
			xinfa[id] = 1
			xinfa_q[id] = []
		"up_xinfa":
			xinfa[id] = int(xinfa[id]) + 1
			var qa: Array = xinfa_q.get(id, [])
			qa.append(int(c.get("tier", 0)))
			xinfa_q[id] = qa
		"enhance":
			if id == enhance_id:                                       # 选目前生效的那一本：升一级，满级给奖励
				if enhance_level < 3:
					enhance_level += 1
					_enhance_upgraded(player_pos)
				else:
					heal_player(st("max_hp") * 0.20, false)
					exp_now += int(exp_next * 0.4)
					add_fx("text", player_pos + Vector2(0, -30), 1.2, {"text": "强化已圆满：气血回复、修为精进", "size": 20, "color": GOLD})
			else:                                                      # 换一本：替换原来的强化，从 Lv1 开始
				enhance_id = id
				enhance_level = 1
				add_fx("ring", player_pos, 0.8, {"r0": 10.0, "r1": 220.0, "color": GOLD})
		"heal":
			heal_player(st("max_hp") * 0.25, false)
		"elixir":
			exp_now += int(exp_next * 0.6)
	recalc()
	hp += maxf(0.0, st("max_hp") - old_max)
	if str(c["src"]) == "chest":
		pending_chests = maxi(0, pending_chests - 1)
	else:
		pending_levels = maxi(0, pending_levels - 1)
	# 额外的修为可能再触发升级
	if exp_now >= exp_next:
		_gain_exp(0)


# =====================================================================
# 特效 & 绘制
# =====================================================================

func add_fx(kind: String, at: Vector2, life: float, extra: Dictionary = {}) -> void:
	var important := (kind == "text" and int(extra.get("size", 18)) >= 24) or bool(extra.get("keep", false))     # keep：连击斩击线条，怪多时也要画出来
	if not important:
		if kind == "text" and not Settings.show_dmg_nums() and str(extra.get("text", "")).is_valid_int():
			return
		if not _vis(at, 120.0):
			return
		if effects.size() >= MAX_EFFECTS:
			return
		if kind == "text":
			var tc := 0
			for fx0 in effects:
				if fx0["kind"] == "text":
					tc += 1
					if tc >= MAX_TEXT_FX:
						return
	var fx := {"kind": kind, "pos": at, "t": 0.0, "life": life}
	fx.merge(extra)
	effects.append(fx)


func _update_effects(dt: float) -> void:
	var j := 0
	for fx in effects:
		fx["t"] = float(fx["t"]) + dt
		if fx["t"] < fx["life"]:
			if fx["kind"] == "text":
				fx["pos"] = Vector2(fx["pos"]) + Vector2(0, -40) * dt
			effects[j] = fx
			j += 1
	effects.resize(j)


func _vis(p: Vector2, margin: float = 40.0) -> bool:
	return absf(p.x - player_pos.x) < 640.0 + margin and absf(p.y - player_pos.y) < 360.0 / Depth.tilt + margin


func _draw() -> void:
	_draw_background()
	_draw_bagua()
	_draw_tongren()
	_draw_qiyu()
	_draw_yanmen()
	_draw_zones()
	_draw_hzones()
	for i in gem_pos.size():
		var g := gem_pos[i]
		if _vis(g):
			_draw_gem(g, gem_val[i], gem_age[i])
	for pl in pills:
		if _vis(pl["pos"]):
			_draw_pill(pl)
	for it in absorb_items:
		if _vis(it["pos"], 80.0):
			_draw_absorb(it)
	if hs_on:
		_draw_huashan_ground()
		_draw_huashan_watchers()
		_draw_huashan_mystic()
	for c in chests:
		if _vis(c) and pickup_art.has("chest"):
			var bob2 := sin(time * 4.0) * 3.0
			draw_circle(c + Vector2(0, 14), 16.0, Color(0, 0, 0, 0.18))
			draw_circle(c + Vector2(0, bob2), 30.0, Color(GOLD, 0.12 + 0.08 * sin(time * 5.0)))
			_draw_pickup("chest", c + Vector2(0, bob2), 44.0)
		elif _vis(c):
			var bob := sin(time * 4.0) * 3.0
			draw_rect(Rect2(c + Vector2(-11, -8 + bob), Vector2(22, 16)), Color("#8a5a1f"))
			draw_rect(Rect2(c + Vector2(-11, -8 + bob), Vector2(22, 16)), GOLD, false, 2.0)
			draw_arc(c + Vector2(0, bob), 20.0, 0.0, TAU, 20, Color(GOLD, 0.4 + 0.3 * sin(time * 5.0)), 2.0)
	for e in enemies:
		if e.cast_id != "" and e.alive and _vis(e.pos, 300.0):
			BossAI.draw_telegraph(self, e)
	# 角色、怪物、场景物件按「脚底的 y」从上到下排序再画：靠下的盖住靠上的，前后关系才对
	var ents: Array = []
	var uniq := 0.0
	for e in enemies:
		if _vis(e.pos, 60.0):
			var key := _enemy_art_key(e)
			var fy := e.pos.y + (enemy_art.height_of(key) * 0.42 if enemy_art != null and enemy_art.has(key) else e.radius)
			uniq += 1e-6
			ents.append([fy + uniq, 0, e])         # 加一点点序号让第一项互不相同：用原生排序，比 sort_custom 快得多
	_lite = ents.size() > LITE_ENEMIES
	if map_art != null:
		for pr in map_art.visible_props(player_pos, Vector2(700.0, 420.0 / Depth.tilt)):
			uniq += 1e-6
			ents.append([(pr["pos"] as Vector2).y + uniq, 1, pr])
	ents.append([player_pos.y + 14.0 + 0.5, 2, null])
	ents.sort()
	for it in ents:
		match int(it[1]):
			0: _draw_enemy(it[2])
			1: map_art.draw_prop(self, it[2])
			2: _draw_player()
	_draw_ep_loot()
	_draw_qiyu_wards()                 # 画在角色之后：金圈和字不被立绘盖住
	for p in projs:
		if _vis(p.pos):
			_draw_proj(p)
	_draw_effects()


## 海纳百川：旋转的紫青色星旋，比还丹大得多，远处也看得见
func _draw_absorb(it: Dictionary) -> void:
	var c: Vector2 = it["pos"]
	var t := time * 3.0
	if pickup_art.has("absorb"):
		draw_circle(c, 30.0 + 3.0 * sin(t * 1.3), Color("#b98cff", 0.14))
		_draw_pickup("absorb", c, 44.0, time * 1.5)
		return
	draw_circle(c, 26.0 + 3.0 * sin(t * 1.3), Color("#b98cff", 0.16))
	for k in 3:
		var a0 := t + k * TAU / 3.0
		draw_arc(c, 18.0 - k * 3.0, a0, a0 + 2.4, 14, Color("#b98cff", 0.9), 3.0)
		draw_arc(c, 11.0 - k * 2.0, -a0 * 1.4, -a0 * 1.4 + 2.0, 10, Color("#4fe0d0", 0.9), 2.0)
	draw_circle(c, 4.0, Color("#fff6dc"))


## 还丹：像素风小葫芦丹——小的红褐色，大的金色带光晕
func _draw_pill(pl: Dictionary) -> void:
	var at: Vector2 = pl["pos"]
	var big: bool = pl["kind"] == "large"
	var bob := sin(time * 5.0 + at.x * 0.1) * 2.0
	var c := at + Vector2(0, bob)
	if pickup_art.has("gourd"):
		if big:
			draw_circle(c, 18.0, Color(GOLD, 0.2 + 0.1 * sin(time * 6.0)))
		_draw_pickup("gourd", c, 34.0 if big else 24.0)
		return
	var u := 3.0 if big else 2.2                 # 一个像素块的边长
	var body := Color("#e0a82e") if big else Color("#c2452d")
	var dark := Color("#7a4a12") if big else Color("#6e1f12")
	var hi := Color("#fff2b0") if big else Color("#f08c70")
	if big:
		draw_circle(c, 14.0, Color(GOLD, 0.18 + 0.1 * sin(time * 6.0)))
	# 葫芦：上小下大，像素块拼出
	draw_rect(Rect2(c + Vector2(-1.0, -4.0) * u, Vector2(2.0, 1.0) * u), dark)                 # 瓶塞
	draw_rect(Rect2(c + Vector2(-1.5, -3.0) * u, Vector2(3.0, 2.0) * u), body)                 # 上腹
	draw_rect(Rect2(c + Vector2(-2.5, -1.0) * u, Vector2(5.0, 3.0) * u), body)                 # 下腹
	draw_rect(Rect2(c + Vector2(-1.5, 2.0) * u, Vector2(3.0, 1.0) * u), body)
	draw_rect(Rect2(c + Vector2(-2.5, -1.0) * u, Vector2(1.0, 3.0) * u), dark)                  # 左侧暗边
	draw_rect(Rect2(c + Vector2(1.0, -3.0) * u, Vector2(1.0, 1.0) * u), dark)
	draw_rect(Rect2(c + Vector2(0.5, -0.5) * u, Vector2(1.0, 1.0) * u), hi)                     # 高光


func _hash(cx: int, cy: int) -> int:
	return absi((cx * 73856093) ^ (cy * 19349663))


func _draw_background() -> void:
	if map_art != null:
		map_art.draw_ground(self, player_pos, Vector2(680.0, 400.0 / Depth.tilt))
		if map_layout != null:
			map_layout.draw_outside(self, player_pos, Vector2(760.0, 470.0 / Depth.tilt))
		return
	# 水墨风占位：淡墨山石 + 草丛笔触，按格子哈希稳定生成
	var cs := 180
	var x0 := int(floorf((player_pos.x - 720.0) / cs))
	var x1 := int(floorf((player_pos.x + 720.0) / cs))
	var y0 := int(floorf((player_pos.y - 440.0 / Depth.tilt) / cs))
	var y1 := int(floorf((player_pos.y + 440.0 / Depth.tilt) / cs))
	for cx in range(x0, x1 + 1):
		for cy in range(y0, y1 + 1):
			var h := _hash(cx, cy)
			var c := Vector2(cx * cs + (h % 140), cy * cs + ((h / 7) % 140))
			match h % 5:
				0:
					var r := 22.0 + (h % 38)
					for k in 3:
						draw_circle(c + Vector2(k * 7, -k * 5), r * (1.0 - 0.28 * k), Color(0.15, 0.17, 0.2, 0.05))
				1:
					for k in 3:
						var b := c + Vector2(k * 5, 0)
						draw_line(b, b + Vector2(-4 + k * 3, -13), Color(0.12, 0.3, 0.2, 0.28), 2.0)


func _draw_zones() -> void:
	for z in zones:
		var zpos: Vector2 = z["pos"]
		var zr: float = z["r"]
		match str(z["kind"]):
			"impact":
				pass       # 玩家自己的招式不画预警圈（红色预警只属于敌人，避免混淆）；落地时才有特效
			"crack":
				if vfx.has("zone_crack"):
					continue
				var a := 1.0 - float(z["t"]) / float(z["life"])
				draw_circle(zpos, zr, Color(0.1, 0.08, 0.06, 0.12 * a + 0.04))
				for k in 7:
					var ang := TAU * k / 7.0 + 0.4
					var mid := zpos + Vector2.from_angle(ang) * zr * 0.5 + Vector2.from_angle(ang + 1.2) * 8.0
					draw_line(zpos, mid, Color(0.1, 0.06, 0.04, 0.7 * a), 2.0)
					draw_line(mid, zpos + Vector2.from_angle(ang) * zr * 0.95, Color(0.1, 0.06, 0.04, 0.7 * a), 2.0)
			"fire":
				if vfx.has("fx_blade_fire"):
					continue
				var a3 := 1.0 - float(z["t"]) / float(z["life"])
				draw_circle(zpos, zr, Color(1.0, 0.45, 0.1, 0.12 * a3 + 0.04))
				draw_arc(zpos, zr, 0.0, TAU, 32, Color(1.0, 0.6, 0.2, 0.6 * a3), 2.0)
			"vortex":
				if vfx.has("zone_vortex"):
					continue
				var a2 := 1.0 - float(z["t"]) / float(z["life"])
				for k in 3:
					var rot := float(z["t"]) * 6.0 + k * 2.1
					draw_arc(zpos, zr * (0.35 + 0.2 * k), rot, rot + 2.0, 16, Color(INK, 0.4 * a2), 3.0)


## 弓手：行走用第 1~2 帧，预警 / 放箭时用拉弓的第 3~4 帧
const MELEE_ANIM := 0.4          # 近战出手动画时长（秒）


## 当前应播放的「一次性动作」：返回 [条带 id, 帧号]，没有（或没有对应素材）时返回空数组，走原来的循环动画
## 攻击：施法 / 出招期间按进度播放；近战杂兵在接触伤害时播放。蓄力：Boss 预警阶段循环。受击：被打中的瞬间。
func _enemy_action(e: Enemy, key: String) -> Array:
	if enemy_art == null:
		return []
	var ak := key + "_attack"
	if e.cast_id != "":
		if enemy_art.has(ak):
			var total := maxf(0.2, maxf(e.cast_dur, 0.5))
			var n := enemy_art.frame_count(ak)
			return [ak, int(clampf(e.cast_t / total, 0.0, 0.999) * n)]
	elif e.melee_t > 0.0 and enemy_art.has(ak):
		return [ak, int((1.0 - e.melee_t / MELEE_ANIM) * enemy_art.frame_count(ak))]
	if e.is_boss and e.boss_state == "windup" and enemy_art.has(key + "_windup"):
		var wk := key + "_windup"
		return [wk, int(time * 8.0) % enemy_art.frame_count(wk)]
	if e.flash > 0.0 and enemy_art.has(key + "_hurt"):
		var hk := key + "_hurt"
		return [hk, mini(enemy_art.frame_count(hk) - 1, int((0.12 - e.flash) * 20.0))]
	return []


func _fr0(e: Enemy, key: String) -> int:
	return 2 if (key == "archer" and e.cast_id != "") else 0


func _fr1(e: Enemy, key: String) -> int:
	if key == "archer":
		return 3 if e.cast_id != "" else 1
	return -1


func _enemy_art_key(e: Enemy) -> String:
	if e.art_key != "":
		return e.art_key           # 复用别的怪的素材（弓手 / 蛮兵）
	if e.is_final:
		return "boss"
	if e.is_boss:
		return e.type_id        # 小 Boss：有对应素材才用（mini_boss_1 ...）
	if e.is_elite:
		return "elite"
	return e.type_id


func _draw_enemy(e: Enemy) -> void:
	if e.is_prop:
		_draw_prop(e)
		return
	var key := _enemy_art_key(e)
	if enemy_art != null and enemy_art.has(key):
		_draw_enemy_sprite(e, key)
		return
	var c := Color.WHITE if e.flash > 0.0 else e.color
	var r := e.radius
	draw_circle(e.pos + Vector2(0, r * 0.8), r * 0.8, Color(0, 0, 0, 0.10))
	if streak_frenzy_tier() > 0:
		draw_arc(e.pos, r + 3.0, 0.0, TAU, 22, Color(1.0, 0.1, 0.12, 0.85), 2.5)
	if e.is_boss and e.boss_state == "windup":
		draw_line(e.pos, e.pos + e.charge_dir * 260.0, Color(VERMILION, 0.3), r * 1.6)
	draw_circle(e.pos, r, c)
	draw_arc(e.pos, r, 0.0, TAU, 22, Color(0.04, 0.04, 0.05, 0.9), 2.0)
	if e.is_boss:
		draw_arc(e.pos, r + 8.0, 0.0, TAU, 32, Color(VERMILION, 0.6), 3.0)
		draw_line(e.pos + Vector2(r * 0.4, 0), e.pos + Vector2(r * 1.9, -r * 0.9), Color("#e8e8e8"), 5.0)
	else:
		match e.type_id:
			"bandit":
				draw_line(e.pos + Vector2(-r * 0.85, -r * 0.35), e.pos + Vector2(r * 0.85, -r * 0.35), VERMILION, 3.0)
			"blade":
				draw_line(e.pos + Vector2(r * 0.6, -r * 0.1), e.pos + Vector2(r * 1.7, -r * 1.2), Color("#d8d8d8"), 3.0)
			"soldier":
				draw_colored_polygon(PackedVector2Array([
					e.pos + Vector2(-r * 0.8, -r * 0.3), e.pos + Vector2(0, -r * 1.3), e.pos + Vector2(r * 0.8, -r * 0.3)]),
					Color("#9aa7b4"))
	if e.is_elite:
		draw_arc(e.pos, r + 5.0, 0.0, TAU, 26, GOLD, 3.0)
	if e.is_boss:
		if e.weak_t > 0.0:
			draw_arc(e.pos, r + 8.0, 0.0, TAU, 32, Color(GOLD, 0.5 + 0.5 * sin(time * 16.0)), 4.0)
		elif e.guard > 0.0:
			draw_arc(e.pos, r + 8.0, 0.0, TAU * e.guard / maxf(1.0, e.guard_max), 32, Color("#4fe0d0", 0.85), 4.0)
	if e.stun > 0.0:
		var ang := time * 8.0
		for k in 3:
			var sp := e.pos + Vector2(0, -r - 8.0) + Vector2.from_angle(ang + k * 2.09) * 9.0
			draw_circle(sp, 2.5, GOLD)
	if e.slow_t > 0.0:
		draw_arc(e.pos, r + 2.0, 0.0, TAU, 20, Color("#5aa7d8", 0.8), 2.0)


static func _make_rage_texture() -> Texture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.08, 0.08, 0.35), Color(1.0, 0.05, 0.1, 0.62), Color(1.0, 0.0, 0.1, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## 连斩狂暴：脚下一团红光
func _draw_rage_glow(feet: Vector2, h: float, uid: int) -> void:
	var k := 0.8 + 0.2 * sin(time * 10.0 + float(uid % 7))
	var rw := h * 0.72 * k
	draw_texture_rect(_rage_tex, Rect2(feet.x - rw, feet.y - 2.0 - rw * 0.42, rw * 2.0, rw * 0.84), false)
	rage_draw_count += 1


## 有立绘的怪物：脚底影子 + 立绘（朝向玩家）+ 受击 / 减速的着色 + 精英圈 / 罡气圈 / 眩晕星
func _draw_enemy_sprite(e: Enemy, key: String) -> void:
	var h := enemy_art.height_of(key)
	var feet := e.pos + Vector2(0, h * 0.42)
	var flip := player_pos.x < e.pos.x
	var frenzy := streak_frenzy_tier() > 0
	if _lite and not e.is_boss and not e.is_elite:      # 同屏很多怪：快速画法（影子贴图 + 翻转好的图集，一次绘制）
		var tf := e.tint
		if e.flash > 0.0:
			tf = Color(1.6, 1.3, 1.3)
		elif e.slow_t > 0.0:
			tf = Color(0.72, 0.88, 1.0)
		elif e.stun > 0.0:
			tf = Color(0.85, 0.85, 0.85)
		elif frenzy:
			tf = tf * FRENZY_TINT
		var rw := h * 0.46
		draw_texture_rect(_sh_tex, Rect2(feet.x - rw, feet.y - 1.0 - rw * 0.3, rw * 2.0, rw * 0.6), false)
		if frenzy:
			_draw_rage_glow(feet, h, e.uid)
		var act0 := _enemy_action(e, key)
		if not act0.is_empty():
			enemy_art.draw_frame(self, str(act0[0]), int(act0[1]), feet, flip, tf, 0.0, 1.0, true)
			return
		enemy_art.draw_fast(self, key, time + float(e.uid % 11) * 0.13, feet, flip, tf, _fr0(e, key), _fr1(e, key))
		return
	var walking := e.stun <= 0.0
	var ph := float(e.uid % 11)
	# 素材每帧几乎一样：用起伏 / 前倾 / 轻微挤压补出「走路」的体积感；被打中时被压扁一下
	var big := e.is_boss
	var bob := Depth.bob(time, (2.0 if big else 1.5 + h * 0.03), 5.0 if big else 9.0, ph) if walking else 0.0
	var lean := (-0.06 if flip else 0.06) if walking else 0.0
	var sq := 1.0 + 0.03 * sin(time * 17.0 + ph)
	if e.flash > 0.0:
		sq = 0.86
		lean = (0.12 if flip else -0.12)           # 挨打后仰
	Depth.shadow(self, feet + Vector2(0, -1), h * 0.7, bob)
	if frenzy:
		_draw_rage_glow(feet, h, e.uid)
	if e.is_boss and e.boss_state == "windup":
		draw_line(e.pos, e.pos + e.charge_dir * 260.0, Color(VERMILION, 0.3), e.radius * 1.6)
	var tint := e.tint
	if e.flash > 0.0:
		tint = Color(1.6, 1.3, 1.3)
	elif e.slow_t > 0.0:
		tint = Color(0.72, 0.88, 1.0)
	elif e.stun > 0.0:
		tint = Color(0.85, 0.85, 0.85)
	elif frenzy:
		tint = tint * FRENZY_TINT
	var act := _enemy_action(e, key)
	if not act.is_empty():
		enemy_art.draw_frame(self, str(act[0]), int(act[1]), feet - Vector2(0, bob * 0.3), flip, tint, 0.0, 1.0 if e.flash <= 0.0 else sq)
	else:
		enemy_art.draw(self, key, time + ph * 0.13, feet - Vector2(0, bob), flip, tint, lean, sq, _fr0(e, key), _fr1(e, key))
	var r := e.radius
	if e.is_elite:
		draw_arc(e.pos + Vector2(0, h * 0.1), h * 0.5, 0.0, TAU, 26, Color(GOLD, 0.8), 2.0)
	if e.is_boss:
		if e.weak_t > 0.0:
			draw_arc(e.pos, r + 8.0, 0.0, TAU, 32, Color(GOLD, 0.5 + 0.5 * sin(time * 16.0)), 4.0)
		elif e.guard > 0.0:
			draw_arc(e.pos, r + 8.0, 0.0, TAU * e.guard / maxf(1.0, e.guard_max), 32, Color("#4fe0d0", 0.85), 4.0)
	if e.shield > 0.0:                                 # 护盾光罩
		if vfx.has("boss_shield"):
			vfx.draw(self, "boss_shield", vfx.frame_loop("boss_shield", time), e.pos + Vector2(0, -h * 0.1), h * 1.5, 0.0, Color(1, 1, 1, 0.8))
		else:
			draw_circle(e.pos + Vector2(0, -h * 0.1), h * 0.62, Color("#9ae8ff", 0.14))
			draw_arc(e.pos + Vector2(0, -h * 0.1), h * 0.62, 0.0, TAU, 36, Color("#bfe8ff", 0.7 + 0.2 * sin(time * 8.0)), 3.0)
	if e.phase2:                                       # 二阶段气场
		if vfx.has("boss_aura_phase2"):
			vfx.draw(self, "boss_aura_phase2", vfx.frame_loop("boss_aura_phase2", time), e.pos + Vector2(0, h * 0.25), h * 1.3, 0.0, Color(1, 1, 1, 0.7))
		else:
			for kk in 3:
				var aa := time * 2.5 + kk * 2.09
				draw_arc(e.pos, h * 0.55, aa, aa + 1.2, 12, Color("#bfe8ff", 0.8), 3.0)
	if e.stun > 0.0:
		var ang := time * 8.0
		for k in 3:
			var sp := e.pos + Vector2(0, -h * 0.55) + Vector2.from_angle(ang + k * 2.09) * 9.0
			draw_circle(sp, 2.5, GOLD)
	if e.slow_t > 0.0:
		draw_arc(e.pos + Vector2(0, h * 0.35), r + 2.0, 0.0, TAU, 20, Color("#5aa7d8", 0.8), 2.0)


func _draw_proj(p: Projectile) -> void:
	var dir := Vector2.from_angle(p.angle)
	if p.hostile:
		if vfx.has(str(VfxLayer.HOSTILE_IDS.get(p.kind, ""))):
			return      # 有特效素材：由 VfxLayer 绘制
		match p.kind:
			"claw":        # 阴风三爪：幽蓝三道爪痕
				for k in 3:
					var o := dir.orthogonal() * (float(k) - 1.0) * 5.0
					draw_line(p.pos + o - dir * 22.0, p.pos + o + dir * 6.0, Color("#6ab8ff", 0.9), 3.0)
			"palm":        # 铁砂掌印：暗红
				draw_circle(p.pos, p.radius, Color("#7a1f2a", 0.9))
				draw_arc(p.pos, p.radius, 0.0, TAU, 14, Color("#ff6a4a"), 2.5)
				draw_line(p.pos - dir * 16.0, p.pos, Color("#7a1f2a", 0.5), 6.0)
			"blade":       # 旋转刀气：猩红月牙
				var ra := time * 14.0
				draw_arc(p.pos, p.radius + 3.0, ra, ra + 2.6, 10, Color("#ff5a2a"), 5.0)
				draw_arc(p.pos, p.radius - 2.0, ra + 0.4, ra + 2.2, 8, Color("#ffd08a"), 2.0)
			"arrow":
				draw_line(p.pos - dir * 20.0, p.pos, Color("#c9a56a"), 2.5)
				draw_circle(p.pos + dir * 2.0, 3.0, Color("#e8d8b0"))
			_:
				draw_circle(p.pos, p.radius, Color(VERMILION, 0.85))
				draw_arc(p.pos, p.radius, 0.0, TAU, 12, Color(0.1, 0.0, 0.0, 0.8), 2.0)
		return
	if p.vfx_id != "" or vfx.has(str(VfxLayer.PROJ_IDS.get(p.kind, ""))):
		return    # 有特效素材：由 VfxLayer 绘制
	match p.kind:
		"wave":
			for k in 3:
				var off := p.pos - dir * (k * 14.0)
				draw_arc(off, p.radius, p.angle - 1.0, p.angle + 1.0, 18, Color(INK, 0.55 - k * 0.17), 6.0 - k * 1.5)
		"sword":
			draw_line(p.pos - dir * 30.0, p.pos, Color("#8ab4d8", 0.55), 3.0)
			draw_line(p.pos - dir * 12.0, p.pos + dir * 8.0, Color("#eaf4ff"), 2.5)
		"finger":
			draw_line(p.pos - dir * 26.0, p.pos, Color(GOLD, 0.6), 3.0)
			draw_circle(p.pos, p.radius * 0.7, GOLD)
		"palm":
			draw_circle(p.pos, p.radius, Color(JADE, 0.35))
			draw_arc(p.pos, p.radius, 0.0, TAU, 14, JADE, 2.5)
			draw_line(p.pos - dir * 16.0, p.pos, Color(JADE, 0.4), 4.0)
		_:
			draw_line(p.pos - dir * 18.0, p.pos, Color(INK, 0.5), 3.0)
			draw_circle(p.pos, p.radius * 0.6, INK)


## 本局成绩摘要（提交排行榜用；字段与 backend/Code.gs 的 submit 对应）
func run_summary() -> Dictionary:
	var bosses_killed := 0
	for b in bosses:
		if not b.alive and not b.is_reinf:
			bosses_killed += 1
	var build: Array = []
	for s: SkillBase in skills.values():
		build.append({"id": s.id, "lv": s.level})
	var sec := int(time)
	if won and time >= float(_timeline()["final"]["t"]):
		sec = maxi(sec, int(_timeline().get("min_win", sec)))
	return {
		"won": won, "seconds": sec, "level": level, "kills": kills, "bosses": bosses_killed,
		"school": school_id, "map": map_id, "difficulty": {"count": int(round(float(difficulty["count"]) * 100.0)), "hp": int(round(float(difficulty["hp"]) * 100.0)), "speed": int(round(float(difficulty["speed"]) * 100.0))}, "starter": starter_id, "qinggong": qinggong_id,
		"enhance": "%s:%d" % [enhance_id, enhance_level] if enhance_id != "" else "",
		"rerolls": rerolls_used, "cunjin": cunjin_count, "true_blade": tb_count, "fist_ult": fist_ult_count, "rid": run_id, "build": build, "version": str(ProjectSettings.get_setting("application/config/version", "0")),
		"herbs": run_herbs.duplicate(), "pill_silver_pct": float(pill_fx.get("silver_pct", 0.0)),
	}


## 播放一次性动画（出招、大招）。受击、倒下、冲刺由状态自动决定。
func play_anim(name: String, dur: float) -> void:
	anim_ovr = name
	anim_ovr_len = dur
	anim_ovr_t = dur


## 当前应播放的角色动画：[名称, 该动画内的时间]
func _player_anim_state() -> Array:
	var st := _player_anim_state_base()
	if dugu_true():         # 真·无迹九变剑：散发、持剑、周身气场的另一套动作
		match str(st[0]):
			"idle": st[0] = "true_idle"
			"walk": st[0] = "true_walk"
			"thrust", "slash", "palm", "punch": st[0] = "true_thrust"
	return st


func _player_anim_state_base() -> Array:
	if over and not won:
		return ["death", death_t]
	if anim_ovr_t > 0.0:
		return [anim_ovr, anim_ovr_len - anim_ovr_t]
	if since_hit < 0.25:
		return ["hurt", since_hit]
	if dash_t > 0.0:
		return ["dash", float(qg["dash_time"]) - dash_t]
	if input_move.length() > 0.1:
		return ["walk", anim_clock]
	return ["idle", anim_clock]


## 走路时每一步的上下起伏（站着 / 冲刺时为 0）
func _player_bob() -> float:
	if dash_t > 0.0 or input_move.length() <= 0.1:
		return 0.0
	return Depth.bob(time, 2.4, 12.0)


func _draw_player() -> void:
	var blink := invuln > 0.0 and fist_ult_t <= 0.0 and dash_t <= 0.0 and int(time * 24.0) % 2 == 0
	if blink:
		return
	var alpha := 0.45 if stealth_t > 0.0 else 1.0
	var has_sprite := sprite_anim != null
	if has_sprite:
		# 脚下的接触影子（角色脚底在 player_pos 下方 14px）；走路起伏时影子随之变小
		Depth.shadow(self, player_pos + Vector2(0, 14), 30.0, _player_bob())
	else:
		draw_circle(player_pos + Vector2(0, 9), 10.0, Color(0, 0, 0, 0.12))
	if school_id == "blade" and soul >= 100.0 and vfx.has("fx_blade_soul_aura"):      # 刀魂满：脚下一圈火环
		vfx.draw(self, "fx_blade_soul_aura", vfx.frame_loop("fx_blade_soul_aura", time), player_pos + Vector2(0, 10), 130.0, 0.0, Color(1, 1, 1, 0.75))
	if school_id == "fist" and fist_ult_t > 0.0:      # 拳掌无敌：金青脉动光环
		var fu := 0.5 + 0.5 * sin(time * 8.0)
		draw_circle(player_pos + Vector2(0, 8), 34.0 + 6.0 * fu, Color(0.2, 0.9, 0.8, 0.14))
		draw_arc(player_pos + Vector2(0, 8), 30.0 + 7.0 * fu, 0.0, TAU, 32, Color("#5fe8d0", 0.8), 3.0)
		draw_arc(player_pos + Vector2(0, 8), 42.0 + 9.0 * fu, 0.0, TAU, 32, Color("#ffd24a", 0.55), 2.0)
	if school_id == "blade" and tb_t > 0.0:          # 真·霸刀破岳：赤红 + 耀金脉动光环
		var pu := 0.5 + 0.5 * sin(time * 9.0)
		draw_circle(player_pos + Vector2(0, 8), 34.0 + 6.0 * pu, Color(1.0, 0.25, 0.1, 0.16))
		draw_arc(player_pos + Vector2(0, 8), 28.0 + 8.0 * pu, 0.0, TAU, 32, Color("#ff5a28", 0.75), 3.0)
		draw_arc(player_pos + Vector2(0, 8), 40.0 + 10.0 * pu, 0.0, TAU, 32, Color("#ffd24a", 0.55), 2.0)
		for k in 6:
			var an := time * 2.2 + float(k) * TAU / 6.0
			draw_circle(player_pos + Vector2(0, 8) + Vector2(cos(an), sin(an)) * (46.0 + 4.0 * pu), 2.4, Color("#ffd24a", 0.8))
	if dugu_true() and vfx.has("awaken_aura"):
		vfx.draw(self, "awaken_aura", vfx.frame_loop("awaken_aura", time), player_pos + Vector2(0, 8), 120.0, 0.0, Color(1, 1, 1, 0.6))
	if realm() == Realm.YING:
		draw_arc(player_pos, 19.0, 0.0, TAU, 28, Color("#4fe0d0", 0.55 * alpha), 2.0)
	if meditating():
		var pulse := 0.5 + 0.5 * sin(time * 4.0)
		draw_arc(player_pos, 30.0 + 2.0 * pulse, 0.0, TAU, 36, Color(GOLD, 0.35 + 0.3 * pulse), 2.0)
	if shield > 0.0:
		draw_arc(player_pos, 24.0, 0.0, TAU, 28, Color("#7fc8e8", 0.8), 3.0)
	if gourd_hot_t > 0.0 or gourd_emp_t > 0.0 or gourd_guard_t > 0.0 or gourd_fury_t > 0.0:
		var bcol := Color("#5ee88a") if gourd_hot_t > 0.0 else (Color("#5ec8ff") if gourd_emp_t > 0.0 else (Color("#ffd859") if gourd_guard_t > 0.0 else Color("#ff5e45")))
		var gp := 0.5 + 0.5 * sin(time * 7.0)
		draw_circle(player_pos + Vector2(0, 8), 26.0 + 4.0 * gp, Color(bcol, 0.12))
		draw_arc(player_pos + Vector2(0, 8), 28.0 + 4.0 * gp, 0.0, TAU, 28, Color(bcol, 0.65), 2.2)
		for k in 4:
			var ang := time * 2.6 + float(k) * TAU * 0.25
			var rise := fmod(time * 28.0 + float(k) * 11.0, 38.0)
			draw_circle(player_pos + Vector2(cos(ang) * 20.0, 10.0 - rise), 2.6, Color(bcol, 0.85 * (1.0 - rise / 38.0)))
	if has_sprite:
		var state := _player_anim_state()
		var tint := Color(1.0, 0.55, 0.55, alpha) if since_hit < 0.08 else Color(1.0, 1.0, 1.0, alpha)
		var lean := 0.0
		var sq := 1.0
		if dash_t > 0.0:
			lean = 0.2 * signf(dash_dir.x)        # 冲刺：身体前倾、拉长
			sq = 0.92
		elif input_move.length() > 0.1:
			lean = 0.07 * clampf(input_move.x, -1.0, 1.0)
			sq = 1.0 + 0.025 * sin(time * 26.0)
		if sprite_anim.draw(self, str(state[0]), float(state[1]), player_pos + Vector2(0, 14.0 - _player_bob()), facing.x < 0.0, tint, Data.T("player_zoom"), lean, sq):   # 三个流派的角色高度都是 56px，统一放大
			return
	draw_circle(player_pos, PLAYER_RADIUS, Color(JADE, alpha))
	draw_arc(player_pos, PLAYER_RADIUS, 0.0, TAU, 20, Color(0.03, 0.08, 0.08, alpha), 2.0)
	draw_circle(player_pos + Vector2(0, -9), 6.0, Color(0.11, 0.11, 0.11, alpha))
	# 双拳
	var perp := facing.orthogonal()
	draw_circle(player_pos + facing * 16.0 + perp * 7.0, 4.5, Color("#e8c9a0", alpha))
	draw_circle(player_pos + facing * 16.0 - perp * 7.0, 4.5, Color("#e8c9a0", alpha))


func _draw_effects() -> void:
	var font := ThemeDB.fallback_font
	var tfont: Font = Data.font_bold if Data.font_bold != null else font
	var dense := effects.size() > 40
	for fx in effects:
		var at: Vector2 = fx["pos"]
		if not _vis(at, 140.0):
			continue
		var t: float = fx["t"]
		var life: float = fx["life"]
		var a := 1.0 - t / life
		if fx.has("vfx") and vfx.has(str(fx["vfx"])):
			continue
		match str(fx["kind"]):
			"text":
				# 固定原字号（避免每帧动态改字号导致 WebGL 字体图集反复光栅化掉帧）
				var col: Color = fx["color"]
				if col.get_luminance() < 0.45:
					col = col.lightened(0.4)
				var fs := int(fx["size"])
				var ta := clampf(a * 2.2, 0.0, 1.0)
				var txt := str(fx["text"])
				var tw := maxf(200.0, float(fs) * float(txt.length()) + 24.0)
				var tp := at - Vector2(tw * 0.5, 0)
				var ow := maxi(2, fs / 6) if dense else maxi(3, fs / 4)
				Depth.upright(self, Vector2(at.x, tp.y))
				draw_string_outline(tfont, tp, txt, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, ow, Color(0.05, 0.03, 0.02, ta))
				draw_string(tfont, tp, txt, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, Color(col, ta))
				Depth.flat(self)
			"ring":
				var r := lerpf(float(fx["r0"]), float(fx["r1"]), t / life)
				var col2: Color = fx["color"]
				draw_arc(at, r, 0.0, TAU, 48, Color(col2, a * 0.8), 5.0)
			"ult_vfx":
				var utex := _get_ult_vfx(str(fx.get("key", "")))
				if utex != null:
					var prog_u := clampf(t / maxf(0.05, life), 0.0, 1.0)
					var ease_u := 1.0 - pow(1.0 - prog_u, 2.2)
					var ur := lerpf(float(fx.get("r0", 80.0)), float(fx.get("r1", 400.0)), ease_u)
					var urot := float(fx.get("spin", 1.0)) * prog_u
					var ua := minf(1.0, prog_u * 6.0) * clampf(1.0 - maxf(0.0, prog_u - 0.55) / 0.45, 0.0, 1.0)
					draw_set_transform(at, urot, Vector2.ONE)
					draw_texture_rect(utex, Rect2(-ur, -ur, ur * 2.0, ur * 2.0), false, Color(1.0, 1.0, 1.0, ua * 0.92))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"corpse":
				var cn := enemy_art.frame_count(str(fx["art"]))
				var cf := mini(cn - 1, int(clampf(t / float(fx.get("play", life * 0.6)), 0.0, 1.0) * float(cn)))      # 播完倒地后停在最后一帧，末尾渐隐
				var cfade := 1.0 if t < life * 0.7 else clampf((life - t) / (life * 0.3), 0.0, 1.0)
				var cfeet: Vector2 = at + Vector2(0, float(fx["fh"]) * 0.42)
				enemy_art.draw_frame(self, str(fx["art"]), cf, cfeet, bool(fx["flip"]), Color(1, 1, 1, cfade), 0.0, 1.0, true)
			"splat":
				var col3: Color = fx["color"]
				draw_circle(at, float(fx["r"]) * (1.0 + t), Color(col3, a * 0.35))
			"trail":
				draw_circle(at, PLAYER_RADIUS * a, Color(JADE, a * 0.4))
			"ray":
				var rc: Color = fx["color"]
				var rto: Vector2 = fx["to"]
				draw_line(at, rto, Color(rc, a * 0.35), float(fx["width"]))
				draw_line(at, rto, Color(1, 1, 1, a * 0.9), 4.0)
			"slash":
				var ang: float = fx["angle"]
				var arc: float = fx["arc"]
				var rr: float = fx["r"]
				var wdt := (16.0 if fx["heavy"] else 10.0) * a + 2.0
				var sc: Color = fx.get("color", INK)
				draw_arc(at, rr * 0.7, ang - arc * 0.5, ang + arc * 0.5, 16, Color(sc, a * 0.85), wdt)
				draw_arc(at, rr * 0.9, ang - arc * 0.4, ang + arc * 0.4, 16, Color(1, 1, 1, a * 0.6), wdt * 0.4)
			"horse_dash":
				var hto: Vector2 = fx["to"]
				var hc: Color = fx.get("color", Color("#eaf4ff"))
				var prog := clampf(t / (life * 0.72), 0.0, 1.0)
				var hdir := (hto - at).normalized()
				var hcur := at.lerp(hto, prog)
				var htail := at.lerp(hto, maxf(0.0, prog - 0.55))
				# 银白冲刺拖尾与气浪
				draw_line(htail, hcur, Color(hc, a * 0.35), 26.0 * a + 6.0)
				draw_line(htail, hcur, Color(1.0, 1.0, 1.0, a * 0.85), 6.0 * a + 2.0)
				# 奔腾白马幻影剪影（朝冲刺方向翻转，带三道淡出残影）
				var flip_x := -1.0 if hdir.x < 0.0 else 1.0
				for ghost in 3:
					var gp := maxf(0.0, prog - float(ghost) * 0.14)
					var gpos := at.lerp(hto, gp)
					var ga := a * (0.92 if ghost == 0 else (0.42 if ghost == 1 else 0.18))
					var bob := sin(gp * TAU * 2.0) * 5.0
					Depth.upright(self, gpos)
					var c_body := Color(hc, ga)
					var c_core := Color(1.0, 1.0, 1.0, ga * 0.85)
					# 马身 + 昂首马颈 + 马头 + 奔蹄 + 飘逸马尾
					var pts := PackedVector2Array([
						Vector2(-24 * flip_x, -12 + bob), Vector2(-10 * flip_x, -20 + bob),
						Vector2(8 * flip_x, -22 + bob), Vector2(18 * flip_x, -36 + bob),
						Vector2(28 * flip_x, -30 + bob), Vector2(20 * flip_x, -18 + bob),
						Vector2(16 * flip_x, -6 + bob), Vector2(-14 * flip_x, -4 + bob),
					])
					draw_colored_polygon(pts, c_body)
					# 四蹄与银枪尖芒
					draw_line(Vector2(12 * flip_x, -8 + bob), Vector2(24 * flip_x, 4 - bob), c_core, 3.5)
					draw_line(Vector2(-12 * flip_x, -6 + bob), Vector2(-24 * flip_x, 4 + bob), c_core, 3.5)
					draw_line(Vector2(-22 * flip_x, -14 + bob), Vector2(-36 * flip_x, -20 - bob), Color(hc, ga * 0.65), 4.0)
					draw_line(Vector2(-6 * flip_x, -24 + bob), Vector2(38 * flip_x, -24 + bob), c_core, 3.0)
					Depth.flat(self)


# =====================================================================
# 剑侠：破绽 / 中毒 / 无迹九变剑「式」
# =====================================================================

## 破绽：受到的伤害额外 +v，持续 t 秒；spread 时顺带让附近一名敌人也露出破绽（万法皆破）
func apply_vuln(e: Enemy, v: float, spread: bool = false) -> void:
	if e.warded:
		return
	if skills.has("dugu"):                        # 天赋「万法」：无迹九变剑的破绽更痛
		v *= 1.0 + st("dugu_vuln")
	if e.is_boss:                                 # Boss 只吃破绽效果的一半（承伤加成、攻击削弱都减半）
		v *= Data.T("boss_vuln_mult")
	var t := Data.T("dugu_vuln_t")
	if e.vuln_t <= 0.0 and e.weak_fx <= 0.0 and effects.size() < MAX_EFFECTS:
		e.weak_fx = 0.8
		add_fx("text", e.pos + Vector2(0, -e.radius - 14), 0.85, {"text": "破绽", "size": 22, "color": JADE})
	e.vuln = maxf(e.vuln if e.vuln_t > 0.0 else 0.0, v)
	e.vuln_t = t
	if dugu_stage() >= 2:                         # 万法皆破：破绽同时削弱敌人的攻击
		e.atk_down = Data.T("dugu_atk_down") * (Data.T("boss_vuln_mult") if e.is_boss else 1.0)
		e.atk_down_t = t
	if spread:
		var nb := _nearest_from(e.pos, 170.0, {e.uid: true})
		if nb != null:
			nb.vuln = maxf(nb.vuln if nb.vuln_t > 0.0 else 0.0, v)
			nb.vuln_t = t


## 中毒：每次命中叠加 dps（最多 6 层，每层 = dps），重置持续时间
## 刀魂：+n（上限 100）；刀魂越多，刀法的伤害和范围越大
func add_soul(n: float) -> void:
	if school_id != "blade" or n <= 0.0:
		return
	soul = minf(100.0, soul + n * (1.0 + st("soul_gain") + (0.5 if st("ji_blade") > 0.0 else 0.0) + (hunbao_v if hunbao_t > 0.0 else 0.0)))
	soul_idle = 0.0


## 真·霸刀破岳：气血 ≤ 20% 时触发，持续 10 秒（刀招不耗血、回复翻倍）；冷却 30 秒从状态结束后才开始算；每帧检查
func _tick_true_blade(dt: float) -> void:
	if tb_t > 0.0:
		tb_t -= dt
		if tb_t <= 0.0:
			tb_t = 0.0
			tb_cd = (Data.T("true_blade_cd") - 6.0 * st("t_chongran")) * (0.5 if st("ji_blade") > 0.0 else 1.0)       # 重燃：冷却 30 → 24 / 18
			if st("t_yuweib") > 0.0:
				tbw_t = 5.0
			add_fx("text", player_pos + Vector2(0, -52), 0.9, {"text": "破岳之势已尽", "size": 22, "color": Color("#c9a227")})
	elif tb_cd > 0.0:
		tb_cd = maxf(0.0, tb_cd - dt)
	elif hp > 0.0 and not over and hp <= st("max_hp") * (Data.T("true_blade_hp_pct") + 0.05 * st("t_juejing")):
		tb_t = Data.T("true_blade_dur") + st("t_xushib") + (5.0 if st("ji_blade") > 0.0 else 0.0)
		trigger_hitstop(0.030)
		tb_count += 1
		invuln = maxf(invuln, Data.T("true_blade_invuln"))
		add_fx("text", player_pos + Vector2(0, -60), 1.6, {"text": "真·霸刀破岳！", "size": 34, "color": Color("#ff6030")})
		add_fx("ring", player_pos, 0.8, {"r0": 10.0, "r1": 240.0, "color": Color("#ff6030")})
		add_shake(9.0)
		Sfx.play("burst_break")


## 回复倍率（真·霸刀破岳期间：吸血 / 击杀回血 / 自然回复都翻倍）
func heal_mult() -> float:
	return Data.T("true_blade_heal_mult") + 0.15 * st("t_huifu") if tb_t > 0.0 else 1.0


## 武者天赋（气海 / 无敌两条招牌链）每帧的逻辑
func _fist_talent_tick(dt: float) -> void:
	force_crit_t = maxf(0.0, force_crit_t - dt)
	yuwei_t = maxf(0.0, yuwei_t - dt)
	yuanman_cd = maxf(0.0, yuanman_cd - dt)
	qihai_cd = maxf(0.0, qihai_cd - dt)
	var rl := realm()
	# 盈而圆满：盈境持续满 3 秒 → 圆满就绪
	if rl == Realm.YING and fist_ult_t <= 0.0:
		ying_hold += dt
		if st("t_yuanman") > 0.0 and ying_hold >= 3.0 and yuanman_cd <= 0.0 and not yuanman_ready:
			yuanman_ready = true
			add_fx("text", player_pos + Vector2(0, -70), 0.9, {"text": "圆满", "size": 26, "color": GOLD})
	else:
		ying_hold = 0.0
	# 虚中生盈 / 气海翻涌：境界跃迁
	if rl == Realm.XU:
		low_seen = true
	if rl == Realm.YING and prev_realm != Realm.YING and fist_ult_t <= 0.0:
		var xl := int(st("t_xusheng"))
		if xl > 0 and low_seen:
			for sk: SkillBase in skills.values():
				sk.shorten_cd(sk.cd * (1.0 - 0.08 * float(xl)))
		low_seen = false
		if st("t_qihai") > 0.0 and qihai_cd <= 0.0:
			qihai_cd = 8.0
			area_hit_raw(player_pos, 220.0, 80.0, [], "qihai", 300.0)
			add_fx("ring", player_pos, 0.5, {"r0": 20.0, "r1": 220.0, "color": JADE, "vfx": "burst_gold", "size": 460.0})
			for sk2: SkillBase in skills.values():
				sk2.shorten_cd(maxf(0.0, sk2.cd - 1.0))
	prev_realm = rl
	# 入定归元：入定被打断时释放气浪
	var med := meditating()
	if was_med and not med and st("t_rudin") > 0.0:
		area_hit_raw(player_pos, 150.0, 50.0 * st("t_rudin"), [], "rudin", 350.0)
		add_fx("ring", player_pos, 0.4, {"r0": 10.0, "r1": 150.0, "color": JADE})
	was_med = med
	# 拳掌无敌结束：余波 / 气归丹田 / 余威 / 金身返还内力
	if fist_ult_t > 0.0:
		was_ult = true
	elif was_ult:
		was_ult = false
		_fist_ult_end()


func _fist_ult_end() -> void:
	var pl := int(st("t_poju"))
	if pl > 0 and ult_dmg > 0.0:
		# 破境余波按无敌期间累计伤害的固定比例直接结算（避免经 area_hit_raw 二次叠全伤/暴击造成 3× 以上失衡）
		var wave_dmg := ult_dmg * 0.02 * float(pl)
		for e in _query(player_pos, 700.0):
			if not e.alive or e.pos.distance_to(player_pos) >= 700.0 + e.radius:
				continue
			var out := (e.pos - player_pos).normalized() if e.pos.distance_to(player_pos) > 0.01 else Vector2.RIGHT
			skill_dmg["poju"] = float(skill_dmg.get("poju", 0.0)) + wave_dmg
			damage_enemy(e, wave_dmg, out * 300.0, false)
		add_fx("ring", player_pos, 0.6, {"r0": 30.0, "r1": 600.0, "color": GOLD, "vfx": "burst_gold", "size": 1100.0})
	if st("t_yuwei") > 0.0:
		yuwei_t = 5.0
	if st("t_jinshen") > 0.0 and ult_keep > 0.0:
		neili = minf(st("max_neili"), neili + ult_keep)
	var ql := int(st("t_qigui"))
	if ql > 0:
		neili = minf(st("max_neili"), neili + st("max_neili") * 0.1 * float(ql))
	ult_dmg = 0.0
	ult_kills = 0
	ult_keep = 0.0


## 蓄劲：每次出手（不管打中几只）攒劲；满 100 后下一次出手打出「寸劲震爆」
func fist_after_cast(s: SkillBase) -> void:
	if school_id != "fist" or s.free_cast or str(s.def.get("school", "")) != "fist":
		return
	if fist_ult_t > 0.0:                          # 拳掌无敌：每一下出手都触发寸劲（不耗劲力）
		_cunjin(s, true)
	elif fist_qi >= (90.0 if st("t_wushuang") > 0.0 else 100.0):
		_cunjin(s)
	else:
		fist_qi = minf(100.0, fist_qi + Data.T("fist_qi_cast") * (1.0 + st("qi_gain") + (1.0 if st("ji_fist") > 0.0 else 0.0)))


func _cunjin(s: SkillBase, free: bool = false) -> void:
	var t := nearest_enemy(420.0)
	var center := t.pos if t != null else player_pos + facing_dir() * 90.0
	var r := Data.T("fist_qi_radius") * (1.15 if st("t_wushuang") > 0.0 else 1.0)
	var base := s.p("damage") * Data.T("fist_qi_mult")
	var pz := int(st("t_pozhen"))
	for e in _query(center, r):
		if not e.alive:
			continue
		var d := e.pos.distance_to(center)
		if d >= r + e.radius:
			continue
		var out := (e.pos - center) / d if d > 0.01 else Vector2.from_angle(rng.randf() * TAU)
		hit_enemy(e, base, s.tags(), out * Data.T("fist_qi_knock"), s.id)
		if e.alive and not e.is_prop:
			apply_vuln(e, Data.T("fist_qi_vuln"))
			if pz > 0:                                    # 破阵劲：降防 / 削罡气
				e.def_down = maxf(e.def_down, 0.1 * float(pz))
				e.def_down_t = 3.0
				if e.is_boss and e.guard > 0.0:
					e.guard = maxf(0.0, e.guard - base * 0.1 * float(pz))
	var yl := int(st("t_yuzhenjin"))                       # 余震劲：0.6 秒后再震一次
	if yl > 0:
		add_zone({"kind": "impact", "skill": s, "pos": center, "r": r, "delay": 0.6, "t": 0.0, "dmg": s.p("damage") * Data.T("fist_qi_mult") * (0.1 + 0.2 * float(yl)), "stun": 0.0, "crack": false, "elv": 0})
	var tg := int(st("t_tougu"))                           # 透骨劲：目标背后炸开扇形冲击
	if tg > 0:
		var back := (center - player_pos).normalized() if center.distance_to(player_pos) > 1.0 else facing_dir()
		area_hit_raw(center + back * (r + 30.0), 100.0, base * 0.15 * float(tg), s.tags(), s.id, 220.0)
	var zl := int(st("t_lianzhu"))                         # 无敌·连珠：无敌期间每次震爆额外射出拳气
	if zl > 0 and fist_ult_t > 0.0:
		var a0 := (center - player_pos).angle()
		for k in zl:
			spawn_proj(s, a0 + (float(k) - float(zl - 1) * 0.5) * 0.4, {"speed": 720.0, "radius": 14.0, "life": 0.7, "pierce": 3, "knock": 80.0, "damage": s.p("damage") * 0.4})
	if not free:
		fist_qi = 0.0
		heal_player(st("max_hp") * 0.02, true)
		if rng.randf() < 0.12 * st("t_lianhuan"):          # 连环劲：保留一半的劲
			fist_qi = 50.0
	cunjin_count += 1
	add_fx("ring", center, 0.5, {"r0": 14.0, "r1": r, "color": Color("#5fe8d0"), "vfx": "burst_gold", "size": r * 2.2})
	add_fx("ring", center, 0.3, {"r0": 6.0, "r1": r * 0.6, "color": GOLD})
	if not free or cunjin_count % 4 == 0:             # 无敌期间连发，飘字不刷屏
		add_fx("text", player_pos + Vector2(0, -52), 1.0, {"text": "寸劲震爆！", "size": 30, "color": Color("#5fe8d0")})
	add_shake(8.0)
	Sfx.play("fist_quake", 0.04, 0.0)
	Sfx.play("armor_break", 0.04, -3.0)


func facing_dir() -> Vector2:
	return facing.normalized() if facing.length() > 0.1 else Vector2.RIGHT


func blade_dmg() -> float:
	return 1.0 + Data.T("blade_soul_dmg") * floorf(soul / 10.0)


func blade_range() -> float:
	return (1.0 + Data.T("blade_soul_range") * floorf(soul / 10.0)) * (1.3 if (baodao and st("t_bawu") > 0.0) else 1.0) if school_id == "blade" else 1.0


## 刀魂满时，这一次出手是「霸刀破岳」：返回 true 表示已「上膛」
func baodao_try(s: SkillBase) -> bool:
	if school_id == "blade" and soul >= (80.0 if st("t_bawu") > 0.0 else 100.0) and not s.free_cast and str(s.def.get("school", "")) == "blade":
		baodao = true
		baodao_skill = s
		baodao_seen.clear()
		return true
	return false


func baodao_done() -> void:
	for sk_f: SkillBase in skills.values():
		sk_f.on_baodao()
	soul = 10.0 * st("t_hunhuo")                            # 魂火余烬：保留一部分刀魂
	soul_idle = 0.0
	if st("t_hunbao") > 0.0:                                # 魂爆：破岳后 3 秒刀魂增长 ×1.5 / ×2
		hunbao_t = 3.0
		hunbao_v = 0.5 * st("t_hunbao")
	if st("t_poyue") > 0.0 and baodao_skill != null:        # 破岳·余震：0.6 秒后再劈一次
		add_zone({"kind": "impact", "skill": baodao_skill, "pos": player_pos, "r": 150.0, "delay": 0.6, "t": 0.0,
			"dmg": baodao_skill.p("damage") * (0.1 + 0.2 * st("t_poyue")), "stun": 0.0, "crack": false, "elv": 0})
	var heal := (st("max_hp") - hp) * Data.T("blade_break_heal") * (1.5 if st("ji_blade") > 0.0 else 1.0)
	heal_player(heal, true)
	add_fx("text", player_pos + Vector2(0, -52), 1.0, {"text": "霸刀！" if rng.randf() < 0.5 else "破岳！", "size": 30, "color": Color("#ffb030")})
	add_shake(7.0)
	Sfx.play("burst_break")


## 撕裂：每层每秒造成「触发这一击」伤害的一定比例，持续数秒；层数上限 5
func apply_bleed(e: Enemy, stacks: int, hit_dmg: float) -> void:
	if e.is_prop or e.warded or not e.alive or stacks <= 0:
		return
	var per := hit_dmg * Data.T("bleed_pct") * (1.0 + st("bleed_pow"))
	var cap := int(Data.T("bleed_max"))
	var add := mini(stacks, cap - e.bleed_stacks)
	if add > 0:
		e.bleed_stacks += add
		e.bleed_dps += per * add
	e.bleed_t = Data.T("bleed_dur") + 0.0
	if e.bleed_stacks >= cap and e.bleed_dps > 0.0:
		e.bleed_dps = maxf(e.bleed_dps, per * cap)


## 断脉爆血：撕裂叠满时被重劈命中，立即结算剩余流血的 150% 并溅射周围
func bleed_burst(e: Enemy, partial: bool = false) -> void:
	if (e.bleed_stacks < int(Data.T("bleed_max")) and not partial) or e.bleed_dps <= 0.0:
		return
	var dmg := e.bleed_dps * maxf(0.5, e.bleed_t) * Data.T("bleed_burst")
	e.bleed_stacks = 0
	e.bleed_dps = 0.0
	e.bleed_t = 0.0
	var r := Data.T("bleed_burst_r")
	for e2 in _query(e.pos, r):
		if not e2.alive:
			continue
		var d := e2.pos.distance_to(e.pos)
		if d < r + e2.radius:
			var out := (e2.pos - e.pos) / d if d > 0.01 else Vector2.from_angle(rng.randf() * TAU)
			skill_dmg["bleed"] = float(skill_dmg.get("bleed", 0.0)) + dmg
			damage_enemy(e2, dmg, out * 60.0, false)
	add_fx("ring", e.pos, 0.4, {"r0": 10.0, "r1": r, "color": Color("#d84a3a"), "vfx": "fx_blade_bleed_pop" if (partial and vfx.has("fx_blade_bleed_pop")) else "", "size": 200.0})
	add_fx("text", e.pos + Vector2(0, -e.radius - 22), 0.9, {"text": "断脉爆血", "size": 24, "color": Color("#ff5a40")})
	Sfx.play("hit_crit")


func poison_enemy(e: Enemy, dps: float, sid: String) -> void:
	if e.warded:
		return
	var sk: SkillBase = skills.get(sid)
	var mult := 2.0 if (sk != null and sk.empowered) else 1.0
	e.poison_dps = minf(dps * 6.0 * mult, e.poison_dps + dps * mult)
	e.poison_t = 4.0
	var dw := st("t_duwu")
	if sk != null and sk.enhanced():
		e.poison_burst = sk.ev(80.0, 100.0, 120.0) * (1.0 + 0.3 * dw)
		e.poison_burst_f = 1.0
	elif dw > 0.0:                                         # 毒雾弥漫：不强化也会爆（50% 伤害）
		e.poison_burst = 70.0 * (1.0 + 0.3 * dw)
		e.poison_burst_f = 0.5
	if st("t_wandu") > 0.0 and e.alive and e.poison_dps >= dps * mult * 4.9:           # 万毒归心：毒层 ≥5 立刻引爆（已积毒伤 ×2）
		var boom := e.poison_dps * 4.0 * 2.0
		e.poison_dps = 0.0
		e.poison_t = 0.0
		hit_enemy(e, boom, ["控制"], Vector2.ZERO, "jinshe")
		add_fx("ring", e.pos, 0.4, {"r0": 8.0, "r1": 80.0, "color": Color("#5a8a2a")})


## 某一式实际生效的层数 = 层数 + 品质加成（取整）；门槛只看 shi_total()，不含品质加成
func shi_lv(id: String) -> int:
	return int(shi.get(id, 0)) + int(float(shi_bonus.get(id, 0.0)))


func shi_total() -> int:
	var t := 0
	for k in shi:
		t += int(shi[k])
	return t


## 九变的层数门槛（第 k 档，k = 1 / 2 / 3）。天赋「悟性」：门槛 9 / 18 / 27 → 11 / 22 / 33，同时可领悟的「变」种类 +2
func shi_th(k: int) -> int:
	return int(Data.T("shi_stage%d" % k)) + (2 * k if st("t_wuxing") > 0.0 else 0)


func shi_kinds() -> int:
	return int(Data.T("shi_kinds")) + (2 if st("t_wuxing") > 0.0 else 0)


## 无迹九变剑形态：0 = 没走九变路线；1 = 起手（≥9 另有「破兵微步」）；2 = 万法皆破（总层 ≥ 18）；3 = 真·无迹九变剑（总层 ≥ 27 且已破劫）
func dugu_stage() -> int:
	if not skills.has("dugu"):
		return 0
	var t := shi_total()
	if t >= shi_th(3) and dugu_gate_open():
		return 3
	return 2 if t >= shi_th(2) else 1


## 九变「剑心破劫」是否已达成。练功房、没有小 Boss 的关卡（华山之巅）直接豁免
func dugu_gate_open() -> bool:
	return dugu_gate_passed or dojo_mode or (_timeline()["minis"] as Array).is_empty()


## 破劫兜底时间：大 Boss 现身时间 × dugu_gate_ratio，且至少在末名小 Boss 现身 dugu_gate_delay 秒之后（只用于有小 Boss 的关卡）
func dugu_gate_time() -> float:
	var tl := _timeline()
	var last_mini: Dictionary = (tl["minis"] as Array).back()
	return maxf(float(tl["final"]["t"]) * Data.T("dugu_gate_ratio"), float(last_mini["t"]) + Data.T("dugu_gate_delay"))


func _is_last_mini(id: String) -> bool:
	var minis: Array = _timeline()["minis"]
	return not minis.is_empty() and str((minis.back() as Dictionary)["id"]) == id


## 破劫达成（斩末名小 Boss / 到兜底时间）：层数已经够了就当场觉醒
func open_dugu_gate() -> void:
	if dugu_gate_open():
		return
	dugu_gate_passed = true
	if dugu_true():
		_awaken_dugu()


## 层数已够、还差破劫（HUD 提示用）
func dugu_gate_pending() -> bool:
	return skills.has("dugu") and shi_total() >= shi_th(3) and not dugu_gate_open()


func _dugu_stage_fx(txt: String) -> void:
	add_fx("text", player_pos + Vector2(0, -60), 2.4, {"text": txt, "size": 30, "color": VERMILION})
	add_fx("ring", player_pos, 0.9, {"r0": 10.0, "r1": 260.0, "color": GOLD})
	shake = maxf(shake, 8.0)


## 觉醒真·无迹九变剑：「九变真传」演出 + 自动施展一次「剑破天下」
func _awaken_dugu() -> void:
	_dugu_stage_fx("九变真传")
	Sfx.play("dugu_awaken")
	play_anim("awaken", 0.6)
	_trigger_sword_break(0.6, 1.0)


## 总层 ≥ 9：「破兵微步」
func dugu_micro() -> bool:
	return skills.has("dugu") and shi_total() >= shi_th(1)


## 能否斩落敌方普通投射物（万法皆破起；或学了落矢变）
func dugu_can_cut() -> bool:
	return skills.has("dugu") and (dugu_stage() >= 2 or int(shi.get("po_arrow", 0)) > 0)


## 斩落 center 周围 radius 内的敌方普通投射物（Boss 大招除外），返回斩落数量
func cut_hostile_projs(center: Vector2, radius: float) -> int:
	var n := 0
	for h in projs:
		if h.hostile and h.cuttable and h.life > 0.0 and h.pos.distance_to(center) < radius + h.radius:
			if st("t_luoshi") > 0.0 and rng.randf() < 0.5 * st("t_luoshi"):      # 落矢反射：斩落的弹幕反射回去
				h.hostile = false
				h.cuttable = false
				h.hit.clear()
				h.vel = -h.vel
				h.speed = h.vel.length()
				h.angle = h.vel.angle()
				h.damage = maxf(h.damage, 20.0)
				h.pierce = 1
				h.life = 1.2
				h.skill_id = "dugu"
				h.tags = ["远程"]
				continue
			h.life = 0.0
			n += 1
			if effects.size() < MAX_EFFECTS:
				add_fx("ring", h.pos, 0.2, {"r0": 3.0, "r1": 18.0, "color": Color("#bfe8ff")})
	if n > 0 and st("t_wanfa") > 0.0:                      # 万法皆破·强：斩落的弹幕回内力
		add_neili(0.5 * st("t_wanfa") * float(n))
	if n > 0:
		cut_count += n
		Sfx.play("hit_crit", 0.06, -6.0)
	return n


func dugu_true() -> bool:
	return dugu_stage() == 3


## 真·无迹九变剑封印轻功
func dash_sealed() -> bool:
	return dugu_true() or bagua_here == "si"          # 死门封印轻功


func shi_name(id: String) -> String:
	for d in Data.shi:
		if str(d["id"]) == id:
			return str(d["name"])
	return id


## 领悟 / 提升一式；返回实际增加的层数
func add_shi(id: String, n: int) -> int:
	var cap := int(Data.T("shi_lv_max"))
	if not shi.has(id) and shi.size() >= shi_kinds():
		return 0
	var old_stage := dugu_stage()
	var old_micro := dugu_micro()
	var old_total := shi_total()
	var old := int(shi.get(id, 0))
	shi[id] = mini(cap, old + n)
	if st("t_guiyi") > 0.0 and int(shi[id]) > old and skills.has("dugu"):    # 九变归一：领悟 / 提升后，下一次出剑增伤并重置冷却
		guiyi_ready = true
		skills["dugu"].reset_cd()
	var stage := dugu_stage()
	if dugu_micro() and not old_micro:
		add_fx("text", player_pos + Vector2(0, -60), 1.8, {"text": "破兵微步", "size": 26, "color": Color("#bfe8ff")})
	if stage > old_stage:
		if stage == 3:
			_awaken_dugu()
		elif stage == 2:
			_dugu_stage_fx("万法皆破")
	if dugu_gate_pending() and old_total < shi_th(3):      # 层数先够了、还没破劫：告诉玩家差什么
		add_fx("text", player_pos + Vector2(0, -96), 2.4, {"text": "%d 层圆满 · 斩末将破境" % shi_th(3), "size": 24, "color": GOLD})
	return int(shi[id]) - old


## 「式」的说明：普通形态（飞剑）+ 觉醒后（≥27 层，近战）的效果
func _shi_desc(d: Dictionary) -> String:
	return "普通：%s\n觉醒：%s" % [d["desc"], d.get("awaken", "同样生效")]


## 无迹九变剑的「式」卡牌：已学的提升、新式（总共最多 4 种）。gain：本次领悟的层数
func shi_cards(n: int, gain: int, src: String) -> Array:
	var pool: Array = []
	var cap := int(Data.T("shi_lv_max"))
	var chest := src == "chest"
	for d in Data.shi:
		var id := str(d["id"])
		var lv := int(shi.get(id, 0))
		# 品质：升级卡按概率抽（福缘提高高档）；秘籍至少紫色
		var tier := Data.roll_tier(rng, st("luck"))
		if chest:
			tier = maxi(tier, 2)
		var bonus := float(tier) * Data.T("shi_q_step")
		var qn := str(Data.tiers[tier]["name"])
		var col := str(Data.tiers[tier]["color"])
		if lv > 0:
			if lv < cap or chest:
				var g := gain if lv < cap else 0          # 满层的式从秘籍里只拿品质加成
				pool.append({"kind": "shi_up", "id": id, "gain": g, "tier": tier, "bonus": bonus, "tag": qn, "color": col, "src": src,
					"title": ("%s Lv%d→%d" % [d["name"], lv, mini(cap, lv + g)]) if g > 0 else ("%s 品质加成" % d["name"]),
					"desc": _shi_card_text(d, g, bonus)})
		elif shi.size() < shi_kinds():
			var g2 := maxi(1, gain)
			pool.append({"kind": "shi_new", "id": id, "gain": g2, "tier": tier, "bonus": bonus, "tag": qn, "color": col, "src": src,
				"title": "领悟：%s" % d["name"], "desc": _shi_card_text(d, g2, bonus)})
	_shuffle(pool)
	var out: Array = []
	while out.size() < n and not pool.is_empty():
		out.append(pool.pop_back())
	return out


## 「式」卡片说明：层数（计入门槛）+ 品质加成（只加威力）+ 普通 / 觉醒效果
func _shi_card_text(d: Dictionary, gain: int, bonus: float) -> String:
	var head := ""
	if gain > 0:
		head = "层数 +%d（计入 9 / 18 / 27 层门槛）" % gain
	if bonus > 0.0:
		head += ("　" if head != "" else "") + "品质加成 +%s 层威力（不计入门槛）" % String.num(bonus, 1)
	return head + "\n" + _shi_desc(d)


# =====================================================================
# 掉落物素材 / 可打碎的场景物件
# =====================================================================

func _load_pickups() -> void:
	var path := "res://assets/pickups/meta.json"
	if not FileAccess.file_exists(path):
		return
	var js: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not js is Dictionary:
		return
	for id in js:
		var d: Dictionary = js[id]
		var f := "res://assets/pickups/%s" % str(d["file"])
		if ResourceLoader.exists(f):
			pickup_art[str(id)] = {"tex": load(f), "w": int(d["w"]), "h": int(d["h"])}


## 掉落物：以 at 为中心，画成高度 h（世界像素）；rot：旋转（吸星珠）
func _draw_pickup(id: String, at: Vector2, h: float, rot: float = 0.0, tint: Color = Color.WHITE) -> void:
	var a: Dictionary = pickup_art[id]
	var w := h * float(a["w"]) / float(a["h"])
	draw_set_transform(at, rot, Vector2(Depth.persp(at.y), Depth.persp(at.y) / Depth.tilt) if rot == 0.0 else Vector2.ONE * Depth.persp(at.y))
	draw_texture_rect(a["tex"], Rect2(-w * 0.5, -h * 0.5, w, h), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 修为珠分品阶：绿（小）→ 绿（大）→ 金 → 金（大）
func _draw_gem(at: Vector2, value: int, age: float) -> void:
	if not pickup_art.has("gem_low"):
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(5, 0), at + Vector2(0, 6), at + Vector2(-5, 0)]), GOLD)
		return
	var high := value >= 8
	var h := 17.0 if value < 3 else (24.0 if value < 8 else (26.0 if value < 20 else 34.0))
	var bob := sin(time * 4.0 + at.x * 0.07) * 1.5
	_draw_pickup("gem_high" if high else "gem_low", at + Vector2(0, bob), h)


func _update_props(dt: float) -> void:
	if not props_enabled:
		return
	prop_t -= dt
	var n := 0
	for e in enemies:
		if e.alive and e.is_prop:
			if e.pos.distance_to(player_pos) > RELOCATE_DIST + 200.0:
				e.alive = false          # 离得太远：悄悄消失，不掉东西
			else:
				n += 1
	if prop_t > 0.0 or n >= int(Data.T("prop_max")):
		return
	prop_t = Data.T("prop_interval") * rng.randf_range(0.7, 1.3)
	var r := rng.randf()
	var kind := "prop_crate" if r < 0.5 else ("prop_jar" if r < 0.85 else "prop_brazier")
	var dist := rng.randf_range(Data.T("prop_min_dist"), Data.T("prop_max_dist"))
	_spawn_enemy(kind, player_pos + Vector2.from_angle(rng.randf() * TAU) * dist)


func _break_prop(e: Enemy) -> void:
	add_fx("splat", e.pos, 0.4, {"r": e.radius * 1.2, "color": e.color})
	match e.type_id:
		"prop_crate":                         # 木箱：掉几颗修为珠
			for i in 3:
				_drop_gem(e.pos + Vector2(rng.randf_range(-14, 14), rng.randf_range(-10, 10)), int(Data.T("prop_gem_value")))
		"prop_jar":                           # 酒坛：多半掉一颗回血葫芦，否则掉修为珠
			if rng.randf() < Data.T("prop_jar_pill"):
				_drop_pill(e.pos, "small")
			else:
				for i in 2:
					_drop_gem(e.pos + Vector2(rng.randf_range(-12, 12), rng.randf_range(-8, 8)), int(Data.T("prop_gem_value")) + 1)
			add_fx("text", e.pos + Vector2(0, -e.radius - 8), 0.8, {"text": "酒香四溢", "size": 18, "color": Color("#ffb070")})
		"prop_brazier":                       # 火盆：打翻后火星四溅，灼伤周围的敌人
			var R := Data.T("prop_fire_radius")
			area_hit_raw(e.pos, R, Data.T("prop_fire_damage") * (1.0 + time / 240.0), [], "brazier", 220.0)
			add_fx("ring", e.pos, 0.4, {"r0": 10.0, "r1": R, "color": Color("#ff8a30")})
			add_fx("text", e.pos + Vector2(0, -e.radius - 8), 0.8, {"text": "火星四溅", "size": 18, "color": Color("#ffb070")})
			add_shake(4.0)


func _draw_prop(e: Enemy) -> void:
	var id := e.type_id.trim_prefix("prop_")
	var h: float = float({"crate": 40.0, "jar": 38.0, "brazier": 48.0}.get(id, 40.0))
	var at := e.pos + Vector2(0, -h * 0.35)
	draw_circle(e.pos + Vector2(0, 8), e.radius * 0.9, Color(0, 0, 0, 0.2))
	if pickup_art.has(id):
		_draw_pickup(id, at, h, 0.0, Color(1.6, 1.6, 1.6) if e.flash > 0.0 else Color.WHITE)
	else:
		draw_circle(e.pos, e.radius, Color.WHITE if e.flash > 0.0 else e.color)


# =====================================================================
# Boss 留下的地面区域（毒雾 / 冰封带）
# =====================================================================

func add_hzone(z: Dictionary) -> void:
	z["t"] = 0.0
	z["tick"] = 0.0
	hzones.append(z)


func _hz_contains(z: Dictionary, p: Vector2) -> bool:
	if str(z["shape"]) == "circle":
		return p.distance_to(z["pos"]) <= float(z["r"]) + PLAYER_RADIUS
	var a: Vector2 = z["pos"]
	var b: Vector2 = z["end"]
	var ab := b - a
	var tt := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1.0), 0.0, 1.0)
	return p.distance_to(a + ab * tt) <= float(z["r"]) * 0.5 + PLAYER_RADIUS


func _update_hzones(dt: float) -> void:
	var j := 0
	for z in hzones:
		z["t"] = float(z["t"]) + dt
		if float(z["t"]) < float(z["life"]):
			if _hz_contains(z, player_pos):
				if float(z["slow"]) > 0.0:
					player_slow_t = maxf(player_slow_t, 0.25)
				z["tick"] = float(z["tick"]) + dt
				if float(z["tick"]) >= 0.5:
					z["tick"] = 0.0
					hurt_dot(float(z["dps"]) * 0.5)
			hzones[j] = z
			j += 1
	hzones.resize(j)


## 持续伤害（毒 / 冰）：不触发受击无敌，护盾和内力减伤不生效，但仍会死
func hurt_dot(amount: float) -> void:
	if god or over or invuln > 0.3:
		return
	var lost := maxf(0.5, amount - st("armor") * 0.25)
	hp -= lost
	if invuln <= 0.0:
		_streak_hurt(lost, false)
	add_fx("text", player_pos + Vector2(rng.randf_range(-10, 10), -24), 0.5, {"text": "-%d" % int(amount), "size": 16, "color": Color("#a0e060")})
	add_fx("ring", player_pos + Vector2(0, -8), 0.45, {"r0": 6.0, "r1": 20.0, "color": Color("#a0e060"), "vfx": "fx_poison_hit", "size": 60.0})
	if hp <= 0.0 and not over:
		hp = 0.0
		over = true
		won = false
		player_died.emit()


func _draw_bagua() -> void:
	if not bagua_on or bagua_gates.is_empty():
		return
	var R := float(bagua_cfg.get("radius", 860.0))
	var font: Font = Data.font_bold if Data.font_bold != null else ThemeDB.fallback_font
	var flash := 0.5 + 0.5 * sin(time * 10.0)
	var left := maxf(0.0, float(bagua_cfg.get("on", 10.0)) - bagua_t)
	for i in 8:
		var gid := str(bagua_gates[i])
		var g: Dictionary = BAGUA_GATES[gid]
		var a0 := -PI / 8.0 + float(i) * PI / 4.0
		var pts := PackedVector2Array([bagua_center])
		for k in 13:
			pts.append(bagua_center + Vector2.from_angle(a0 + PI / 4.0 * float(k) / 12.0) * R)
		var col := Color(str(g["col"]))
		var here := gid == bagua_here
		draw_colored_polygon(pts, Color(col, 0.14 + (0.14 if here else 0.0) + (0.08 * flash if left < 1.5 else 0.0)))
		draw_polyline(pts, Color(col, 0.7), 3.0)
		# 大字徽章：金色 = 生门，绿色 = 益处，黑红 = 四凶门；不写效果说明
		var mid := bagua_center + Vector2.from_angle(a0 + PI / 8.0) * R * 0.46
		Depth.upright(self, mid)
		var rad := 52.0 + (6.0 if here else 0.0)
		draw_circle(mid, rad + 5.0, Color(0, 0, 0, 0.55))
		draw_circle(mid, rad, Color(col.darkened(0.55), 0.92))
		draw_arc(mid, rad, 0.0, TAU, 40, Color(col.lightened(0.25) if bool(g["good"]) else Color("#d63a4a"), 0.95), 5.0)
		draw_string(font, mid + Vector2(-rad, rad * 0.36), str(g["ch"]), HORIZONTAL_ALIGNMENT_CENTER, rad * 2.0, 72, Color("#fff6dc") if bool(g["good"]) else Color("#ffb0b8"), TextServer.JUSTIFICATION_NONE)
		Depth.flat(self)
	draw_arc(bagua_center, R, 0.0, TAU, 96, Color("#f0b429", 0.7), 4.0)
	if vfx.has("bagua_gate_glow"):        # 八卦环贴花：盖在阵眼外圈
		vfx.draw(self, "bagua_gate_glow", vfx.frame_loop("bagua_gate_glow", time), bagua_center, R * 2.0, 0.0, Color(1, 1, 1, 0.16))


func _draw_hzones() -> void:
	for z in hzones:
		var a := clampf(minf(float(z["t"]) * 3.0, (float(z["life"]) - float(z["t"])) * 1.5), 0.0, 1.0)
		var col: Color = Color("#7ac040") if str(z["kind"]) == "mist" else Color("#8ad0ff")
		if vfx.has(str(z.get("vfx", ""))) and str(z["shape"]) == "circle":
			var zf := vfx.frame_loop(str(z["vfx"]), time)
			if str(z["kind"]) == "scar":
				zf = int(absf((z["pos"] as Vector2).x)) % int(vfx.effects[str(z["vfx"])]["frames"])
			vfx.draw(self, str(z["vfx"]), zf, z["pos"], float(z["r"]) * 2.2, 0.0, Color(1, 1, 1, a))
		elif str(z["shape"]) == "circle":
			draw_circle(z["pos"], float(z["r"]), Color(col, 0.22 * a))
			draw_arc(z["pos"], float(z["r"]), 0.0, TAU, 36, Color(col, 0.7 * a), 3.0)
		elif str(z["shape"]) == "line" and vfx.has(str(z.get("vfx", ""))):
			var zp: Vector2 = z["pos"]
			var ze: Vector2 = z["end"]
			var zl := zp.distance_to(ze)
			vfx.draw(self, str(z["vfx"]), vfx.frame_loop(str(z["vfx"]), time), (zp + ze) * 0.5, zl, (ze - zp).angle(), Color(1, 1, 1, a * 0.9))
		else:
			draw_line(z["pos"], z["end"], Color(col, 0.28 * a), float(z["r"]))
			draw_line(z["pos"], z["end"], Color(col, 0.6 * a), 3.0)


# =====================================================================
# 第 4 关专属机制：十八金银铜阵（铜钟破阵 / 银链爆裂 / 金佛掌印）
# =====================================================================

func _tick_tongren(dt: float) -> void:
	if not tr_on:
		return
	var new_phase := 1 if time < 300.0 else (2 if time < 600.0 else 3)
	if new_phase != tr_phase:
		tr_phase = new_phase
		var pnames := ["", "一阶 · 铜阵铁壁", "二阶 · 银阵流光", "三阶 · 金阵金刚"]
		add_fx("ring", player_pos, 0.6, {"r0": 24.0, "r1": 190.0, "color": Color("#ffd448", 0.85)})
		add_fx("text", player_pos + Vector2(0, -110), 2.2, {"text": "★ 阵法演进：%s" % pnames[tr_phase], "size": 28, "color": Color("#ffe066")})
		Sfx.play("boss_warn")
	if tr_shatter_t > 0.0:
		tr_shatter_t = maxf(0.0, tr_shatter_t - dt)

	# 1. 玄铜阵眼（古钟）：周期在主角附近刷新，走入圈内蓄力击破 → 全场眩晕 + 破甲 8 秒 + 破阵禅意
	if not tr_bell_active:
		tr_bell_cd -= dt
		if tr_bell_cd <= 0.0:
			var ang := rng.randf() * TAU
			var dist := rng.randf_range(220.0, 340.0)
			tr_bell_pos = player_pos + Vector2.from_angle(ang) * dist
			tr_bell_active = true
			tr_bell_prog = 0.0
			add_fx("ring", tr_bell_pos, 0.55, {"r0": 18.0, "r1": 135.0, "color": Color("#f0a838", 0.9)})
			add_fx("text", tr_bell_pos + Vector2(0, -56), 1.8, {"text": "玄铜阵眼显现！踏入破阵", "size": 22, "color": Color("#ffd866")})
	else:
		var need_t := float(tr_cfg.get("bell_need_t", 3.2))
		var r_zone := 135.0
		if player_pos.distance_to(tr_bell_pos) <= r_zone:
			tr_bell_prog += dt
			if tr_bell_prog >= need_t:
				_shatter_tr_bell()
		else:
			tr_bell_prog = maxf(0.0, tr_bell_prog - dt * 0.45)

	# 2. 二阶/三阶银阵：流光银人之间的「银电佛链」
	var max_cdist := float(tr_cfg.get("chain_dist", 320.0))
	var next_chains: Array = []
	var paired: Dictionary = {}
	for ch in tr_chains:
		var ea: Enemy = ch["a"]
		var eb: Enemy = ch["b"]
		if ea == null or eb == null:
			continue
		if not ea.alive or not eb.alive:
			# 击杀任意一端 → 佛链爆裂，对周围敌人造成高额反伤
			var bp := ea.pos if not ea.alive else eb.pos
			add_fx("ring", bp, 0.4, {"r0": 16.0, "r1": 120.0, "color": Color("#b8e4ff", 0.95)})
			add_fx("text", bp + Vector2(0, -40), 1.2, {"text": "银链爆裂！", "size": 22, "color": Color("#c8eeff")})
			for e2 in enemies:
				if e2.alive and e2.pos.distance_to(bp) <= 120.0 + e2.radius:
					hit_enemy(e2, 65.0, ["array"], (e2.pos - bp).normalized() * 180.0, "tongren_chain")
			continue
		if ea.pos.distance_to(eb.pos) > max_cdist * 1.35:
			continue
		ch["cd"] = maxf(0.0, float(ch["cd"]) - dt)
		if float(ch["cd"]) <= 0.0:
			var seg := eb.pos - ea.pos
			var sl2 := seg.length_squared()
			if sl2 > 1.0:
				var u := clampf((player_pos - ea.pos).dot(seg) / sl2, 0.0, 1.0)
				var closest := ea.pos + seg * u
				if player_pos.distance_to(closest) <= PLAYER_RADIUS + 10.0:
					ch["cd"] = 0.65
					player_slow_t = maxf(player_slow_t, 1.0)
					_hurt(12.0)
		paired[ea.uid] = true
		paired[eb.uid] = true
		next_chains.append(ch)
	tr_chains = next_chains
	if tr_phase >= 2 and tr_chains.size() < 4:
		var silvers: Array = []
		for e in enemies:
			if e.alive and e.type_id == "tr_yinren" and not paired.has(e.uid):
				silvers.append(e)
		for i in range(0, silvers.size() - 1, 2):
			if tr_chains.size() >= 4:
				break
			var a: Enemy = silvers[i]
			var b: Enemy = silvers[i + 1]
			if a.pos.distance_to(b.pos) <= max_cdist:
				tr_chains.append({"a": a, "b": b, "cd": 0.3})

	# 3. 三阶金阵：周期性地面「金阵佛掌印」红圈预警轰击
	if tr_phase >= 3:
		tr_palm_t -= dt
		if tr_palm_t <= 0.0:
			tr_palm_t = float(tr_cfg.get("palm_cd", 6.5))
			for _k in 2:
				var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 140.0)
				tr_palms.append({"pos": player_pos + off, "r": 74.0, "t": 0.0, "dur": 1.25})
	var keep_palms: Array = []
	for pm in tr_palms:
		pm["t"] = float(pm["t"]) + dt
		if float(pm["t"]) >= float(pm["dur"]):
			var pp: Vector2 = pm["pos"]
			var pr: float = float(pm["r"])
			add_fx("ring", pp, 0.35, {"r0": 14.0, "r1": pr, "color": Color("#ffd448", 0.95)})
			if player_pos.distance_to(pp) <= pr + PLAYER_RADIUS * 0.6:
				_hurt(22.0)
			add_shake(4.5)
		else:
			keep_palms.append(pm)
	tr_palms = keep_palms


func _shatter_tr_bell() -> void:
	tr_bell_active = false
	tr_bell_prog = 0.0
	tr_bell_cd = float(tr_cfg.get("interval", 45.0))
	tr_shatter_t = 8.0
	tr_broke_count += 1
	if tr_phase >= 1 and tr_phase <= 3:
		tr_phases_broken[tr_phase] = true
	Save.mark_trial_stat("max_tr_broke", float(tr_broke_count))
	if tr_phases_broken.size() >= 3 and not tr_finale_done:
		tr_finale_done = true
		tr_stacks = int(tr_cfg.get("max_stacks", 5))
		tr_chains.clear()
		tr_palms.clear()
		for b in bosses:
			if b.alive and b.is_final:
				b.defense *= 0.75
		for e in enemies:
			if e.alive and not e.is_prop:
				stun_enemy(e, 4.0)
		shake = maxf(shake, 16.0)
		add_fx("ring", player_pos, 0.9, {"r0": 24.0, "r1": 460.0, "color": Color("#ffe066")})
		add_fx("text", player_pos + Vector2(0, -135), 3.0, {"text": "十八金银铜阵 · 彻破！", "size": 46, "color": Color("#ffe888")})
		if not Save.story_flag("feat_tongren_perfect"):
			Save.mark_story_flag("feat_tongren_perfect")
			banter_emitted.emit("江湖奇遇 · 彻破十八阵", "铜银金三阵佛印尽碎，十八金银铜人阵已被你彻破！回竹溪村寻茶馆老包，可将「游蛇巧步」升华为绝世轻功「游龙戏凤」！", "res://assets/town/npc/sage.png", Color("#ffe47a"))
	tr_stacks = mini(int(tr_cfg.get("max_stacks", 5)), tr_stacks + 1)
	var stun_r := float(tr_cfg.get("bell_r", 250.0)) * 2.2
	for e in enemies:
		if e.alive and e.pos.distance_to(tr_bell_pos) <= stun_r:
			e.stun = maxf(e.stun, 1.5 if not e.is_boss else 0.7)
	add_fx("ring", tr_bell_pos, 0.65, {"r0": 24.0, "r1": stun_r, "color": Color("#ffe066", 0.95)})
	add_fx("text", player_pos + Vector2(0, -104), 2.0, {"text": "★ 古钟震邪！破甲 8 秒 · 禅意 %d 层" % tr_stacks, "size": 26, "color": Color("#ffe47a")})
	shake = maxf(shake, 8.0)
	Sfx.play("bell_ring")


func _draw_tongren() -> void:
	if not tr_on:
		return
	var font := ThemeDB.fallback_font
	# 1. 玄铜阵眼（地面金色佛印环 + 进度圆弧 + 离屏方向箭头）
	if tr_bell_active:
		var need_t := float(tr_cfg.get("bell_need_t", 3.2))
		var p := clampf(tr_bell_prog / maxf(0.1, need_t), 0.0, 1.0)
		var r_zone := 135.0
		var pulse := 0.85 + 0.15 * sin(time * 5.0)
		draw_circle(tr_bell_pos, r_zone, Color("#d48a28", 0.11 + 0.12 * p))
		draw_arc(tr_bell_pos, r_zone, 0.0, TAU, 48, Color("#f0b429", 0.75 * pulse), 3.0)
		if p > 0.01:
			draw_arc(tr_bell_pos, r_zone - 6.0, -PI * 0.5, -PI * 0.5 + TAU * p, 48, Color("#fff2a6", 0.95), 5.0)
		Depth.upright(self, tr_bell_pos)
		draw_circle(tr_bell_pos, 26.0, Color("#3a220c", 0.92))
		draw_arc(tr_bell_pos, 26.0, 0.0, TAU, 24, Color("#ffd866"), 3.0)
		draw_string(font, tr_bell_pos + Vector2(-24.0, 9.0), "阵眼", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 18, Color("#ffe89c"))
		Depth.flat(self)
		# 若阵眼在屏幕外，在主角周围画金色指引箭头
		var to_bell := tr_bell_pos - player_pos
		if to_bell.length() > 360.0:
			var d := to_bell.normalized()
			var tip := player_pos + d * 105.0
			var perp := Vector2(-d.y, d.x)
			draw_colored_polygon(PackedVector2Array([tip + d * 14.0, tip - d * 6.0 + perp * 9.0, tip - d * 6.0 - perp * 9.0]), Color("#ffd866", 0.9))
	# 2. 银阵：流光银人之间的银电佛链
	for ch in tr_chains:
		var ea: Enemy = ch["a"]
		var eb: Enemy = ch["b"]
		if ea != null and eb != null and ea.alive and eb.alive:
			draw_line(ea.pos, eb.pos, Color("#7ec8ff", 0.45), 9.0)
			draw_line(ea.pos, eb.pos, Color("#eef8ff", 0.95), 2.5)
	# 3. 金阵：地面金阵佛掌印预警圈
	for pm in tr_palms:
		var pp: Vector2 = pm["pos"]
		var pr: float = float(pm["r"])
		var frac := clampf(float(pm["t"]) / maxf(0.1, float(pm["dur"])), 0.0, 1.0)
		draw_circle(pp, pr * frac, Color("#ffaa22", 0.25))
		draw_arc(pp, pr, 0.0, TAU, 36, Color("#ffd848", 0.9), 3.0)
		Depth.upright(self, pp)
		draw_string(font, pp + Vector2(-22.0, 8.0), "佛印", HORIZONTAL_ALIGNMENT_CENTER, 44.0, 18, Color("#fff2b8", 0.9))
		Depth.flat(self)


# =====================================================================
# 武馆演武场：玄铁木人桩实测模式（单桩 / 重甲桩 / 五连群桩 + 实时 5s DPS）
# =====================================================================

func start_dojo(starter_id: String, qinggong_id: String, xinfa_id: String = "", preset: String = "single") -> void:
	start_run(starter_id, qinggong_id, "black_wind", {}, xinfa_id)
	dojo_mode = true
	god = true
	tr_on = false
	bagua_on = false
	boss_deadline = -1.0
	enemies.clear()
	bosses.clear()
	set_dojo_preset(preset)
	add_fx("text", player_pos + Vector2(0, -108), 2.4, {"text": "★ 欢迎来到竹溪武馆演武场！按 1/2/3 切桩 · U 升级凑招 · R 重置", "size": 22, "color": Color("#ffe48c")})


func set_dojo_preset(preset: String) -> void:
	dojo_preset = preset
	enemies.clear()
	bosses.clear()
	var offsets: Array = []
	match preset:
		"armor":
			offsets = [Vector2(170, 0)]
		"crowd":
			offsets = [Vector2(165, 0), Vector2(245, -75), Vector2(245, 75), Vector2(115, -90), Vector2(115, 90)]
		_:
			offsets = [Vector2(170, 0)]
	var kind_id := "tr_tongren" if preset == "armor" else "th_jiguan"
	for off in offsets:
		var e := _spawn_enemy(kind_id, player_pos + (off as Vector2))
		e.max_hp = 9999999.0
		e.hp = e.max_hp
		e.speed = 0.0
		e.damage = 0.0
		e.defense = 0.40 if preset == "armor" else 0.0
		e.radius = 24.0
		e.behavior = "chase"
		e.mskill = ""
	reset_dojo_stats()


func reset_dojo_stats() -> void:
	dojo_hits.clear()
	dojo_dps = 0.0
	dojo_peak_dps = 0.0
	dojo_total_dmg = 0.0
	skill_dmg.clear()
	gourd_cd = 0.0
	gourd_charges = maxi(gourd_charges, 3)


func _tick_dojo(_dt: float) -> void:
	var cut := time - 5.0
	var keep: Array = []
	var s := 0.0
	for h in dojo_hits:
		if float(h[0]) >= cut:
			keep.append(h)
			s += float(h[1])
	dojo_hits = keep
	dojo_dps = s / 5.0 if not dojo_hits.is_empty() else 0.0
	if dojo_dps > dojo_peak_dps:
		dojo_peak_dps = dojo_dps
		if dojo_peak_dps >= 500.0:
			Save.mark_trial_stat("max_dojo_dps", dojo_peak_dps)
	for e in enemies:
		if e.alive:
			e.hp = e.max_hp
			e.speed = 0.0
			e.knock = Vector2.ZERO




# ---- 武林随机奇遇事件（武学残碑 / 劫镖玄铁箱 / 灵泉秘坛 / 稀有★龙脉聚气坛） ----
func _tick_qiyu(dt: float) -> void:
	if dojo_mode or over or boss_deadline > 0.0:
		if not qiyu.is_empty():
			_dismiss_qiyu()
		return
	if qiyu.is_empty():
		if time >= qiyu_next_t:
			_spawn_qiyu()
		return
	qiyu["life"] = float(qiyu["life"]) - dt
	if float(qiyu["life"]) <= 0.0:
		_dismiss_qiyu()
		qiyu_next_t = time + rng.randf_range(145.0, 175.0)
		return
	var pos: Vector2 = qiyu["pos"]
	var r: float = float(qiyu["radius"])
	var kind := str(qiyu["kind"])
	var g: Enemy = qiyu.get("guard")
	var guard_alive := g != null and is_instance_valid(g) and g.alive
	var in_ring := player_pos.distance_to(pos) <= r
	if guard_alive and g.cap_rate > 0.0:
		g.cap_budget = minf(g.cap_rate * 0.5, g.cap_budget + g.cap_rate * dt)
	if kind == "stele":
		if in_ring:
			if not bool(qiyu["ambushed"]):
				qiyu["ambushed"] = true
				_spawn_qiyu_ambush(pos)
			qiyu["prog"] = float(qiyu["prog"]) + dt
			if float(qiyu["prog"]) >= float(qiyu["need"]):
				_complete_qiyu()
	elif kind == "spring":
		if in_ring:
			_complete_qiyu()
	elif kind == "chest" or kind == "dragon":
		if in_ring:
			_lift_qiyu_ward()
		if not guard_alive and in_ring:
			_complete_qiyu()


## 奇遇数值都在 game_data.json 的 tuning.qiyu
func qiyu_cfg() -> Dictionary:
	return Data.tuning["qiyu"]


## 抽哪种奇遇：roll ∈ [0, 1)，按 spawn_odds 里的顺序累加
func qiyu_kind_for(roll: float) -> String:
	var odds: Dictionary = qiyu_cfg()["spawn_odds"]
	var acc := 0.0
	for k in ["dragon", "spring", "chest"]:
		acc += float(odds[k])
		if roll < acc:
			return k
	return "stele"


## 守卫头目血量：guard_hp 表按局内时间线性插值（表外取两端）× 本局怪物血量倍率；龙脉聚气坛再乘一个系数
func qiyu_guard_hp(kind: String, at_time: float) -> float:
	var tbl: Array = qiyu_cfg()["guard_hp"]
	var hp_v := float(tbl[0][1])
	for i in tbl.size():
		var t1 := float(tbl[i][0])
		var v1 := float(tbl[i][1])
		if at_time >= t1:
			hp_v = v1
		elif i > 0:
			var t0 := float(tbl[i - 1][0])
			hp_v = lerpf(float(tbl[i - 1][1]), v1, clampf((at_time - t0) / maxf(0.1, t1 - t0), 0.0, 1.0))
			break
		else:
			break
	if kind == "dragon":
		hp_v *= float(qiyu_cfg()["dragon_hp_mult"])
	return hp_v * float(difficulty["hp"])


## 生成一只守坛怪：不追出坛周围，主角进圈前「镇坛」护体
func _spawn_qiyu_guard(center: Vector2, offset: Vector2) -> Enemy:
	var g := _spawn_enemy(_elite_type(), center + offset)
	if g.pos.distance_to(center) > float(qiyu_cfg()["guard_leash"]):
		g.pos = center
	g.qiyu_guard = true
	g.warded = true
	g.home = center
	g.post = g.pos
	g.behavior = ""
	g.mskill = ""
	g.skill_gap = 0.8
	g.speed = float(qiyu_cfg()["guard_speed"]) * float(difficulty["speed"])      # 不看抽到哪种怪：铁甲底子走得太慢，守不住坛
	return g


## 守坛怪的行动：主角进入出手范围才动手（够不着就放冷箭，有红线预警），否则回到自己的位置
func _qiyu_guard_move(e: Enemy, dt: float, dir: Vector2) -> Vector2:
	var d := player_pos.distance_to(e.pos)
	if e.cast_id != "":
		return BossAI.minion(self, e, dt, dir, d)
	e.skill_gap -= dt
	if stealth_t > 0.0 or player_pos.distance_to(e.home) > float(qiyu_cfg()["guard_aggro"]):
		var back := e.post - e.pos
		return back.normalized() * e.speed if back.length() > 6.0 else Vector2.ZERO
	if e.cap_rate > 0.0 and d > float(qiyu_cfg()["guard_shot_min"]) and e.skill_gap <= 0.0:
		BossAI._start(self, e, "arrow", dir)
		return Vector2.ZERO
	return dir * e.speed


## 主角踏进奇遇圈：整组守卫的护体消散（之后退出圈也不会再护体）
func _lift_qiyu_ward() -> void:
	if not bool(qiyu.get("warded", false)):
		return
	qiyu["warded"] = false
	for g: Enemy in qiyu["guards"]:
		if g.alive:
			g.warded = false
			add_fx("ring", g.pos, 0.45, {"r0": g.radius, "r1": g.radius * 3.0, "color": Color("#ffd866")})
	add_fx("text", (qiyu["pos"] as Vector2) + Vector2(0, -66), 1.4, {"text": "镇坛护体消散！", "size": 22, "color": Color("#ffd866")})
	Sfx.play("armor_break", 0.05, -4.0)


## 奇遇过期 / 大敌现身：守坛怪跟着一起消失（不掉东西）
func _dismiss_qiyu() -> void:
	for g: Enemy in qiyu.get("guards", []):
		if g.alive:
			g.alive = false
			add_fx("ring", g.pos, 0.4, {"r0": g.radius, "r1": g.radius * 2.4, "color": Color(qiyu["color"], 0.8)})
	qiyu.clear()


## 武学残碑开始参悟：四周刷一圈伏兵（数量随时间和怪物数量倍率增加）
func qiyu_ambush_count(at_time: float) -> int:
	var c := qiyu_cfg()
	var n := (float(c["ambush_base"]) + float(c["ambush_per_min"]) * at_time / 60.0) * float(difficulty["count"])
	return mini(int(c["ambush_max"]), int(round(n)))


func _spawn_qiyu_ambush(center: Vector2) -> void:
	var n := qiyu_ambush_count(time)
	var c := qiyu_cfg()
	var a0 := rng.randf() * TAU
	for i in n:
		if enemies.size() >= max_enemies:
			break
		var a := a0 + TAU * float(i) / float(n) + rng.randf_range(-0.15, 0.15)
		_spawn_enemy(_pick_type(), center + Vector2.from_angle(a) * rng.randf_range(float(c["ambush_min_dist"]), float(c["ambush_max_dist"])))
	add_fx("text", center + Vector2(0, -92), 1.8, {"text": "伏兵四起！", "size": 28, "color": VERMILION})
	Sfx.play("boss_warn")


## 参悟中挨打：进度倒退（不清零）
func _qiyu_on_hurt() -> void:
	if qiyu.is_empty() or str(qiyu["kind"]) != "stele" or float(qiyu["prog"]) <= 0.0:
		return
	if player_pos.distance_to(qiyu["pos"]) > float(qiyu["radius"]) or time - float(qiyu["hit_t"]) < float(qiyu_cfg()["stele_rollback_gap"]):
		return
	qiyu["hit_t"] = time
	qiyu["prog"] = maxf(0.0, float(qiyu["prog"]) - float(qiyu_cfg()["stele_rollback"]))
	add_fx("text", player_pos + Vector2(0, -56), 0.8, {"text": "参悟受扰！", "size": 20, "color": Color("#70e8d8")})


## kind 留空 = 随机抽（测试可指定）
func _spawn_qiyu(kind: String = "") -> void:
	if kind == "":
		kind = qiyu_kind_for(rng.randf())
	var ang := rng.randf() * TAU
	var dist := rng.randf_range(500.0, 740.0)
	var pos := player_pos + Vector2.from_angle(ang) * dist
	if map_layout != null:
		pos = map_layout.spawn_point(pos, player_pos)           # 坛一定在地图里面
	var info := {
		"stele":  {"name": "武学残碑", "hint": "圈内参悟 5 秒", "radius": 105.0, "color": Color("#70e8d8")},
		"chest":  {"name": "劫镖玄铁箱", "hint": "击败守卫开启", "radius": 80.0, "color": Color("#ffd866")},
		"spring": {"name": "灵泉秘坛", "hint": "踏入汲取灵气", "radius": 78.0, "color": Color("#64f09a")},
		"dragon": {"name": "★ 龙脉聚气坛", "hint": "破卫触坛 · 奥义+1", "radius": 88.0, "color": Color("#d880ff")},
	}[kind] as Dictionary
	var g: Enemy = null
	var guards: Array = []
	if kind == "chest" or kind == "dragon":
		var c := qiyu_cfg()
		g = _spawn_qiyu_guard(pos, Vector2(26.0, 0.0))
		g.is_elite = true
		g.radius *= 1.25
		g.defense = 0.0
		g.max_hp = qiyu_guard_hp(kind, time)
		g.hp = g.max_hp
		g.cap_rate = g.max_hp / float(c["guard_min_kill_s"]) if float(c["guard_min_kill_s"]) > 0.0 else 0.0
		g.cap_budget = g.cap_rate * 0.5
		guards.append(g)
		if kind == "dragon":
			var mn := rng.randi_range(int(c["minions"][0]), int(c["minions"][1]))
			for i in mn:
				var m := _spawn_qiyu_guard(pos, Vector2.from_angle(TAU * float(i) / float(mn) + PI * 0.5) * 70.0)
				m.max_hp *= float(c["minion_hp_mult"])
				m.hp = m.max_hp
				guards.append(m)
	qiyu = {
		"kind": kind, "pos": pos, "life": 58.0, "prog": 0.0, "need": 5.0,
		"radius": float(info["radius"]), "name": str(info["name"]),
		"hint": str(info["hint"]), "color": info["color"], "guard": g, "guards": guards,
		"warded": not guards.is_empty(), "ambushed": false, "hit_t": -99.0,
	}
	Sfx.play("boss_warn" if kind == "dragon" else "ui_confirm", 0.08, -4.0)
	add_fx("text", player_pos + Vector2(0, -104), 2.0, {
		"text": "江湖奇遇：%s 现世！" % str(info["name"]),
		"size": 28 if kind == "dragon" else 24, "color": info["color"],
	})


func _complete_qiyu() -> void:
	var kind := str(qiyu["kind"])
	var pos: Vector2 = qiyu["pos"]
	var col: Color = qiyu["color"]
	for m: Enemy in qiyu.get("guards", []):
		if m.alive:                      # 坛已开：没打掉的小弟不再守坛，照常追人
			m.qiyu_guard = false
			m.warded = false
	qiyu.clear()
	qiyu_next_t = time + rng.randf_range(150.0, 180.0)
	Sfx.play("level_up" if kind == "dragon" else "pickup_heal", 0.04, -2.0)
	add_fx("ring", pos, 0.65, {"r0": 18.0, "r1": 180.0, "color": col})
	match kind:
		"stele":
			pending_levels += 1
			add_fx("text", pos + Vector2(0, -50), 1.8, {"text": "残碑参悟 · 机缘三选一！", "size": 26, "color": col})
		"chest":
			var ag := 120
			Save.store_silver_enh(Save.silver() + ag, Save.enh())
			var hdrop := Alchemy.roll_herb_drop(map_id, "mini", rng)
			for hid in hdrop:
				run_herbs[hid] = int(run_herbs.get(hid, 0)) + int(hdrop[hid])
			var msg := "劫镖玄铁箱：银两 +%d" % ag
			if rng.randf() < 0.35:
				var wts: Array = Data.maps.get(map_id, {}).get("drop_weights", [])
				var code := Gear.roll_code(rng, 1, Meta.comp_of(difficulty), wts)
				Save.add_items([code])
				var it := Gear.make(code, school_id)
				if not it.is_empty():
					msg += " · 【%s】%s" % [it["rarity_name"], it["name"]]
			add_fx("text", pos + Vector2(0, -56), 2.0, {"text": msg, "size": 24, "color": col})
		"spring":
			var heal := st("max_hp") * 0.25 * heal_mult()
			heal_player(heal, false)
			qiyu_buff_t = 25.0
			add_fx("text", pos + Vector2(0, -54), 1.8, {"text": "灵泉灌顶 +%d血 · 武魂激荡25秒！" % int(heal), "size": 24, "color": col})
		"dragon":
			burst_bonus += 1
			zhenbian_cd = 0.0
			neili = st("max_neili")
			shake = maxf(shake, 8.0)
			add_fx("ring", player_pos, 0.75, {"r0": 16.0, "r1": 240.0, "color": Color("#ffe066")})
			add_fx("text", player_pos + Vector2(0, -96), 2.4, {"text": "★ 龙脉聚气！奥义/真气爆发 +1 · 内力回满！", "size": 30, "color": Color("#ffe066")})


## 守坛怪的「镇坛」护体：金色光圈 + 头顶字样
func _draw_qiyu_wards() -> void:
	if not bool(qiyu.get("warded", false)):
		return
	var pulse := 0.5 + 0.5 * sin(time * 6.0)
	var tfont: Font = ThemeDB.fallback_font
	for g: Enemy in qiyu["guards"]:
		if not g.alive or not _vis(g.pos, 80.0):
			continue
		var c := g.pos + Vector2(0, -g.radius * 0.5)
		var rr := g.radius * 1.9 + 3.0 * pulse
		draw_circle(c, rr, Color(1.0, 0.82, 0.30, 0.14 + 0.08 * pulse))
		draw_arc(c, rr, 0.0, TAU, 32, Color("#ffd866", 0.92), 2.6)
		draw_arc(c, rr + 4.0, time * 1.6, time * 1.6 + 1.8, 14, Color("#fff2cc", 0.8), 2.0)
		if g.cap_rate > 0.0:
			var top := g.pos + Vector2(0, -g.radius * 3.0 - 8.0)
			Depth.upright(self, top)
			draw_string_outline(tfont, top + Vector2(-40.0, 0.0), "镇坛", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 15, 4, Color(0.05, 0.03, 0.02, 0.95))
			draw_string(tfont, top + Vector2(-40.0, 0.0), "镇坛", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 15, Color("#ffd866"))
			Depth.flat(self)


func _draw_qiyu() -> void:
	if qiyu.is_empty():
		return
	var pos: Vector2 = qiyu["pos"]
	var r: float = float(qiyu["radius"])
	var col: Color = qiyu["color"]
	var kind := str(qiyu["kind"])
	var pulse := 0.5 + 0.5 * sin(time * 5.0)
	draw_circle(pos, r, Color(col, 0.10 + 0.06 * pulse))
	draw_arc(pos, r, 0.0, TAU, 40, Color(col, 0.78), 2.8)
	draw_arc(pos, r * 0.65, 0.0, TAU, 28, Color(col, 0.35), 1.5)
	if kind == "stele" and float(qiyu["prog"]) > 0.0:
		var pf := clampf(float(qiyu["prog"]) / maxf(0.1, float(qiyu["need"])), 0.0, 1.0)
		draw_arc(pos, r + 5.0, -PI * 0.5, -PI * 0.5 + TAU * pf, 36, Color("#ffe066", 0.95), 5.0)
	if kind == "dragon":
		draw_arc(pos, r + 8.0 + 4.0 * pulse, 0.0, TAU, 36, Color("#ffe066", 0.65), 2.2)
	var g: Enemy = qiyu.get("guard")
	var locked := g != null and is_instance_valid(g) and g.alive
	var tfont: Font = ThemeDB.fallback_font
	Depth.upright(self, pos + Vector2(0, -r * 0.4))
	draw_string_outline(tfont, pos + Vector2(-90.0, -18.0), str(qiyu["name"]), HORIZONTAL_ALIGNMENT_CENTER, 180.0, 18, 4, Color(0.05, 0.03, 0.02, 0.95))
	draw_string(tfont, pos + Vector2(-90.0, -18.0), str(qiyu["name"]), HORIZONTAL_ALIGNMENT_CENTER, 180.0, 18, col)
	var lock_txt := "踏入圈内破除护体" if bool(qiyu.get("warded", false)) else "先击败镇坛守卫"
	var sub := (lock_txt if locked else str(qiyu["hint"])) + " (%ds)" % int(ceilf(float(qiyu["life"])))
	draw_string_outline(tfont, pos + Vector2(-100.0, 4.0), sub, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 13, 3, Color(0.05, 0.03, 0.02, 0.9))
	draw_string(tfont, pos + Vector2(-100.0, 4.0), sub, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 13, Color("#fff2cc"))
	Depth.flat(self)


# =====================================================================
# 第 5 关：北疆雁门关 · 战场袭击（真实伤害）+ 铁戟霸王二阶段全军合围 + 群侠驰援
# =====================================================================

func _tick_yanmen(dt: float) -> void:
	if not ym_on or over:
		return
	_tick_yanmen_hazards(dt)
	if ym_taunt_t > 0.0:
		ym_taunt_t = maxf(0.0, ym_taunt_t - dt)
	if ym_phase2:
		ym_p2_t += dt
		while ym_ally_idx < ym_ally_plan.size():
			var plan: Dictionary = ym_ally_plan[ym_ally_idx]
			if ym_p2_t >= float(plan["t"]):
				_spawn_yanmen_ally(ym_ally_idx)
				ym_ally_idx += 1
			else:
				break
		_tick_yanmen_allies(dt)
	if ym_array_t > 0.0:
		ym_array_t = maxf(0.0, ym_array_t - dt)
		# 千机仙子生门护阵：阵内回血回内，敌兵减速
		if player_pos.distance_to(ym_array_pos) <= 170.0:
			heal_player(st("max_hp") * 0.015 * dt * heal_mult(), false)
			add_neili(10.0 * dt)
		for e in _query(ym_array_pos, 170.0):
			if e.alive and not e.is_prop:
				slow_enemy(e, 0.65, 0.35)


func _tick_yanmen_hazards(dt: float) -> void:
	ym_hazard_cd -= dt
	ym_true_dmg_grace = maxf(0.0, ym_true_dmg_grace - dt)
	if ym_hazard_cd <= 0.0:
		var imin := float(ym_cfg.get("interval_min", 10.0))
		var imax := float(ym_cfg.get("interval_max", 15.0))
		var duel := boss_spawned and not ym_phase2            # 单挑阶段：袭击放缓、数量减半，舞台留给 1v1
		if ym_phase2:
			imin = float(ym_cfg.get("p2_interval_min", 9.0))
			imax = float(ym_cfg.get("p2_interval_max", 13.0))
		elif duel:
			imin = float(ym_cfg.get("duel_interval_min", 15.0))
			imax = float(ym_cfg.get("duel_interval_max", 20.0))
		ym_hazard_cd = rng.randf_range(imin, imax)
		var roll := rng.randi() % 3
		if roll == 0:
			# 箭雨：3 个错落红圈，无视防御真实伤害
			for i in (2 if duel else 3):
				var off := Vector2.ZERO if i == 0 else Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(95.0, 210.0)
				ym_hazards.append({
					"kind": "arrow_rain",
					"pos": player_pos + off,
					"r": 105.0,
					"warn": 1.45 + float(i) * 0.25,
					"t": 0.0,
					"fired": false,
					"fx_t": 0.55,
				})
			add_fx("text", player_pos + Vector2(0, -108), 1.3, {"text": "⚠ 城头箭雨来袭！", "size": 22, "color": Color("#ff5a4a")})
		elif roll == 1:
			# 落石：2 块重石坠落，高额真实伤害 + 震屏
			for i in (1 if duel else 2):
				var off2 := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(30.0, 165.0)
				ym_hazards.append({
					"kind": "boulder",
					"pos": player_pos + off2,
					"r": 90.0,
					"warn": 1.55 + float(i) * 0.3,
					"t": 0.0,
					"fired": false,
					"fx_t": 0.45,
				})
			add_fx("text", player_pos + Vector2(0, -108), 1.3, {"text": "⚠ 关隘落石坠下！", "size": 22, "color": Color("#ff7840")})
		else:
			# 滚木：预警红带，随后燃火滚木碾压而过（真实伤害 + 击退）
			var ang := rng.randf() * TAU
			var dir := Vector2.from_angle(ang)
			var start_p := player_pos - dir * 320.0 + Vector2(-dir.y, dir.x) * rng.randf_range(-40.0, 40.0)
			ym_hazards.append({
				"kind": "rolling_log",
				"start": start_p,
				"dir": dir,
				"len": 640.0,
				"hw": 46.0,
				"warn": 1.5,
				"roll_dur": 1.1,
				"t": 0.0,
				"hit_done": false,
			})
			add_fx("text", player_pos + Vector2(0, -108), 1.3, {"text": "⚠ 燃火滚木滚下！", "size": 22, "color": Color("#ff9038")})

	var keep_h: Array = []
	for h in ym_hazards:
		var hd: Dictionary = h
		var kind := str(hd["kind"])
		hd["t"] = float(hd["t"]) + dt
		var t := float(hd["t"])
		var warn := float(hd["warn"])
		if kind == "arrow_rain" or kind == "boulder":
			if not bool(hd["fired"]):
				if t >= warn:
					hd["fired"] = true
					var pos: Vector2 = hd["pos"]
					var r: float = float(hd["r"])
					Sfx.play("boss_slam" if kind == "boulder" else "arrow_shoot")
					if kind == "boulder":
						add_shake(10.0)
						add_fx("ring", pos, 0.45, {"r0": 14.0, "r1": r, "color": Color("#ff6a38", 0.85)})
					else:
						add_fx("ring", pos, 0.4, {"r0": 20.0, "r1": r, "color": Color("#ff3a48", 0.8)})
					if invuln <= 0.0 and ym_true_dmg_grace <= 0.0 and player_pos.distance_to(pos) <= r + PLAYER_RADIUS * 0.7:
						var pct := 0.22 if kind == "boulder" else 0.14
						var floor_d := 42.0 if kind == "boulder" else 28.0
						var td := maxf(floor_d, st("max_hp") * pct)
						last_attacker_name = "关隘落石" if kind == "boulder" else "北疆箭雨"
						_hurt(td, true)
						ym_true_dmg_grace = 0.9
				keep_h.append(hd)
			else:
				hd["fx_t"] = float(hd["fx_t"]) - dt
				if float(hd["fx_t"]) > 0.0:
					keep_h.append(hd)
		elif kind == "rolling_log":
			var roll_dur := float(hd["roll_dur"])
			if t < warn + roll_dur:
				if t >= warn and not bool(hd["hit_done"]):
					var frac := clampf((t - warn) / maxf(0.05, roll_dur), 0.0, 1.0)
					var sp: Vector2 = hd["start"]
					var dr: Vector2 = hd["dir"]
					var cur := sp + dr * (float(hd["len"]) * frac)
					if invuln <= 0.0 and ym_true_dmg_grace <= 0.0 and player_pos.distance_to(cur) <= float(hd["hw"]) + PLAYER_RADIUS:
						hd["hit_done"] = true
						last_attacker_name = "燃火滚木"
						var td2 := maxf(35.0, st("max_hp") * 0.18)
						_hurt(td2, true)
						ym_true_dmg_grace = 0.9
						player_pos += dr * 65.0
				keep_h.append(hd)
	ym_hazards = keep_h


# =====================================================================
# 华山之巅：论剑台（第 6 关）
# =====================================================================

const HS_SHOUTS := {
	"qianji": ["少侠，稳住阵脚！", "海棠有灵，护你周全！", "这一剑，漂亮！", "不要急，看准破绽！"],
	"fist": ["打得好！拳掌无敌！", "寸劲！再来一记！", "别退，震他个措手不及！"],
	"sword": ["剑意如风，再快一分！", "好剑！痛快！", "看他破绽，一剑封喉！"],
	"blade": ["劈下去！别留手！", "好刀法！血性！", "斩他个落花流水！"],
	"spear": ["稳住枪势，杨家无敌！", "冲！别让他喘气！", "好枪！继续压上去！"],
}


func _hs_grant_levels(n: int) -> void:
	if n <= 0:
		return
	level += n
	pending_levels += n
	exp_now = 0
	exp_next = _exp_for(level)
	Sfx.play("level_up")
	var old_max := st("max_hp")
	recalc()
	heal_player(maxf(0.0, st("max_hp") - old_max) + st("max_hp") * 0.25, false)
	add_fx("ring", player_pos, 0.9, {"r0": 20.0, "r1": 300.0, "color": GOLD})
	add_fx("text", player_pos + Vector2(0, -100), 2.4, {"text": "★ 境界突破 · Lv.%d" % level, "size": 34, "color": GOLD})


func _hs_make_watchers() -> void:
	hs_watchers.clear()
	var others: Array[String] = []
	for sc in ["fist", "sword", "blade", "spear"]:
		if sc != school_id:
			others.append(sc)
	var keys: Array[String] = ["qianji"]
	keys.append_array(others)
	var cols := {"qianji": Color("#5fe8b8"), "fist": Color("#7fe8d8"), "sword": Color("#9ad0ff"), "blade": Color("#ff8a68"), "spear": Color("#ffd866")}
	for i in keys.size():
		var k: String = keys[i]
		var ang: float = [0.92, 0.08, 0.64, 0.36][i] * PI                # 左 / 右 / 左下 / 右下：围着论剑台观战，主角在场内总能看到
		hs_watchers.append({
			"key": k,
			"name": "千机仙子" if k == "qianji" else str(Data.schools.get(k, {}).get("name", k)),
			"pos": Vector2.from_angle(ang) * (hs_arena_r + 96.0),
			"color": cols.get(k, Color.WHITE),
			"cheer_t": 0.0,
		})


func _tick_huashan(dt: float) -> void:
	if not hs_on or over:
		return
	if not hs_started:
		hs_started = true
		_hs_make_watchers()
		_hs_grant_levels(int(hs_cfg.get("start_level", 10)) - level)
		hs_wait = float(hs_cfg.get("first_wait", 8.0))
		banter_emitted.emit("千机仙子", "华山之巅，只论本心。少侠先选好招式，四位宗师会依次登台。我们在台边为你压阵！", "res://assets/maps/taohua/portrait_th_boss.png", Color("#5fe8b8"))
	if hs_end_t >= 0.0:
		_hs_tick_ending(dt)
		return
	_hs_tick_watchers(dt)
	var rounds: Array = hs_cfg.get("rounds", [])
	if not hs_active:
		if pending_levels > 0:
			return                                      # 先把升级三选一选完，再开下一轮
		hs_wait -= dt
		if hs_wait <= 0.0 and hs_round < rounds.size():
			_hs_start_round(rounds)
		return
	for b in hs_bosses:
		if b.alive:
			return
	# 本轮宗师全部倒下
	hs_active = false
	boss_deadline = -1.0
	if hs_round >= rounds.size() - 1:
		hs_end_t = 0.0                          # 终局胜利：先演一段登顶结局，演完才结算通关
		hs_end_step = 0
		invuln = maxf(invuln, 40.0)
		return
	hs_round += 1
	hs_wait = float(hs_cfg.get("gap", 8.0))
	_hs_grant_levels(int(hs_cfg.get("round_levels", 10)))
	_hs_cheer_all("胜了！再接再厉！")


func _hs_start_round(rounds: Array) -> void:
	var ids: Array = rounds[hs_round]
	var last := hs_round >= rounds.size() - 1
	var mults: Array = hs_cfg.get("hp_mult", [])
	var m := float(mults[hs_round]) if hs_round < mults.size() else 1.0
	hs_bosses.clear()
	for i in ids.size():
		_spawn_boss(str(ids[i]), false)
		var e: Enemy = bosses[bosses.size() - 1]
		e.pos = Vector2.from_angle(float(i) * TAU / float(ids.size()) + PI * 1.25) * hs_arena_r * (0.55 if ids.size() > 1 else 0.5)
		e.max_hp *= m
		e.hp = e.max_hp
		e.guard_max = e.max_hp * Data.T("boss_guard_pct")
		e.guard = e.guard_max
		e.is_reinf = last                      # 最后一轮是前四位的再现：不重复计入击杀数 / 不再掉秘籍
		hs_bosses.append(e)
	hs_active = true
	var title := "第 %d 轮" % (hs_round + 1)
	if last:
		title = "终局 · 四位宗师齐上！"
	add_fx("text", player_pos + Vector2(0, -130), 2.4, {"text": title, "size": 38, "color": VERMILION})
	shake = 8.0
	if last:
		_hs_cheer_all("四人一起上了！撑住！")


func _hs_tick_watchers(dt: float) -> void:
	hs_shout_t -= dt
	for w in hs_watchers:
		w["cheer_t"] = maxf(0.0, float(w["cheer_t"]) - dt)
	if hs_shout_t > 0.0 or hs_watchers.is_empty() or not hs_active:
		return
	hs_shout_t = rng.randf_range(9.0, 16.0)
	var w: Dictionary = hs_watchers[rng.randi() % hs_watchers.size()]
	var pool: Array = HS_SHOUTS.get(str(w["key"]), HS_SHOUTS["qianji"])
	if hp < st("max_hp") * 0.3:
		pool = ["撑住！别倒下！", "喝药！快喝药！"]
	_hs_shout(w, str(pool[rng.randi() % pool.size()]))


func _hs_shout(w: Dictionary, line: String) -> void:
	w["cheer_t"] = 2.2
	add_fx("text", (w["pos"] as Vector2) + Vector2(0, -92), 2.4, {"text": "%s：%s" % [w["name"], line], "size": 21, "color": w["color"]})
	var key := str(w["key"])
	var portrait := "res://assets/maps/taohua/portrait_th_boss.png" if key == "qianji" else "res://assets/char_select/%s.png" % key
	banter_emitted.emit(str(w["name"]), line, portrait, w["color"])        # 对话条一定看得到（友军可能在屏幕外）


func _hs_cheer_all(line: String) -> void:
	if hs_watchers.is_empty():
		return
	for w in hs_watchers:
		w["cheer_t"] = 2.6
	var w0: Dictionary = hs_watchers[0]
	banter_emitted.emit(str(w0["name"]), line, "res://assets/maps/taohua/portrait_th_boss.png", w0["color"])


## 登顶结局：众人恭贺 → 神秘武者现身一击击退主角 → 问「何为武、何为侠」→ 指路「群侠千招」（无尽模式，暂不开放）
const HS_ENDING := [
	[0.6, "qianji", "四位宗师尽数落败！华山之巅，今日有了新的名字——恭喜少侠！"],
	[4.2, "w1", "这一战，当载入武林！"],
	[7.2, "w2", "痛快！今日才算见识了什么叫一代大侠！"],
	[10.5, "appear", ""],
	[12.0, "strike", ""],
	[14.0, "mystic", "……何为武？"],
	[18.0, "mystic", "何为侠？"],
	[22.0, "mystic", "你走到今日，总算有资格，触碰真正的「群侠」。"],
	[27.0, "mystic", "回去，把这一路沉淀好。待你想明白了，去找小村里的那个人——他会为你开启「群侠千招」。"],
	[33.0, "vanish", ""],
	[34.5, "done", ""],
]


func _hs_tick_ending(dt: float) -> void:
	hs_end_t += dt
	invuln = maxf(invuln, 5.0)
	while hs_end_step < HS_ENDING.size() and hs_end_t >= float(HS_ENDING[hs_end_step][0]):
		var st_item: Array = HS_ENDING[hs_end_step]
		hs_end_step += 1
		var kind := str(st_item[1])
		var line := str(st_item[2])
		match kind:
			"appear":
				hs_mystic_on = true
				hs_mystic_pos = player_pos + Vector2(380.0, -120.0)
				add_fx("ring", hs_mystic_pos, 0.8, {"r0": 20.0, "r1": 260.0, "color": Color("#c9a0ff", 0.9)})
				add_fx("text", hs_mystic_pos + Vector2(0, -100), 2.4, {"text": "？？？", "size": 36, "color": Color("#d8b8ff")})
				Sfx.play("boss_warn")
				shake = 10.0
			"strike":
				var dir := (player_pos - hs_mystic_pos).normalized()
				hs_mystic_pos = player_pos - dir * 40.0               # 一瞬欺近
				player_pos += dir * 260.0                              # 一击，把主角击退
				shake = 20.0
				Sfx.play("boss_slam")
				add_fx("ring", player_pos, 0.5, {"r0": 12.0, "r1": 200.0, "color": Color("#ffffff", 0.95)})
				add_fx("text", player_pos + Vector2(0, -70), 1.4, {"text": "一击！", "size": 34, "color": Color("#ffffff")})
			"vanish":
				add_fx("ring", hs_mystic_pos, 0.8, {"r0": 40.0, "r1": 20.0, "color": Color("#c9a0ff", 0.9)})
				hs_mystic_on = false
			"done":
				over = true
				won = true
				shake = 14.0
				victory.emit()
			"mystic":
				banter_emitted.emit("神秘武者", line, "res://assets/maps/huashan/portrait_mystic.png", Color("#d8b8ff"))
			_:
				var wi := 0
				if kind == "w1":
					wi = 1
				elif kind == "w2":
					wi = 2
				if hs_watchers.size() > wi:
					var w: Dictionary = hs_watchers[wi]
					w["cheer_t"] = 3.0
					var portrait := "res://assets/maps/taohua/portrait_th_boss.png" if str(w["key"]) == "qianji" else "res://assets/char_select/%s.png" % str(w["key"])
					banter_emitted.emit(str(w["name"]), line, portrait, w["color"])


## 论剑台边界：主角和宗师都困在圆台内
func _hs_clamp() -> void:
	if not hs_on:
		return
	var lim := hs_arena_r - PLAYER_RADIUS
	if player_pos.length() > lim:
		player_pos = player_pos.normalized() * lim
	for b in bosses:
		if b.alive and b.pos.length() > hs_arena_r - b.radius:
			b.pos = b.pos.normalized() * (hs_arena_r - b.radius)


func _draw_huashan_ground() -> void:
	var c := Vector2.ZERO
	draw_arc(c, hs_arena_r + 1200.0, 0.0, TAU, 96, Color(0.84, 0.88, 0.94, 0.96), 2400.0)    # 云海：台外一片白茫茫
	draw_arc(c, hs_arena_r + 30.0, 0.0, TAU, 96, Color(0.96, 0.9, 0.7, 0.55), 70.0)
	draw_arc(c, hs_arena_r, 0.0, TAU, 96, Color(0.55, 0.4, 0.2, 0.95), 6.0)


func _draw_huashan_mystic() -> void:
	if not hs_mystic_on or not _vis(hs_mystic_pos, 160.0):
		return
	var p := hs_mystic_pos
	var bob := sin(time * 3.0) * 3.0
	draw_circle(p + Vector2(0, 12), 26.0, Color(0, 0, 0, 0.25))
	draw_arc(p + Vector2(0, 10), 34.0, 0.0, TAU, 32, Color("#c9a0ff", 0.7 + 0.2 * sin(time * 6.0)), 3.0)
	if enemy_art != null and enemy_art.has("hs_mystic"):                                                   # 有立绘就画立绘
		enemy_art.draw(self, "hs_mystic", time, p + Vector2(0, 12.0 + bob * 0.5), player_pos.x < p.x)
		return
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -78 + bob), p + Vector2(-26, 12), p + Vector2(26, 12)]), Color(0.1, 0.08, 0.16, 0.96))   # 斗篷剪影
	draw_circle(p + Vector2(0, -62 + bob), 15.0, Color(0.1, 0.08, 0.16, 0.98))
	draw_arc(p + Vector2(0, -62 + bob), 15.0, 0.0, TAU, 20, Color("#c9a0ff", 0.8), 2.0)
	draw_line(p + Vector2(20, -20), p + Vector2(34, -70), Color("#e8d8ff", 0.9), 3.0)                     # 一道剑意


func _draw_huashan_watchers() -> void:
	for w in hs_watchers:
		var pos: Vector2 = w["pos"]
		if not _vis(pos, 140.0):
			continue
		var col: Color = w["color"]
		var key := str(w["key"])
		var face := -1.0 if pos.x > 0.0 else 1.0
		var at := time + pos.x * 0.01
		draw_circle(pos + Vector2(0, 6), 30.0, Color(1, 1, 1, 0.35))
		draw_arc(pos + Vector2(0, 6), 30.0, 0.0, TAU, 28, Color(col, 0.9), 2.4)
		Depth.upright(self, pos)
		var done := false
		var hop := absf(sin(at * 9.0)) * 4.0 if float(w["cheer_t"]) > 0.0 else 0.0     # 喊话时蹦一下
		if key == "qianji" and enemy_art != null and enemy_art.has("th_boss"):
			enemy_art.draw_frame(self, "th_boss", int(at * 4.0) % 4, pos + Vector2(0, 14.0 - hop), face < 0.0, Color(1, 1, 1, 0.98), 0.0, 1.0, false, enemy_art.zoom_for_height("th_boss", 56.0 * Data.T("player_zoom") * 1.45))
			done = true
		else:
			var asa := _ally_sprites(key)
			if asa != null:
				done = asa.draw(self, "idle", at, pos + Vector2(0, 14.0 - hop), face < 0.0, Color(1, 1, 1, 0.98), Data.T("player_zoom"))
		if not done:
			draw_circle(pos + Vector2(0.0, -34.0), 20.0, Color(0.09, 0.08, 0.07, 0.94))
			draw_arc(pos + Vector2(0.0, -34.0), 20.0, 0.0, TAU, 24, col, 2.6)
		Depth.flat(self)



# =====================================================================
# 传说武器的独门词条（20 个，见 data gear.uniques）
# =====================================================================

func _u_base() -> float:
	return 60.0 * (1.0 + float(level) * 0.03)                  # 追加伤害的基数：和同等级的招式伤害同一量级（还会吃面板增伤）


func _u_dmg_mult(e: Enemy) -> float:
	var m := 1.0
	if st("u_fist_2") > 0.0 and neili >= st("max_neili") * 0.9:        # 归元不灭
		m *= 1.2
	if st("u_sword_2") > 0.0 and (e.slow_t > 0.0 or e.stun > 0.0):    # 寒潭
		m *= 1.3
	if st("u_blade_4") > 0.0 and (e.is_boss or e.is_elite):           # 斩将
		m *= 1.2
	if st("u_blade_5") > 0.0 and school_id == "blade" and soul >= 100.0:   # 噬魂
		m *= 1.25
	if st("u_spear_1") > 0.0 and hp >= st("max_hp") * 0.8:            # 龙胆
		m *= 1.15
	if st("u_spear_2") > 0.0 and u_guard_buff_t > 0.0:                # 守魂
		m *= 1.35
	return m


func _u_on_hit(e: Enemy, amount: float, crit: bool) -> void:
	if st("u_fist_1") > 0.0 and crit and rng.randf() < 0.2:            # 金刚震脉：暴击追加拳风
		area_hit_raw(e.pos, 90.0, amount * 0.7 / maxf(0.1, dmg_mult()), ["范围"], "u_fist1", 90.0)
		add_fx("ring", e.pos, 0.3, {"r0": 10.0, "r1": 90.0, "color": Color("#ffb040")})
	if st("u_fist_3") > 0.0 and not e.is_prop:                          # 崩山震脉：每 6 次命中眩晕
		var n := int(u_hit_count.get(e.uid, 0)) + 1
		if n >= 6:
			n = 0
			stun_enemy(e, 1.0)
			add_fx("text", e.pos + Vector2(0, -e.radius - 14), 0.8, {"text": "崩山", "size": 20, "color": Color("#ffd866")})
		u_hit_count[e.uid] = n
		if u_hit_count.size() > 300:
			u_hit_count.clear()
	if st("u_blade_3") > 0.0 and not e.is_prop and not u_burns.has(e.uid) and rng.randf() < 0.15:     # 焚岳：点燃
		u_burns[e.uid] = {"e": e, "n": 3, "t": 1.0, "dmg": amount * 0.4}
		add_fx("text", e.pos + Vector2(0, -e.radius - 14), 0.8, {"text": "点燃", "size": 20, "color": Color("#ff7a30")})


func _u_on_kill(e: Enemy) -> void:
	if st("u_fist_4") > 0.0:
		u_speed_t = 3.0                                                 # 追月步
	if st("u_sword_4") > 0.0 and time - _icd_liuying >= 1.0 and rng.randf() < 0.06:
		_icd_liuying = time
		heal_player(st("max_hp") * 0.025 * heal_mult(), true)
		add_neili(12.0)
		add_fx("text", player_pos + Vector2(0, -50), 0.9, {"text": "流萤", "size": 20, "color": Color("#9ad8ff")})
	if st("u_blade_1") > 0.0 and e.bleed_stacks > 0 and u_depth < 3:      # 沉海：流血的敌人死后血浪爆开
		u_depth += 1
		area_hit_raw(e.pos, 110.0, _u_base() * 1.0, ["范围"], "u_blood", 120.0)
		add_fx("ring", e.pos, 0.4, {"r0": 10.0, "r1": 110.0, "color": Color("#c01818", 0.9)})
		u_depth -= 1
	if st("u_spear_4") > 0.0:                                          # 追云：每 15 杀一圈枪气
		u_kills += 1
		if u_kills >= 15:
			u_kills = 0
			area_hit_raw(player_pos, 200.0, _u_base() * 1.5, ["范围"], "u_ring", 200.0)
			add_fx("ring", player_pos, 0.5, {"r0": 20.0, "r1": 200.0, "color": Color("#dff0ff")})
			add_fx("text", player_pos + Vector2(0, -70), 1.0, {"text": "追云", "size": 22, "color": Color("#dff0ff")})


func _u_tick(dt: float) -> void:
	u_speed_t = maxf(0.0, u_speed_t - dt)
	u_crit_t = maxf(0.0, u_crit_t - dt)
	u_guard_cd = maxf(0.0, u_guard_cd - dt)
	u_guard_buff_t = maxf(0.0, u_guard_buff_t - dt)
	u_dodge_t = maxf(0.0, u_dodge_t - dt)
	if st("u_sword_3") > 0.0:                                          # 引雷：每 8 秒落雷
		u_thunder_t -= dt
		if u_thunder_t <= 0.0:
			u_thunder_t = 8.0
			var cands: Array = []
			for e in _query(player_pos, 520.0):
				if e.alive and not e.is_prop:
					cands.append(e)
			cands.shuffle()
			for i in mini(3, cands.size()):
				var te: Enemy = cands[i]
				area_hit_raw(te.pos, 70.0, _u_base() * 2.5, ["远程", "范围"], "u_thunder", 80.0)
				add_fx("ring", te.pos, 0.35, {"r0": 8.0, "r1": 70.0, "color": Color("#c8b0ff")})
				add_fx("text", te.pos + Vector2(0, -te.radius - 16), 0.8, {"text": "雷", "size": 24, "color": Color("#e0d0ff")})
	if st("u_spear_3") > 0.0:                                          # 镇岳：每 4 秒震退眩晕近身敌人
		u_pulse_t -= dt
		if u_pulse_t <= 0.0:
			u_pulse_t = 4.0
			var hit_any := false
			for e in _query(player_pos, 130.0):
				if e.alive and not e.is_prop:
					e.knock += (e.pos - player_pos).normalized() * 260.0
					stun_enemy(e, 0.6)
					hit_any = true
			if hit_any:
				add_fx("ring", player_pos, 0.4, {"r0": 14.0, "r1": 130.0, "color": Color("#ffd866")})
	if not u_burns.is_empty():                                         # 焚岳：持续灼烧
		var done: Array = []
		for uid in u_burns:
			var b: Dictionary = u_burns[uid]
			var be: Enemy = b["e"]
			if be == null or not be.alive:
				done.append(uid)
				continue
			b["t"] = float(b["t"]) - dt
			if float(b["t"]) <= 0.0:
				b["t"] = 1.0
				b["n"] = int(b["n"]) - 1
				hit_enemy(be, float(b["dmg"]) / maxf(0.1, dmg_mult()), ["范围"], Vector2.ZERO, "u_burn")
				if int(b["n"]) <= 0:
					done.append(uid)
		for uid in done:
			u_burns.erase(uid)


func _timeout_text() -> String:
	if map_id == "yanmen":
		return "北疆大军合围成功，功败垂成……" if ym_phase2 else "时限已过，铁戟霸王冷笑退兵……"
	var nm := ""
	for b in bosses:
		if b.is_final and not b.is_reinf:
			nm = b.boss_name
	if map_id == "black_wind" and nm != "":
		return "%s逃遁了……" % nm
	return "限时已到，%s遁走……" % nm if nm != "" else "限时已到，大敌遁走……"


func _trigger_yanmen_phase2(boss: Enemy) -> void:
	ym_phase2 = true
	ym_p2_t = 0.0
	ym_ally_idx = 0
	boss.alive = true
	boss.max_hp *= 1.65
	boss.hp = boss.max_hp
	boss.guard_max = boss.max_hp * Data.T("boss_guard_pct")
	boss.guard = boss.guard_max
	boss.defense = 0.55
	boss.speed *= 1.12
	boss.damage *= 1.25
	boss.phase2 = true
	for sk_id in ["yitian_cross", "buddha_light"]:
		if not boss.skills.has(sk_id):
			boss.skills.append(sk_id)
	boss_deadline = time + 180.0
	invuln = maxf(invuln, 1.8)
	shake = 16.0
	Sfx.play("boss_warn")
	add_fx("ring", boss.pos, 0.9, {"r0": 24.0, "r1": 320.0, "color": Color("#ff3020", 0.95)})
	add_fx("text", boss.pos + Vector2(0, -110), 2.8, {"text": "★ 铁戟霸王狂怒 · 全军合围！", "size": 32, "color": Color("#ff4430")})
	banter_emitted.emit("铁戟霸王", "好小子！单打独斗竟能逼本王至此……全军听令，一拥而上，踏平雁门！", "res://assets/maps/yanmen/portrait_ym_boss.png", Color("#ff6850"))
	# 重新召唤两名小 Boss 参战（血量折半，方便玩家与友军合击）
	for mid in ["ym_mini_1", "ym_mini_2"]:
		var mb := _spawn_enemy(mid, boss.pos + Vector2.from_angle(rng.randf() * TAU) * 260.0)
		var mdef: Dictionary = Data.enemies[mid]
		mb.is_boss = true
		mb.is_final = false
		mb.is_reinf = true
		mb.boss_name = str(mdef["name"])
		var hpm: Dictionary = _timeline().get("hp_mult", {})
		mb.max_hp = float(mdef["hp"]) * float(hpm.get("mini", 4.5)) * 0.55 * float(difficulty["hp"]) * Data.T("mini_hp_mult")
		mb.hp = mb.max_hp
		mb.speed = float(mdef["speed"]) * float(difficulty["speed"]) * Data.T("enemy_speed_mult")
		mb.damage = float(mdef["damage"])
		mb.boss_bolts = int(mdef["bolts"])
		mb.skills = (mdef.get("skills", []) as Array).duplicate()
		mb.skill_gap = 2.5
		mb.guard_max = mb.max_hp * Data.T("boss_guard_pct")
		mb.guard = mb.guard_max
		bosses.append(mb)
	# 动态安排 4 名驰援友军：千机仙子 + 其余 3 个非当前职业
	var others: Array[String] = []
	for sc in ["spear", "fist", "blade", "sword"]:
		if sc != school_id:
			others.append(sc)
	var tank_sc := "spear" if others.has("spear") else others[0]
	others.erase(tank_sc)
	var exec_sc := "blade" if others.has("blade") else others[-1]
	others.erase(exec_sc)
	var supp_sc := others[0] if not others.is_empty() else "fist"
	ym_ally_plan = [
		{"t": 2.0, "key": "qianji", "role": "array", "name": "千机仙子", "tag": "辅助·阵法"},
		{"t": 12.0, "key": tank_sc, "role": "tank", "name": str(Data.schools.get(tank_sc, {}).get("name", "枪客")), "tag": "坦克·吸怪"},
		{"t": 22.0, "key": supp_sc, "role": "support", "name": str(Data.schools.get(supp_sc, {}).get("name", "武者")), "tag": "支援·控场"},
		{"t": 32.0, "key": exec_sc, "role": "execute", "name": str(Data.schools.get(exec_sc, {}).get("name", "刀客")), "tag": "斩杀·清怪"},
	]


## 雁门友军用对应门派的玩家角色动画（与玩家同一套素材）；缺素材返回 null，回退徽章
func _ally_sprites(school: String) -> SpriteAnim:
	var dir := str(Data.schools.get(school, {}).get("sprite_dir", ""))
	if dir == "":
		return null
	if not _sprite_cache.has(dir):
		var sa := SpriteAnim.new()
		_sprite_cache[dir] = sa if sa.load_dir(dir) else null
	return _sprite_cache[dir]


func _spawn_yanmen_ally(idx: int) -> void:
	var plan: Dictionary = ym_ally_plan[idx]
	var key := str(plan["key"])
	var role := str(plan["role"])
	var nm := str(plan["name"])
	var tag := str(plan["tag"])
	var pos := player_pos + Vector2.from_angle(float(idx) * PI * 0.5 + 0.4) * 145.0
	var col := Color("#5fe8b8")
	var cut_title := ""
	var cut_sub := ""
	var quote := ""
	var portrait := "res://assets/char_select/%s.png" % key
	var debuff_txt := ""
	var ally_skills: Array = []
	var final_b: Enemy = null
	for b in bosses:
		if b.alive and b.is_final:
			final_b = b
			break
	if role == "array":
		col = Color("#6ee8c0")
		portrait = "res://assets/maps/taohua/portrait_th_boss.png"
		cut_title = "千机奇阵 · 生门护主！"
		cut_sub = "Lv.30 千机仙子驰援 · 霸王护甲 −30%"
		quote = "以多欺少算什么英雄？少侠且专心迎敌，奇门大阵交给我！"
		debuff_txt = "霸王破甲：护甲减伤 −30%！"
		if final_b != null:
			final_b.defense = maxf(0.0, final_b.defense - 0.30)
		ally_skills = [
			{"id": "array_zone", "name": "生门护阵", "cd": 8.5, "t": 0.6},
			{"id": "array_heal", "name": "海棠回春", "cd": 11.0, "t": 3.5},
			{"id": "array_needles", "name": "奇门飞针", "cd": 3.2, "t": 1.4},
		]
	elif role == "tank":
		col = Color("#ffd866")
		cut_title = "忠烈铁骑 · 破阵吸敌！" if key == "spear" else "金刚不动 · 镇守八方！"
		cut_sub = "Lv.30 %s驰援 · 霸王攻击 −25%%" % nm
		quote = "北疆铁骑敢欺我中原豪杰？这些杂兵，统统冲我来！"
		debuff_txt = "霸王威压被破：攻击力 −25%！"
		if final_b != null:
			final_b.damage *= 0.75
		ally_skills = [
			{"id": "tank_taunt", "name": "铁马嘲讽", "cd": 5.0, "t": 0.5},
			{"id": "tank_sweep", "name": "回马扫军", "cd": 3.6, "t": 1.8},
			{"id": "tank_shield", "name": "护主金钟", "cd": 10.0, "t": 4.0},
		]
	elif role == "support":
		col = Color("#74d8ff")
		cut_title = "混元震岳 · 稳守后阵！" if key == "fist" else "青霜剑阵 · 控场护援！"
		cut_sub = "Lv.30 %s驰援 · 霸王移速 −25%%" % nm
		quote = "少侠莫慌，我来替你震开杂兵、稳住气脉！"
		debuff_txt = "霸王受制：移速 −25%！"
		if final_b != null:
			final_b.speed *= 0.75
		ally_skills = [
			{"id": "supp_knock", "name": "震岳退敌", "cd": 4.8, "t": 0.6},
			{"id": "supp_restore", "name": "气海渡元", "cd": 9.0, "t": 3.0},
			{"id": "supp_clear", "name": "清风扫杂", "cd": 2.8, "t": 1.5},
		]
	else:
		col = Color("#ff5a36")
		cut_title = "霸刀血月 · 斩尽群凶！" if key == "blade" else "孤锋疾影 · 斩首清场！"
		cut_sub = "Lv.30 %s驰援 · 霸王永久易伤 +30%%" % nm
		quote = "哈哈哈！正愁没仗打，残血小贼全交给我来收割！"
		debuff_txt = "霸王破绽洞开：永久易伤 +30%！"
		ym_boss_vuln_bonus = 0.30
		ally_skills = [
			{"id": "exec_blink", "name": "瞬步斩首", "cd": 2.8, "t": 0.6},
			{"id": "exec_cleave", "name": "血月清场", "cd": 6.5, "t": 2.5},
		]

	ym_allies.append({
		"key": key,
		"role": role,
		"level": 30,
		"name": nm,
		"tag": tag,
		"color": col,
		"pos": pos,
		"facing": 1.0,
		"skills": ally_skills,
		"anim_t": 0.0,
	})
	ally_cutin_triggered.emit(key, cut_title, cut_sub, col)
	banter_emitted.emit(nm, quote, portrait, col)
	add_fx("ring", pos, 0.75, {"r0": 16.0, "r1": 210.0, "color": col})
	if final_b != null and debuff_txt != "":
		add_fx("text", final_b.pos + Vector2(0, -86), 2.2, {"text": debuff_txt, "size": 24, "color": col})


func _tick_yanmen_allies(dt: float) -> void:
	# 友军统一按 30 级战力结算（基础 110 × (1 + 30 × 4%) ≈ 242，稳健清杂且不抢最终击杀）
	var lv30_atk := 110.0 * (1.0 + 30.0 * 0.04)
	for a in ym_allies:
		var ad: Dictionary = a
		ad["anim_t"] = float(ad["anim_t"]) + dt
		var pos: Vector2 = ad["pos"]
		var role := str(ad["role"])
		var col: Color = ad["color"]
		# 寻敌逻辑：优先找非大 Boss 的小怪或小 Boss，否则护在玩家身侧
		var target: Enemy = null
		var best_d := 540.0
		for e in enemies:
			if not e.alive or e.is_prop or e.is_final:
				continue
			if e.pos.distance_to(player_pos) > YM_ALLY_LEASH:      # 只追主角身边（屏幕内）的敌人
				continue
			var d := pos.distance_to(e.pos)
			if role == "execute":
				var score := d * (0.35 + 0.65 * clampf(e.hp / maxf(1.0, e.max_hp), 0.0, 1.0))
				if score < best_d:
					best_d = score
					target = e
			elif d < best_d:
				best_d = d
				target = e
		var dest := player_pos + Vector2(-95.0 if role == "array" else 95.0, -40.0)
		if target != null and role != "array":
			dest = target.pos
		elif pos.distance_to(player_pos) > 260.0:
			dest = player_pos + (pos - player_pos).normalized() * 130.0
		var to_d := dest - pos
		if to_d.length() > 36.0:
			var spd := 220.0 if role == "execute" else 170.0
			if pos.distance_to(player_pos) > YM_ALLY_LEASH:      # 离主角太远：全速追回
				spd = 420.0
			pos += to_d.normalized() * spd * dt
			if absf(to_d.x) > 4.0:
				ad["facing"] = 1.0 if to_d.x >= 0.0 else -1.0
		var off_p := pos - player_pos
		if off_p.length() > YM_ALLY_LEASH + 40.0:                # 硬限制：绝不离开主角超过半个屏幕
			pos = player_pos + off_p.normalized() * (YM_ALLY_LEASH + 40.0)
		ad["pos"] = pos
		if role == "tank" and ym_taunt_t > 0.0:
			ym_taunt_pos = pos

		var sk_list: Array = ad.get("skills", [])
		for sk_item in sk_list:
			var sk: Dictionary = sk_item
			sk["t"] = float(sk["t"]) - dt
			if float(sk["t"]) > 0.0:
				continue
			sk["t"] = float(sk["cd"])
			var sid := str(sk["id"])
			var sname := str(sk["name"])
			match sid:
				"array_zone":
					ym_array_pos = player_pos
					ym_array_t = 6.5
					add_fx("ring", ym_array_pos, 0.65, {"r0": 20.0, "r1": 170.0, "color": col})
					add_fx("text", pos + Vector2(0, -52), 1.1, {"text": sname, "size": 18, "color": col})
				"array_heal":
					heal_player(st("max_hp") * 0.08 * heal_mult(), false)
					shield = minf(st("max_hp") * 0.65, shield + 30.0)
					add_fx("ring", player_pos, 0.55, {"r0": 14.0, "r1": 120.0, "color": Color("#7ef4b0")})
					add_fx("text", player_pos + Vector2(0, -68), 1.2, {"text": "海棠回春 +血+盾", "size": 18, "color": Color("#7ef4b0")})
				"array_needles":
					var hits := 0
					for e in _query(pos, 320.0):
						if e.alive and not e.is_prop and not e.is_final:
							hit_enemy(e, lv30_atk * 0.85, ["远程"], (e.pos - pos).normalized() * 80.0, "ally_array")
							slow_enemy(e, 0.70, 1.8)
							hits += 1
							if hits >= 4:
								break
					if hits > 0:
						add_fx("ring", pos, 0.35, {"r0": 12.0, "r1": 150.0, "color": col})
				"tank_taunt":
					ym_taunt_pos = pos
					ym_taunt_t = 3.2
					add_fx("ring", pos, 0.65, {"r0": 18.0, "r1": 280.0, "color": col, "vfx": "boss_shield"})                 # 铁马嘲讽：金色盾波向外扩散
					add_fx("ring", pos, 0.9, {"r0": 18.0, "r1": 330.0, "color": Color("#ffd866", 0.9)})
					add_fx("text", pos + Vector2(0, -52), 1.2, {"text": "%s！" % sname, "size": 19, "color": col})
					for e in _query(pos, 280.0):
						if e.alive and not e.is_prop and not e.is_final:
							var pull := (pos - e.pos).normalized() * 170.0
							hit_enemy(e, lv30_atk * 0.65, ["近战"], pull, "ally_tank")
							slow_enemy(e, 0.60, 2.2)
				"tank_sweep":
					add_fx("ring", pos, 0.45, {"r0": 16.0, "r1": 175.0, "color": col, "vfx": "fx_staff_sweep"})              # 回马扫军：棍扫一圈
					for e in _query(pos, 175.0):
						if e.alive and not e.is_prop and not e.is_final:
							hit_enemy(e, lv30_atk * 1.15, ["近战", "范围"], (e.pos - pos).normalized() * 160.0, "ally_tank")
				"tank_shield":
					shield = minf(st("max_hp") * 0.70, shield + 40.0)
					add_fx("ring", player_pos, 0.5, {"r0": 14.0, "r1": 110.0, "color": Color("#ffe066"), "vfx": "boss_shield"})
					add_fx("text", player_pos + Vector2(0, -68), 1.1, {"text": "护主金钟 +40盾", "size": 18, "color": Color("#ffe066")})
				"supp_knock":
					add_fx("ring", pos, 0.55, {"r0": 16.0, "r1": 210.0, "color": col, "vfx": "burst_quake"})                # 震岳退敌：青蓝震地冲击
					add_fx("ring", pos, 0.5, {"r0": 12.0, "r1": 210.0, "color": Color("#7fd8ff", 0.9)})
					add_fx("text", pos + Vector2(0, -52), 1.1, {"text": "%s！" % sname, "size": 19, "color": col})
					for e in _query(pos, 210.0):
						if e.alive and not e.is_prop and not e.is_final:
							e.stun = maxf(e.stun, 1.4)
							hit_enemy(e, lv30_atk * 0.95, ["控制", "范围"], (e.pos - pos).normalized() * 260.0, "ally_support")
				"supp_restore":
					add_neili(30.0)
					shield = minf(st("max_hp") * 0.65, shield + 30.0)
					heal_player(st("max_hp") * 0.04 * heal_mult(), false)
					add_fx("ring", player_pos, 0.5, {"r0": 14.0, "r1": 115.0, "color": col})
					add_fx("text", player_pos + Vector2(0, -68), 1.1, {"text": "气海渡元 +内+盾", "size": 18, "color": col})
				"supp_clear":
					add_fx("ring", pos, 0.4, {"r0": 14.0, "r1": 165.0, "color": col, "vfx": "burst_wind"})                  # 清风扫杂：一圈清风
					for e in _query(pos, 165.0):
						if e.alive and not e.is_prop and not e.is_final:
							hit_enemy(e, lv30_atk * 1.05, ["范围"], (e.pos - pos).normalized() * 140.0, "ally_support")
				"exec_blink":
					if target != null and target.alive:
						ad["pos"] = target.pos + Vector2(-24.0, 0.0)
						pos = ad["pos"]
						add_fx("ring", pos, 0.4, {"r0": 12.0, "r1": 130.0, "color": Color("#ff3b28"), "vfx": "flash_streak"})   # 瞬步斩首：红色闪击
						for e in _query(pos, 130.0):
							if e.alive and not e.is_prop and not e.is_final:
								var exec_d := e.hp + 10.0 if (not e.is_boss and e.hp <= e.max_hp * 0.50) else lv30_atk * 1.85
								hit_enemy(e, exec_d, ["近战"], (e.pos - pos).normalized() * 130.0, "ally_exec")
						add_fx("text", pos + Vector2(0, -52), 1.0, {"text": "%s！" % sname, "size": 19, "color": col})
				"exec_cleave":
					add_fx("ring", pos, 0.55, {"r0": 18.0, "r1": 220.0, "color": Color("#ff3b28"), "vfx": "fx_blade_xuedao"})   # 血月清场：猩红月牙斩
					add_fx("ring", pos, 0.6, {"r0": 18.0, "r1": 220.0, "color": Color("#ff3b28", 0.8)})
					add_fx("text", pos + Vector2(0, -52), 1.1, {"text": "%s！" % sname, "size": 19, "color": col})
					for e in _query(pos, 220.0):
						if e.alive and not e.is_prop and not e.is_final:
							hit_enemy(e, lv30_atk * 1.55, ["近战", "范围"], (e.pos - pos).normalized() * 150.0, "ally_exec")


func _draw_yanmen() -> void:
	if not ym_on:
		return
	var tfont: Font = ThemeDB.fallback_font
	# 1. 千机仙子生门护阵 & 坦克友军嘲讽聚怪环
	if ym_array_t > 0.0:
		var pulse := 0.5 + 0.5 * sin(time * 5.0)
		draw_circle(ym_array_pos, 170.0, Color(0.32, 0.92, 0.72, 0.11 + 0.05 * pulse))
		draw_arc(ym_array_pos, 170.0, 0.0, TAU, 44, Color(0.42, 0.96, 0.78, 0.82), 3.0)
		draw_arc(ym_array_pos, 118.0, time * 1.4, time * 1.4 + TAU * 0.75, 28, Color(0.75, 1.0, 0.88, 0.55), 2.0)
	if ym_taunt_t > 0.0:
		var tp := 0.5 + 0.5 * sin(time * 8.0)
		draw_arc(ym_taunt_pos, 260.0 - 20.0 * tp, 0.0, TAU, 40, Color(1.0, 0.84, 0.32, 0.55), 2.4)

	# 2. 战场袭击预警与落地表现（箭雨 / 落石 / 滚木）
	for h in ym_hazards:
		var hd: Dictionary = h
		var kind := str(hd["kind"])
		var t := float(hd["t"])
		var warn := float(hd["warn"])
		var prog := clampf(t / maxf(0.05, warn), 0.0, 1.0)
		if kind == "arrow_rain" or kind == "boulder":
			var pos: Vector2 = hd["pos"]
			var r: float = float(hd["r"])
			if not bool(hd["fired"]):
				var warn_col := Color(1.0, 0.24, 0.22, 0.14 + 0.18 * prog)
				draw_circle(pos, r, warn_col)
				draw_arc(pos, r, 0.0, TAU, 36, Color(1.0, 0.3, 0.24, 0.92), 2.8)
				draw_circle(pos, r * prog, Color(1.0, 0.2, 0.18, 0.20))
				if kind == "boulder":
					# 高空坠石阴影
					var h_off := (1.0 - prog) * 260.0
					draw_circle(pos + Vector2(0.0, -h_off), 24.0 + 8.0 * prog, Color(0.24, 0.20, 0.18, 0.92))
					draw_arc(pos + Vector2(0.0, -h_off), 24.0 + 8.0 * prog, 0.0, TAU, 18, Color(1.0, 0.45, 0.2, 0.8), 2.2)
			else:
				var fa := clampf(float(hd["fx_t"]) / 0.5, 0.0, 1.0)
				if kind == "arrow_rain":
					for k in 9:
						var ap := pos + Vector2.from_angle(float(k) * 0.72 + 0.3) * (r * (0.2 + 0.65 * float((k * 3) % 5) / 4.0))
						draw_line(ap + Vector2(12.0, -48.0), ap, Color(0.95, 0.90, 0.82, 0.85 * fa), 2.4)
				else:
					draw_circle(pos, 32.0, Color(0.28, 0.24, 0.20, 0.85 * fa))
		elif kind == "rolling_log":
			var sp: Vector2 = hd["start"]
			var dr: Vector2 = hd["dir"]
			var ln: float = float(hd["len"])
			var hw: float = float(hd["hw"])
			var perp := Vector2(-dr.y, dr.x) * hw
			var ep := sp + dr * ln
			var quad := PackedVector2Array([sp - perp, ep - perp, ep + perp, sp + perp])
			if t < warn:
				draw_colored_polygon(quad, Color(1.0, 0.32, 0.18, 0.14 + 0.16 * prog))
				draw_line(sp - perp, ep - perp, Color(1.0, 0.4, 0.22, 0.88), 2.4)
				draw_line(sp + perp, ep + perp, Color(1.0, 0.4, 0.22, 0.88), 2.4)
				# 滚落方向箭头：沿滚木前进方向不断流动的红色 V 形，一眼看出该往哪侧横移
				var pn := perp.normalized()
				var gap := 84.0
				var n_ar := int(ln / gap)
				for ai in n_ar:
					var along := fmod(float(ai) * gap + t * 220.0, ln)
					var fade := sin(PI * along / ln)
					var cp := sp + dr * along
					var tip := cp + dr * 16.0
					var aw := hw * 0.55
					var acol := Color(1.0, 0.82, 0.55, 0.35 + 0.55 * fade)
					draw_line(tip, cp - dr * 8.0 + pn * aw, acol, 4.0)
					draw_line(tip, cp - dr * 8.0 - pn * aw, acol, 4.0)
			else:
				var frac := clampf((t - warn) / maxf(0.05, float(hd["roll_dur"])), 0.0, 1.0)
				var cur := sp + dr * (ln * frac)
				var lp := perp * 0.92
				draw_line(cur - lp, cur + lp, Color(0.45, 0.24, 0.12, 0.96), 24.0)
				draw_line(cur - lp, cur + lp, Color(1.0, 0.48, 0.16, 0.75), 10.0)

	# 3. 活跃友军单位（Lv.30 千机仙子 + 三派群侠）
	for a in ym_allies:
		var ad: Dictionary = a
		var pos: Vector2 = ad["pos"]
		if not _vis(pos, 120.0):
			continue
		var col: Color = ad["color"]
		var key := str(ad["key"])
		var anim_t := float(ad["anim_t"])
		# 脚下友军光环
		draw_circle(pos, 26.0, Color(col, 0.22))
		draw_arc(pos, 28.0, 0.0, TAU, 28, Color(col, 0.92), 2.6)
		Depth.upright(self, pos)
		var drew_sprite := false
		if key == "qianji" and enemy_art != null and enemy_art.has("th_boss"):
			var fi := int(anim_t * 6.0) % 4
			enemy_art.draw_frame(self, "th_boss", fi, pos + Vector2(0, 14.0), float(ad["facing"]) < 0.0, Color(1.0, 1.0, 1.0, 0.96), 0.0, 1.0, false, enemy_art.zoom_for_height("th_boss", 56.0 * Data.T("player_zoom") * 1.45))
			drew_sprite = true
		if not drew_sprite and key != "qianji":
			var asa := _ally_sprites(key)
			if asa != null:
				var pv: Vector2 = ad.get("prev_pos", pos)
				var moving := pos.distance_to(pv) > 0.4
				ad["prev_pos"] = pos
				Depth.shadow(self, pos + Vector2(0, 14), 30.0, 0.0)
				var bob := absf(sin(anim_t * 9.0)) * 2.0 if moving else 0.0
				drew_sprite = asa.draw(self, "walk" if moving else "idle", anim_t, pos + Vector2(0, 14.0 - bob), float(ad["facing"]) < 0.0, Color(1, 1, 1, 0.97), Data.T("player_zoom"))
		if not drew_sprite:
			# 友军英雄徽章绘制（简洁高辨识度，带门派光环）
			draw_circle(pos + Vector2(0.0, -34.0), 22.0, Color(0.09, 0.08, 0.07, 0.94))
			draw_arc(pos + Vector2(0.0, -34.0), 22.0, 0.0, TAU, 24, col, 2.8)
			var ch := str(ad["name"]).substr(0, 1)
			draw_string(tfont, pos + Vector2(-18.0, -25.0), ch, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 22, col)
		var lbl := "Lv.%d %s · %s" % [int(ad.get("level", 30)), str(ad["name"]), str(ad["tag"])]
		var ly := -88.0 if drew_sprite else -68.0
		draw_string_outline(tfont, pos + Vector2(-100.0, ly), lbl, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 13, 3, Color(0.04, 0.03, 0.02, 0.95))
		draw_string(tfont, pos + Vector2(-100.0, ly), lbl, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 13, col)
		Depth.flat(self)


