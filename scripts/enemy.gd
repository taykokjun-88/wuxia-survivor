class_name Enemy
extends RefCounted
## 轻量敌人数据（不使用 Node，便于同屏上千敌人）。

var uid := 0
var nav_t := 0.0            # 地图寻路：下次重新判断「被墙挡住」的倒计时
var nav_use := false        # 被墙挡住看不到主角：沿流场绕路
var type_id := ""
var pos := Vector2.ZERO
var hp := 1.0
var max_hp := 1.0
var speed := 60.0
var damage := 5.0
var radius := 12.0
var exp_value := 1
var color := Color.WHITE
var knock := Vector2.ZERO
var flash := 0.0
var melee_t := 0.0          # 近战出手动画剩余时间（接触伤害判定时置位，只用于画面）
var alive := true

# 状态
var stagger_t := 0.0        # 受击硬直：普通敌人被打中时短暂停住（0.05 秒；暴击 0.1 秒）
var stagger_last := -9.0   # 上一次触发硬直的时间（间隔内不再触发，避免被连续命中锁死）
var stun := 0.0          # 定身/击晕剩余时间
var slow_t := 0.0        # 减速剩余时间
var slow_mult := 1.0
var gate_t := 0.0           # 八卦阵：在门里时的效果剩余时间（0 = 不在阵里）
var gate_spd := 1.0
var gate_def := 1.0         # 受到的伤害倍率
var gate_dmg := 1.0         # 造成的伤害倍率
var is_prop := false       # 可破坏的场景物件（木箱 / 酒坛 / 火盆）：不动、不伤人，打碎掉东西
var chain := false       # 被"连锁"点穴：死亡时爆炸
var vuln := 0.0          # 破绽：受到的伤害额外 +vuln
var vuln_t := 0.0
var atk_down := 0.0       # 破绽附带：攻击力降低（万法皆破）
var atk_down_t := 0.0
var frenzy_atk := 1.0       # 连斩狂暴的攻击倍率（GameWorld 每帧写入）
var poison_dps := 0.0    # 中毒（蜿蜒曲锋剑）：每秒伤害，层数叠加
var poison_t := 0.0
var bleed_stacks := 0     # 撕裂（刀客）：层数 / 每秒伤害 / 剩余时间；每层降低目标防御
var bleed_dps := 0.0
var bleed_t := 0.0
var bleed_acc := 0.0
var burn_t := 0.0         # 烈焰焚林刀：被火海灼烧中（死亡时可爆炸）
var burn_burst := 0.0
var burn_dmg := 0.0
var poison_acc := 0.0
var poison_burst := 0.0  # >0：死亡时毒雾爆开的半径
var poison_burst_f := 1.0  # 毒雾伤害系数（不强化的毒雾弥漫只有 50%）
var weak_fx := 0.0       # 「破绽」提示的冷却（避免飘字刷屏）

# 江湖奇遇守坛（劫镖玄铁箱 / 龙脉聚气坛的守卫和小弟）
var qiyu_guard := false     # 守坛怪：拴在坛周围，不追出去，远处不会被挪走
var warded := false         # 「镇坛」护体：主角进奇遇圈之前，打不到、打不动
var home := Vector2.ZERO    # 坛中心
var post := Vector2.ZERO    # 没人来时站的位置
var cap_rate := 0.0         # >0：每秒最多掉这么多血（守卫头目用，保证正面打满几秒）
var cap_budget := 0.0       # 当前还能掉多少血（随时间回补）

# 精英 / Boss
var is_elite := false
var is_boss := false
var is_final := false
var is_reinf := false     # 雁门二阶段增援小 Boss：不计入击杀统计、不掉秘籍箱
var born := 0.0           # 出生时间（统计 Boss 击杀耗时）
var boss_name := ""
var guard := 0.0          # Boss 护体罡气：期间只受部分伤害；被打破后进入虚弱
var guard_max := 0.0
var weak_t := 0.0         # 罡气被破后的虚弱剩余时间（受伤加成）
var def_down := 0.0         # 防御削弱比例（无名枪法：−30%）
var def_down_t := 0.0
var guard_regen := 0.0    # 虚弱结束后，罡气重新凝聚的倒计时
var defense := 0.0          # 受到的伤害 ×(1 − 防御 ×(1 − 玩家无视防御比例))
var shield := 0.0           # 护盾：先于血量吃伤害（破防时 ×2）
var shield_max := 0.0
var phase2_def: Dictionary = {}
var phase2 := false
var invuln_t := 0.0
var cast_list: Array = []   # 多点技能（掌印 / 剑雨）的落点
var skills: Array = []      # Boss 技能列表（见 data.boss_skills）
var skills2: Array = []     # 血量低于 phase_hp 后追加的技能
var phase_hp := 0.0
var skill_idx := 0
var skill_gap := 2.5
var cast_id := ""           # 正在施放（含预警）的技能
var cast_t := 0.0
var cast_dur := 0.0
var cast_dir := Vector2.ZERO
var cast_pos := Vector2.ZERO
var cast_start := Vector2.ZERO
var cast_stage := 0
var rage_t := 0.0
var shield_t := 8.0
var summon_cd := 6.0
var mskill := ""            # 杂兵行为用的技能 id
var touch_slow := 0.0       # 碰到玩家时的减速时长
var behavior := ""          # 杂兵行为：archer 远程 / charger 冲锋
var art_key := ""
var tint := Color.WHITE
var boss_bolts := 14
var boss_state := "chase"   # chase | windup | charge
var boss_timer := 0.0
var bolt_timer := 2.0
var charge_dir := Vector2.ZERO


## 攻击力倍率（被破绽削弱时变小，连斩狂暴时变大）
func atk_mul() -> float:
	return (1.0 - atk_down if atk_down_t > 0.0 else 1.0) * frenzy_atk
