extends Node3D
# Ant Defence v3 (free cannon placement, arcing splash shots, ants climb from any side) - mini 3D tower defence (Godot 4, Compatibility renderer, portrait web).
# Everything is built in code from data/game_data.json (layout_s50 scaled x20).

const TREE_COST := 40
const CANNON_COST := 50
const START_GOO := 100
const TOWER_MAX_HP := 20
const BUILD_TIME := 1.8
const UPGRADE_TIME := 1.5
const ALIEN_SPEED := 5.0
const ALIEN_STOP_TREE := 0.62
const ALIEN_STOP_CANNON := 0.5
const HOP_TIME := 0.6
const ANT_BASE_SCALE := 3.0
const ANT_HOVER := 0.03
const CANNON_RANGE := 4.0
const SHOT_T_BASE := 0.4
const SHOT_T_PER := 0.08
const SHOT_SEGS := 64
const SHOT_FAIL_COOLDOWN := 0.6
const MIN_TOP_Y := 5.3
const OFFTOP_NAV := 0.6
const TILT_TAU := 0.15
const ALIEN_FOOT := 0.2
const CANNON_FOOT := 0.24
const TREE_FOOT := 0.3
const TREE_SLOT_R := 0.42
const SPLASH_RADIUS := 0.55
const SPLASH_EDGE := 0.5
const CANNON_MIN_GAP := 0.5
const TREE_CLEAR := 0.55
const TOWER_CLEAR := 0.8
const DOOR_CLEAR := 0.6
const PATH_CLEAR := 0.3
const UPGRADE_COSTS := [60, 90]
const LEVEL_DAMAGE := [1.0, 2.0, 3.0]
const LEVEL_INTERVAL := [0.8, 0.75, 0.6]
const CANNON_DAMAGE := 1.0
const CANNON_INTERVAL := 0.8
const PROJ_SPEED := 9.0
const ORB_INTERVAL := 7.0
const ORB_VALUE := 10
const ORB_LIFE := 10.0
const KILL_REWARD := 4
const BOSS_REWARD := 20
const FIRST_COUNTDOWN := 45.0
const BETWEEN_COUNTDOWN := 25.0
const PITCH_DEG := 25.0
const ZOOM_MIN := 0.6
const ZOOM_MAX := 1.25
const TAP_RADIUS := 70.0

# climb = share of ants that come straight up the bark from random sides, dirs = how many sides
const WAVES := [
	{"count": 8, "hp": 3.0, "speed": 0.42, "gap": 1.6, "climb": 0.0, "dirs": 0, "boss": 0},
	{"count": 12, "hp": 4.0, "speed": 0.45, "gap": 1.25, "climb": 0.0, "dirs": 0, "boss": 0},
	{"count": 16, "hp": 6.0, "speed": 0.48, "gap": 1.0, "climb": 0.3, "dirs": 2, "boss": 0},
	{"count": 22, "hp": 9.0, "speed": 0.5, "gap": 0.85, "climb": 0.5, "dirs": 3, "boss": 1},
	{"count": 30, "hp": 13.0, "speed": 0.52, "gap": 0.7, "climb": 0.7, "dirs": 4, "boss": 3},
]

class RouteData:
	var id: String
	var name: String
	var pts: PackedVector3Array
	var nrm: PackedVector3Array
	var cum: PackedFloat32Array
	var length: float
	var ribbon: MeshInstance3D
	var arrow: Node3D

class AntData:
	var node: MeshInstance3D
	var route: int
	var dist := 0.0
	var speed := 0.45
	var hp := 3.0
	var max_hp := 3.0
	var lateral := 0.0
	var phase := 0.0
	var boss := false
	var flash := 0.0
	var pos := Vector3.ZERO
	var dead := false

class SlotData:
	var id: String
	var type: String
	var pos: Vector3
	var normal: Vector3
	var radius: float
	var marker: Node3D
	var built := false
	var obj: Node3D
	var reserved := false
	var ring_mi: MeshInstance3D
	var disc_mi: MeshInstance3D
	var ring_mat: Material
	var disc_mat: Material
	var qlabel: Label3D

class CannonData:
	var slot: SlotData
	var node: Node3D
	var muzzle: Vector3
	var cooldown := 0.0
	var yaw := 0.0
	var recoil := 0.0
	var level := 1
	var mi: MeshInstance3D
	var mi2: MeshInstance3D
	var barrel: Node3D
	var pitch := 0.35
	var upgrade_t := 0.0
	var ring: MeshInstance3D
	var ring_mat: ShaderMaterial
	var tilt := Basis.IDENTITY
	var plan := {}
	var plan_timer := 0.0
	var fail := {}

class TreeData:
	var slot: SlotData
	var node: Node3D
	var timer := 0.0

class OrbData:
	var node: MeshInstance3D
	var base: Vector3
	var life := 0.0
	var value := 10

class ProjData:
	var node: MeshInstance3D
	var ctrl := Vector3.ZERO
	var endp := Vector3.ZERO
	var t := 0.0
	var flight := 1.0
	var dmg := 1.0
	var start := Vector3.ZERO
	var cannon: CannonData = null

class Puff:
	var node: MeshInstance3D
	var life := 0.0
	var trail := false

class Floater:
	var node: Label3D
	var life := 0.0

var data := {}
var routes: Array = []
var slots: Array = []
var ants: Array = []
var cannons: Array = []
var trees: Array = []
var orbs: Array = []
var projs: Array = []
var floaters: Array = []
var puffs: Array = []
var next_dirs: Array = []
var astar: AStar3D
var r1_top := PackedVector3Array()
var barrel_scene: PackedScene
var cannon_pivot := Vector3.ZERO
var barrel_tip := Vector3.ZERO
var barrel_rest := 0.35
var ghost: Node3D
var ghost_active := false
var ghost_pos := Vector3.ZERO
var ghost_problem := ""
var mat_ghost_ok: StandardMaterial3D
var mat_ghost_bad: StandardMaterial3D
var mat_trail: StandardMaterial3D
var mat_puff: StandardMaterial3D
var mesh_puff: SphereMesh
var placed_n := 0
var bot_skipped: Array = []
var qa_ghost := false
var goo := START_GOO
var tower_hp := TOWER_MAX_HP
var wave_idx := 0
var state := "build"
var countdown := FIRST_COUNTDOWN
var spawn_queue: Array = []
var spawn_timer := 0.0
var game_time := 0.0
var kills := 0
var leaks := 0
var shots_fired := 0
var plan_fails := 0
var shells_early := 0
var shells_hit_target := 0
var ghost_normal := Vector3.UP
var qa_grid := false
var qa_shells := false
var qa_spots := false
var qa_tilt := false
var qa_drag := false
var qa_seatdiff := false
var qa_drag_step := 0
var qa_drag_pts: Array = []
var align_dbg := false
var cam_side := 0.0
var align_dbg_t := 0.0
var spot_i := 0
var spot_phase := 0
var spot_wait := 0.0
var trail_life := 0.6
var shell_shots := 0
var rng := RandomNumberGenerator.new()
var selected: SlotData = null
var door := Vector3.ZERO

# camera / input
var cam: Camera3D
var yaw := 0.0
var yaw_vel := 0.0
var zoom := 1.0
var cam_target := Vector3(0, 5.1, -0.3)
var touches := {}
var press_pos := Vector2.ZERO
var press_ms := 0
var dragging := false
# v3d drag-to-place
var gest := ""
var gest_index := -1
var gest_press := Vector2.ZERO
var gest_last := Vector2.ZERO
var gest_ms := 0
var gest_moved := false
var gest_top_start := false
var gest_had_ghost := false
var gest_saved_pos := Vector3.ZERO
var gest_saved_normal := Vector3.UP
var grab_offset := Vector2.ZERO
var ghost_off_top := false
var drag_label: Label
const FINGER_LIFT := 0.0
const FLICK_MS := 280
const FLICK_PX := 40.0
var gest_on_ghost := false
const FLICK_SPEED := 600.0  # viewport px per second
var touch_blocked := false
var pinch_d0 := 0.0
var pinch_z0 := 1.0
var last_drag_ms := 0
var shake := 0.0

# shared resources
var ant_mesh: Mesh
var tree_scene: PackedScene
var cannon_scene: PackedScene
var mat_ant: StandardMaterial3D
var mat_boss: StandardMaterial3D
var mat_flash: StandardMaterial3D
var mat_vcol: StandardMaterial3D
var mat_vcol_lv: Array = []
var mat_marker_tree: StandardMaterial3D
var mat_marker_cannon: StandardMaterial3D
var mat_pad: StandardMaterial3D
var mat_route: StandardMaterial3D
var mat_arrow: StandardMaterial3D
var mesh_proj: SphereMesh
var mesh_orb: SphereMesh
var mat_proj: StandardMaterial3D
var mat_orb: StandardMaterial3D
var range_ring: MeshInstance3D
var select_ring: MeshInstance3D
var alien: Node3D
var alien_body: Node3D
var alien_pos := Vector3.ZERO
var alien_yaw := 0.0
var alien_state := "idle"
var alien_node_name := "START"
var alien_pts := PackedVector3Array()
var alien_i := 0
var alien_hop_i := -1
var alien_hop_t := 0.0
var alien_hop_from := Vector3.ZERO
var alien_hop_to := Vector3.ZERO
var alien_work_t := 0.0
var alien_work_total := 1.8
var alien_anim_t := 0.0
var alien_face := Vector3.ZERO
var orders: Array = []
var nav := {}
var work_ring: MeshInstance3D
var work_mat: ShaderMaterial
var mat_marker_res: StandardMaterial3D
var mat_marker_res_disc: StandardMaterial3D
var cam_follow := ""
var alien_shots := false
var shot_run_n := 0
var shot_work_n := 0
var hill_mesh_inst: MeshInstance3D

# UI
var ui: CanvasLayer
var goo_label: Label
var hp_bar: ProgressBar
var hp_label: Label
var wave_label: Label
var start_btn: Button
var popup: PanelContainer
var popup_title: Label
var popup_info: Label
var popup_build: Button
var popup_close: Button
var toast: Label
var toast_t := 0.0
var overlay: PanelContainer
var overlay_title: Label
var overlay_info: Label
var hint: Label
var top_panel: PanelContainer
var ui_blockers: Array = []

# autoplay / QA
var autoplay := ""
var substeps := 1
var shots_dir := ""
var shot_frame := 0
var bot_t := 0.0
var bot_list: Array = []
var shot_events: Array = []
var js_t := 0.0
var auto_spin := false
var rush := false
var dbg_ant_scale := 1.0
var tilt_k := 1.0
var alien_up := Vector3.UP
var alien_ground := Vector3.ZERO
var alien_ground_ok := false
var bot_upgrades := true

