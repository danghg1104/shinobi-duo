extends Node
## Global data, fighter roster, arenas, and match state for Shinobi Duo.

enum GameMode { VS_AI, BOSS_RUSH, TRAINING, VS_LOCAL, AI_SPECTATOR, SURVIVAL, TOURNAMENT }

var mode: GameMode = GameMode.VS_AI
var p1_id: String = "arashi"
var p2_id: String = "kuro"
var p1_skin: int = 0 # 0 = Mặc định, 1 = Hắc Ám, 2 = Hoàng Kim
var p2_skin: int = 0
var arena_id: String = "valley"
var ai_difficulty: int = 1 # 0 = Dễ, 1 = Khó vừa, 2 = Siêu khó
var boss_stage: int = 0 # 0, 1, 2
var survival_streak: int = 0
var survival_hp_ratio: float = 1.0
var tourney_stage: int = 0 # 0=Tứ kết (8p) / Bán kết (4p), ...
var tourney_total_rounds: int = 3
var tourney_opponents: Array[String] = []
var tourney_other_a: String = ""
var tourney_other_b: String = ""
var tourney_other_winner: String = ""
var tourney_wins: int = 0
var last_tourney_champ: bool = false
const SAVE_PATH := "user://save.json"

var audio_muted: bool = false
var bgm_volume: float = 0.72
var sfx_volume: float = 0.85
var show_touch_pad: bool = false
var target_fps: int = 60

# Persistent player records
var wins: int = 0
var losses: int = 0
var boss_clears: int = 0
var boss_best_time: float = 0.0
var survival_best: int = 0
var total_parries: int = 0
var total_subs: int = 0
var total_breaks: int = 0
var best_combo: int = 0
var achievements: Dictionary = {}
var newly_unlocked_achievements: Array[String] = []
var boss_run_elapsed: float = 0.0
var last_boss_time: float = 0.0
var last_boss_is_record: bool = false
var last_survival_is_record: bool = false
var dummy_auto_block: bool = false
var dummy_auto_parry: bool = false
var show_hitboxes: bool = false
var use_skeleton_rig: bool = false

const ACHIEVEMENT_DEFS: Array[Dictionary] = [
	{"id": "first_win", "title": "Chiến Thắng Đầu Tiên", "desc": "Thắng 1 trận (Máy / Boss / Giải / Sinh Tồn)"},
	{"id": "parry_master", "title": "Bậc Thầy Phản Đòn", "desc": "Tổng cộng 5 lần Phản Đòn thành công"},
	{"id": "combo_king", "title": "Vua Liên Kích", "desc": "Đạt chuỗi Combo từ 8 hit trở lên"},
	{"id": "sub_ninja", "title": "Ảo Ảnh Thế Thân", "desc": "Tổng cộng 5 lần dùng Thế Thân thoát combo"},
	{"id": "boss_slayer", "title": "Sát Thủ Boss", "desc": "Phá đảo chế độ Vượt 3 Boss"},
	{"id": "tourney_champ", "title": "Nhà Vô Địch", "desc": "Vô địch Đấu Giải 8 Võ Sĩ"},
]

# Match telemetry for Result screen
var match_stats: Dictionary = {
	"duration": 0.0,
	"p1_dmg": 0.0, "p2_dmg": 0.0,
	"p1_max_combo": 0, "p2_max_combo": 0,
	"p1_parries": 0, "p2_parries": 0,
	"p1_subs": 0, "p2_subs": 0,
	"p1_breaks": 0, "p2_breaks": 0,
	"clashes": 0,
}

# Match result snapshot
var p1_rounds_won: int = 0
var p2_rounds_won: int = 0
var last_winner: int = 1 # 1 = P1, 2 = P2

const SKIN_DATA: Array[Dictionary] = [
	{"name": "Mặc định", "tint": Color(1.0, 1.0, 1.0), "ring": Color(0.22, 0.92, 0.98), "rim": Color(0, 0, 0, 0), "rim_str": 0.0},
	{"name": "Hắc Ám", "tint": Color(0.76, 0.68, 0.96), "ring": Color(0.76, 0.34, 1.0), "rim": Color(0.78, 0.28, 1.0), "rim_str": 0.88},
	{"name": "Hoàng Kim", "tint": Color(1.16, 1.04, 0.68), "ring": Color(1.0, 0.84, 0.22), "rim": Color(1.0, 0.86, 0.24), "rim_str": 0.92},
]

var _transition_layer: CanvasLayer
var _transition_rect: ColorRect
var _transitioning: bool = false

const FIGHTER_ORDER: Array[String] = [
	"arashi", "kuro", "takeshi", "enma",
	"rei", "kazan", "hinoko", "raiden",
	"kairo", "kenjin", "goken", "shiroi",
	"yamiro", "buzan", "hayan", "haruto",
	"hanlin", "tieulam", "tangvu", "kienton",
	"hoshi", "ruka", "seiro", "aurelia",
]

const FIGHTERS: Dictionary = {
	"arashi": {
		"code": "01",
		"name": "Arashi",
		"role": "Phân thân và áp sát",
		"ult_name": "Đại Phong Cầu",
		"accent": Color(0.98, 0.64, 0.14),
		"secondary": Color(0.18, 0.45, 0.92),
		"skin": Color(0.96, 0.80, 0.66),
		"hair": Color(0.98, 0.84, 0.22),
		"outfit": Color(0.95, 0.42, 0.08),
		"pants": Color(0.92, 0.38, 0.06),
		"accent_dark": Color(0.12, 0.18, 0.32),
		"max_hp": 100.0,
		"speed": 340.0,
		"jump_vel": -670.0,
		"portrait": "res://assets/portraits/arashi.png",
		"cutin": "res://assets/portraits/arashi.png",
		"sprite": "res://assets/sprites/arashi.png",
		"skills": [
			{"key": "Q", "name": "Lướt Phong", "cd": 2.2, "color": Color(0.32, 0.86, 1.0), "type": "dash"},
			{"key": "Z", "name": "Đa Trọng Phân Thân", "cd": 4.4, "color": Color(1.0, 0.72, 0.24), "type": "arashi_clones", "cost": 20.0, "dmg": 8.0},
			{"key": "X", "name": "Xoáy Rasengan", "cd": 6.6, "color": Color(0.24, 0.74, 1.0), "type": "arashi_rasengan", "cost": 28.0, "dmg": 12.0},
			{"key": "C", "name": "Cửu Vĩ Xích Bào", "cd": 8.4, "color": Color(1.0, 0.36, 0.14), "type": "arashi_kyuubi", "cost": 34.0, "dmg": 12.0},
			{"key": "R", "name": "Đại Ngọc Loa Toàn Thủ Lý Kiếm", "cd": 0.0, "color": Color(1.0, 0.86, 0.22), "type": "arashi_big_shuriken", "dmg": 24.0},
		],
	},
	"kuro": {
		"code": "02",
		"name": "Kuro",
		"role": "Truy kích và dồn sát thương",
		"ult_name": "Lôi Nhãn",
		"accent": Color(0.28, 0.74, 0.98),
		"secondary": Color(0.14, 0.22, 0.44),
		"skin": Color(0.95, 0.82, 0.72),
		"hair": Color(0.10, 0.13, 0.24),
		"outfit": Color(0.16, 0.26, 0.56),
		"pants": Color(0.86, 0.89, 0.94),
		"accent_dark": Color(0.45, 0.18, 0.56),
		"max_hp": 100.0,
		"speed": 370.0,
		"jump_vel": -690.0,
		"portrait": "res://assets/portraits/kuro.png",
		"cutin": "res://assets/portraits/kuro.png",
		"sprite": "res://assets/sprites/kuro.png",
		"skills": [
			{"key": "Q", "name": "Lướt Lôi", "cd": 2.0, "color": Color(0.28, 0.82, 1.0), "type": "dash"},
			{"key": "Z", "name": "Thiên Điểu Lưu", "cd": 4.2, "color": Color(0.24, 0.84, 1.0), "type": "kuro_chidori_stream", "cost": 19.0, "dmg": 8.0},
			{"key": "X", "name": "Hắc Viêm: Thiên Chiếu", "cd": 7.2, "color": Color(0.88, 0.16, 0.36), "type": "kuro_amaterasu", "cost": 28.0, "dmg": 10.0},
			{"key": "C", "name": "Thiên Thủ Lực", "cd": 8.2, "color": Color(0.76, 0.34, 1.0), "type": "kuro_rinne_swap", "cost": 32.0, "dmg": 11.0},
			{"key": "R", "name": "Kỳ Lân: Lôi Thú", "cd": 0.0, "color": Color(0.32, 0.78, 1.0), "type": "kuro_kirin", "dmg": 25.0},
		],
	},
	"takeshi": {
		"code": "03",
		"name": "Takeshi",
		"role": "Trói chân và hút năng lượng",
		"ult_name": "Thiên Thủ Mộc",
		"accent": Color(0.46, 0.84, 0.32),
		"secondary": Color(0.56, 0.16, 0.16),
		"skin": Color(0.94, 0.78, 0.64),
		"hair": Color(0.14, 0.12, 0.12),
		"outfit": Color(0.62, 0.16, 0.18),
		"pants": Color(0.18, 0.20, 0.24),
		"accent_dark": Color(0.26, 0.46, 0.18),
		"max_hp": 115.0,
		"speed": 310.0,
		"jump_vel": -650.0,
		"portrait": "res://assets/portraits/takeshi.png",
		"cutin": "res://assets/portraits/takeshi.png",
		"sprite": "res://assets/sprites/takeshi.png",
		"skills": [
			{"key": "Q", "name": "Lướt Mộc", "cd": 2.4, "color": Color(0.46, 0.84, 0.32), "type": "dash"},
			{"key": "Z", "name": "Hoa Thụ Giới Hàng Lâm", "cd": 4.4, "color": Color(0.42, 0.84, 0.32), "type": "takeshi_root_wave", "cost": 20.0, "dmg": 8.0},
			{"key": "X", "name": "Mộc Long Thuật", "cd": 7.0, "color": Color(0.76, 0.54, 0.22), "type": "takeshi_wood_dragon", "cost": 28.0, "dmg": 11.0},
			{"key": "C", "name": "Bảng La Sinh Môn", "cd": 8.7, "color": Color(0.92, 0.28, 0.22), "type": "takeshi_rashomon", "cost": 32.0, "dmg": 12.0},
			{"key": "R", "name": "Chân Số Thiên Thủ", "cd": 0.0, "color": Color(0.95, 0.78, 0.24), "type": "takeshi_senju", "dmg": 24.0},
		],
	},
	"enma": {
		"code": "04",
		"name": "Enma",
		"role": "Hỏa độn và phản đòn",
		"ult_name": "Hắc Giáp Thần",
		"accent": Color(0.68, 0.38, 0.92),
		"secondary": Color(0.72, 0.14, 0.22),
		"skin": Color(0.92, 0.78, 0.72),
		"hair": Color(0.08, 0.08, 0.12),
		"outfit": Color(0.58, 0.12, 0.18),
		"pants": Color(0.14, 0.12, 0.18),
		"accent_dark": Color(0.28, 0.16, 0.44),
		"max_hp": 110.0,
		"speed": 325.0,
		"jump_vel": -665.0,
		"portrait": "res://assets/portraits/enma.png",
		"cutin": "res://assets/portraits/enma.png",
		"sprite": "res://assets/sprites/enma.png",
		"skills": [
			{"key": "Q", "name": "Lướt Hỏa", "cd": 2.2, "color": Color(1.0, 0.42, 0.14), "type": "dash"},
			{"key": "Z", "name": "Hào Hỏa Diệt Khước", "cd": 4.8, "color": Color(1.0, 0.42, 0.14), "type": "enma_fire_wall", "cost": 20.0, "dmg": 9.0},
			{"key": "X", "name": "Vũ Điệp Phản Kích", "cd": 6.8, "color": Color(0.78, 0.34, 1.0), "type": "enma_gunbai_counter", "cost": 28.0, "dmg": 12.0},
			{"key": "C", "name": "Thiên Ngại Chấn Tinh", "cd": 9.4, "color": Color(1.0, 0.38, 0.14), "type": "enma_meteor", "cost": 38.0, "dmg": 14.0},
			{"key": "R", "name": "Hoàn Thể Tu Tá Năng Hồ", "cd": 0.0, "color": Color(0.72, 0.34, 1.0), "type": "enma_susanoo_wave", "dmg": 26.0},
		],
	},
	"rei": {
		"code": "05",
		"name": "Rei",
		"role": "Hư không và phản đòn",
		"ult_name": "Hư Thức: Tử",
		"accent": Color(0.68, 0.36, 1.0),
		"secondary": Color(0.18, 0.78, 1.0),
		"skin": Color(0.96, 0.88, 0.82),
		"hair": Color(0.95, 0.96, 1.0),
		"outfit": Color(0.10, 0.11, 0.18),
		"pants": Color(0.08, 0.09, 0.14),
		"accent_dark": Color(0.28, 0.14, 0.48),
		"max_hp": 100.0,
		"speed": 345.0,
		"jump_vel": -680.0,
		"portrait": "res://assets/portraits/rei.png",
		"cutin": "res://assets/portraits/rei.png",
		"sprite": "res://assets/sprites/rei_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Vô Hạn", "cd": 2.1, "color": Color(0.46, 0.82, 1.0), "type": "dash"},
			{"key": "Z", "name": "Thuật Thức: Thương", "cd": 4.8, "color": Color(0.20, 0.78, 1.0), "type": "rei_blue_pull", "cost": 19.0, "dmg": 8.0},
			{"key": "X", "name": "Thuật Thức: Hách", "cd": 6.6, "color": Color(1.0, 0.28, 0.32), "type": "rei_red_repulse", "cost": 28.0, "dmg": 12.0},
			{"key": "C", "name": "Vô Hạ Hạn", "cd": 9.0, "color": Color(0.46, 0.84, 1.0), "type": "rei_infinity", "cost": 32.0, "dmg": 9.0},
			{"key": "R", "name": "Hư Thức: Tử", "cd": 0.0, "color": Color(0.78, 0.24, 1.0), "type": "rei_purple_beam", "dmg": 25.0},
		],
	},
	"kazan": {
		"code": "06",
		"name": "Kazan",
		"role": "Áp sát hung bạo",
		"ult_name": "Phục Ma Ngự Trù",
		"accent": Color(0.96, 0.24, 0.28),
		"secondary": Color(0.18, 0.06, 0.10),
		"skin": Color(0.95, 0.82, 0.72),
		"hair": Color(0.95, 0.56, 0.60),
		"outfit": Color(0.92, 0.90, 0.88),
		"pants": Color(0.14, 0.14, 0.18),
		"accent_dark": Color(0.42, 0.08, 0.12),
		"max_hp": 110.0,
		"speed": 355.0,
		"jump_vel": -675.0,
		"portrait": "res://assets/portraits/kazan.png",
		"cutin": "res://assets/portraits/kazan.png",
		"sprite": "res://assets/sprites/kazan_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Huyết Trảm", "cd": 2.1, "color": Color(0.98, 0.28, 0.30), "type": "dash"},
			{"key": "Z", "name": "Giải: Tứ Trọng Trảm", "cd": 4.2, "color": Color(0.96, 0.22, 0.28), "type": "kazan_dismantle_fan", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Bát: Đoạt Mệnh", "cd": 6.8, "color": Color(1.0, 0.34, 0.22), "type": "kazan_cleave_grab", "cost": 28.0, "dmg": 12.0},
			{"key": "C", "name": "Khai: Táo (Hỏa Tiễn)", "cd": 8.6, "color": Color(1.0, 0.48, 0.14), "type": "kazan_fuga_bow", "cost": 36.0, "dmg": 15.0},
			{"key": "R", "name": "Phục Ma Ngự Trù", "cd": 0.0, "color": Color(0.98, 0.18, 0.26), "type": "kazan_shrine_domain", "dmg": 26.0},
		],
	},
	"hinoko": {
		"code": "07",
		"name": "Hinoko",
		"role": "Thủy hỏa cân bằng",
		"ult_name": "Hỏa Thần: Viêm Vũ",
		"accent": Color(1.0, 0.46, 0.16),
		"secondary": Color(0.18, 0.78, 0.86),
		"skin": Color(0.96, 0.82, 0.70),
		"hair": Color(0.28, 0.10, 0.12),
		"outfit": Color(0.12, 0.56, 0.44),
		"pants": Color(0.14, 0.12, 0.14),
		"accent_dark": Color(0.10, 0.26, 0.22),
		"max_hp": 105.0,
		"speed": 345.0,
		"jump_vel": -675.0,
		"portrait": "res://assets/portraits/hinoko.png",
		"cutin": "res://assets/portraits/hinoko.png",
		"sprite": "res://assets/sprites/hinoko_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Thủy", "cd": 2.2, "color": Color(0.24, 0.86, 1.0), "type": "dash"},
			{"key": "Z", "name": "Thủy Xa", "cd": 4.2, "color": Color(0.22, 0.84, 0.96), "type": "hinoko_water_wheel", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Sinh Sinh Lưu Chuyển", "cd": 6.6, "color": Color(0.22, 0.86, 1.0), "type": "hinoko_water_dragon", "cost": 27.0, "dmg": 11.0},
			{"key": "C", "name": "Bích La Chi Thiên", "cd": 8.0, "color": Color(1.0, 0.56, 0.16), "type": "hinoko_clear_blue", "cost": 33.0, "dmg": 13.0},
			{"key": "R", "name": "Nhật Vựng Chi Long", "cd": 0.0, "color": Color(1.0, 0.58, 0.16), "type": "hinoko_sun_dragon", "dmg": 24.0},
		],
	},
	"raiden": {
		"code": "08",
		"name": "Raiden",
		"role": "Thần tốc lôi trảm",
		"ult_name": "Hỏa Lôi Thần",
		"accent": Color(1.0, 0.82, 0.18),
		"secondary": Color(0.28, 0.86, 1.0),
		"skin": Color(0.96, 0.84, 0.72),
		"hair": Color(0.98, 0.78, 0.18),
		"outfit": Color(0.98, 0.68, 0.16),
		"pants": Color(0.14, 0.14, 0.18),
		"accent_dark": Color(0.56, 0.34, 0.08),
		"max_hp": 95.0,
		"speed": 385.0,
		"jump_vel": -700.0,
		"portrait": "res://assets/portraits/raiden.png",
		"cutin": "res://assets/portraits/raiden.png",
		"sprite": "res://assets/sprites/raiden_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Lôi", "cd": 1.9, "color": Color(1.0, 0.90, 0.24), "type": "dash"},
			{"key": "Z", "name": "Nhất Thiểm", "cd": 4.2, "color": Color(1.0, 0.88, 0.24), "type": "raiden_flash", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Lục Liên", "cd": 6.8, "color": Color(1.0, 0.74, 0.16), "type": "raiden_sixfold", "cost": 28.0, "dmg": 12.0},
			{"key": "C", "name": "Bát Liên", "cd": 8.4, "color": Color(0.42, 0.90, 1.0), "type": "raiden_eightfold", "cost": 34.0, "dmg": 14.0},
			{"key": "R", "name": "Hỏa Lôi Thần", "cd": 0.0, "color": Color(1.0, 0.86, 0.20), "type": "raiden_thunder_god", "dmg": 25.0},
		],
	},
	"kairo": {
		"code": "09",
		"name": "Kairo",
		"role": "Cao su biến hóa",
		"ult_name": "Viên Thần Quyền",
		"accent": Color(1.0, 0.88, 0.34),
		"secondary": Color(0.72, 0.38, 0.96),
		"skin": Color(0.96, 0.80, 0.66),
		"hair": Color(0.96, 0.96, 1.0),
		"outfit": Color(0.94, 0.94, 0.98),
		"pants": Color(0.92, 0.92, 0.96),
		"accent_dark": Color(0.46, 0.22, 0.62),
		"max_hp": 112.0,
		"speed": 345.0,
		"jump_vel": -690.0,
		"portrait": "res://assets/portraits/kairo.png",
		"cutin": "res://assets/portraits/kairo.png",
		"sprite": "res://assets/sprites/kairo_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Vân", "cd": 2.0, "color": Color(0.96, 0.96, 1.0), "type": "dash"},
			{"key": "Z", "name": "Bạch Súng (Pistol)", "cd": 4.0, "color": Color(1.0, 0.92, 0.48), "type": "kairo_stretch_pistol", "cost": 17.0, "dmg": 8.0},
			{"key": "X", "name": "Bạch Loạn Đả (Gatling)", "cd": 6.6, "color": Color(0.96, 0.84, 0.32), "type": "kairo_gatling", "cost": 28.0, "dmg": 12.0},
			{"key": "C", "name": "Bạch Tiên (Whip)", "cd": 8.0, "color": Color(1.0, 0.86, 0.26), "type": "kairo_whip_slam", "cost": 33.0, "dmg": 13.0},
			{"key": "R", "name": "Viên Thần Quyền", "cd": 0.0, "color": Color(1.0, 0.90, 0.36), "type": "kairo_bajrang_slam", "dmg": 25.0},
		],
	},
	"kenjin": {
		"code": "10",
		"name": "Kenjin",
		"role": "Tam kiếm phá thủ",
		"ult_name": "A Tu La: Vong Giả",
		"accent": Color(0.28, 0.90, 0.52),
		"secondary": Color(0.58, 0.18, 0.52),
		"skin": Color(0.95, 0.80, 0.68),
		"hair": Color(0.26, 0.72, 0.38),
		"outfit": Color(0.14, 0.42, 0.28),
		"pants": Color(0.12, 0.14, 0.16),
		"accent_dark": Color(0.52, 0.12, 0.18),
		"max_hp": 110.0,
		"speed": 330.0,
		"jump_vel": -665.0,
		"portrait": "res://assets/portraits/kenjin.png",
		"cutin": "res://assets/portraits/kenjin.png",
		"sprite": "res://assets/sprites/kenjin_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Phong", "cd": 2.2, "color": Color(0.32, 0.96, 0.58), "type": "dash"},
			{"key": "Z", "name": "Quỷ Trảm (Oni Giri)", "cd": 4.2, "color": Color(0.32, 0.94, 0.56), "type": "kenjin_onigiri", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Sư Tử Ca (Iaijutsu)", "cd": 6.7, "color": Color(0.96, 0.24, 0.34), "type": "kenjin_iaijutsu", "cost": 28.0, "dmg": 12.0},
			{"key": "C", "name": "Đại Long Quyển", "cd": 8.2, "color": Color(0.18, 0.96, 0.64), "type": "kenjin_tatsumaki", "cost": 34.0, "dmg": 13.0},
			{"key": "R", "name": "A Tu La: Vong Giả", "cd": 0.0, "color": Color(0.76, 0.32, 0.98), "type": "kenjin_asura_nine", "dmg": 26.0},
		],
	},
	"goken": {
		"code": "11",
		"name": "Goken",
		"role": "Cực ý phản kích",
		"ult_name": "Thần Quyền Cực Ý",
		"accent": Color(0.58, 0.90, 1.0),
		"secondary": Color(0.95, 0.97, 1.0),
		"skin": Color(0.95, 0.78, 0.64),
		"hair": Color(0.92, 0.95, 1.0),
		"outfit": Color(0.96, 0.46, 0.12),
		"pants": Color(0.92, 0.40, 0.10),
		"accent_dark": Color(0.14, 0.28, 0.56),
		"max_hp": 108.0,
		"speed": 365.0,
		"jump_vel": -695.0,
		"portrait": "res://assets/portraits/goken.png",
		"cutin": "res://assets/portraits/goken.png",
		"sprite": "res://assets/sprites/goken_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Cực Ý", "cd": 1.9, "color": Color(0.86, 0.96, 1.0), "type": "dash"},
			{"key": "Z", "name": "Liên Hoàn Khí Đạn", "cd": 3.9, "color": Color(0.36, 0.86, 1.0), "type": "goken_ki_barrage", "cost": 17.0, "dmg": 8.0},
			{"key": "X", "name": "Thuấn Gian Di Động", "cd": 6.4, "color": Color(0.84, 0.94, 1.0), "type": "goken_instant_gut", "cost": 26.0, "dmg": 11.0},
			{"key": "C", "name": "Kamehameha", "cd": 8.6, "color": Color(0.28, 0.74, 1.0), "type": "goken_kamehameha", "cost": 36.0, "dmg": 15.0},
			{"key": "R", "name": "Thần Quyền Cực Ý", "cd": 0.0, "color": Color(0.88, 0.96, 1.0), "type": "goken_ui_rush", "dmg": 25.0},
		],
	},
	"shiroi": {
		"code": "12",
		"name": "Shiroi",
		"role": "Nguyệt trảm tầm trung",
		"ult_name": "Vô Nguyệt",
		"accent": Color(0.96, 0.24, 0.30),
		"secondary": Color(0.14, 0.14, 0.22),
		"skin": Color(0.96, 0.82, 0.70),
		"hair": Color(0.98, 0.50, 0.14),
		"outfit": Color(0.10, 0.10, 0.14),
		"pants": Color(0.08, 0.08, 0.12),
		"accent_dark": Color(0.62, 0.10, 0.16),
		"max_hp": 105.0,
		"speed": 350.0,
		"jump_vel": -680.0,
		"portrait": "res://assets/portraits/shiroi.png",
		"cutin": "res://assets/portraits/shiroi.png",
		"sprite": "res://assets/sprites/shiroi_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Thuấn Bộ", "cd": 2.0, "color": Color(0.96, 0.24, 0.30), "type": "dash"},
			{"key": "Z", "name": "Nguyệt Nha Thiên Xung", "cd": 4.0, "color": Color(0.32, 0.76, 1.0), "type": "shiroi_getsuga_wave", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Thuấn Bộ: Hắc Trảm", "cd": 6.6, "color": Color(0.96, 0.26, 0.32), "type": "shiroi_flash_cross", "cost": 27.0, "dmg": 11.0},
			{"key": "C", "name": "Hắc Nguyệt Nha", "cd": 8.2, "color": Color(0.90, 0.16, 0.24), "type": "shiroi_black_getsuga", "cost": 34.0, "dmg": 14.0},
			{"key": "R", "name": "Chung Yên: Vô Nguyệt", "cd": 0.0, "color": Color(0.98, 0.20, 0.28), "type": "shiroi_mugetsu", "dmg": 26.0},
		],
	},
	"yamiro": {
		"code": "13",
		"name": "Yamiro",
		"role": "Sát thủ / Khống chế",
		"ult_name": "Quân Vương Bóng Tối",
		"accent": Color(0.58, 0.30, 1.0),
		"secondary": Color(0.14, 0.36, 0.88),
		"skin": Color(0.94, 0.82, 0.74),
		"hair": Color(0.08, 0.09, 0.14),
		"outfit": Color(0.09, 0.10, 0.18),
		"pants": Color(0.07, 0.08, 0.13),
		"accent_dark": Color(0.28, 0.12, 0.52),
		"max_hp": 100.0,
		"speed": 365.0,
		"jump_vel": -690.0,
		"portrait": "res://assets/portraits/yamiro.png",
		"cutin": "res://assets/portraits/yamiro.png",
		"sprite": "res://assets/sprites/yamiro_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Ảnh Bộ", "cd": 1.9, "color": Color(0.58, 0.30, 1.0), "type": "dash"},
			{"key": "Z", "name": "Ảnh Tiễn Tím", "cd": 4.0, "color": Color(0.62, 0.34, 1.0), "type": "yamiro_shadow_bolt", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Ảnh Bộ Áp Sát", "cd": 6.4, "color": Color(0.32, 0.52, 1.0), "type": "yamiro_shadow_step", "cost": 26.0, "dmg": 11.0},
			{"key": "C", "name": "Hắc Ảnh Liên", "cd": 8.0, "color": Color(0.52, 0.24, 0.96), "type": "yamiro_shadow_flurry", "cost": 32.0, "dmg": 13.0},
			{"key": "R", "name": "Quân Vương Bóng Tối", "cd": 0.0, "color": Color(0.68, 0.32, 1.0), "type": "yamiro_monarch", "dmg": 26.0},
		],
	},
	"buzan": {
		"code": "14",
		"name": "Buzan",
		"role": "Đấu sĩ cuồng nộ",
		"ult_name": "Cuồng Cưa Huyết Nộ",
		"accent": Color(0.96, 0.24, 0.20),
		"secondary": Color(1.0, 0.56, 0.14),
		"skin": Color(0.94, 0.78, 0.66),
		"hair": Color(0.95, 0.76, 0.28),
		"outfit": Color(0.90, 0.88, 0.86),
		"pants": Color(0.12, 0.12, 0.16),
		"accent_dark": Color(0.48, 0.10, 0.10),
		"max_hp": 115.0,
		"speed": 335.0,
		"jump_vel": -665.0,
		"portrait": "res://assets/portraits/buzan.png",
		"cutin": "res://assets/portraits/buzan.png",
		"sprite": "res://assets/sprites/buzan_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Huyết Cưa", "cd": 2.2, "color": Color(0.98, 0.26, 0.22), "type": "dash"},
			{"key": "Z", "name": "Lao Xích Cưa", "cd": 4.2, "color": Color(0.98, 0.36, 0.18), "type": "buzan_chain_pull", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Xé Gió Liên", "cd": 6.6, "color": Color(1.0, 0.22, 0.24), "type": "buzan_rip_rush", "cost": 28.0, "dmg": 12.0},
			{"key": "C", "name": "Cưa Xoáy Phá", "cd": 8.2, "color": Color(1.0, 0.48, 0.16), "type": "buzan_spin_saw", "cost": 34.0, "dmg": 14.0},
			{"key": "R", "name": "Cuồng Cưa Huyết Nộ", "cd": 0.0, "color": Color(0.98, 0.18, 0.20), "type": "buzan_blood_frenzy", "dmg": 26.0},
		],
	},
	"hayan": {
		"code": "15",
		"name": "Hayan",
		"role": "Trên không / Tốc độ",
		"ult_name": "Vũ Điệu Cánh Tự Do",
		"accent": Color(0.28, 0.88, 0.72),
		"secondary": Color(0.86, 0.94, 0.96),
		"skin": Color(0.95, 0.82, 0.72),
		"hair": Color(0.10, 0.11, 0.14),
		"outfit": Color(0.18, 0.44, 0.30),
		"pants": Color(0.88, 0.88, 0.86),
		"accent_dark": Color(0.32, 0.22, 0.16),
		"max_hp": 95.0,
		"speed": 380.0,
		"jump_vel": -715.0,
		"portrait": "res://assets/portraits/hayan.png",
		"cutin": "res://assets/portraits/hayan.png",
		"sprite": "res://assets/sprites/hayan_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Cơ Động", "cd": 1.8, "color": Color(0.42, 0.96, 0.82), "type": "dash"},
			{"key": "Z", "name": "Bắn Dây Kéo", "cd": 3.9, "color": Color(0.76, 0.92, 0.96), "type": "hayan_wire_pull", "cost": 17.0, "dmg": 8.0},
			{"key": "X", "name": "Lốc Xoáy Đao", "cd": 6.4, "color": Color(0.28, 0.92, 0.74), "type": "hayan_spin_blade", "cost": 26.0, "dmg": 11.0},
			{"key": "C", "name": "Trảm Gáy Không", "cd": 7.9, "color": Color(0.88, 0.98, 1.0), "type": "hayan_nape_dive", "cost": 32.0, "dmg": 13.0},
			{"key": "R", "name": "Vũ Điệu Cánh Tự Do", "cd": 0.0, "color": Color(0.34, 0.96, 0.78), "type": "hayan_wings_dance", "dmg": 25.0},
		],
	},
	"haruto": {
		"code": "16",
		"name": "Haruto",
		"role": "Cân bằng bứt tốc",
		"ult_name": "Liên Đả 100%",
		"accent": Color(0.18, 0.92, 0.62),
		"secondary": Color(0.96, 0.24, 0.28),
		"skin": Color(0.96, 0.82, 0.70),
		"hair": Color(0.12, 0.36, 0.24),
		"outfit": Color(0.10, 0.42, 0.38),
		"pants": Color(0.08, 0.34, 0.30),
		"accent_dark": Color(0.68, 0.16, 0.20),
		"max_hp": 105.0,
		"speed": 355.0,
		"jump_vel": -690.0,
		"portrait": "res://assets/portraits/haruto.png",
		"cutin": "res://assets/portraits/haruto.png",
		"sprite": "res://assets/sprites/haruto_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Toàn Lực", "cd": 2.0, "color": Color(0.22, 0.96, 0.68), "type": "dash"},
			{"key": "Z", "name": "Súng Gió", "cd": 4.0, "color": Color(0.38, 0.96, 0.78), "type": "haruto_air_force", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Hắc Tiên Trói", "cd": 6.5, "color": Color(0.16, 0.78, 0.56), "type": "haruto_blackwhip", "cost": 27.0, "dmg": 11.0},
			{"key": "C", "name": "Đá Bão Tốc", "cd": 8.0, "color": Color(0.98, 0.32, 0.28), "type": "haruto_shoot_style", "cost": 32.0, "dmg": 13.0},
			{"key": "R", "name": "Liên Đả 100%", "cd": 0.0, "color": Color(0.24, 1.0, 0.72), "type": "haruto_full_100", "dmg": 26.0},
		],
	},
	"hanlin": {
		"code": "17",
		"name": "Hanlin",
		"role": "Đánh xa / Phi kiếm",
		"ult_name": "Phong Vân Kiếm Trận",
		"accent": Color(0.22, 0.92, 0.68),
		"secondary": Color(1.0, 0.86, 0.28),
		"skin": Color(0.96, 0.84, 0.74),
		"hair": Color(0.10, 0.12, 0.18),
		"outfit": Color(0.16, 0.58, 0.54),
		"pants": Color(0.90, 0.94, 0.94),
		"accent_dark": Color(0.10, 0.32, 0.30),
		"max_hp": 100.0,
		"speed": 340.0,
		"jump_vel": -675.0,
		"portrait": "res://assets/portraits/hanlin.png",
		"cutin": "res://assets/portraits/hanlin.png",
		"sprite": "res://assets/sprites/hanlin_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Ngự Kiếm", "cd": 2.1, "color": Color(0.28, 0.94, 0.70), "type": "dash"},
			{"key": "Z", "name": "Thanh Trúc Kiếm", "cd": 4.0, "color": Color(0.24, 0.96, 0.66), "type": "hanlin_bamboo_sword", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Trận Kiếm Vây", "cd": 6.6, "color": Color(0.32, 0.92, 0.76), "type": "hanlin_sword_cage", "cost": 27.0, "dmg": 11.0},
			{"key": "C", "name": "Lôi Trúc Tán", "cd": 8.2, "color": Color(1.0, 0.86, 0.26), "type": "hanlin_thunder_rain", "cost": 34.0, "dmg": 14.0},
			{"key": "R", "name": "Phong Vân Kiếm Trận", "cd": 0.0, "color": Color(0.34, 1.0, 0.74), "type": "hanlin_sword_formation", "dmg": 26.0},
		],
	},
	"tieulam": {
		"code": "18",
		"name": "TieuLam",
		"role": "Khống chế / Trói",
		"ult_name": "Tiên Nghịch Thiên Lôi",
		"accent": Color(0.92, 0.20, 0.30),
		"secondary": Color(0.86, 0.90, 0.98),
		"skin": Color(0.95, 0.84, 0.78),
		"hair": Color(0.92, 0.94, 0.98),
		"outfit": Color(0.18, 0.10, 0.16),
		"pants": Color(0.10, 0.08, 0.12),
		"accent_dark": Color(0.54, 0.10, 0.18),
		"max_hp": 105.0,
		"speed": 335.0,
		"jump_vel": -675.0,
		"portrait": "res://assets/portraits/tieulam.png",
		"cutin": "res://assets/portraits/tieulam.png",
		"sprite": "res://assets/sprites/tieulam_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Lôi Độn", "cd": 2.1, "color": Color(0.94, 0.26, 0.34), "type": "dash"},
			{"key": "Z", "name": "Cấm Chế Ấn", "cd": 4.2, "color": Color(0.88, 0.24, 0.42), "type": "tieulam_seal_bind", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Huyết Lôi Thiểm", "cd": 6.6, "color": Color(1.0, 0.24, 0.30), "type": "tieulam_blood_bolt", "cost": 28.0, "dmg": 12.0},
			{"key": "C", "name": "Sát Lục Kiếm Ý", "cd": 8.3, "color": Color(0.92, 0.92, 1.0), "type": "tieulam_slaughter_slash", "cost": 34.0, "dmg": 14.0},
			{"key": "R", "name": "Tiên Nghịch Thiên Lôi", "cd": 0.0, "color": Color(0.98, 0.22, 0.32), "type": "tieulam_heaven_thunder", "dmg": 26.0},
		],
	},
	"tangvu": {
		"code": "19",
		"name": "TangVu",
		"role": "Đặt bẫy / Đa dụng",
		"ult_name": "Bách Vạn Hồn Kỹ",
		"accent": Color(0.24, 0.62, 1.0),
		"secondary": Color(1.0, 0.80, 0.24),
		"skin": Color(0.95, 0.82, 0.72),
		"hair": Color(0.14, 0.32, 0.82),
		"outfit": Color(0.16, 0.34, 0.72),
		"pants": Color(0.12, 0.16, 0.28),
		"accent_dark": Color(0.10, 0.20, 0.44),
		"max_hp": 108.0,
		"speed": 340.0,
		"jump_vel": -675.0,
		"portrait": "res://assets/portraits/tangvu.png",
		"cutin": "res://assets/portraits/tangvu.png",
		"sprite": "res://assets/sprites/tangvu_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Quỷ Ảnh", "cd": 2.0, "color": Color(0.28, 0.72, 1.0), "type": "dash"},
			{"key": "Z", "name": "Ám Khí Phi Đao", "cd": 3.9, "color": Color(0.76, 0.88, 1.0), "type": "tangvu_hidden_dagger", "cost": 17.0, "dmg": 8.0},
			{"key": "X", "name": "Lam Ngân Trói", "cd": 6.6, "color": Color(0.22, 0.78, 0.96), "type": "tangvu_bluesilver_bind", "cost": 27.0, "dmg": 11.0},
			{"key": "C", "name": "Hạo Thiên Chùy", "cd": 8.3, "color": Color(0.96, 0.76, 0.24), "type": "tangvu_hammer_slam", "cost": 34.0, "dmg": 14.0},
			{"key": "R", "name": "Bách Vạn Hồn Kỹ", "cd": 0.0, "color": Color(1.0, 0.82, 0.22), "type": "tangvu_soul_rings", "dmg": 26.0},
		],
	},
	"kienton": {
		"code": "20",
		"name": "KienTon",
		"role": "Kiếm tầm xa / Phản",
		"ult_name": "Vạn Kiếm Quy Tông",
		"accent": Color(1.0, 0.84, 0.22),
		"secondary": Color(0.96, 0.96, 1.0),
		"skin": Color(0.96, 0.84, 0.74),
		"hair": Color(0.94, 0.92, 0.82),
		"outfit": Color(0.96, 0.94, 0.88),
		"pants": Color(0.88, 0.80, 0.56),
		"accent_dark": Color(0.62, 0.44, 0.12),
		"max_hp": 112.0,
		"speed": 335.0,
		"jump_vel": -675.0,
		"portrait": "res://assets/portraits/kienton.png",
		"cutin": "res://assets/portraits/kienton.png",
		"sprite": "res://assets/sprites/kienton_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Kim Quang", "cd": 2.1, "color": Color(1.0, 0.88, 0.32), "type": "dash"},
			{"key": "Z", "name": "Kiếm Khí Kim", "cd": 4.0, "color": Color(1.0, 0.84, 0.24), "type": "kienton_gold_wave", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Kim Thuẫn Phản", "cd": 6.6, "color": Color(1.0, 0.94, 0.54), "type": "kienton_gold_shield", "cost": 26.0, "dmg": 11.0},
			{"key": "C", "name": "Thiên Kiếm Giáng", "cd": 8.3, "color": Color(1.0, 0.78, 0.18), "type": "kienton_sky_swords", "cost": 34.0, "dmg": 14.0},
			{"key": "R", "name": "Vạn Kiếm Quy Tông", "cd": 0.0, "color": Color(1.0, 0.88, 0.28), "type": "kienton_myriad_swords", "dmg": 26.0},
		],
	},
	"hoshi": {
		"code": "21",
		"name": "Hoshi",
		"role": "Trâu máu / Phá thủ",
		"ult_name": "Nhất Quyền Tất Sát",
		"accent": Color(1.0, 0.82, 0.16),
		"secondary": Color(0.96, 0.22, 0.18),
		"skin": Color(0.96, 0.82, 0.68),
		"hair": Color(0.96, 0.82, 0.68),
		"outfit": Color(0.98, 0.82, 0.14),
		"pants": Color(0.98, 0.82, 0.14),
		"accent_dark": Color(0.76, 0.16, 0.14),
		"max_hp": 120.0,
		"speed": 305.0,
		"jump_vel": -670.0,
		"portrait": "res://assets/portraits/hoshi.png",
		"cutin": "res://assets/portraits/hoshi.png",
		"sprite": "res://assets/sprites/hoshi_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Tốc Lực", "cd": 2.3, "color": Color(1.0, 0.88, 0.32), "type": "dash"},
			{"key": "Z", "name": "Thổi Hơi Gió", "cd": 4.2, "color": Color(0.92, 0.96, 1.0), "type": "hoshi_wind_punch", "cost": 18.0, "dmg": 9.0},
			{"key": "X", "name": "Nhảy Liên Đuổi", "cd": 6.6, "color": Color(1.0, 0.72, 0.18), "type": "hoshi_side_hops", "cost": 27.0, "dmg": 12.0},
			{"key": "C", "name": "Đấm Nghiêm Túc", "cd": 8.6, "color": Color(1.0, 0.34, 0.16), "type": "hoshi_serious_punch", "cost": 36.0, "dmg": 16.0},
			{"key": "R", "name": "Nhất Quyền Tất Sát", "cd": 0.0, "color": Color(1.0, 0.42, 0.14), "type": "hoshi_one_punch", "dmg": 28.0},
		],
	},
	"ruka": {
		"code": "22",
		"name": "Ruka",
		"role": "Tốc độ / Đánh lưng",
		"ult_name": "Thần Tốc Lôi Điện",
		"accent": Color(0.32, 0.86, 1.0),
		"secondary": Color(0.94, 0.96, 1.0),
		"skin": Color(0.96, 0.86, 0.78),
		"hair": Color(0.94, 0.96, 1.0),
		"outfit": Color(0.18, 0.24, 0.46),
		"pants": Color(0.14, 0.16, 0.24),
		"accent_dark": Color(0.12, 0.32, 0.62),
		"max_hp": 95.0,
		"speed": 380.0,
		"jump_vel": -705.0,
		"portrait": "res://assets/portraits/ruka.png",
		"cutin": "res://assets/portraits/ruka.png",
		"sprite": "res://assets/sprites/ruka_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Thần Tốc", "cd": 1.8, "color": Color(0.38, 0.90, 1.0), "type": "dash"},
			{"key": "Z", "name": "Phi Yoyo Lôi", "cd": 3.9, "color": Color(0.32, 0.84, 1.0), "type": "ruka_yoyo_zap", "cost": 17.0, "dmg": 8.0},
			{"key": "X", "name": "Ảnh Bộ Lưng", "cd": 6.4, "color": Color(0.76, 0.94, 1.0), "type": "ruka_rhythm_back", "cost": 26.0, "dmg": 11.0},
			{"key": "C", "name": "Lôi Chưởng Choáng", "cd": 8.0, "color": Color(0.28, 0.78, 1.0), "type": "ruka_thunderbolt", "cost": 32.0, "dmg": 13.0},
			{"key": "R", "name": "Thần Tốc Lôi Điện", "cd": 0.0, "color": Color(0.42, 0.94, 1.0), "type": "ruka_godspeed", "dmg": 25.0},
		],
	},
	"seiro": {
		"code": "23",
		"name": "Seiro",
		"role": "Cận chiến dày đòn",
		"ult_name": "Tinh Đẩu Phá Thế",
		"accent": Color(0.68, 0.34, 0.98),
		"secondary": Color(1.0, 0.82, 0.24),
		"skin": Color(0.92, 0.76, 0.64),
		"hair": Color(0.09, 0.09, 0.14),
		"outfit": Color(0.12, 0.12, 0.22),
		"pants": Color(0.10, 0.10, 0.18),
		"accent_dark": Color(0.38, 0.16, 0.56),
		"max_hp": 115.0,
		"speed": 315.0,
		"jump_vel": -660.0,
		"portrait": "res://assets/portraits/seiro.png",
		"cutin": "res://assets/portraits/seiro.png",
		"sprite": "res://assets/sprites/seiro_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Tinh Linh", "cd": 2.2, "color": Color(0.72, 0.38, 1.0), "type": "dash"},
			{"key": "Z", "name": "Tinh Linh Đấm", "cd": 4.0, "color": Color(0.74, 0.42, 1.0), "type": "seiro_star_finger", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Bão Đấm Liên", "cd": 6.5, "color": Color(0.82, 0.34, 1.0), "type": "seiro_ora_barrage", "cost": 27.0, "dmg": 12.0},
			{"key": "C", "name": "Ngưng Đọng 1s", "cd": 8.8, "color": Color(1.0, 0.86, 0.28), "type": "seiro_time_stop", "cost": 36.0, "dmg": 13.0},
			{"key": "R", "name": "Tinh Đẩu Phá Thế", "cd": 0.0, "color": Color(0.86, 0.38, 1.0), "type": "seiro_star_breaker", "dmg": 26.0},
		],
	},
	"aurelia": {
		"code": "24",
		"name": "Aurelia",
		"role": "Cân bằng / Khiên",
		"ult_name": "Thánh Kiếm Quang Lâm",
		"accent": Color(1.0, 0.86, 0.30),
		"secondary": Color(0.24, 0.56, 0.98),
		"skin": Color(0.96, 0.86, 0.78),
		"hair": Color(0.98, 0.84, 0.34),
		"outfit": Color(0.16, 0.34, 0.74),
		"pants": Color(0.76, 0.82, 0.90),
		"accent_dark": Color(0.56, 0.44, 0.16),
		"max_hp": 108.0,
		"speed": 340.0,
		"jump_vel": -675.0,
		"portrait": "res://assets/portraits/aurelia.png",
		"cutin": "res://assets/portraits/aurelia.png",
		"sprite": "res://assets/sprites/aurelia_frames/extra_01.png",
		"skills": [
			{"key": "Q", "name": "Lướt Phong Vương", "cd": 2.1, "color": Color(0.98, 0.88, 0.42), "type": "dash"},
			{"key": "Z", "name": "Phong Vương Trảm", "cd": 4.0, "color": Color(0.68, 0.92, 1.0), "type": "aurelia_wind_slash", "cost": 18.0, "dmg": 8.0},
			{"key": "X", "name": "Kiếm Xung Đột", "cd": 6.5, "color": Color(1.0, 0.86, 0.32), "type": "aurelia_mana_burst", "cost": 27.0, "dmg": 12.0},
			{"key": "C", "name": "Thánh Quang Thuẫn", "cd": 8.4, "color": Color(0.46, 0.80, 1.0), "type": "aurelia_avalon_guard", "cost": 32.0, "dmg": 10.0},
			{"key": "R", "name": "Thánh Kiếm Quang Lâm", "cd": 0.0, "color": Color(1.0, 0.90, 0.34), "type": "aurelia_excalibur", "dmg": 26.0},
		],
	},
}