func _ready() -> void:
	rng.seed = 12345
	_parse_args()
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		if typeof(q) == TYPE_STRING:
			for part in (q as String).trim_prefix("?").split("&"):
				if part.begins_with("ants="):
					dbg_ant_scale = clampf(float(part.substr(5)), 0.4, 3.0)
				elif part.begins_with("tilt="):
					tilt_k = clampf(float(part.substr(5)), 0.0, 1.0)
	var f := FileAccess.open("res://data/game_data.json", FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	door = _v3(data["door"])
	astar = AStar3D.new()
	var pn: Dictionary = data["plateau_nav"]
	var nodes: Array = pn["nodes"]
	for i in nodes.size():
		astar.add_point(i, _v3(nodes[i]))
	for e in pn["edges"]:
		astar.connect_points(int(e[0]), int(e[1]))
	cannon_pivot = _v3(data["cannon_pivot"]) * float(data["scale"])
	barrel_tip = _v3(data["barrel_tip"]) * float(data["scale"])
	barrel_rest = deg_to_rad(float(data["barrel_rest_pitch_deg"]))
	_make_materials()
	_build_world()
	_build_routes()
	_roll_dirs()
	_build_slots()
	_build_alien()
	_build_ui()
	_update_route_indicators()
	_update_hud()
	if autoplay != "":
		print("AUTOPLAY start strategy=", autoplay)
	if qa_seatdiff:
		_qa_seatdiff()
	if qa_drag:
		_qa_drag()
	await get_tree().physics_frame
	await get_tree().physics_frame
	for s_ in slots:
		var sd0: SlotData = s_
		if sd0.type == "tree":
			var fp := _footprint(sd0.pos, TREE_SLOT_R)
			if fp["ok"]:
				sd0.normal = fp["normal"]
			_orient_marker(sd0)
	if qa_tilt:
		var ax0 := Vector3(float(data["tower_axis"][0]), 0, float(data["tower_axis"][1]))
		for s_ in slots:
			var sd1: SlotData = s_
			print("TILT slot %s angle=%.0f" % [sd1.id, rad_to_deg(acos(clampf(sd1.normal.y, -1, 1)))])
		var zz := -3.0
		while zz <= 3.0:
			var line := ""
			var xx := -3.0
			while xx <= 3.0:
				var h := _ray(Vector3(xx, 14, zz), Vector3(xx, 0, zz))
				var ch := "  "
				if not h.is_empty() and (h["position"] as Vector3).y > 5.0:
					var fp := _footprint(h["position"], CANNON_FOOT)
					var an := rad_to_deg(acos(clampf((fp["normal"] as Vector3).y, -1, 1)))
					var hn := rad_to_deg(acos(clampf((h["normal"] as Vector3).y, -1, 1)))
					ch = "%d" % int(round(an / 10.0)) if an < 95 else "x"
					line += ch + "%d " % int(round(hn / 10.0))
				else:
					line += ".. "
				xx += 0.4
			print("TILT " + line)
			zz += 0.4
		get_tree().quit()

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autoplay="):
			autoplay = a.substr(11)
		elif a.begins_with("--substeps="):
			substeps = int(a.substr(11))
		elif a.begins_with("--shots="):
			shots_dir = a.substr(8)
		elif a.begins_with("--goo="):
			goo = int(a.substr(6))
		elif a.begins_with("--camfollow="):
			cam_follow = a.substr(12)
		elif a.begins_with("--camside="):
			cam_side = deg_to_rad(float(a.substr(10)))
		elif a.begins_with("--camyaw="):
			yaw = deg_to_rad(float(a.substr(9)))
		elif a == "--alienshots":
			alien_shots = true
		elif a == "--noupg":
			bot_upgrades = false
		elif a == "--rush":
			rush = true
		elif a.begins_with("--zoom="):
			zoom = float(a.substr(7))
		elif a.begins_with("--antscale="):
			dbg_ant_scale = float(a.substr(11))
		elif a == "--spin":
			auto_spin = true
		elif a == "--qaghost":
			qa_ghost = true
		elif a == "--qaspots":
			qa_spots = true
		elif a == "--qashells":
			qa_shells = true
		elif a == "--qatrails":
			trail_life = 3.0
		elif a == "--qagrid":
			qa_grid = true
		elif a.begins_with("--tilt="):
			tilt_k = clampf(float(a.substr(7)), 0.0, 1.0)
		elif a == "--qatilt":
			qa_tilt = true
		elif a == "--qadrag":
			qa_drag = true
		elif a == "--qaseatdiff":
			qa_seatdiff = true
		elif a == "--aligndbg":
			align_dbg = true
	if autoplay == "good":
		bot_list = ["T1", "C5", "C1", "T2", "C2", "C3", "T3", "C8"]
	elif autoplay == "minimal":
		bot_list = ["T1", "C5"]
	elif autoplay == "mid":
		bot_list = ["T1", "C5", "C1", "C2"]
	elif autoplay == "qa":
		bot_list = ["C5", "T1", "C1"]
	elif autoplay == "notrees":
		bot_list = ["C5", "C1", "C2", "C3", "C8"]

func _qa_win(p: Vector2) -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	var ws := Vector2(DisplayServer.window_get_size())
	return Vector2(p.x * ws.x / vs.x, p.y * ws.y / vs.y)

func _qa_touch(pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = _qa_win(pos)
	e.pressed = pressed
	Input.parse_input_event(e)

func _qa_drag_to(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = _qa_win(pos)
	e.relative = _qa_win(pos) - _qa_win(qa_last)
	qa_last = pos
	Input.parse_input_event(e)

var qa_last := Vector2.ZERO

func _qa_wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

# find a screen point whose (lifted) sample lands on the top and is red/green as wanted
func _qa_find_finger(want_valid: bool) -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	var best := Vector2(-1, -1)
	var y := vs.y * 0.62
	while y > vs.y * 0.25:
		var x := 30.0
		while x < vs.x - 30:
			var f := Vector2(x, y)
			var hit := _ray_hit(f + Vector2(0, -FINGER_LIFT))
			if not hit.is_empty() and _is_top_point(hit["position"]) and not _interactive_at(f):
				var seat := _seat(hit["position"])
				var prob := _placement_problem(seat["pos"], seat["normal"])
				if (prob == "") == want_valid and (want_valid or ((seat["pos"] as Vector3).y >= MIN_TOP_Y and _is_top_point(seat["pos"]))):
					return f
			x += 14
		y -= 14
	return best

func _qa_drag() -> void:
	for w in 20:
		await get_tree().physics_frame
	await _qa_wait(0.5)
	var red := _qa_find_finger(false)
	var green := _qa_find_finger(true)
	print("QADRAG red_finger=", red, " green_finger=", green, " vs=", get_viewport().get_visible_rect().size, " win=", DisplayServer.window_get_size())
	# 1) press on the top at a red spot
	qa_last = red
	_qa_touch(red, true)
	await _qa_wait(0.6)
	print("QADRAG after press: ghost=", ghost_active, " problem='", ghost_problem, "' gest=", gest)
	_save_shot("drag_red")
	# 2) drag to a green spot in steps
	for i in range(1, 13):
		_qa_drag_to(red.lerp(green, float(i) / 12.0))
		await _qa_wait(0.05)
	await _qa_wait(0.4)
	print("QADRAG after drag: ghost=", ghost_active, " problem='", ghost_problem, "' gest=", gest, " label='", drag_label.text, "'")
	_save_shot("drag_green")
	# 3) release -> popup
	_qa_touch(green, false)
	await _qa_wait(0.6)
	print("QADRAG after release: ghost=", ghost_active, " popup=", popup.visible, " btn_disabled=", popup_build.disabled, " gest=", gest)
	_save_shot("release_popup")
	# 4) drag off the top (to the sky) and check it stays put and turns red
	var gp := _screen_pos(ghost_pos + Vector3(0, 0.25, 0))
	var before := ghost_pos
	qa_last = gp
	_qa_touch(gp, true)
	await _qa_wait(0.2)
	for i in range(1, 9):
		_qa_drag_to(gp.lerp(Vector2(gp.x, 40), float(i) / 8.0))
		await _qa_wait(0.05)
	await _qa_wait(0.3)
	print("QADRAG off-top: moved=%.3f off_top=%s label='%s' gest=%s" % [before.distance_to(ghost_pos), str(ghost_off_top), drag_label.text, gest])
	_save_shot("drag_off_top")
	_qa_touch(Vector2(gp.x, 40), false)
	await _qa_wait(0.5)
	print("QADRAG off-top release: popup=", popup.visible, " title='", popup_title.text, "' disabled=", popup_build.disabled)
	# 5) quick horizontal flick on the top -> should orbit, no ghost
	_close_popup()
	var fl := _qa_find_finger(true)
	var yaw0 := yaw
	qa_last = fl
	_qa_touch(fl, true)
	for i in range(1, 6):
		_qa_drag_to(fl + Vector2(30.0 * i, 2.0 * i))
		await _qa_wait(0.02)
	_qa_touch(fl + Vector2(150, 10), false)
	await _qa_wait(0.3)
	print("QADRAG flick: yaw change=%.2f ghost=%s" % [yaw - yaw0, str(ghost_active)])
	# 6) slow drag on the top -> ghost follows
	yaw = 0.0
	yaw_vel = 0.0
	_update_camera(0.0)
	await _qa_wait(0.3)
	var sl := _qa_find_finger(true)
	qa_last = sl
	_qa_touch(sl, true)
	for i in range(1, 8):
		_qa_drag_to(sl + Vector2(12.0 * i, 3.0 * i))
		await _qa_wait(0.12)
	print("QADRAG slow drag: ghost=%s gest=%s problem='%s' off=%s pos=%s" % [str(ghost_active), gest, ghost_problem, str(ghost_off_top), str(ghost_pos)])
	_qa_touch(sl + Vector2(84, 21), false)
	await _qa_wait(0.3)
	yaw = 0.0
	yaw_vel = 0.0
	_update_camera(0.0)
	await _qa_wait(0.3)
	# 7) release on a red spot -> popup with Build disabled; press ghost and drag it to green
	_close_popup()
	qa_last = red
	_qa_touch(red, true)
	await _qa_wait(0.5)
	_qa_touch(red, false)
	await _qa_wait(0.4)
	print("QADRAG red release: ghost=", ghost_active, " popup=", popup.visible, " title='", popup_title.text, "' disabled=", popup_build.disabled)
	var gp2 := _screen_pos(ghost_pos + Vector3(0, 0.25, 0))
	var held := ghost_pos
	qa_last = gp2
	_qa_touch(gp2, true)
	await _qa_wait(0.45)
	for i in range(1, 13):
		_qa_drag_to(gp2.lerp(green, float(i) / 12.0))
		await _qa_wait(0.06)
	await _qa_wait(0.2)
	print("QADRAG resume drag: moved=%.2f problem='%s' gest=%s" % [held.distance_to(ghost_pos), ghost_problem, gest])
	_qa_touch(green, false)
	await _qa_wait(0.4)
	print("QADRAG resume release: popup=", popup.visible, " disabled=", popup_build.disabled)
	# 8) tap elsewhere on the top cancels the ghost
	var other := Vector2(-1, -1)
	for cand in [Vector2(120, 900), Vector2(600, 900), Vector2(360, 1000), Vector2(150, 760), Vector2(580, 760)]:
		var ch_ := _ray_hit(cand)
		if not ch_.is_empty() and _is_top_point(ch_["position"]) and not _ghost_at(cand) and not _interactive_at(cand):
			other = cand
			break
	qa_last = other
	_qa_touch(other, true)
	await _qa_wait(0.45)
	_qa_touch(other, false)
	await _qa_wait(0.3)
	print("QADRAG tap elsewhere: ghost=", ghost_active, " popup=", popup.visible)
	# 9) X cancels
	qa_last = green
	_qa_touch(green, true)
	await _qa_wait(0.45)
	_qa_touch(green, false)
	await _qa_wait(0.4)
	var before_x := ghost_active
	popup_close.pressed.emit()
	await _qa_wait(0.2)
	print("QADRAG X: before=", before_x, " after ghost=", ghost_active, " popup=", popup.visible)
	get_tree().quit()

func _qa_seatdiff() -> void:
	for w in 30:
		await get_tree().physics_frame
	var both := 0
	var rawonly := 0
	var seatonly := 0
	var step := 0.1
	var z := 3.4
	while z >= -3.4:
		var x := -3.4
		while x <= 3.4:
			var h := _ray(Vector3(x, 14, z), Vector3(x, 0, z))
			if not h.is_empty():
				var rt := _is_top_point(h["position"])
				var sp := _seat(h["position"])
				var stt: bool = (sp["pos"] as Vector3).y >= MIN_TOP_Y and _is_top_point(sp["pos"])
				if rt and stt: both += 1
				elif rt: rawonly += 1
				elif stt: seatonly += 1
			x += step
		z -= step
	print("SEATDIFF both_top=", both, " raw_top_seated_off=", rawonly, " raw_off_seated_top=", seatonly)
	get_tree().quit()

func _qa_grid() -> void:
	for w in 30:
		await get_tree().physics_frame
	var ax := Vector3(float(data["tower_axis"][0]), 8.0, float(data["tower_axis"][1]))
	for k in 8:
		var an := k * TAU / 8.0
		var o := ax + Vector3(sin(an), 0, cos(an)) * 3.0
		var h := _ray(o, ax)
		print("GRID tower_r angle=%d r=%s" % [k * 45, ("%.2f" % Vector2(h["position"].x - ax.x, h["position"].z - ax.z).length()) if not h.is_empty() else "none"])
	var counts := {}
	var valid := 0
	var total := 0
	var navmax := 0.0
	var navsum := 0.0
	var step := 0.1
	var z := 3.2
	while z >= -3.2:
		var line := ""
		var x := -3.2
		while x <= 3.2:
			var h := _ray(Vector3(x, 14, z), Vector3(x, 0, z))
			var ch := " "
			if not h.is_empty() and (h["position"] as Vector3).y >= MIN_TOP_Y:
				var sp := _seat(h["position"])
				var pr := _placement_problem(sp["pos"], sp["normal"])
				if pr == "":
					ch = "."
					valid += 1
					var nd := astar.get_point_position(astar.get_closest_point(sp["pos"])).distance_to(sp["pos"])
					navmax = maxf(navmax, nd)
					navsum += nd
				elif pr.begins_with("Too close to the tower"):
					ch = "T"
				elif pr.begins_with("That's the tower door"):
					ch = "D"
				elif pr.begins_with("That's the ants"):
					ch = "R"
				elif pr.begins_with("Too close to a tree"):
					ch = "E"
				else:
					ch = "x"
				total += 1
				counts[ch] = int(counts.get(ch, 0)) + 1
			line += ch
			x += step
		print("GRID |" + line + "|")
		z -= step
	print("GRID total=%d valid=%d (%.1f%%) counts=%s nav_dist max=%.2f avg=%.2f" % [total, valid, 100.0 * valid / maxi(1, total), str(counts), navmax, navsum / maxi(1, valid)])
	var nonzone := valid + int(counts.get("x", 0))
	print("GRID valid excluding tower/door/trail/tree zones: %.1f%%" % (100.0 * valid / maxi(1, nonzone)))
	get_tree().quit()

func _first_climber() -> AntData:
	for a in ants:
		if (a as AntData).route > 0:
			return a
	return null

func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

# ---------------------------------------------------------------- materials
func _unshaded(c: Color, transparent := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _make_materials() -> void:
	mat_ant = StandardMaterial3D.new()
	# dark red (#7d1313), drawn flat so the on-screen colour stays dark red under any light angle
	mat_ant.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_ant.albedo_color = Color(0.49, 0.075, 0.075)
	# thin light outline keeps the dark ants readable on dark bark
	var mat_outline := StandardMaterial3D.new()
	mat_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_outline.albedo_color = Color(1.0, 0.84, 0.62)
	mat_outline.cull_mode = BaseMaterial3D.CULL_FRONT
	mat_outline.grow = true
	mat_outline.grow_amount = 0.00042
	mat_ant.next_pass = mat_outline
	mat_boss = StandardMaterial3D.new()
	mat_boss.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_boss.albedo_color = Color(0.42, 0.1, 0.5)
	mat_boss.next_pass = mat_outline
	mat_flash = _unshaded(Color(1, 1, 0.9))
	mat_vcol = StandardMaterial3D.new()
	mat_vcol.vertex_color_use_as_albedo = true
	mat_vcol.roughness = 0.8
	for tint in [Color(1, 1, 1), Color(0.65, 0.85, 1.3), Color(1.35, 1.1, 0.45)]:
		var mv := StandardMaterial3D.new()
		mv.vertex_color_use_as_albedo = true
		mv.albedo_color = tint
		mv.roughness = 0.6
		mat_vcol_lv.append(mv)
	mat_marker_tree = _unshaded(Color(0.45, 1.0, 0.45, 0.55), true)
	mat_marker_tree.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_marker_cannon = _unshaded(Color(1.0, 0.7, 0.25, 0.55), true)
	mat_marker_cannon.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_marker_res = _unshaded(Color(0.6, 0.9, 1.0, 0.7), true)
	mat_marker_res.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_marker_res_disc = _unshaded(Color(0.6, 0.9, 1.0, 0.3), true)
	mat_marker_res_disc.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_ghost_ok = _unshaded(Color(0.25, 0.95, 0.35, 0.8), true)
	mat_ghost_bad = _unshaded(Color(1.0, 0.2, 0.15, 0.8), true)
	mat_puff = _unshaded(Color(1.0, 0.7, 0.3, 0.55), true)
	mat_trail = _unshaded(Color(1.0, 0.45, 0.05, 0.8), true)
	mesh_puff = SphereMesh.new()
	mesh_puff.radius = 0.5
	mesh_puff.height = 1.0
	mesh_puff.radial_segments = 10
	mesh_puff.rings = 5
	mat_pad = StandardMaterial3D.new()
	mat_pad.albedo_color = Color(0.55, 0.4, 0.26)
	mat_pad.roughness = 1.0
	mat_route = _unshaded(Color(1.0, 0.25, 0.2, 0.55), true)
	mat_route.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_arrow = _unshaded(Color(1.0, 0.2, 0.15))
	mat_proj = _unshaded(Color(1.0, 0.35, 0.0))
	mat_orb = _unshaded(Color(0.55, 1.0, 0.35))
	mesh_proj = SphereMesh.new()
	mesh_proj.radius = 0.09
	mesh_proj.height = 0.18
	mesh_proj.radial_segments = 8
	mesh_proj.rings = 4
	mesh_orb = SphereMesh.new()
	mesh_orb.radius = 0.16
	mesh_orb.height = 0.32
	mesh_orb.radial_segments = 10
	mesh_orb.rings = 6

func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var r := _first_mesh(c)
		if r:
			return r
	return null

# ---------------------------------------------------------------- world
func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sh := Shader.new()
	sh.code = "shader_type sky;
void sky() {
	float y = EYEDIR.y;
	vec3 top = vec3(0.30, 0.58, 0.92);
	vec3 hor = vec3(0.78, 0.90, 0.99);
	vec3 low = vec3(0.62, 0.80, 0.93);
	COLOR = y > 0.0 ? mix(hor, top, smoothstep(0.0, 0.7, y)) : mix(hor, low, smoothstep(0.0, -0.4, y));
}
"
	var skymat := ShaderMaterial.new()
	skymat.shader = sh
	sky.sky_material = skymat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.95)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = false
	add_child(sun)
	# ground disc
	var ground := MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = 3.6
	gm.bottom_radius = 3.3
	gm.height = 0.5
	gm.radial_segments = 40
	ground.mesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.42, 0.66, 0.3)
	gmat.roughness = 1.0
	ground.material_override = gmat
	ground.position = Vector3(0, -0.26, 0)
	add_child(ground)
	# hill + tower
	var hill_scene: PackedScene = load("res://assets/hill.glb")
	var hill := hill_scene.instantiate() as Node3D
	hill.scale = Vector3.ONE * float(data["scale"])
	add_child(hill)
	hill_mesh_inst = _first_mesh(hill)
	if hill_mesh_inst:
		# collision in world units (tiny model-space triangles break ray hits when the body is scaled x20)
		var faces := hill_mesh_inst.mesh.get_faces()
		var sc := float(data["scale"])
		var xf := hill_mesh_inst.global_transform
		for fi in faces.size():
			faces[fi] = xf * faces[fi]
		var shp := ConcavePolygonShape3D.new()
		shp.set_faces(faces)
		shp.backface_collision = true
		var body := StaticBody3D.new()
		var csh := CollisionShape3D.new()
		csh.shape = shp
		body.add_child(csh)
		add_child(body)
	# shared models
	var ant_scene: PackedScene = load("res://assets/ant.glb")
	var a := ant_scene.instantiate()
	ant_mesh = _first_mesh(a).mesh
	a.free()
	tree_scene = load("res://assets/tree.glb")
	cannon_scene = load("res://assets/cannon_base.glb")
	barrel_scene = load("res://assets/cannon_barrel.glb")
	# camera
	cam = Camera3D.new()
	cam.fov = 45.0
	cam.near = 0.1
	cam.far = 100.0
	add_child(cam)
	cam.current = true
	# range + selection rings
	range_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = CANNON_RANGE - 0.05
	tm.outer_radius = CANNON_RANGE + 0.05
	tm.rings = 48
	tm.ring_segments = 4
	range_ring.mesh = tm
	var rmat := _unshaded(Color(1.0, 0.85, 0.3, 0.9), true)
	rmat.no_depth_test = true
	range_ring.material_override = rmat
	range_ring.visible = false
	add_child(range_ring)
	select_ring = MeshInstance3D.new()
	var sm2 := TorusMesh.new()
	sm2.inner_radius = 0.42
	sm2.outer_radius = 0.5
	sm2.rings = 24
	sm2.ring_segments = 4
	select_ring.mesh = sm2
	var smat := _unshaded(Color(1, 1, 1, 0.95), true)
	smat.no_depth_test = true
	select_ring.material_override = smat
	select_ring.visible = false
	add_child(select_ring)

func _build_routes() -> void:
	var rlist: Array = [data["routes"][0]]
	rlist.append_array(data["climbs"])
	for r in rlist:
		var rd := RouteData.new()
		rd.id = r["id"]
		rd.name = r["name"]
		var acc := 0.0
		for i in r["points"].size():
			var p := _v3(r["points"][i])
			if i > 0:
				acc += p.distance_to(rd.pts[i - 1])
			rd.pts.append(p)
			rd.nrm.append(_v3(r["normals"][i]).normalized())
			rd.cum.append(acc)
		rd.length = acc
		rd.ribbon = _make_ribbon(rd)
		add_child(rd.ribbon)
		var arrow := Node3D.new()
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.22
		cm.height = 0.45
		cm.radial_segments = 10
		cone.mesh = cm
		cone.rotation_degrees = Vector3(180, 0, 0)
		cone.material_override = mat_arrow
		arrow.add_child(cone)
		var stem := MeshInstance3D.new()
		var stm := CylinderMesh.new()
		stm.top_radius = 0.08
		stm.bottom_radius = 0.08
		stm.height = 0.4
		stm.radial_segments = 8
		stem.mesh = stm
		stem.position = Vector3(0, 0.4, 0)
		stem.material_override = mat_arrow
		arrow.add_child(stem)
		var out := Vector3(rd.pts[0].x, 0, rd.pts[0].z).normalized()
		arrow.position = rd.pts[0] + out * 0.35 + Vector3(0, 0.75, 0)
		add_child(arrow)
		rd.arrow = arrow
		routes.append(rd)
	var r0: RouteData = routes[0]
	for p in r0.pts:
		if p.y > 5.7:
			r1_top.append(p)

func _roll_dirs() -> void:
	next_dirs.clear()
	if wave_idx >= WAVES.size():
		return
	var n := int(WAVES[wave_idx]["dirs"])
	var pool: Array = []
	for i in range(1, routes.size()):
		pool.append(i)
	while next_dirs.size() < n and pool.size() > 0:
		var k := rng.randi() % pool.size()
		next_dirs.append(pool[k])
		pool.remove_at(k)

func _make_ribbon(rd: RouteData) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.05
	for i in range(rd.pts.size() - 1):
		if (i / 3) % 2 == 1:
			continue
		var f := (rd.pts[i + 1] - rd.pts[i]).normalized()
		var s1 := rd.nrm[i].cross(f).normalized() * w
		var s2 := rd.nrm[i + 1].cross(f).normalized() * w
		var a := rd.pts[i] - s1 + rd.nrm[i] * 0.01
		var b := rd.pts[i] + s1 + rd.nrm[i] * 0.01
		var c := rd.pts[i + 1] - s2 + rd.nrm[i + 1] * 0.01
		var d := rd.pts[i + 1] + s2 + rd.nrm[i + 1] * 0.01
		st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
		st.add_vertex(b); st.add_vertex(d); st.add_vertex(c)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat_route
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _build_slots() -> void:
	for s in data["slots"]:
		_make_slot(s["id"], s["type"], _v3(s["pos"]), _v3(s["normal"]).normalized())

func _make_slot(id: String, type: String, pos: Vector3, normal: Vector3) -> SlotData:
	var sd := SlotData.new()
	sd.id = id
	sd.type = type
	sd.pos = pos
	sd.normal = normal
	sd.radius = 0.4 if sd.type == "tree" else 0.27
	var m := Node3D.new()
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = sd.radius * 0.8
	tm.outer_radius = sd.radius
	tm.rings = 20
	tm.ring_segments = 4
	ring.mesh = tm
	ring.material_override = mat_marker_tree if sd.type == "tree" else mat_marker_cannon
	sd.ring_mi = ring
	sd.ring_mat = ring.material_override
	m.add_child(ring)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = sd.radius * 0.8
	dm.bottom_radius = sd.radius * 0.8
	dm.height = 0.01
	dm.radial_segments = 20
	disc.mesh = dm
	var dmat: StandardMaterial3D = (mat_marker_tree if sd.type == "tree" else mat_marker_cannon).duplicate()
	dmat.albedo_color.a = 0.22
	disc.material_override = dmat
	sd.disc_mi = disc
	sd.disc_mat = dmat
	m.add_child(disc)
	add_child(m)
	sd.marker = m
	_orient_marker(sd)
	slots.append(sd)
	return sd

func _orient_marker(sd: SlotData) -> void:
	sd.marker.global_transform = Transform3D(_tilt_basis(sd.normal) * Basis(Vector3.UP, sd.marker.rotation.y), sd.pos + sd.normal * 0.03)

# ---------------------------------------------------------------- free cannon placement
func _placement_problem(p: Vector3, _n: Vector3 = Vector3.UP) -> String:
	# v3b: no slope rule. Only real overlaps, or clearly off the top of the hill.
	var ax := Vector2(float(data["tower_axis"][0]), float(data["tower_axis"][1]))
	if Vector2(p.x, p.z).distance_to(ax) < TOWER_CLEAR:
		return "Too close to the tower."
	if Vector2(p.x, p.z).distance_to(Vector2(door.x, door.z)) < DOOR_CLEAR:
		return "That's the tower door - keep it clear."
	var ci := astar.get_closest_point(p)
	if p.y < MIN_TOP_Y or ci < 0 or astar.get_point_position(ci).distance_to(p) > OFFTOP_NAV:
		return "That's off the top of the hill."
	for q in r1_top:
		if Vector2(p.x, p.z).distance_to(Vector2(q.x, q.z)) < PATH_CLEAR:
			return "That's the ants' trail - build right next to it."
	for s in slots:
		var sd: SlotData = s
		if sd.type == "tree" and sd.pos.distance_to(p) < TREE_CLEAR:
			return "Too close to a tree spot."
		if sd.type == "cannon" and (sd.built or sd.reserved) and sd.pos.distance_to(p) < CANNON_MIN_GAP:
			return "Too close to another cannon."
	return ""

# v3c: footprint-averaged surface under an object: least-squares plane through
# downward rays on two rings across the footprint. Returns the surface point under p
# (lifted so no sample pokes above it) and the plane normal.
func _footprint(p: Vector3, radius: float, up_start := 0.6) -> Dictionary:
	var pts: Array = []
	var h0 := _ray(p + Vector3(0, up_start, 0), p - Vector3(0, 0.9, 0))
	if not h0.is_empty():
		pts.append(h0["position"])
	for ring in [0.55, 1.0]:
		var k := 6 if ring < 0.9 else 10
		for i in k:
			var an := TAU * float(i) / k + (0.3 if ring > 0.9 else 0.0)
			var o: Vector3 = Vector3(cos(an), 0, sin(an)) * radius * ring
			var h := _ray(p + o + Vector3(0, up_start, 0), p + o - Vector3(0, 0.9, 0))
			if not h.is_empty():
				var hp: Vector3 = h["position"]
				# ignore hits far above/below the centre (walls, overhang edges)
				if pts.is_empty() or absf(hp.y - (pts[0] as Vector3).y) < 0.6:
					pts.append(hp)
	if pts.is_empty():
		return {"ok": false, "pos": p, "normal": Vector3.UP}
	var c := Vector3.ZERO
	for q in pts:
		c += q
	c /= pts.size()
	var sxx := 0.0
	var sxz := 0.0
	var szz := 0.0
	var sxy := 0.0
	var szy := 0.0
	for q in pts:
		var d: Vector3 = q - c
		sxx += d.x * d.x
		sxz += d.x * d.z
		szz += d.z * d.z
		sxy += d.x * d.y
		szy += d.z * d.y
	var n := Vector3.UP
	var det := sxx * szz - sxz * sxz
	if pts.size() >= 3 and det > 1e-6:
		var bx := (sxy * szz - szy * sxz) / det
		var bz := (szy * sxx - sxy * sxz) / det
		n = Vector3(-bx, 1.0, -bz).normalized()
	# surface point straight below/above p on the fitted plane
	var py := c.y - (n.x * (p.x - c.x) + n.z * (p.z - c.z)) / maxf(n.y, 0.2)
	var sp := Vector3(p.x, py, p.z)
	# don't sink into bumps: lift along the normal until every sample is below the base plane
	var lift := 0.0
	for q in pts:
		lift = maxf(lift, n.dot(q - sp))
	sp += n * lift
	return {"ok": true, "pos": sp, "normal": n}

func _seat(p: Vector3) -> Dictionary:
	return _footprint(p, CANNON_FOOT)

# basis that tilts local +Y from world up toward n by tilt_k (0 = upright, 1 = perpendicular)
func _tilt_basis(n: Vector3) -> Basis:
	if tilt_k <= 0.0:
		return Basis.IDENTITY
	var ang := acos(clampf(n.y, -1.0, 1.0)) * tilt_k
	if ang < 0.005 or n.y <= -0.99:
		return Basis.IDENTITY
	var axis := Vector3.UP.cross(n)
	if axis.length() < 1e-5:
		return Basis.IDENTITY
	return Basis(axis.normalized(), ang)

func _up_of(b: Basis) -> Vector3:
	return b.y.normalized()

func _make_cannon_model(mat: Material) -> Dictionary:
	var root := Node3D.new()
	var base := cannon_scene.instantiate() as Node3D
	base.scale = Vector3.ONE * float(data["scale"])
	root.add_child(base)
	var piv := Node3D.new()
	piv.position = cannon_pivot
	root.add_child(piv)
	var bar := barrel_scene.instantiate() as Node3D
	bar.scale = Vector3.ONE * float(data["scale"])
	piv.add_child(bar)
	var m1 := _first_mesh(base)
	var m2 := _first_mesh(bar)
	if m1:
		m1.material_override = mat
	if m2:
		m2.material_override = mat
	return {"root": root, "barrel": piv, "mi": m1, "mi2": m2}

func _show_ghost(p: Vector3, n: Vector3) -> void:
	_close_popup()
	if ghost == null:
		var gm := _make_cannon_model(mat_ghost_ok)
		ghost = gm["root"]
		add_child(ghost)
	ghost_active = true
	var seat := _seat(p)
	p = seat["pos"]
	n = seat["normal"]
	ghost_pos = p
	ghost_normal = n
	ghost_problem = _placement_problem(p, n)
	var mat := mat_ghost_ok if ghost_problem == "" else mat_ghost_bad
	for mi in [_first_mesh(ghost.get_child(0)), _first_mesh(ghost.get_child(1))]:
		if mi:
			(mi as MeshInstance3D).material_override = mat
	ghost.visible = true
	var dir := door - p
	ghost.global_transform = Transform3D(_tilt_basis(n) * Basis(Vector3.UP, atan2(-dir.x, -dir.z)), p + n * 0.005)
	range_ring.visible = true
	range_ring.global_position = p + Vector3(0, 0.25, 0)
	popup.visible = true
	hint.visible = false
	_refresh_ghost_popup()

func _refresh_ghost_popup() -> void:
	popup_build.visible = true
	if ghost_problem == "":
		popup_title.text = "Build Cannon here"
		popup_info.text = "Yellow ring = range. Lobs splash shells. The alien runs here to build it."
		popup_build.disabled = goo < CANNON_COST
		popup_build.text = ("Build - %d Goo" % CANNON_COST) if goo >= CANNON_COST else ("Need %d Goo" % CANNON_COST)
	else:
		popup_title.text = "Can't build here"
		popup_info.text = ghost_problem + " Press the ghost and drag it somewhere else."
		popup_build.disabled = true
		popup_build.text = "Not here"

func place_cannon(p: Vector3, id := "") -> bool:
	if goo < CANNON_COST or state == "over" or state == "won":
		return false
	if id == "":
		placed_n += 1
		id = "P%d" % placed_n
	var seat := _seat(p)
	var sd := _make_slot(id, "cannon", seat["pos"], seat["normal"])
	if not order_build(sd):
		sd.marker.queue_free()
		slots.erase(sd)
		return false
	return true

func _surface_at(p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 3, 0), p - Vector3(0, 3, 0))
	return get_world_3d().direct_space_state.intersect_ray(q)

func _plateau_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.append(from)
	var a := astar.get_closest_point(from)
	var b := astar.get_closest_point(to)
	if a >= 0 and b >= 0:
		var raw := astar.get_point_path(a, b)
		var sm := raw.duplicate()
		for it in 2:
			for i in range(1, raw.size() - 1):
				sm[i] = (raw[i - 1] + raw[i] * 2.0 + raw[i + 1]) / 4.0
			raw = sm.duplicate()
		for p in raw:
			out.append(p + Vector3(0, 0.03, 0))
	out.append(to)
	return out

func _basis_up(up: Vector3) -> Basis:
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(up).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, -z).orthonormalized()