const ARENAS: Dictionary = {
	"valley": {
		"name": "Thung Lũng Tận Cùng",
		"bg": "res://assets/arenas/valley.png",
		"ground_y": 566.0,
		"sky_top": Color(0.18, 0.44, 0.82),
		"sky_bottom": Color(0.68, 0.86, 0.96),
		"ground_color": Color(0.54, 0.56, 0.46),
		"ground_line": Color(0.32, 0.38, 0.30),
		"accent": Color(0.38, 0.84, 0.92),
	},
	"chunin": {
		"name": "Ninja Duel Arena",
		"bg": "res://assets/arenas/chunin.png",
		"ground_y": 566.0,
		"sky_top": Color(0.24, 0.34, 0.32),
		"sky_bottom": Color(0.56, 0.58, 0.46),
		"ground_color": Color(0.76, 0.66, 0.48),
		"ground_line": Color(0.46, 0.38, 0.26),
		"accent": Color(0.94, 0.78, 0.34),
	},
	"torii": {
		"name": "Đền Hoàng Hôn",
		"bg": "res://assets/arenas/torii.png",
		"ground_y": 566.0,
		"sky_top": Color(0.96, 0.52, 0.28),
		"sky_bottom": Color(0.99, 0.84, 0.56),
		"ground_color": Color(0.62, 0.50, 0.46),
		"ground_line": Color(0.38, 0.24, 0.22),
		"accent": Color(1.0, 0.64, 0.24),
	},
	"tokyo_neon": {
		"name": "Tokyo Đêm Mưa Neon",
		"bg": "res://assets/arenas/tokyo_neon.png",
		"ground_y": 566.0,
		"sky_top": Color(0.05, 0.08, 0.16),
		"sky_bottom": Color(0.18, 0.10, 0.20),
		"ground_color": Color(0.10, 0.12, 0.18),
		"ground_line": Color(0.12, 0.84, 1.0),
		"accent": Color(0.12, 0.84, 1.0),
	},
}

const ARENA_ORDER: Array[String] = ["valley", "chunin", "torii", "tokyo_neon"]

const BOSS_LADDER: Array[Dictionary] = [
	{"fighter": "arashi", "arena": "chunin", "difficulty": 0, "label": "Ải 1 - Dễ"},
	{"fighter": "takeshi", "arena": "torii", "difficulty": 1, "label": "Ải 2 - Khó vừa"},
	{"fighter": "enma", "arena": "valley", "difficulty": 2, "label": "Ải 3 - Siêu khó"},
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	show_touch_pad = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	load_save()
	Engine.max_fps = target_fps
	_build_transition_overlay()


static func make_cut_poly(sz: Vector2, tl: float = 14.0, tr: float = 0.0, br: float = 14.0, bl: float = 0.0, skew_x: float = 0.0) -> PackedVector2Array:
	var sx := skew_x
	var pts := PackedVector2Array()
	if tl > 0.0:
		pts.append(Vector2(sx, tl))
		pts.append(Vector2(sx + tl, 0.0))
	else:
		pts.append(Vector2(sx, 0.0))
	if tr > 0.0:
		pts.append(Vector2(sx + sz.x - tr, 0.0))
		pts.append(Vector2(sx + sz.x, tr))
	else:
		pts.append(Vector2(sx + sz.x, 0.0))
	if br > 0.0:
		pts.append(Vector2(sz.x, sz.y - br))
		pts.append(Vector2(sz.x - br, sz.y))
	else:
		pts.append(Vector2(sz.x, sz.y))
	if bl > 0.0:
		pts.append(Vector2(bl, sz.y))
		pts.append(Vector2(0.0, sz.y - bl))
	else:
		pts.append(Vector2(0.0, sz.y))
	return pts


static func add_cut_frame(parent: Node, pos: Vector2, sz: Vector2, bg: Color, border: Color, tl: float = 14.0, br: float = 14.0, skew_x: float = 8.0, shadow_off: Vector2 = Vector2(5.0, 5.0), accent_stripe: Color = Color(0, 0, 0, 0), border_w: float = 2.0) -> Node2D:
	var root := Node2D.new()
	root.position = pos
	parent.add_child(root)
	var pts := make_cut_poly(sz, tl, 0.0, br, 0.0, skew_x)
	if shadow_off.length_squared() > 0.01:
		var sh := Polygon2D.new()
		sh.polygon = pts
		sh.position = shadow_off
		sh.color = Color(0.0, 0.0, 0.0, 0.62)
		root.add_child(sh)
	var fill := Polygon2D.new()
	fill.polygon = pts
	fill.color = bg
	root.add_child(fill)
	if accent_stripe.a > 0.01:
		var sw := 7.0
		var st := Polygon2D.new()
		st.polygon = PackedVector2Array([
			Vector2(skew_x, 0.0), Vector2(skew_x + sw, 0.0),
			Vector2(sw, sz.y), Vector2(0.0, sz.y),
		])
		st.color = accent_stripe
		root.add_child(st)
	if border_w > 0.0 and border.a > 0.01:
		var rim := Line2D.new()
		var closed := pts.duplicate()
		closed.append(pts[0])
		rim.points = closed
		rim.width = border_w
		rim.default_color = border
		root.add_child(rim)
	return root


func _build_transition_overlay() -> void:
	_transition_layer = CanvasLayer.new()
	_transition_layer.layer = 100
	_transition_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_transition_layer)

	_transition_rect = ColorRect.new()
	_transition_rect.color = Color(0.03, 0.03, 0.06, 0.0)
	_transition_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_rect.visible = false
	_transition_layer.add_child(_transition_rect)