func _build_alien() -> void:
	var sc: PackedScene = load("res://assets/alien.glb")
	alien = Node3D.new()
	alien_body = Node3D.new()
	alien.add_child(alien_body)
	var inst := sc.instantiate() as Node3D
	var h := float(data["alien"]["height"])
	inst.scale = Vector3.ONE * (h / 0.977)
	alien_body.add_child(inst)
	add_child(alien)
	alien_pos = _v3(data["alien"]["pos"])
	alien.position = alien_pos
	# progress ring shown above the alien while it works
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled;
uniform float progress = 0.0;
uniform vec4 col_fill : source_color = vec4(1.0, 0.82, 0.25, 1.0);
uniform vec4 col_bg : source_color = vec4(0.08, 0.1, 0.18, 0.8);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p) * 2.0;
	float ang = atan(p.x, -p.y);
	if (ang < 0.0) { ang += 6.2831853; }
	float a = ang / 6.2831853;
	float ring = smoothstep(0.58, 0.64, r) * (1.0 - smoothstep(0.95, 1.0, r));
	vec4 c = a <= progress ? col_fill : col_bg;
	ALBEDO = c.rgb;
	ALPHA = c.a * ring;
}
"""
	work_mat = ShaderMaterial.new()
	work_mat.shader = sh
	work_ring = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.7, 0.7)
	work_ring.mesh = qm
	work_ring.material_override = work_mat
	work_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	work_ring.visible = false
	add_child(work_ring)

# ---------------------------------------------------------------- alien orders (walk, work, queue)
func _nav_path(a: String, b: String) -> Dictionary:
	var paths: Dictionary = nav["paths"]
	var out := PackedVector3Array()
	if paths.has(a + "|" + b):
		var e: Dictionary = paths[a + "|" + b]
		for p in e["pts"]:
			out.append(_v3(p))
		return {"pts": out, "hop": int(e["hop"])}
	if paths.has(b + "|" + a):
		var e2: Dictionary = paths[b + "|" + a]
		var pts: Array = e2["pts"]
		for i in range(pts.size() - 1, -1, -1):
			out.append(_v3(pts[i]))
		var h := int(e2["hop"])
		return {"pts": out, "hop": (pts.size() - 2 - h) if h >= 0 else -1}
	return {"pts": out, "hop": -1}

func _set_marker_reserved(sd: SlotData, on: bool) -> void:
	if on:
		sd.marker.visible = true
		sd.ring_mi.material_override = mat_marker_res
		sd.disc_mi.material_override = mat_marker_res_disc
	else:
		sd.ring_mi.material_override = sd.ring_mat
		sd.disc_mi.material_override = sd.disc_mat
		sd.marker.visible = not sd.built

func _refresh_queue_labels() -> void:
	for s in slots:
		var sd0: SlotData = s
		if sd0.qlabel:
			sd0.qlabel.visible = false
	for i in orders.size():
		var o: Dictionary = orders[i]
		var sd: SlotData = o["slot"]
		if sd.qlabel == null:
			var l := Label3D.new()
			l.font_size = 64
			l.outline_size = 12
			l.pixel_size = 0.0045
			l.outline_size = 14
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.modulate = Color(0.8, 0.95, 1.0)
			add_child(l)
			l.global_position = sd.pos + Vector3(0, 0.8, 0)
			sd.qlabel = l
		sd.qlabel.text = str(i + 1)
		sd.qlabel.visible = true

func order_build(sd: SlotData) -> bool:
	var cost := TREE_COST if sd.type == "tree" else CANNON_COST
	if sd.built or sd.reserved or goo < cost or state == "over" or state == "won":
		return false
	goo -= cost
	sd.reserved = true
	orders.append({"kind": "build", "slot": sd, "cannon": null})
	_set_marker_reserved(sd, true)
	_spawn_floater(sd.pos + Vector3(0, 0.9, 0), "-%d" % cost, Color(1, 0.8, 0.4))
	_refresh_queue_labels()
	if orders.size() > 1:
		_show_toast("Queued - the alien will get to it (#%d)" % orders.size(), 1.8)
	_update_hud()
	return true

func order_upgrade(cd: CannonData) -> bool:
	# v3: upgrades start right away at the cannon; the alien keeps doing its own jobs
	if cd == null or cd.level >= 3 or cd.upgrade_t > 0.0 or state == "over" or state == "won":
		return false
	var uc: int = UPGRADE_COSTS[cd.level - 1]
	if goo < uc:
		return false
	goo -= uc
	cd.upgrade_t = UPGRADE_TIME
	if cd.ring == null:
		cd.ring = MeshInstance3D.new()
		cd.ring.mesh = work_ring.mesh
		cd.ring_mat = work_mat.duplicate()
		cd.ring.material_override = cd.ring_mat
		cd.ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cd.ring)
		cd.ring.global_position = cd.slot.pos + Vector3(0, 1.05, 0)
	cd.ring.visible = true
	cd.ring_mat.set_shader_parameter("progress", 0.0)
	_spawn_floater(cd.slot.pos + Vector3(0, 0.9, 0), "-%d" % uc, Color(1, 0.8, 0.4))
	_update_hud()
	return true

func _clear_orders() -> void:
	orders.clear()
	for s in slots:
		var sd: SlotData = s
		sd.reserved = false
		if sd.qlabel:
			sd.qlabel.visible = false
		_set_marker_reserved(sd, false)
		if not sd.built:
			sd.marker.visible = false
	alien_state = "idle"
	work_ring.visible = false
	for c in cannons:
		var cd: CannonData = c
		cd.upgrade_t = 0.0
		if cd.ring:
			cd.ring.visible = false

func _start_next_order() -> void:
	var o: Dictionary = orders[0]
	var sd: SlotData = o["slot"]
	alien_face = sd.pos
	alien_work_total = BUILD_TIME
	alien_work_t = 0.0
	alien_pts = PackedVector3Array()
	alien_hop_i = -1
	alien_i = 1
	var stop := ALIEN_STOP_TREE if sd.type == "tree" else ALIEN_STOP_CANNON
	if alien_pos.distance_to(sd.pos) > stop + 0.1:
		var raw := _plateau_path(alien_pos, sd.pos)
		var endi := raw.size() - 1
		while endi > 0 and raw[endi].distance_to(sd.pos) < stop:
			endi -= 1
		for i in range(0, endi + 1):
			alien_pts.append(raw[i])
	if alien_pts.size() >= 2:
		alien_state = "run"
	else:
		alien_state = "work"
	alien_node_name = sd.id

func _surface_basis(up: Vector3, yaw: float) -> Basis:
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var f := fwd - up * fwd.dot(up)
	if f.length() < 0.01:
		f = Vector3.RIGHT - up * up.x
	f = f.normalized()
	var x := up.cross(f).normalized()
	return Basis(x, up, f)

func _alien_ground_update(dt: float) -> void:
	align_dbg_t -= dt
	var fp := _footprint(Vector3(alien_pos.x, alien_pos.y + 0.3, alien_pos.z), ALIEN_FOOT, 1.2)
	if fp["ok"]:
		alien_ground = fp["pos"]
		alien_ground_ok = true
		var target: Vector3 = Vector3.UP.slerp(fp["normal"], tilt_k) if tilt_k > 0.0 else Vector3.UP
		var k := 1.0 - exp(-dt / TILT_TAU)
		alien_up = alien_up.slerp(target, k).normalized()
		if align_dbg and align_dbg_t <= 0.0:
			align_dbg_t = 0.5
			print("ALIGN alien state=%s ground_angle=%.0f up_angle=%.0f dy=%.3f" % [alien_state, rad_to_deg(acos(clampf((fp["normal"] as Vector3).y, -1, 1))), rad_to_deg(acos(clampf(alien_up.y, -1, 1))), alien_ground.y - alien_pos.y])

func _alien_update(dt: float) -> void:
	_alien_ground_update(dt)
	if alien_state == "idle":
		if orders.size() > 0:
			_start_next_order()
	if alien_state == "run":
		var move := ALIEN_SPEED * dt
		while move > 0.0 and alien_i < alien_pts.size() and alien_state == "run":
			if alien_hop_i >= 0 and alien_i == alien_hop_i + 1:
				alien_state = "hop"
				alien_hop_t = 0.0
				alien_hop_from = alien_pos
				alien_hop_to = alien_pts[alien_i]
				break
			var tgt := alien_pts[alien_i]
			var d := alien_pos.distance_to(tgt)
			var dirv := tgt - alien_pos
			if Vector2(dirv.x, dirv.z).length() > 0.001:
				alien_yaw = lerp_angle(alien_yaw, atan2(dirv.x, dirv.z), minf(1.0, dt * 14.0))
			if d <= move:
				alien_pos = tgt
				move -= d
				alien_i += 1
			else:
				alien_pos += dirv / d * move
				move = 0.0
		if alien_state == "run" and alien_i >= alien_pts.size():
			alien_state = "work"
			alien_work_t = 0.0
	elif alien_state == "hop":
		alien_hop_t += dt / HOP_TIME
		var f := clampf(alien_hop_t, 0.0, 1.0)
		alien_pos = alien_hop_from.lerp(alien_hop_to, f) + Vector3(0, sin(f * PI) * 0.9, 0)
		var dh := alien_hop_to - alien_hop_from
		alien_yaw = lerp_angle(alien_yaw, atan2(dh.x, dh.z), minf(1.0, dt * 14.0))
		if f >= 1.0:
			alien_pos = alien_hop_to
			alien_i += 1
			alien_hop_i = -1
			alien_state = "run"
	elif alien_state == "work":
		var to := alien_face - alien_pos
		alien_yaw = lerp_angle(alien_yaw, atan2(to.x, to.z), minf(1.0, dt * 12.0))
		alien_work_t += dt
		if alien_work_t >= alien_work_total:
			_finish_order()

func _finish_order() -> void:
	var o: Dictionary = orders.pop_front()
	var sd: SlotData = o["slot"]
	sd.reserved = false
	if o["kind"] == "build":
		build(sd)
		_spawn_floater(sd.pos + Vector3(0, 1.3, 0), "Planted!" if sd.type == "tree" else "Built!", Color(1, 1, 0.7))
	else:
		_finish_upgrade(o["cannon"])
	_set_marker_reserved(sd, false)
	alien_state = "idle"
	work_ring.visible = false
	_refresh_queue_labels()
	_update_hud()

func _update_alien_visuals(delta: float) -> void:
	alien_anim_t += delta
	var t := alien_anim_t
	var bob := 0.0
	var lean := 0.0
	var sway := 0.0
	var sq := 1.0
	var yaw_add := 0.0
	if alien_state == "run":
		var w := t * 16.0
		bob = 0.13 * absf(sin(w))
		lean = 0.3
		sway = 0.12 * sin(w)
		sq = 1.0 + 0.05 * sin(w * 2.0)
	elif alien_state == "hop":
		lean = -0.15
		sq = 1.1
	elif alien_state == "work":
		var w2 := t * 11.0
		bob = 0.05 * absf(sin(w2))
		lean = 0.15 + 0.4 * maxf(0.0, sin(w2))
		sway = 0.06 * sin(w2 * 0.5)
		sq = 1.0 - 0.06 * maxf(0.0, sin(w2))
	else:
		bob = 0.015 * absf(sin(t * 2.2))
		sway = 0.06 * sin(t * 1.1)
		yaw_add = 0.25 * sin(t * 0.6)
		sq = 1.0 + 0.03 * sin(t * 4.4)
	var gy := alien_pos.y
	if alien_ground_ok and alien_state != "hop":
		gy = alien_ground.y
	var ab := _surface_basis(alien_up, alien_yaw + yaw_add)
	alien.global_transform = Transform3D(ab, Vector3(alien_pos.x, gy, alien_pos.z))
	alien_body.position = Vector3(0, bob, 0)
	alien_body.rotation = Vector3(lean, 0, sway)
	var xz := 1.0 / sqrt(sq)
	alien_body.scale = Vector3(xz, sq, xz)
	if alien_state == "work":
		work_ring.visible = true
		work_ring.global_position = alien_pos + Vector3(0, 1.3, 0)
		work_mat.set_shader_parameter("progress", clampf(alien_work_t / alien_work_total, 0.0, 1.0))
	else:
		work_ring.visible = false

# ---------------------------------------------------------------- UI
func _sb(c: Color, r := 22) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func _style_button(b: Button, c: Color) -> void:
	b.add_theme_stylebox_override("normal", _sb(c))
	b.add_theme_stylebox_override("hover", _sb(c.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", _sb(c.darkened(0.15)))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.45, 0.45, 0.5, 0.85)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.9, 0.9, 0.9))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_font_size_override("font_size", 34)
	b.focus_mode = Control.FOCUS_NONE

func _label(t: String, size := 30) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 6)
	return l

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	# top bar
	top_panel = PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", _sb(Color(0.12, 0.16, 0.25, 0.72), 26))
	top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_left = 14
	top_panel.offset_right = -14
	top_panel.offset_top = 14
	root.add_child(top_panel)
	var vb := VBoxContainer.new()
	top_panel.add_child(vb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)
	goo_label = _label("Goo 100", 36)
	goo_label.add_theme_color_override("font_color", Color(0.65, 1.0, 0.45))
	goo_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(goo_label)
	wave_label = _label("Wave 1/5", 36)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(wave_label)
	var hprow := HBoxContainer.new()
	hprow.add_theme_constant_override("separation", 12)
	vb.add_child(hprow)
	hp_label = _label("Tower 20/20", 28)
	hp_label.custom_minimum_size = Vector2(210, 0)
	hprow.add_child(hp_label)
	hp_bar = ProgressBar.new()
	hp_bar.max_value = TOWER_MAX_HP
	hp_bar.value = TOWER_MAX_HP
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(0, 30)
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_bar.add_theme_stylebox_override("background", _sb(Color(0.25, 0.1, 0.1, 0.9), 12))
	var fill := _sb(Color(0.95, 0.35, 0.3), 12)
	fill.content_margin_top = 0
	fill.content_margin_bottom = 0
	hp_bar.add_theme_stylebox_override("fill", fill)
	hprow.add_child(hp_bar)
	ui_blockers.append(top_panel)
	# hint
	hint = _label("Swipe to turn the hill. Tap a glowing spot to build.", 26)
	hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hint.offset_top = 150
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2, 0.95))
	hint.add_theme_constant_override("outline_size", 12)
	root.add_child(hint)
	# toast
	toast = _label("", 30)
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast.offset_top = 200
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD
	toast.add_theme_color_override("font_color", Color(1, 0.95, 0.6))
	toast.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2, 0.95))
	toast.add_theme_constant_override("outline_size", 12)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast)
	# start button
	start_btn = Button.new()
	_style_button(start_btn, Color(0.2, 0.62, 0.3))
	start_btn.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	start_btn.offset_left = 60
	start_btn.offset_right = -60
	start_btn.offset_top = -130
	start_btn.offset_bottom = -36
	start_btn.pressed.connect(_on_start_pressed)
	root.add_child(start_btn)
	ui_blockers.append(start_btn)
	# build popup
	popup = PanelContainer.new()
	popup.add_theme_stylebox_override("panel", _sb(Color(0.12, 0.16, 0.25, 0.9), 26))
	popup.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	popup.offset_left = 30
	popup.offset_right = -30
	popup.offset_top = -380
	popup.offset_bottom = -150
	root.add_child(popup)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	popup.add_child(pv)
	popup_title = _label("", 36)
	pv.add_child(popup_title)
	popup_info = _label("", 26)
	popup_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	pv.add_child(popup_info)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 16)
	pv.add_child(ph)
	popup_build = Button.new()
	_style_button(popup_build, Color(0.85, 0.55, 0.15))
	popup_build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	popup_build.custom_minimum_size = Vector2(0, 86)
	popup_build.pressed.connect(_on_build_pressed)
	ph.add_child(popup_build)
	popup_close = Button.new()
	popup_close.text = "X"
	_style_button(popup_close, Color(0.35, 0.38, 0.48))
	popup_close.custom_minimum_size = Vector2(170, 86)
	popup_close.pressed.connect(_close_popup)
	ph.add_child(popup_close)
	popup.visible = false
	# small non-blocking label shown next to the ghost while dragging it
	drag_label = _label("", 28)
	drag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drag_label.add_theme_stylebox_override("normal", _sb(Color(0.1, 0.12, 0.2, 0.82), 16))
	drag_label.visible = false
	root.add_child(drag_label)
	ui_blockers.append(popup)
	# overlay (game over / win)
	overlay = PanelContainer.new()
	overlay.add_theme_stylebox_override("panel", _sb(Color(0.1, 0.12, 0.2, 0.92), 30))
	overlay.anchor_left = 0.0
	overlay.anchor_right = 1.0
	overlay.anchor_top = 0.5
	overlay.anchor_bottom = 0.5
	overlay.offset_left = 70
	overlay.offset_right = -70
	overlay.offset_top = -210
	overlay.offset_bottom = 210
	root.add_child(overlay)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 20)
	ov.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay.add_child(ov)
	overlay_title = _label("", 56)
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov.add_child(overlay_title)
	overlay_info = _label("", 28)
	overlay_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	ov.add_child(overlay_info)
	var rb := Button.new()
	rb.text = "Restart"
	_style_button(rb, Color(0.2, 0.62, 0.3))
	rb.custom_minimum_size = Vector2(0, 96)
	rb.pressed.connect(_on_restart)
	ov.add_child(rb)
	overlay.visible = false
	ui_blockers.append(overlay)

func _ui_blocks(p: Vector2) -> bool:
	for c in ui_blockers:
		var ctl := c as Control
		if ctl.visible and ctl.get_global_rect().has_point(p):
			return true
	return false

func _show_toast(t: String, dur := 2.5) -> void:
	toast.text = t
	toast_t = dur
	toast.modulate.a = 1.0

func _update_hud() -> void:
	goo_label.text = "Goo %d" % goo
	hp_bar.value = tower_hp
	hp_label.text = "Tower %d/%d" % [tower_hp, TOWER_MAX_HP]
	wave_label.text = "Wave %d/%d" % [mini(wave_idx + 1, WAVES.size()), WAVES.size()]
	if state == "build":
		start_btn.disabled = false
		var word := "Start" if wave_idx == 0 else "Next"
		start_btn.text = "%s Wave %d  (%ds)" % [word, wave_idx + 1, int(ceil(countdown))]
	elif state == "wave":
		start_btn.disabled = true
		start_btn.text = "Ants left: %d" % (spawn_queue.size() + ants.size())
	else:
		start_btn.disabled = true
		start_btn.visible = false
	if popup.visible and selected:
		_refresh_popup()
	elif popup.visible and ghost_active:
		_refresh_ghost_popup()

# ---------------------------------------------------------------- popup / build
func _select_slot(sd: SlotData) -> void:
	_close_popup()
	selected = sd
	popup.visible = true
	hint.visible = false
	select_ring.visible = true
	select_ring.global_position = sd.pos + Vector3(0, 0.08, 0)
	var sc := sd.radius / 0.5 * 1.25
	select_ring.scale = Vector3(sc, 1, sc)
	if sd.type == "cannon":
		range_ring.visible = true
		range_ring.global_position = sd.pos + Vector3(0, 0.25, 0)
	else:
		range_ring.visible = false
	_refresh_popup()

func _refresh_popup() -> void:
	var sd := selected
	if sd.reserved:
		popup_title.text = ("Tree " if sd.type == "tree" else "Cannon ") + sd.id + " - queued"
		popup_info.text = "Already paid. The alien will get to it in order."
		popup_build.visible = false
		return
	if sd.built:
		popup_title.text = ("Tree " if sd.type == "tree" else "Cannon ") + sd.id
		if sd.type == "tree":
			popup_info.text = "Makes a Goo orb every %ds. Tap orbs to collect them." % int(ORB_INTERVAL)
			popup_build.visible = false
		else:
			var cd := _cannon_at(sd)
			popup_title.text = "Cannon %s  (Lv %d)" % [sd.id, cd.level]
			if cd.upgrade_t > 0.0:
				popup_info.text = "Upgrading... (%.1fs)" % cd.upgrade_t
				popup_build.visible = false
			elif cd.level >= 3:
				popup_info.text = "Max level. Damage %d per shot." % int(LEVEL_DAMAGE[2])
				popup_build.visible = false
			else:
				var uc: int = UPGRADE_COSTS[cd.level - 1]
				popup_info.text = "Upgrade: damage %d -> %d, faster shots." % [int(LEVEL_DAMAGE[cd.level - 1]), int(LEVEL_DAMAGE[cd.level])]
				popup_build.visible = true
				popup_build.disabled = goo < uc
				popup_build.text = ("Upgrade - %d Goo" % uc) if goo >= uc else ("Need %d Goo" % uc)
	else:
		popup_build.visible = true
		var cost := TREE_COST if sd.type == "tree" else CANNON_COST
		if sd.type == "tree":
			popup_title.text = "Plant Tree  (spot %s)" % sd.id
			popup_info.text = "Grows a Goo orb every %ds." % int(ORB_INTERVAL)
		else:
			popup_title.text = "Cannon %s" % sd.id
			popup_info.text = "Lobs splash shells at ants inside the yellow ring."
		if goo >= cost:
			popup_build.text = "Build - %d Goo" % cost
			popup_build.disabled = false
		else:
			popup_build.text = "Need %d Goo" % cost
			popup_build.disabled = true

func _close_popup() -> void:
	popup.visible = false
	ghost_active = false
	ghost_off_top = false
	if drag_label:
		drag_label.visible = false
	if ghost:
		ghost.visible = false
	selected = null
	range_ring.visible = false
	select_ring.visible = false

func _on_build_pressed() -> void:
	if ghost_active:
		if ghost_problem == "":
			place_cannon(ghost_pos)
		_close_popup()
		return
	if selected and not selected.built:
		order_build(selected)
	elif selected and selected.type == "cannon":
		order_upgrade(_cannon_at(selected))
	_close_popup()

func _cannon_at(sd: SlotData) -> CannonData:
	for c in cannons:
		if (c as CannonData).slot == sd:
			return c
	return null

func _finish_upgrade(cd: CannonData) -> void:
	cd.level += 1
	if cd.mi:
		cd.mi.material_override = mat_vcol_lv[cd.level - 1]
	if cd.mi2:
		cd.mi2.material_override = mat_vcol_lv[cd.level - 1]
	_spawn_floater(cd.muzzle + Vector3(0, 0.6, 0), "Lv %d!" % cd.level, Color(1, 0.9, 0.4))
	_update_hud()

func build(sd: SlotData) -> bool:
	# called when the alien finishes the job (Goo was already spent when the order was placed)
	if sd.built:
		return false
	sd.built = true
	sd.marker.visible = false
	var tilt := _tilt_basis(sd.normal)
	var upv := _up_of(tilt)
	# thin pad along the surface normal, sunk into the ground so the base looks seated on slopes
	var pad := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = sd.radius * (0.8 if sd.type == "tree" else 0.95)
	pm.bottom_radius = sd.radius * (0.85 if sd.type == "tree" else 1.0)
	pm.height = 0.36
	pm.radial_segments = 16
	pad.mesh = pm
	pad.material_override = mat_pad
	add_child(pad)
	pad.global_transform = Transform3D(tilt, sd.pos - upv * 0.2)
	pad.visible = false
	var top := sd.pos + upv * 0.005
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = top
	var mi: MeshInstance3D = null
	var cm := {}
	if sd.type == "tree":
		var model := tree_scene.instantiate() as Node3D
		model.scale = Vector3.ONE * float(data["scale"])
		mi = _first_mesh(model)
		if mi:
			mi.material_override = mat_vcol
		holder.add_child(model)
	else:
		cm = _make_cannon_model(mat_vcol_lv[0])
		holder.add_child(cm["root"])
		mi = cm["mi"]
	holder.scale = Vector3.ONE * 0.2
	var tw := create_tween()
	tw.tween_property(holder, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sd.obj = holder
	if sd.type == "tree":
		var td := TreeData.new()
		td.slot = sd
		td.node = holder
		holder.basis = tilt
		td.timer = ORB_INTERVAL * 0.6
		trees.append(td)
	else:
		var cd := CannonData.new()
		cd.slot = sd
		cd.node = holder
		cd.muzzle = top + Vector3(0, 0.3, 0)
		var dir := (door - top)
		cd.yaw = atan2(-dir.x, -dir.z)
		cd.mi = mi
		cd.mi2 = cm["mi2"]
		cd.barrel = cm["barrel"]
		cd.tilt = tilt
		holder.basis = cd.tilt * Basis(Vector3.UP, cd.yaw)
		cannons.append(cd)
	_update_hud()
	return true

# ---------------------------------------------------------------- waves
func _on_start_pressed() -> void:
	start_wave()

func start_wave() -> void:
	if state != "build":
		return
	_close_popup()
	hint.visible = false
	var w: Dictionary = WAVES[wave_idx]
	spawn_queue.clear()
	var count := int(w["count"])
	var n_climb := int(round(count * float(w["climb"]))) if next_dirs.size() > 0 else 0
	var rts: Array = []
	for i in count:
		rts.append(next_dirs[i % next_dirs.size()] if i < n_climb else 0)
	for i in range(rts.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = rts[i]
		rts[i] = rts[j]
		rts[j] = tmp
	for i in count:
		spawn_queue.append({"route": rts[i], "hp": float(w["hp"]), "speed": float(w["speed"]) * rng.randf_range(0.92, 1.08), "boss": false})
	var nb := int(w["boss"])
	for b in nb:
		var at := int(spawn_queue.size() * (0.45 + 0.5 * float(b) / maxf(1.0, nb)))
		var br: int = 0 if next_dirs.is_empty() or b % 2 == 0 else next_dirs[rng.randi() % next_dirs.size()]
		spawn_queue.insert(at, {"route": br, "hp": float(w["hp"]) * 6.0, "speed": float(w["speed"]) * 0.75, "boss": true})
	spawn_timer = 0.3
	state = "wave"
	if next_dirs.is_empty():
		_show_toast("Wave %d! Ants coming up the stairs" % (wave_idx + 1), 3.5)
	else:
		_show_toast("Wave %d! Stairs + %d ants climbing from %d sides" % [wave_idx + 1, n_climb, next_dirs.size()], 3.5)
	if autoplay != "":
		print("AUTOPLAY wave_start=%d t=%.0f goo=%d hp=%d cannons=%d trees=%d climbers=%d dirs=%s" % [wave_idx + 1, game_time, goo, tower_hp, cannons.size(), trees.size(), n_climb, str(next_dirs)])
	_update_route_indicators()
	_update_hud()

func _update_route_indicators() -> void:
	var active: Array = []
	if wave_idx < WAVES.size() and (state == "build" or state == "wave"):
		active = [0]
		active.append_array(next_dirs)
	for i in routes.size():
		var rd: RouteData = routes[i]
		var on := active.has(i)
		rd.arrow.visible = on
		rd.ribbon.visible = on

func _spawn_ant(q: Dictionary) -> void:
	var a := AntData.new()
	a.route = int(q["route"])
	a.hp = float(q["hp"])
	a.max_hp = a.hp
	a.speed = float(q["speed"])
	a.boss = bool(q["boss"])
	a.lateral = rng.randf_range(-0.11, 0.11)
	a.phase = rng.randf() * TAU
	a.node = MeshInstance3D.new()
	a.node.mesh = ant_mesh
	a.node.material_override = mat_boss if a.boss else mat_ant
	a.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(a.node)
	ants.append(a)
	_place_ant(a)

func _route_sample(rd: RouteData, d: float) -> Array:
	d = clampf(d, 0.0, rd.length)
	var lo := 0
	var hi := rd.cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if rd.cum[mid] <= d:
			lo = mid
		else:
			hi = mid
	var seg := rd.cum[hi] - rd.cum[lo]
	var t := 0.0 if seg <= 0.0 else (d - rd.cum[lo]) / seg
	var p := rd.pts[lo].lerp(rd.pts[hi], t)
	var n := rd.nrm[lo].lerp(rd.nrm[hi], t).normalized()
	var f := (rd.pts[hi] - rd.pts[lo]).normalized()
	return [p, f, n]

func _place_ant(a: AntData) -> void:
	var rd: RouteData = routes[a.route]
	var s := _route_sample(rd, a.dist)
	var p: Vector3 = s[0]
	var f: Vector3 = s[1]
	var n: Vector3 = s[2]
	var y := (n - f * n.dot(f))
	if y.length() < 0.01:
		y = Vector3.UP
	y = y.normalized()
	var x := y.cross(f).normalized()
	var taper := clampf(a.dist / 1.0, 0.0, 1.0) * clampf((rd.length - a.dist) / 1.5, 0.0, 1.0)
	var lat := (a.lateral + 0.035 * sin(game_time * 2.3 + a.phase)) * taper
	var b := Basis(x, y, f)
	b = b.rotated(y, 0.18 * sin(game_time * 16.0 + a.phase))
	var size_f := (1.7 if a.boss else 1.0) * ANT_BASE_SCALE * dbg_ant_scale
	var sc := size_f * float(data["scale"])
	a.pos = p + x * lat + y * (ANT_HOVER * size_f)
	a.node.global_transform = Transform3D(b.scaled_local(Vector3.ONE * sc), a.pos)

func _damage_ant(a: AntData, dmg: float) -> void:
	if a.dead:
		return
	a.hp -= dmg
	a.flash = 0.08
	a.node.material_override = mat_flash
	if a.hp <= 0.0:
		a.dead = true
		kills += 1
		var rew := BOSS_REWARD if a.boss else KILL_REWARD
		goo += rew
		_spawn_floater(a.pos + Vector3(0, 0.3, 0), "+%d" % rew, Color(0.6, 1.0, 0.4))
		a.node.queue_free()
		ants.erase(a)
		_update_hud()

func _ant_reached(a: AntData) -> void:
	a.dead = true
	var dmg := 5 if a.boss else 1
	tower_hp = maxi(0, tower_hp - dmg)
	leaks += 1
	shake = 0.25
	_spawn_floater(door + Vector3(0, 0.8, 0), "-%d HP" % dmg, Color(1, 0.4, 0.35))
	a.node.queue_free()
	ants.erase(a)
	_update_hud()
	if tower_hp <= 0:
		_end_game(false)

func _end_game(won: bool) -> void:
	state = "won" if won else "over"
	_clear_orders()
	_close_popup()
	_update_route_indicators()
	overlay.visible = true
	if won:
		overlay_title.text = "You win!"
		overlay_info.text = "All %d waves beaten.\nTower HP %d/%d, ants squashed: %d" % [WAVES.size(), tower_hp, TOWER_MAX_HP, kills]
	else:
		overlay_title.text = "Game over"
		overlay_info.text = "The ants took the tower on wave %d.\nAnts squashed: %d" % [wave_idx + 1, kills]
	_update_hud()
	if autoplay != "":
		print("AUTOPLAY_RESULT strategy=%s result=%s wave=%d hp=%d kills=%d leaks=%d goo=%d built=%d time=%.0f shots=%d planfail=%d early=%d" % [autoplay, state, wave_idx + 1, tower_hp, kills, leaks, goo, cannons.size() + trees.size(), game_time, shots_fired, plan_fails, shells_early])

func _on_restart() -> void:
	get_tree().reload_current_scene()

# ---------------------------------------------------------------- effects
func _spawn_floater(p: Vector3, t: String, c: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 72
	l.outline_size = 16
	l.pixel_size = 0.005
	l.modulate = c
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	add_child(l)
	l.global_position = p
	var fl := Floater.new()
	fl.node = l
	fl.life = 1.1
	floaters.append(fl)

func _spawn_orb(td: TreeData) -> void:
	var o := OrbData.new()
	o.node = MeshInstance3D.new()
	o.node.mesh = mesh_orb
	o.node.material_override = mat_orb
	add_child(o.node)
	var off := Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))
	o.base = td.slot.pos + _up_of(_tilt_basis(td.slot.normal)) * 1.45 + off
	o.life = ORB_LIFE
	o.value = ORB_VALUE
	o.node.global_position = o.base
	orbs.append(o)

func collect_orb(o: OrbData, tapped: bool) -> void:
	goo += o.value
	_spawn_floater(o.node.global_position + Vector3(0, 0.3, 0), "+%d" % o.value, Color(0.6, 1.0, 0.4))
	o.node.queue_free()
	orbs.erase(o)
	_update_hud()

# ---------------------------------------------------------------- simulation
func step(dt: float) -> void:
	game_time += dt
	if state == "build":
		countdown -= dt
		if countdown <= 0.0:
			start_wave()
	if state == "build" or state == "wave":
		_alien_update(dt)
		# spawning
		if state == "wave" and spawn_queue.size() > 0:
			spawn_timer -= dt
			if spawn_timer <= 0.0:
				_spawn_ant(spawn_queue.pop_front())
				spawn_timer = float(WAVES[wave_idx]["gap"])
		# ants
		for a in ants.duplicate():
			var ad: AntData = a
			if ad.dead:
				continue
			ad.dist += ad.speed * dt
			if ad.flash > 0.0:
				ad.flash -= dt
				if ad.flash <= 0.0:
					ad.node.material_override = mat_boss if ad.boss else mat_ant
			if ad.dist >= (routes[ad.route] as RouteData).length:
				_ant_reached(ad)
				if state == "over":
					return
			else:
				_place_ant(ad)
		# cannons
		for c in cannons:
			var cd: CannonData = c
			cd.cooldown -= dt
			cd.recoil = maxf(0.0, cd.recoil - dt * 3.0)
			if cd.upgrade_t > 0.0:
				cd.upgrade_t -= dt
				cd.ring_mat.set_shader_parameter("progress", clampf(1.0 - cd.upgrade_t / UPGRADE_TIME, 0.0, 1.0))
				if cd.upgrade_t <= 0.0:
					cd.upgrade_t = 0.0
					cd.ring.visible = false
					_finish_upgrade(cd)
			cd.plan_timer -= dt
			if cd.plan_timer <= 0.0 or (not cd.plan.is_empty() and (cd.plan["ant"] as AntData).dead):
				cd.plan_timer = 0.15
				cd.plan = _pick_plan(cd)
			if not cd.plan.is_empty():
				var al := _aim_local(cd, cd.plan["dir"])
				cd.yaw = lerp_angle(cd.yaw, al.x, minf(1.0, dt * 10.0))
				cd.pitch = lerpf(cd.pitch, al.y, minf(1.0, dt * 10.0))
				if cd.cooldown <= 0.0 and absf(angle_difference(cd.yaw, al.x)) < 0.12 and absf(cd.pitch - al.y) < 0.12:
					cd.cooldown = LEVEL_INTERVAL[cd.level - 1]
					cd.recoil = 1.0
					_fire(cd, cd.plan)
					cd.plan = {}
					cd.plan_timer = 0.0
			if cd.barrel:
				cd.barrel.rotation.x = -(cd.pitch - barrel_rest)
			var sc := cd.node.scale
			if sc.x > 0.99 or cd.recoil > 0.0:
				sc = Vector3(1.0, 1.0 - 0.08 * cd.recoil, 1.0)
			cd.node.basis = cd.tilt * Basis(Vector3.UP, cd.yaw) * Basis.from_scale(sc)
		# shells follow a planned curve and burst on first contact
		for p in projs.duplicate():
			var pd: ProjData = p
			pd.t += dt
			var u := clampf(pd.t / pd.flight, 0.0, 1.0)
			var prev: Vector3 = pd.node.global_position
			var np := _bez(pd.start, pd.ctrl, pd.endp, u)
			var burst := u >= 1.0
			if pd.t > 0.06:
				var h := _ray(prev, np)
				if not h.is_empty():
					np = h["position"]
					burst = true
					if np.distance_to(pd.endp) > 0.8:
						shells_early += 1
					else:
						shells_hit_target += 1
			pd.node.global_position = np
			if autoplay == "" or shots_dir != "":
				var tr := Puff.new()
				tr.trail = true
				tr.life = trail_life
				tr.node = MeshInstance3D.new()
				tr.node.mesh = mesh_puff
				tr.node.material_override = mat_trail
				tr.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(tr.node)
				tr.node.global_position = np
				tr.node.scale = Vector3.ONE * 0.15
				puffs.append(tr)
			if burst:
				_splash(np, pd.dmg)
				pd.node.queue_free()
				projs.erase(pd)
		# trees -> orbs
		for t in trees:
			var td: TreeData = t
			td.timer -= dt
			if td.timer <= 0.0:
				td.timer = ORB_INTERVAL
				_spawn_orb(td)
		for o in orbs.duplicate():
			var od: OrbData = o
			od.life -= dt
			od.node.global_position = od.base + Vector3(0, 0.08 * sin(game_time * 3.0 + od.base.x * 5.0), 0)
			if od.life <= 0.0:
				collect_orb(od, false)
		# wave end
		if state == "wave" and spawn_queue.is_empty() and ants.is_empty():
			wave_idx += 1
			var bonus := 15 + 5 * wave_idx
			goo += bonus
			if autoplay != "":
				print("AUTOPLAY wave_clear=%d t=%.0f hp=%d kills=%d leaks=%d goo=%d" % [wave_idx, game_time, tower_hp, kills, leaks, goo])
			if wave_idx >= WAVES.size():
				_end_game(true)
			else:
				state = "build"
				countdown = BETWEEN_COUNTDOWN
				_roll_dirs()
				if next_dirs.is_empty():
					_show_toast("Wave cleared! +%d Goo bonus" % bonus, 3.0)
				else:
					_show_toast("Wave cleared! +%d Goo. Next: ants climb from %d sides (red arrows)" % [bonus, next_dirs.size()], 3.5)
				_update_route_indicators()
			_update_hud()
	for pf in puffs.duplicate():
		var pu: Puff = pf
		pu.life -= dt
		if pu.trail:
			pu.node.scale = Vector3.ONE * 0.15 * clampf(pu.life / minf(trail_life, 0.6), 0.0, 1.0)
		else:
			var k := 1.0 - clampf(pu.life / 0.3, 0.0, 1.0)
			pu.node.scale = Vector3.ONE * lerpf(0.3, SPLASH_RADIUS * 2.0, k)
		if pu.life <= 0.0:
			pu.node.queue_free()
			puffs.erase(pu)
	# floaters
	for f in floaters.duplicate():
		var fd: Floater = f
		fd.life -= dt
		fd.node.global_position += Vector3(0, dt * 0.7, 0)
		fd.node.modulate.a = clampf(fd.life / 0.5, 0.0, 1.0)
		if fd.life <= 0.0:
			fd.node.queue_free()
			floaters.erase(fd)

func _muzzle_at(cd: CannonData, yaw: float, pitch: float) -> Vector3:
	var tip := Basis(Vector3.RIGHT, -(pitch - barrel_rest)) * barrel_tip
	return cd.slot.pos + _up_of(cd.tilt) * 0.005 + cd.tilt * (Basis(Vector3.UP, yaw) * (cannon_pivot + tip))

func _aim_local(cd: CannonData, dir: Vector3) -> Vector2:
	var l := cd.tilt.inverse() * dir
	var hz := Vector2(l.x, l.z).length()
	var yaw := atan2(l.x, l.z) if hz > 0.02 else cd.yaw
	return Vector2(yaw, clampf(atan2(l.y, hz), 0.05, 1.45))

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	return get_world_3d().direct_space_state.intersect_ray(q)

func _bez(s0: Vector3, c: Vector3, e: Vector3, u: float) -> Vector3:
	var w := 1.0 - u
	return s0 * (w * w) + c * (2.0 * w * u) + e * (u * u)

# true when the whole curve stays out of the hill/tower collision until the target area
func _path_clear(s0: Vector3, c: Vector3, e: Vector3) -> bool:
	var prev := s0
	for i in range(1, SHOT_SEGS + 1):
		var p := _bez(s0, c, e, float(i) / SHOT_SEGS)
		var h := _ray(prev, p)
		if not h.is_empty():
			return (h["position"] as Vector3).distance_to(e) < 0.4
		prev = p
	return true

func _search_curve(s0: Vector3, e: Vector3, a: AntData) -> Dictionary:
	var ax := Vector3(float(data["tower_axis"][0]), 0.0, float(data["tower_axis"][1]))
	var m := (s0 + e) * 0.5
	var up := Vector3.UP
	var dirs: Array = []
	var rad := Vector3(e.x - ax.x, 0.0, e.z - ax.z)
	if rad.length() > 0.05:
		dirs.append(rad.normalized())
	var rs: Array = _route_sample(routes[a.route], a.dist)
	var nh := Vector3((rs[2] as Vector3).x, 0.0, (rs[2] as Vector3).z)
	if nh.length() > 0.3:
		nh = nh.normalized()
		if dirs.is_empty() or dirs[0].dot(nh) < 0.9:
			dirs.append(nh)
	var cands: Array = []
	for h in [0.9, 1.6, 2.6, 3.8]:
		cands.append(m + up * h)
	for dv in dirs:
		for o in [0.8, 1.6, 2.6, 3.6]:
			for h in [0.8, 2.0, 3.4]:
				cands.append(m + up * h + dv * o)
		for o in [1.0, 2.0, 3.0]:
			for h in [1.0, 2.2, 3.5]:
				cands.append(e + up * h + dv * o)
	var scored: Array = []
	for c in cands:
		var cv: Vector3 = c
		var pol := s0.distance_to(cv) + cv.distance_to(e)
		scored.append([pol, cv])
	scored.sort_custom(func(x, y): return x[0] < y[0])
	for sc in scored:
		var cv: Vector3 = sc[1]
		# skip curves whose first leg points steeply down (cannon can't aim below its base)
		if cv.y - s0.y < 0.05 * Vector2(cv.x - s0.x, cv.z - s0.z).length():
			continue
		if _path_clear(s0, cv, e):
			var chord := s0.distance_to(e)
			return {"ctrl": cv, "len": (2.0 * chord + float(sc[0])) / 3.0}
	return {}

func _solve_from(cd: CannonData, a: AntData, e: Vector3) -> Dictionary:
	var base := cd.slot.pos + Vector3(0, 0.06, 0)
	var tow := e - base
	var pitch_est := clampf(atan2(tow.y, Vector2(tow.x, tow.z).length()) + 0.6, 0.3, 1.3)
	var yaw_est := _aim_local(cd, tow.normalized()).x
	var s_est := _muzzle_at(cd, yaw_est, pitch_est)
	var res := {}
	var s_fin := s_est
	var c := Vector3.ZERO
	for it in 3:
		res = _search_curve(s_est, e, a)
		if res.is_empty():
			return {}
		c = res["ctrl"]
		var al := _aim_local(cd, (c - s_est).normalized())
		s_fin = _muzzle_at(cd, al.x, al.y)
		if s_fin.distance_to(s_est) < 0.06:
			break
		s_est = s_fin
	if not _path_clear(s_fin, c, e):
		return {}
	res["start"] = s_fin
	return res

func _plan_shot(cd: CannonData, a: AntData) -> Dictionary:
	var T := 0.8
	var e := _ant_predict(a, a.dist + a.speed * T)
	var res := _solve_from(cd, a, e)
	if res.is_empty():
		return {}
	T = SHOT_T_BASE + SHOT_T_PER * float(res["len"])
	var e2 := _ant_predict(a, a.dist + a.speed * T)
	if e2.distance_to(e) > 0.15:
		var res2 := _solve_from(cd, a, e2)
		if not res2.is_empty():
			res = res2
			e = e2
			T = SHOT_T_BASE + SHOT_T_PER * float(res2["len"])
	var c: Vector3 = res["ctrl"]
	var s0: Vector3 = res["start"]
	return {"ant": a, "ctrl": c, "end": e, "T": T, "dir": (c - s0).normalized(), "start": s0}

func _pick_plan(cd: CannonData) -> Dictionary:
	var base := cd.slot.pos + Vector3(0, 0.06, 0)
	for k in cd.fail.keys():
		if float(cd.fail[k]) < game_time:
			cd.fail.erase(k)
	var near: Array = []
	for a in ants:
		var ad: AntData = a
		var d := ad.pos.distance_to(base)
		if d < CANNON_RANGE and not cd.fail.has(ad):
			near.append([d, ad])
	if near.is_empty():
		return {}
	near.sort_custom(func(x, y): return x[0] < y[0])
	var tried := 0
	for n in near:
		if tried >= 4:
			break
		tried += 1
		var pl := _plan_shot(cd, n[1])
		if not pl.is_empty():
			return pl
		plan_fails += 1
		cd.fail[n[1]] = game_time + SHOT_FAIL_COOLDOWN
	return {}

func _fire(cd: CannonData, plan: Dictionary) -> void:
	shots_fired += 1
	var pd := ProjData.new()
	pd.cannon = cd
	pd.node = MeshInstance3D.new()
	pd.node.mesh = mesh_proj
	pd.node.material_override = mat_proj
	add_child(pd.node)
	pd.start = plan["start"]
	pd.ctrl = plan["ctrl"]
	pd.endp = plan["end"]
	pd.flight = plan["T"]
	pd.node.global_position = pd.start
	pd.dmg = LEVEL_DAMAGE[cd.level - 1]
	projs.append(pd)

func _ant_predict(a: AntData, d: float) -> Vector3:
	var rd: RouteData = routes[a.route]
	var s := _route_sample(rd, d)
	var p: Vector3 = s[0]
	var f: Vector3 = s[1]
	var n: Vector3 = s[2]
	var y := (n - f * n.dot(f))
	if y.length() < 0.01:
		y = Vector3.UP
	y = y.normalized()
	var x := y.cross(f).normalized()
	var taper := clampf(d / 1.0, 0.0, 1.0) * clampf((rd.length - d) / 1.5, 0.0, 1.0)
	var size_f := (1.7 if a.boss else 1.0) * ANT_BASE_SCALE * dbg_ant_scale
	return p + x * (a.lateral * taper) + y * (ANT_HOVER * size_f)

func _splash(p: Vector3, dmg: float) -> void:
	for a in ants.duplicate():
		var ad: AntData = a
		var d := ad.pos.distance_to(p)
		if d <= SPLASH_RADIUS:
			_damage_ant(ad, dmg * lerpf(1.0, SPLASH_EDGE, d / SPLASH_RADIUS))
	if autoplay == "" or shots_dir != "":
		var pu := Puff.new()
		pu.node = MeshInstance3D.new()
		pu.node.mesh = mesh_puff
		pu.node.material_override = mat_puff
		pu.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pu.node)
		pu.node.global_position = p
		pu.node.scale = Vector3.ONE * 0.3
		pu.life = 0.3
		puffs.append(pu)

func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	for i in substeps:
		if state == "over" or state == "won":
			break
		step(dt)
		if autoplay != "":
			_bot(dt)
	if (state == "over" or state == "won") and floaters.size() > 0:
		step(dt)
	_update_visuals(delta)
	_update_camera(delta)
	if shots_dir != "":
		_shots_tick()
	if OS.has_feature("web"):
		js_t -= delta
		if js_t <= 0.0:
			js_t = 0.5
			_publish_js()
	if state == "build":
		_update_hud()

func _update_visuals(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var pulse := 0.4 + 0.25 * sin(t * 3.0)
	mat_marker_tree.albedo_color.a = pulse
	mat_marker_cannon.albedo_color.a = pulse
	for rd in routes:
		(rd as RouteData).arrow.position.y = (rd as RouteData).pts[0].y + 0.75 + 0.15 * sin(t * 4.0)
	mat_route.albedo_color.a = 0.35 + 0.2 * sin(t * 4.0)
	mat_marker_res.albedo_color.a = 0.45 + 0.3 * sin(t * 5.0)
	mat_marker_res_disc.albedo_color.a = 0.2 + 0.12 * sin(t * 5.0)
	if alien:
		_update_alien_visuals(delta)
	if toast_t > 0.0:
		toast_t -= delta
		toast.modulate.a = clampf(toast_t / 0.6, 0.0, 1.0)

func _update_camera(delta: float) -> void:
	if auto_spin:
		yaw += delta * 0.25
	elif touches.is_empty():
		yaw += yaw_vel * delta
		yaw_vel *= exp(-3.5 * delta)
	if cam_follow == "alien":
		yaw = lerp_angle(yaw, atan2(alien_pos.x, alien_pos.z) + cam_side, minf(1.0, delta * 10.0))
		cam_target = cam_target.lerp(alien_pos + Vector3(0, 0.3, 0), minf(1.0, delta * 10.0))
	elif cam_follow == "climber" and _first_climber() != null:
		var fc: AntData = _first_climber()
		yaw = lerp_angle(yaw, atan2(fc.pos.x, fc.pos.z), minf(1.0, delta * 4.0))
		cam_target = cam_target.lerp(fc.pos, minf(1.0, delta * 4.0))
	elif cam_follow == "ant" and ants.size() > 0:
		var fa: AntData = ants[0]
		yaw = lerp_angle(yaw, atan2(fa.pos.x, fa.pos.z), minf(1.0, delta * 4.0))
		cam_target = cam_target.lerp(fa.pos, minf(1.0, delta * 4.0))
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(1.0, vs.y)
	var tv := tan(deg_to_rad(cam.fov * 0.5))
	var th := tv * aspect
	var d_v := 6.6 / tv
	var d_h := 3.9 / th
	var dist := maxf(d_v, d_h) * zoom
	var pitch := deg_to_rad(PITCH_DEG)
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	var tgt := cam_target
	if shake > 0.0:
		shake -= delta
		tgt += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.06
	cam.global_position = tgt + off
	cam.look_at(tgt, Vector3.UP)

# ---------------------------------------------------------------- input
func _ray_hit(pos: Vector2) -> Dictionary:
	var ro := cam.project_ray_origin(pos)
	var rdir := cam.project_ray_normal(pos)
	var q := PhysicsRayQueryParameters3D.create(ro, ro + rdir * 200.0)
	return get_world_3d().direct_space_state.intersect_ray(q)

# true when a surface hit is on the grassy top (same test as placement, without overlap checks)
func _is_top_point(p: Vector3) -> bool:
	if p.y < MIN_TOP_Y:
		return false
	var ci := astar.get_closest_point(p)
	return ci >= 0 and astar.get_point_position(ci).distance_to(p) <= OFFTOP_NAV

func _interactive_at(pos: Vector2) -> bool:
	for o in orbs:
		var od: OrbData = o
		if not cam.is_position_behind(od.node.global_position) and _screen_pos(od.node.global_position).distance_to(pos) < TAP_RADIUS and not _occluded(od.node.global_position):
			return true
	for s in slots:
		var sd: SlotData = s
		if cam.is_position_behind(sd.pos):
			continue
		if _screen_pos(sd.pos).distance_to(pos) < TAP_RADIUS and not _occluded(sd.pos + Vector3(0, 0.15, 0)):
			return true
	return false

func _ghost_at(pos: Vector2) -> bool:
	if not ghost_active or ghost == null:
		return false
	return _screen_pos(ghost_pos + Vector3(0, 0.25, 0)).distance_to(pos) < 80.0

func _press(pos: Vector2, index: int) -> void:
	if touches.is_empty():
		touch_blocked = _ui_blocks(pos)
		press_pos = pos
		press_ms = Time.get_ticks_msec()
		dragging = false
		yaw_vel = 0.0
		gest = ""
		gest_index = index
		gest_press = pos
		gest_last = pos
		gest_ms = press_ms
		gest_moved = false
		gest_top_start = false
		gest_on_ghost = false
		if not touch_blocked:
			_classify_press(pos)
	touches[index] = pos
	if touches.size() == 2:
		# second finger: pinch-zoom; drop a ghost this gesture just created
		if gest == "ghost" and not gest_had_ghost:
			_close_popup()
		gest = "orbit"
		dragging = true
		pinch_d0 = _pinch_dist()
		pinch_z0 = zoom

func _classify_press(pos: Vector2) -> void:
	if _ghost_at(pos):
		gest_on_ghost = true
		_begin_ghost_drag(pos, true)
		return
	if _interactive_at(pos):
		gest = "tap"
		return
	var hit := _ray_hit(pos)
	if not hit.is_empty() and _is_top_point(hit["position"]):
		gest_top_start = true
		_begin_ghost_drag(pos, false)
		return
	gest = "orbit"

func _begin_ghost_drag(pos: Vector2, on_ghost: bool) -> void:
	gest = "ghost"
	gest_had_ghost = ghost_active
	gest_saved_pos = ghost_pos
	gest_saved_normal = ghost_normal
	if on_ghost:
		grab_offset = _screen_pos(ghost_pos) - pos
	else:
		grab_offset = Vector2(0, -FINGER_LIFT)
	popup.visible = false
	_update_ghost_from_finger(pos)
	if drag_label:
		drag_label.visible = true

func _update_ghost_from_finger(finger: Vector2) -> void:
	var sample := finger + grab_offset
	var hit := _ray_hit(sample)
	if grab_offset != Vector2.ZERO and (hit.is_empty() or not _is_top_point(hit["position"])):
		# the grabbed offset points off the top (sky or side): use the point under the finger instead
		var fh := _ray_hit(finger)
		if not fh.is_empty() and _is_top_point(fh["position"]):
			hit = fh
	if not hit.is_empty() and _is_top_point(hit["position"]):
		ghost_off_top = false
		_move_ghost(hit["position"])
	elif ghost_active:
		# off the top: stay at the last top point and show red
		ghost_off_top = true
		ghost_problem = "That's off the top of the hill."
		_set_ghost_color(false)
	else:
		# new ghost whose first sample is off the top: start at the nearest top point
		var probe: Vector3 = hit["position"] if not hit.is_empty() else Vector3(float(data["tower_axis"][0]), 6.0, float(data["tower_axis"][1]))
		var ci := astar.get_closest_point(probe)
		if ci >= 0:
			_move_ghost(astar.get_point_position(ci))
	_update_drag_label()

func _set_ghost_color(ok: bool) -> void:
	var mat := mat_ghost_ok if ok else mat_ghost_bad
	for mi in [_first_mesh(ghost.get_child(0)), _first_mesh(ghost.get_child(1))]:
		if mi:
			(mi as MeshInstance3D).material_override = mat

# move the ghost to a surface point (creates it if needed), without opening the popup
func _move_ghost(p: Vector3) -> void:
	if ghost == null:
		var gm := _make_cannon_model(mat_ghost_ok)
		ghost = gm["root"]
		add_child(ghost)
	ghost_active = true
	selected = null
	var seat := _seat(p)
	p = seat["pos"]
	var n: Vector3 = seat["normal"]
	ghost_pos = p
	ghost_normal = n
	ghost_problem = _placement_problem(p, n)
	_set_ghost_color(ghost_problem == "")
	ghost.visible = true
	var dir := door - p
	ghost.global_transform = Transform3D(_tilt_basis(n) * Basis(Vector3.UP, atan2(-dir.x, -dir.z)), p + n * 0.005)
	range_ring.visible = true
	range_ring.global_position = p + Vector3(0, 0.25, 0)
	hint.visible = false

func _update_drag_label() -> void:
	if drag_label == null:
		return
	if gest != "ghost" or not ghost_active:
		drag_label.visible = false
		return
	var txt := "Release to place"
	var ok := ghost_problem == "" and not ghost_off_top
	if ghost_off_top:
		txt = "Not on the grassy top"
	elif ghost_problem != "":
		txt = ghost_problem
	drag_label.text = txt
	drag_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6) if ok else Color(1.0, 0.5, 0.45))
	drag_label.visible = true
	drag_label.reset_size()
	var sp := _screen_pos(ghost_pos + _up_of(_tilt_basis(ghost_normal)) * 1.1)
	var vs := get_viewport().get_visible_rect().size
	var sz := drag_label.size
	drag_label.position = Vector2(clampf(sp.x - sz.x * 0.5, 8, vs.x - sz.x - 8), clampf(sp.y - sz.y, 8, vs.y - sz.y - 8))

func _orbit_by(rel_x: float) -> void:
	var vw := get_viewport().get_visible_rect().size.x
	var dy := -rel_x / vw * PI * 1.1
	yaw += dy
	var now := Time.get_ticks_msec()
	var dts := maxf(0.008, (now - last_drag_ms) / 1000.0)
	last_drag_ms = now
	yaw_vel = lerpf(yaw_vel, clampf(dy / dts, -8.0, 8.0), 0.5)

func _motion(pos: Vector2, rel: Vector2, index: int) -> void:
	touches[index] = pos
	if touch_blocked:
		return
	if touches.size() >= 2:
		var d := _pinch_dist()
		if pinch_d0 > 1.0 and d > 1.0:
			zoom = clampf(pinch_z0 * pinch_d0 / d, ZOOM_MIN, ZOOM_MAX)
		return
	if index != gest_index:
		return
	var moved := pos.distance_to(gest_press)
	if moved > 14.0:
		gest_moved = true
	if gest == "ghost":
		# quick, mostly horizontal flick that started on the top -> orbit instead
		var dx := absf(pos.x - gest_press.x)
		var dyv := absf(pos.y - gest_press.y)
		var dt_s := maxf(0.001, (Time.get_ticks_msec() - gest_ms) / 1000.0)
		if gest_top_start and dt_s * 1000.0 < FLICK_MS and dx > FLICK_PX and dx > 2.0 * dyv and dx / dt_s > FLICK_SPEED:
			if gest_had_ghost:
				_move_ghost(gest_saved_pos)
				ghost_normal = gest_saved_normal
			else:
				_close_popup()
			ghost_off_top = false
			gest = "orbit"
			dragging = true
			if drag_label:
				drag_label.visible = false
			_orbit_by(pos.x - gest_press.x)
			return
		_update_ghost_from_finger(pos)
		return
	if gest == "tap" and gest_moved:
		gest = "orbit"
	if not dragging and moved > 14.0:
		dragging = true
	if dragging:
		_orbit_by(rel.x)

func _release(pos: Vector2, index: int) -> void:
	var single := touches.size() == 1
	touches.erase(index)
	if single and not touch_blocked and index == gest_index:
		if gest == "ghost":
			# a plain tap on the top away from an existing ghost cancels it
			if gest_had_ghost and not gest_on_ghost and not gest_moved and pos.distance_to(gest_press) < 14.0:
				_close_popup()
			else:
				_end_ghost_drag()
		elif gest == "tap" or (gest == "orbit" and not dragging):
			if not gest_moved and Time.get_ticks_msec() - press_ms < 600:
				_on_tap(pos)
	if touches.is_empty():
		if Time.get_ticks_msec() - last_drag_ms > 90:
			yaw_vel = 0.0
		touch_blocked = false
		gest = ""

func _end_ghost_drag() -> void:
	if ghost_off_top and ghost_active:
		ghost_problem = "That's off the top of the hill."
		_set_ghost_color(false)
	if drag_label:
		drag_label.visible = false
	if not ghost_active:
		return
	popup.visible = true
	_refresh_ghost_popup()

func _unhandled_input(event: InputEvent) -> void:
	if state == "over" or state == "won":
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			_press(e.position, e.index)
		else:
			_release(e.position, e.index)
	elif event is InputEventScreenDrag:
		var e := event as InputEventScreenDrag
		_motion(e.position, e.relative, e.index)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom * 0.93, ZOOM_MIN, ZOOM_MAX)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom * 1.07, ZOOM_MIN, ZOOM_MAX)

func _pinch_dist() -> float:
	var ks := touches.keys()
	if ks.size() < 2:
		return 0.0
	return (touches[ks[0]] as Vector2).distance_to(touches[ks[1]])

func _occluded(p: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, p)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return false
	return from.distance_to(hit["position"]) < from.distance_to(p) - 0.35

func _screen_pos(p: Vector3) -> Vector2:
	return cam.unproject_position(p)

func _on_tap(pos: Vector2) -> void:
	if _ui_blocks(pos):
		return
	var best_o: OrbData = null
	var bd := TAP_RADIUS
	for o in orbs:
		var od: OrbData = o
		if cam.is_position_behind(od.node.global_position):
			continue
		var d := _screen_pos(od.node.global_position).distance_to(pos)
		if d < bd and not _occluded(od.node.global_position):
			bd = d
			best_o = od
	if best_o:
		collect_orb(best_o, true)
		return
	var best_s: SlotData = null
	bd = TAP_RADIUS
	for s in slots:
		var sd: SlotData = s
		if cam.is_position_behind(sd.pos):
			continue
		var d := _screen_pos(sd.pos).distance_to(pos)
		if d < bd and not _occluded(sd.pos + Vector3(0, 0.15, 0)):
			bd = d
			best_s = sd
	if best_s:
		_select_slot(best_s)
		return
	# v3: tap anywhere on the top to place a cannon
	var ro := cam.project_ray_origin(pos)
	var rdir := cam.project_ray_normal(pos)
	var q := PhysicsRayQueryParameters3D.create(ro, ro + rdir * 200.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	_close_popup()

# ---------------------------------------------------------------- web bridge (for automated tests)
func _publish_js() -> void:
	var sl := []
	for s in slots:
		var sd: SlotData = s
		var sp := _screen_pos(sd.pos)
		var vis := not cam.is_position_behind(sd.pos) and not _occluded(sd.pos + Vector3(0, 0.15, 0))
		sl.append({"id": sd.id, "x": sp.x, "y": sp.y, "vis": vis, "built": sd.built})
	var sp2 := []
	var cs: Dictionary = data["bot_cannon_spots"]
	for k in cs:
		var wp := _v3(cs[k])
		var ss := _screen_pos(wp)
		var v2 := not cam.is_position_behind(wp) and not _occluded(wp + Vector3(0, 0.15, 0))
		sp2.append({"id": k, "x": ss.x, "y": ss.y, "vis": v2})
	var st := {"state": state, "wave": wave_idx + 1, "goo": goo, "hp": tower_hp, "ants": ants.size(), "kills": kills,
		"cannons": cannons.size(), "trees": trees.size(), "orbs": orbs.size(), "popup": popup.visible, "alien_state": alien_state, "queue": orders.size(), "alien_x": _screen_pos(alien_pos + Vector3(0, 0.4, 0)).x, "alien_y": _screen_pos(alien_pos + Vector3(0, 0.4, 0)).y,
		"fps": Engine.get_frames_per_second(), "draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"vw": get_viewport().get_visible_rect().size.x, "vh": get_viewport().get_visible_rect().size.y, "slots": sl,
		"ghost": {"active": ghost_active, "valid": ghost_active and ghost_problem == "", "problem": ghost_problem}, "spots": sp2, "dirs": next_dirs,
		"btn": {"x": popup_build.get_global_rect().get_center().x, "y": popup_build.get_global_rect().get_center().y, "vis": popup.visible and popup_build.visible, "disabled": popup_build.disabled},
		"door": {"x": _screen_pos(door).x, "y": _screen_pos(door).y}}
	JavaScriptBridge.eval("window.antdef = " + JSON.stringify(st) + ";", true)

# ---------------------------------------------------------------- autoplay bot (QA only)
func _slot_by_id(id: String) -> SlotData:
	for s in slots:
		if (s as SlotData).id == id:
			return s
	return null

func _bot_done(id: String) -> bool:
	if bot_skipped.has(id):
		return true
	var sd := _slot_by_id(id)
	return sd != null and (sd.built or sd.reserved)

func _bot_qa_ghost() -> bool:
	# returns true while the ghost QA sequence is still running
	if shot_events.has("ghost_done"):
		return false
	if game_time < 2.0:
		return true
	if shot_events.is_empty():
		var bestp := _v3(data["bot_cannon_spots"]["C5"])
		var bests := -999.0
		for pid in astar.get_point_ids():
			var np := astar.get_point_position(pid)
			var sc := np.z - 0.5 * absf(np.x + 0.9)
			if sc > bests and _placement_problem(np, Vector3.UP) == "":
				var hh := _surface_at(np)
				if not hh.is_empty() and _placement_problem(hh["position"], (hh["normal"] as Vector3).normalized()) == "":
					bests = sc
					bestp = np
		var h := _surface_at(bestp)
		if h.is_empty():
			shot_events.append("ghost_done")
			return false
		_show_ghost(h["position"], (h["normal"] as Vector3).normalized())
		print("AUTOPLAY ghost_valid problem='%s'" % ghost_problem)
		shot_events.append("gv")
		bot_t = 1.0
		return true
	if shot_events[-1] == "gv":
		_save_shot("ghost_valid")
		var ax := Vector3(float(data["tower_axis"][0]), door.y, float(data["tower_axis"][1]))
		var off := Vector3(door.x - ax.x, 0, door.z - ax.z).normalized()
		var h2 := _surface_at(door + off * 0.45 + Vector3(-0.5, 0, 0))
		if h2.is_empty():
			h2 = _surface_at(door + off * 0.6)
		if not h2.is_empty():
			_show_ghost(h2["position"], (h2["normal"] as Vector3).normalized())
			print("AUTOPLAY ghost_invalid problem='%s'" % ghost_problem)
		shot_events.append("gi")
		bot_t = 1.0
		return true
	if shot_events[-1] == "gi":
		_save_shot("ghost_invalid")
		_close_popup()
		shot_events.append("ghost_done")
	return false

const QA_VALID := [Vector2(-2.4, 0.9), Vector2(-1.2, 1.7), Vector2(-0.3, -2.0), Vector2(1.2, -2.2), Vector2(2.5, 0.5), Vector2(1.5, 1.8)]
const QA_INVALID := [Vector2(0.9, -0.5), Vector2(0.55, 1.2), Vector2(-1.5, -0.6), Vector2(-2.9, 1.0)]

func _bot_qa_spots(dt: float) -> bool:
	if shot_events.has("spots_done"):
		return false
	if game_time < 2.0:
		return true
	var nv := QA_VALID.size()
	var total := nv + QA_INVALID.size()
	if spot_i < total:
		var sp: Vector2 = QA_VALID[spot_i] if spot_i < nv else QA_INVALID[spot_i - nv]
		var h := _ray(Vector3(sp.x, 14, sp.y), Vector3(sp.x, 3, sp.y))
		if spot_phase == 0:
			if not h.is_empty():
				_show_ghost(h["position"], (h["normal"] as Vector3).normalized())
				print("AUTOPLAY spot %d (%.1f,%.1f) problem='%s' tilt=%.0fdeg" % [spot_i, sp.x, sp.y, ghost_problem, rad_to_deg(acos(clampf(ghost_normal.y, -1, 1)))])
			spot_phase = 1
			bot_t = 0.9
		else:
			_save_shot(("ghost_valid_%d" if spot_i < nv else "ghost_invalid_%d") % (spot_i if spot_i < nv else spot_i - nv))
			spot_i += 1
			spot_phase = 0
			bot_t = 0.1
		return true
	if spot_i == total:
		_close_popup()
		for k in nv:
			var sp2: Vector2 = QA_VALID[k]
			var h2 := _ray(Vector3(sp2.x, 14, sp2.y), Vector3(sp2.x, 3, sp2.y))
			if not h2.is_empty():
				place_cannon(h2["position"])
		spot_i += 1
		spot_wait = 0.0
		return true
	spot_wait += 0.5
	if cannons.size() >= nv or spot_wait > 40.0:
		if not shot_events.has("sb"):
			shot_events.append("sb")
			bot_t = 2.0
			return true
		_save_shot("spots_built")
		shot_events.append("spots_done")
		get_tree().quit()
	return true

func _bot(dt: float) -> void:
	bot_t -= dt
	if bot_t > 0.0:
		return
	bot_t = 0.5
	if qa_ghost and shots_dir != "" and _bot_qa_ghost():
		return
	if qa_spots and shots_dir != "" and _bot_qa_spots(dt):
		return
	if qa_ghost and shots_dir != "" and not shot_events.has("range_done"):
		if shot_events.has("range_sel"):
			_save_shot("range_circle")
			_close_popup()
			shot_events.append("range_done")
		elif cannons.size() > 0:
			_select_slot((cannons[0] as CannonData).slot)
			shot_events.append("range_sel")
			return
	# collect orbs like an attentive player (about 1.5 s after they appear)
	for o in orbs.duplicate():
		if (o as OrbData).life < ORB_LIFE - 1.5:
			collect_orb(o, true)
	var spots: Dictionary = data["bot_cannon_spots"]
	for id in bot_list:
		if _bot_done(id):
			continue
		var sd := _slot_by_id(id)
		if sd == null and spots.has(id):
			if goo < CANNON_COST:
				break
			var h := _surface_at(_v3(spots[id]))
			var prob := "no ground"
			if not h.is_empty():
				prob = _placement_problem(h["position"], (h["normal"] as Vector3).normalized())
			if prob != "":
				bot_skipped.append(id)
				print("AUTOPLAY skip %s: %s" % [id, prob])
				continue
			place_cannon(h["position"], id)
		elif sd and goo >= (TREE_COST if sd.type == "tree" else CANNON_COST):
			order_build(sd)
		break
	var all_built := true
	for id in bot_list:
		if not _bot_done(id):
			all_built = false
	if all_built and bot_upgrades:
		for id in bot_list:
			var s4 := _slot_by_id(id)
			if s4 and s4.type == "cannon":
				var cd4 := _cannon_at(s4)
				if cd4 and cd4.upgrade_t <= 0.0 and cd4.level < 3 and goo >= UPGRADE_COSTS[cd4.level - 1]:
					order_upgrade(cd4)
					break
	if state == "build" and rush:
		var next_affordable := false
		for id in bot_list:
			if not _bot_done(id):
				var sd2 := _slot_by_id(id)
				var c := TREE_COST if (sd2 != null and sd2.type == "tree") else CANNON_COST
				next_affordable = goo >= c
				break
		if not next_affordable and (wave_idx > 0 or cannons.size() > 0):
			start_wave()

# ---------------------------------------------------------------- QA screenshots
func _shots_tick() -> void:
	shot_frame += 1
	if alien_shots:
		if alien_state == "run" and shot_frame % 10 == 0 and shot_run_n < 12:
			_save_shot("alien_run_%02d" % shot_run_n)
			shot_run_n += 1
		elif alien_state == "work" and shot_frame % 7 == 0 and shot_work_n < 8:
			_save_shot("alien_work_%02d" % shot_work_n)
			shot_work_n += 1
		return
	if qa_spots and not shot_events.has("spots_done"):
		return
	if qa_shells:
		if projs.size() > 0 and wave_idx >= 2 and shot_frame % 8 == 0 and shell_shots < 160:
			_save_shot("sh_%03d_w%d_t%04d" % [shell_shots, wave_idx + 1, int(game_time)])
			shell_shots += 1
		if (state == "over" or state == "won") and not shot_events.has("end"):
			shot_events.append("end")
			_save_end()
		return
	if qa_ghost and not shot_events.has("ghost_done"):
		return
	if shot_frame % (15 if qa_ghost and state == "wave" else 45) == 0 or (not qa_ghost and shot_events.size() == 1 and popup.visible and shot_frame % 10 == 0):
		var tag := "w%d_%s_t%04d" % [wave_idx + 1, state, int(game_time)]
		if popup.visible:
			tag = "popup_" + tag
		_save_shot(tag)
		if popup.visible and shot_events.size() == 1 and not qa_ghost:
			shot_events.append("popup_saved")
	if (state == "over" or state == "won") and not shot_events.has("end"):
		shot_events.append("end")
		_save_end()

func _save_end() -> void:
	await get_tree().create_timer(0.6).timeout
	_save_shot("end_" + state)
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()

func _save_shot(tag: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(shots_dir + "/" + tag + ".png")