func change_scene(path: String) -> void:
	# Always guarantee global time and pause reset before entering any scene!
	Engine.time_scale = 1.0
	get_tree().paused = false
	if _transitioning or _transition_rect == null:
		get_tree().change_scene_to_file(path)
		return
	_transitioning = true
	_transition_rect.visible = true
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_transition_rect.color.a = 0.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_transition_rect, "color:a", 1.0, 0.14)
	tw.tween_callback(func() -> void:
		Engine.time_scale = 1.0
		get_tree().paused = false
		get_tree().change_scene_to_file(path)
	)
	tw.tween_property(_transition_rect, "color:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		_transition_rect.visible = false
		_transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_transitioning = false
	)


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	audio_muted = bool(d.get("audio_muted", audio_muted))
	bgm_volume = clampf(float(d.get("bgm_volume", bgm_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	show_touch_pad = bool(d.get("show_touch_pad", show_touch_pad))
	target_fps = 30 if int(d.get("target_fps", target_fps)) == 30 else 60
	wins = maxi(0, int(d.get("wins", wins)))
	losses = maxi(0, int(d.get("losses", losses)))
	boss_clears = maxi(0, int(d.get("boss_clears", boss_clears)))
	boss_best_time = maxf(0.0, float(d.get("boss_best_time", boss_best_time)))
	survival_best = maxi(0, int(d.get("survival_best", survival_best)))
	tourney_wins = maxi(0, int(d.get("tourney_wins", tourney_wins)))
	total_parries = maxi(0, int(d.get("total_parries", total_parries)))
	total_subs = maxi(0, int(d.get("total_subs", total_subs)))
	total_breaks = maxi(0, int(d.get("total_breaks", total_breaks)))
	best_combo = maxi(0, int(d.get("best_combo", best_combo)))
	var raw_ach: Variant = d.get("achievements", {})
	if typeof(raw_ach) == TYPE_DICTIONARY:
		achievements = raw_ach.duplicate()
	p1_skin = clampi(int(d.get("p1_skin", p1_skin)), 0, SKIN_DATA.size() - 1)
	if not is_skin_unlocked(p1_skin):
		p1_skin = 0


func save_data() -> void:
	var payload := {
		"audio_muted": audio_muted,
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
		"show_touch_pad": show_touch_pad,
		"target_fps": target_fps,
		"wins": wins,
		"losses": losses,
		"boss_clears": boss_clears,
		"boss_best_time": boss_best_time,
		"survival_best": survival_best,
		"tourney_wins": tourney_wins,
		"total_parries": total_parries,
		"total_subs": total_subs,
		"total_breaks": total_breaks,
		"best_combo": best_combo,
		"achievements": achievements,
		"p1_skin": p1_skin,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()


func reset_match_stats() -> void:
	match_stats = {
		"duration": 0.0,
		"p1_dmg": 0.0, "p2_dmg": 0.0,
		"p1_max_combo": 0, "p2_max_combo": 0,
		"p1_parries": 0, "p2_parries": 0,
		"p1_subs": 0, "p2_subs": 0,
		"p1_breaks": 0, "p2_breaks": 0,
		"clashes": 0,
	}


func is_skin_unlocked(skin_idx: int) -> bool:
	match skin_idx:
		0:
			return true
		1:
			return wins >= 3 or survival_best >= 2
		2:
			return boss_clears >= 1 or survival_best >= 5
		_:
			return false


func get_skin_modulate(skin_idx: int) -> Color:
	var idx := clampi(skin_idx, 0, SKIN_DATA.size() - 1)
	return SKIN_DATA[idx]["tint"]


func get_skin_label(skin_idx: int) -> String:
	var idx := clampi(skin_idx, 0, SKIN_DATA.size() - 1)
	return SKIN_DATA[idx]["name"]


func get_skin_unlock_hint(skin_idx: int) -> String:
	match skin_idx:
		1:
			return "Thắng 3 trận hoặc Sinh Tồn 2"
		2:
			return "Phá đảo Boss Rush hoặc Sinh Tồn 5"
		_:
			return "Đã mở"


func get_banter(id1: String, id2: String) -> String:
	if id1 == id2:
		return "“Bản sao không bao giờ vượt qua bản gốc!”"
	var pair := [id1, id2]
	pair.sort()
	var key := "%s_%s" % [pair[0], pair[1]]
	match key:
		"arashi_kuro":
			return "“Lần này tớ nhất định sẽ đưa cậu quay về!” — “Hừ, cứ thử xem!”"
		"enma_takeshi":
			return "“Cuộc chiến định mệnh năm xưa lại bắt đầu...”"
		"arashi_enma":
			return "“Ngươi dám chặn đường ta sao, nhóc con?”"
		"enma_kuro":
			return "“Để ta xem đôi mắt của ngươi đã trưởng thành tới đâu!”"
		"arashi_takeshi":
			return "“Luyện tập cùng tiền bối đúng là cơ hội tuyệt vời!”"
		"kuro_takeshi":
			return "“Lôi điện của ngươi có xuyên nổi Mộc Độn không?”"
		"kazan_rei":
			return "“Ngươi lại dám đứng trước mặt ta?” — “Vì ta mạnh nhất mà!”"
		"hinoko_raiden":
			return "“Đừng sợ nữa, hãy dốc toàn lực cùng tớ!”"
		"arashi_rei":
			return "“Để xem tốc độ của cậu vượt qua vô hạn được không!”"
		"kazan_kuro":
			return "“Đôi mắt đỏ đó... có chịu nổi một nhát trảm không?”"
		"enma_hinoko":
			return "“Ngọn lửa của ngươi chỉ là đốm tàn trước ta!”"
		"raiden_takeshi":
			return "“Nhanh đến mấy cũng đừng mong phá nổi Mộc Giáp!”"
		"kairo_kenjin":
			return "“Thuyền trưởng! Hôm nay đấu nghiêm túc một trận đi!”"
		"goken_kairo":
			return "“Cậu vui tính lắm đấy, để xem sức mạnh trắng của cậu tới đâu!”"
		"kenjin_shiroi":
			return "“Thanh kiếm đen đó nặng lắm đấy, cẩn thận nhé!”"
		"goken_rei":
			return "“Cơ thể tự né đòn... thú vị thật đấy!”"
		"goken_kazan":
			return "“Cái sát khí đó... ngươi không phải người thường nhỉ!”"
		"goken_shiroi":
			return "“Kiếm khí đen đó mạnh thật — cho ta thử sức nhé!”"
		"kairo_raiden":
			return "“Coi chừng sấm sét đó! — Hả, cao su thì sợ gì sét!”"
		"enma_kairo":
			return "“Cười gì mà cười? Ta sẽ nghiền nát nụ cười đó!”"
		"hinoko_shiroi":
			return "“Mùi của thanh kiếm đó... nặng trĩu quyết tâm bảo vệ!”"
		"hinoko_kenjin":
			return "“Ba thanh kiếm cùng lúc sao? Thật đáng kinh ngạc!”"
		"kazan_raiden":
			return "“Chạy đi con nhóc, để xem tia chớp của ngươi nhanh tới đâu!”"
		"kazan_shiroi":
			return "“Một nhát trảm cuối cùng — để xem ai mới là kẻ mạnh nhất!”"
		"enma_rei":
			return "“Vô Hạ Hạn? Để xem nó cản nổi thiên thạch không!”"
		"rei_shiroi":
			return "“Linh áp này thú vị đấy, đừng gục sớm quá nhé!”"
		"arashi_goken":
			return "“Trông chú mạnh cực kỳ! Nhất định phải đấu một trận!”"
		"arashi_kairo":
			return "“Vua Hải Tặc với Hokage — ai thắng bao ăn ramen nhé!”"
		"buzan_yamiro":
			return "“Dao cưa với bóng tối — xem bên nào xé nát bên nào!”"
		"haruto_hayan":
			return "“Nhanh lắm nhóc, nhưng trên không trung này là lãnh địa của ta!”"
		"hanlin_tieulam":
			return "“Thanh Trúc kiếm trận đối đầu Thiên Lôi — đạo hữu cẩn thận!”"
		"kienton_tangvu":
			return "“Hồn hoàn vạn năm hay vạn kiếm quy tông? Thử xem ai hơn!”"
		"hoshi_seiro":
			return "“Đấm liên hoàn à? Để ta thử một đấm bình thường nhé.”"
		"raiden_ruka":
			return "“Chậm quá! Tia chớp của ngươi chưa đủ nhanh đâu!”"
		"aurelia_kenjin":
			return "“Tam kiếm hay thánh kiếm — hôm nay ta sẽ kiểm chứng!”"
		_:
			return "“Hãy dốc toàn lực trong trận chiến này!”"


func record_match(p1_won: bool, elapsed_sec: float = 0.0) -> void:
	last_boss_is_record = false
	last_survival_is_record = false
	last_tourney_champ = false
	newly_unlocked_achievements.clear()
	match_stats["duration"] = elapsed_sec
	if mode == GameMode.TRAINING or mode == GameMode.VS_LOCAL or mode == GameMode.AI_SPECTATOR:
		return
	total_parries += int(match_stats.get("p1_parries", 0))
	total_subs += int(match_stats.get("p1_subs", 0))
	total_breaks += int(match_stats.get("p1_breaks", 0))
	best_combo = maxi(best_combo, int(match_stats.get("p1_max_combo", 0)))
	if p1_won:
		wins += 1
	else:
		losses += 1
	if mode == GameMode.BOSS_RUSH:
		boss_run_elapsed += maxf(0.0, elapsed_sec)
		if p1_won and boss_stage >= BOSS_LADDER.size() - 1:
			boss_clears += 1
			last_boss_time = boss_run_elapsed
			if boss_best_time <= 0.0 or last_boss_time < boss_best_time:
				boss_best_time = last_boss_time
				last_boss_is_record = true
	elif mode == GameMode.SURVIVAL:
		if p1_won:
			survival_streak += 1
			if survival_streak > survival_best:
				survival_best = survival_streak
				last_survival_is_record = true
	elif mode == GameMode.TOURNAMENT:
		if p1_won and is_tourney_final():
			tourney_wins += 1
			last_tourney_champ = true
	evaluate_achievements()
	save_data()


func evaluate_achievements() -> void:
	var checks := {
		"first_win": wins >= 1,
		"parry_master": total_parries >= 5,
		"combo_king": best_combo >= 8,
		"sub_ninja": total_subs >= 5,
		"boss_slayer": boss_clears >= 1,
		"tourney_champ": tourney_wins >= 1,
	}
	for def in ACHIEVEMENT_DEFS:
		var aid: String = def["id"]
		if bool(checks.get(aid, false)) and not bool(achievements.get(aid, false)):
			achievements[aid] = true
			newly_unlocked_achievements.append(def["title"])


func get_achievement_count() -> int:
	var cnt := 0
	for def in ACHIEVEMENT_DEFS:
		if bool(achievements.get(def["id"], false)):
			cnt += 1
	return cnt


func is_tourney_final() -> bool:
	return tourney_stage >= maxi(1, tourney_total_rounds - 1)


func get_tourney_round_label(stage_idx: int = -1) -> String:
	var st := tourney_stage if stage_idx < 0 else stage_idx
	if tourney_total_rounds >= 3:
		match st:
			0:
				return "TỨ KẾT"
			1:
				return "BÁN KẾT"
			_:
				return "CHUNG KẾT"
	return "CHUNG KẾT" if st >= 1 else "BÁN KẾT"


func start_tournament(chosen_p1: String) -> void:
	mode = GameMode.TOURNAMENT
	p1_id = chosen_p1
	tourney_stage = 0
	last_tourney_champ = false
	var others: Array[String] = []
	for fid in FIGHTER_ORDER:
		if fid != chosen_p1:
			others.append(fid)
	others.shuffle()
	if FIGHTER_ORDER.size() >= 8:
		tourney_total_rounds = 3
		tourney_opponents = [others[0], others[1], others[2]]
		p2_id = tourney_opponents[0]
		tourney_other_a = others[3]
		tourney_other_b = others[4]
		tourney_other_winner = tourney_other_a if randf() < 0.5 else tourney_other_b
		ai_difficulty = 0
	else:
		tourney_total_rounds = 2
		tourney_opponents = [others[0], others[1] if randf() < 0.5 else others[2]]
		p2_id = tourney_opponents[0]
		tourney_other_a = others[1]
		tourney_other_b = others[2]
		tourney_other_winner = tourney_opponents[1]
		ai_difficulty = 1
	arena_id = ARENA_ORDER[randi() % ARENA_ORDER.size()]


func advance_tournament_to_final() -> void:
	tourney_stage = mini(tourney_stage + 1, tourney_total_rounds - 1)
	if tourney_stage < tourney_opponents.size():
		p2_id = tourney_opponents[tourney_stage]
	else:
		p2_id = tourney_other_winner
	arena_id = ARENA_ORDER[randi() % ARENA_ORDER.size()]
	ai_difficulty = 2 if is_tourney_final() else 1


func start_survival(chosen_p1: String) -> void:
	mode = GameMode.SURVIVAL
	p1_id = chosen_p1
	survival_streak = 0
	survival_hp_ratio = 1.0
	last_survival_is_record = false
	var pool := FIGHTER_ORDER.duplicate()
	pool.shuffle()
	p2_id = pool[0]
	arena_id = ARENA_ORDER[randi() % ARENA_ORDER.size()]
	ai_difficulty = 0


func advance_survival_stage(remaining_hp_ratio: float) -> void:
	survival_hp_ratio = clampf(remaining_hp_ratio + 0.32, 0.35, 1.0)
	var pool: Array[String] = []
	for fid in FIGHTER_ORDER:
		if fid != p2_id:
			pool.append(fid)
	p2_id = pool[randi() % pool.size()]
	arena_id = ARENA_ORDER[randi() % ARENA_ORDER.size()]
	ai_difficulty = mini(2, int(floor(float(survival_streak) / 2.0)))


func get_fighter(id: String) -> Dictionary:
	return FIGHTERS.get(id, FIGHTERS["arashi"])


func get_arena(id: String) -> Dictionary:
	return ARENAS.get(id, ARENAS["valley"])


func get_difficulty_label(diff: int) -> String:
	match diff:
		0:
			return "Dễ"
		1:
			return "Khó vừa"
		_:
			return "Siêu khó"


func start_boss_rush(chosen_p1: String) -> void:
	mode = GameMode.BOSS_RUSH
	p1_id = chosen_p1
	boss_stage = 0
	boss_run_elapsed = 0.0
	last_boss_time = 0.0
	last_boss_is_record = false
	var stage: Dictionary = BOSS_LADDER[boss_stage]
	p2_id = stage["fighter"]
	arena_id = stage["arena"]
	ai_difficulty = stage["difficulty"]


func advance_boss_stage() -> bool:
	boss_stage += 1
	if boss_stage >= BOSS_LADDER.size():
		return false
	var stage: Dictionary = BOSS_LADDER[boss_stage]
	p2_id = stage["fighter"]
	arena_id = stage["arena"]
	ai_difficulty = stage["difficulty"]
	return true
