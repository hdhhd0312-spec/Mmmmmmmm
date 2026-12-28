extends Node3D

var MODEL_PATH = "res://toyota_hilux-_japanese_low-_poly.glb"
var FLIP = 0

# عزم حقيقي قوي على الدفع الخلفي (هايلكس قير عادي 5 نمر)
var GEAR_FORCE = [14500.0, 11800.0, 9900.0, 8600.0, 7700.0]
var GEAR_TOP = [62.0, 108.0, 158.0, 212.0, 290.0] # السرعة الفعلية القصوى ~260 بسبب الهواء

# مقاومة الهواء: 0.5 × كثافة الهواء × معامل السحب × مساحة المقدمة × السرعة²
const AIR_DENSITY = 1.2
const DRAG_CD = 0.45
const FRONT_AREA = 2.9
const ROLL_RESIST = 0.015

# تفحيط الدعسة
var wheelspin = 0.0     # 0 ماسك، 1 الكفرات الخلفية تلف كامل
var stomp_timer = 0.0
var prev_throttle = 0.0
var rear_spin = 0.0

# الدبل: 0 = 2H خلفي، 1 = 4H رباعي، 2 = 4L رباعي ثقيل
var drive_mode = 0
const LOW_FORCE = 2.0
const LOW_SPEED = 0.4
var btn_4wd: HudButton

# الحمولة في الصندوق
const LOADS = [0.0, 500.0, 1000.0]
var load_idx = 0
var btn_load: HudButton
var cargo = []

# أصوات حقيقية (اختيارية) من مجلد res://sounds
const ENGINE_SAMPLE_RPM = 3000.0 # عدّلها حسب دوران المحرك في تسجيلك
var engine_player: AudioStreamPlayer
var idle_player: AudioStreamPlayer
var screech_player: AudioStreamPlayer
var scr_low = 0.0
var scr_band = 0.0
var REVERSE_FORCE = -7800.0
var REVERSE_TOP = -35.0

# كاميرا مطاردة ثابتة: لا يتغير بعدها أو مجال رؤيتها مع السرعة
var CAM_DIST = 7.2
var CAM_HEIGHT = 2.35
var CAM_LOOK_Y = 0.72
var CAM_FOV = 62.0
var CAM_FOLLOW_SPEED = 18.0
var cam_orbit = false
var orbit_yaw = 0.55
var orbit_pitch = 0.18
var orbit_dist = 6.2
var orbit_touches = {}
var orbit_prev_pinch = 0.0
var btn_cam: HudButton

var car: VehicleBody3D
var car_model: Node3D
var car_holder: Node3D
var fill_light: DirectionalLight3D
var test_track: Node3D
var model_scale = 0.025
var wheel_nodes_phys = {}
var cam: Camera3D
var hud: Label
var rpm_bar_bg: ColorRect
var rpm_bar_fill: ColorRect

var gear = 1
var rpm = 850.0
var clutch_kick_timer = 0.0
var prev_clutch = 0.0

# عناصر التحكم الواقعية باللمس المتعدد
var wheel_ui: SteeringWheel
var clutch_ui: PedalSlider
var brake_ui: PedalSlider
var gas_ui: PedalSlider
var drift_btn: ColorRect
var gear_down_btn: ColorRect
var gear_up_btn: ColorRect
var drift_rect = Rect2()
var gear_down_rect = Rect2()
var gear_up_rect = Rect2()
var drift_touch_id = -1

# أزرار الأنوار والإشارات والوقت
var btn_left: HudButton
var btn_hazard: HudButton
var btn_right: HudButton
var btn_light: HudButton
var btn_time: HudButton

# الكفرات الفيزيائية والبصرية
var front_wheels = []
var rear_wheels = []
var visual_wheels = []
var wheel_spin = 0.0
var smoke_emitters = []

# آثار التفحيط على الأسفلت
const MAX_SKIDS = 140
var skid_nodes = []
var skid_idx = 0
var skid_timer = 0.0
var skid_mat: StandardMaterial3D
var sand_skid_mat: StandardMaterial3D

# صوت المحرك + صرير الكفرات
const SAMPLE_RATE = 22050.0
var eng_player: AudioStreamPlayer
var eng_pb: AudioStreamGeneratorPlayback
var eng_phase = 0.0
var eng_sub_phase = 0.0
var screech_phase = 0.0
var eng_hz = 40.0
var eng_throttle = 0.0
var eng_lp1 = 0.0
var eng_lp2 = 0.0
var shift_blip = 0.0
var slide_intensity = 0.0

# صوت نقر الإشارة
var click_player: AudioStreamPlayer
var tick_wav: AudioStreamWAV
var tock_wav: AudioStreamWAV

# الأنوار والإشارات
const SIG_OFF = 0
const SIG_LEFT = 1      # نفس اتجاه الدركسون: الموجب = يسار (+X)
const SIG_RIGHT = -1
const SIG_HAZARD = 2
const BLINK_HALF = 0.38
var signal_mode = SIG_OFF
var signal_armed = false
var blink_timer = 0.0
var blink_on = false
var headlight_mode = 1  # 0 طافي، 1 واطي، 2 عالي
var head_spots = []
var head_mats = []
var head_halos = []
var tail_lamps = []
var reverse_lamps = []
var left_lamps = []
var right_lamps = []
var tail_omni: OmniLight3D
var reverse_omni: OmniLight3D

# البيئة والعالم المتكرر
const ROAD_TILE = 16.0
const GROUND_SNAP = 400.0
const CHUNK_LEN = 64.0
const CHUNK_COUNT = 9
var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var ground_body: StaticBody3D
var road_mesh: MeshInstance3D
var chunks = []
var night_nodes = []
var lamp_head_mat: StandardMaterial3D
var blob_shadow: MeshInstance3D
var glow_tex: GradientTexture2D
var smoke_light = 1.0
var time_mode = 1  # 0 نهار، 1 غروب، 2 ليل

const TIMES = [
	{
		"name": "DAY", "top": Color("3f7fd0"), "horizon": Color("c9dcec"), "low": Color("c9a574"),
		"sun_rot": Vector3(-52, 125, 0), "sun_color": Color("fff3df"), "sun_energy": 1.25,
		"amb_color": Color("b8c8dc"), "amb_sky": 0.85, "amb_energy": 0.75,
		"fog": Color("d5d3c8"), "fog_density": 0.0016, "smoke": 1.0,
	},
	{
		"name": "SUNSET", "top": Color("34457a"), "horizon": Color("f59a55"), "low": Color("7a4a35"),
		"sun_rot": Vector3(-15, 128, 0), "sun_color": Color("ffad5c"), "sun_energy": 1.45,
		"amb_color": Color("c89aa0"), "amb_sky": 0.65, "amb_energy": 0.7,
		"fog": Color("d98e62"), "fog_density": 0.0024, "smoke": 0.82,
	},
	{
		"name": "NIGHT", "top": Color("03050d"), "horizon": Color("17223a"), "low": Color("0a0a0f"),
		"sun_rot": Vector3(-38, 150, 0), "sun_color": Color("8fa8e0"), "sun_energy": 0.16,
		"amb_color": Color("34446b"), "amb_sky": 0.3, "amb_energy": 0.45,
		"fog": Color("0d1424"), "fog_density": 0.0038, "smoke": 0.32,
	},
]

# =========================================================
# دركسون دائري واقعي يدور مع اللمس ويرجع لحاله
# =========================================================
class SteeringWheel extends Control:
	var value = 0.0 # -1.0 يمين، +1.0 يسار (مطابق لتوجيه VehicleBody3D)
	var touch_id = -1
	var touch_origin = Vector2.ZERO
	var visual_angle = 0.0

	func _process(delta):
		if touch_id == -1:
			value = move_toward(value, 0.0, delta * 3.8)
		var target_angle = -value * deg_to_rad(250.0)
		visual_angle = lerp(visual_angle, target_angle, clamp(delta * 18.0, 0.0, 1.0))
		queue_redraw()

	func _draw():
		var c = size * 0.5
		var r = min(size.x, size.y) * 0.44
		# خلفية خفيفة شفافة
		draw_circle(c, r + 6.0, Color(0.0, 0.0, 0.0, 0.25))
		draw_set_transform(c, visual_angle, Vector2.ONE)
		# الإطار الخارجي للدركسون
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color("1a1c20"), 18.0, true)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color("383c44"), 4.0, true)
		# علامة الوسط الحمراء بالأعلى لمعرفة زاوية اللف فورًا
		draw_arc(Vector2.ZERO, r, -PI * 0.5 - 0.14, -PI * 0.5 + 0.14, 12, Color("e53935"), 18.0, true)
		# الأذرع الثلاثة (يسار، يمين، أسفل)
		draw_line(Vector2(-r + 4.0, 0.0), Vector2(r - 4.0, 0.0), Color("26292f"), 16.0, true)
		draw_line(Vector2(0.0, 0.0), Vector2(0.0, r - 4.0), Color("26292f"), 18.0, true)
		# قلب الدركسون
		draw_circle(Vector2.ZERO, r * 0.30, Color("181a1e"))
		draw_arc(Vector2.ZERO, r * 0.30, 0.0, TAU, 24, Color("484e58"), 2.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# =========================================================
# دواسة رأسية مضلّعة (بنزين / فرامل / كلتش) تسحبها فوق وتحت
# =========================================================
class PedalSlider extends Control:
	var value = 0.0 # 0.0 بدون ضغط، 1.0 ضغط كامل
	var touch_id = -1
	var label_text = ""
	var fill_color = Color("4caf50")
	var tall_ribbed = true

	func update_from_pos(pos: Vector2):
		var gr = get_global_rect()
		if gr.size.y <= 1.0:
			return
		var local_y = pos.y - gr.position.y
		# السحب للأعلى = قوة أعلى
		value = clamp(1.0 - (local_y / gr.size.y), 0.0, 1.0)

	func _process(delta):
		if touch_id == -1:
			value = move_toward(value, 0.0, delta * 6.5)
		queue_redraw()

	func _draw():
		var w = size.x
		var h = size.y
		# مسار الدواسة الخلفي
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.06, 0.52), true)
		# شريط القوة المضيء من الأسفل للأعلى
		var fill_h = h * value
		if fill_h > 1.0:
			var fc = Color(fill_color.r, fill_color.g, fill_color.b, 0.65)
			draw_rect(Rect2(0.0, h - fill_h, w, fill_h), fc, true)

		# شكل الدواسة السوداء المضلّعة (مثل صورة الدواسة الحقيقية)
		var pad_w = w * 0.72
		var pad_h = h * 0.72 if tall_ribbed else h * 0.54
		var travel = (h - pad_h - 8.0) * (1.0 - value)
		var px = (w - pad_w) * 0.5
		var py = 4.0 + travel
		var pad_rect = Rect2(px, py, pad_w, pad_h)

		# ذراع الدواسة العلوي
		draw_line(Vector2(w * 0.5, 0.0), Vector2(w * 0.5, py + 6.0), Color("2f3238"), 7.0, true)
		# جسم الدواسة
		draw_rect(pad_rect, Color("141518"), true)
		draw_rect(pad_rect, Color("444952"), false, 2.0)
		# التضليعات الطولية على وجه الدواسة
		var rib_count = 4
		for i in range(rib_count):
			var rx = px + pad_w * (0.20 + i * 0.20)
			draw_line(Vector2(rx, py + 8.0), Vector2(rx, py + pad_h - 8.0), Color("3c4149"), 3.0, true)

		# إطار خارجي
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, 0.22), false, 1.5)

# =========================================================
# زر علوي صغير مرسوم بالكود (إشارات / أنوار / وقت)
# =========================================================
class HudButton extends Control:
	var icon = ""
	var caption = ""
	var mode = 0
	var active = false
	var active_color = Color("ffb300")
	var style = StyleBoxFlat.new()

	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		style.set_corner_radius_all(12)
		style.set_border_width_all(1)

	func _process(_delta):
		queue_redraw()

	func _draw():
		style.bg_color = Color(0.04, 0.05, 0.07, 0.55)
		style.border_color = Color(active_color, 0.95) if active else Color(1, 1, 1, 0.18)
		draw_style_box(style, Rect2(Vector2.ZERO, size))
		var col = active_color if active else Color(0.85, 0.87, 0.9, 0.9)
		var has_text = caption != ""
		var c = Vector2(size.x * 0.5, size.y * (0.38 if has_text else 0.5))
		var u = min(size.x, size.y) * (0.22 if has_text else 0.28)

		if icon == "left" or icon == "right":
			var d = 1.0 if icon == "left" else -1.0
			var pts = PackedVector2Array()
			for p in [Vector2(-1.2, 0), Vector2(0, -1), Vector2(0, -0.45), Vector2(1.1, -0.45), Vector2(1.1, 0.45), Vector2(0, 0.45), Vector2(0, 1)]:
				pts.append(c + Vector2(p.x * d, p.y) * u)
			draw_colored_polygon(pts, col)
		elif icon == "hazard":
			var tri = PackedVector2Array([c + Vector2(0, -1.1) * u, c + Vector2(1.2, 0.9) * u, c + Vector2(-1.2, 0.9) * u, c + Vector2(0, -1.1) * u])
			draw_polyline(tri, col if active else Color("ef5350"), 3.5, true)
		elif icon == "light":
			draw_arc(c + Vector2(0.2, 0) * u, u, -PI * 0.5, PI * 0.5, 14, col, 3.0, true)
			draw_line(c + Vector2(0.2, -1) * u, c + Vector2(0.2, 1) * u, col, 3.0, true)
			if mode > 0:
				var drop = 0.35 if mode == 1 else 0.0
				for i in [-0.65, 0.0, 0.65]:
					draw_line(c + Vector2(-0.3, i) * u, c + Vector2(-1.5, i + drop) * u, col, 2.5, true)
		elif icon == "time":
			if mode == 2:
				draw_circle(c, u, Color("cfd8ff"))
				draw_circle(c + Vector2(0.45, -0.3) * u, u * 0.82, Color(0.06, 0.07, 0.1, 1.0))
			else:
				var sc = Color("ffd54f") if mode == 0 else Color("ff8a50")
				draw_circle(c, u * 0.62, sc)
				for i in range(8):
					var dir = Vector2.RIGHT.rotated(i * TAU / 8.0)
					draw_line(c + dir * u * 0.85, c + dir * u * 1.2, sc, 2.0, true)

		elif icon == "4wd":
			for px in [-0.9, 0.9]:
				for py in [-0.7, 0.7]:
					var driven = active or px > 0.0
					draw_rect(Rect2(c + Vector2(px - 0.28, py - 0.4) * u, Vector2(0.56, 0.8) * u), col if driven else Color(0.5, 0.5, 0.55), true)
			draw_line(c + Vector2(-0.9, 0) * u, c + Vector2(0.9, 0) * u, col, 2.0, true)
		elif icon == "load":
			draw_rect(Rect2(c + Vector2(-0.9, -0.7) * u, Vector2(1.8, 1.4) * u), col, false, 2.5)
			draw_line(c + Vector2(0, -0.7) * u, c + Vector2(0, 0.7) * u, col, 2.0, true)
		elif icon == "cam":
			draw_rect(Rect2(c + Vector2(-1.0, -0.55) * u, Vector2(2.0, 1.2) * u), col, false, 2.5)
			draw_circle(c + Vector2(0.0, 0.05) * u, u * 0.42, col)

		if has_text:
			var font = ThemeDB.fallback_font
			var fs = int(clamp(size.y * 0.22, 9.0, 18.0))
			draw_string(font, Vector2(0, size.y - 6.0), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, col)

func box(parent, size, pos, color):
	var m = MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = size
	m.position = pos
	m.material_override = StandardMaterial3D.new()
	m.material_override.albedo_color = color
	parent.add_child(m)

func shape(parent, size, pos):
	var c = CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	c.position = pos
	parent.add_child(c)


# =========================================================
# أدوات مساعدة للخامات والمجسمات
# =========================================================
func make_mat(color, rough = 0.85, metal = 0.0):
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

func add_mesh(parent, mesh, pos, mat, shadow = true):
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func box_mesh(size):
	var m = BoxMesh.new()
	m.size = size
	return m

func cyl_mesh(radius, height, segments = 10):
	var m = CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return m

func plane_mesh(size):
	var m = PlaneMesh.new()
	m.size = size
	return m

func make_glow_texture():
	var g = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var t = GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

func glow_mat(color, billboard):
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = glow_tex
	m.albedo_color = color
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return m

func finish_texture(img):
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# =========================================================
# خامات إجرائية: أسفلت ورمل
# =========================================================
func make_road_textures():
	# أسفلت PBR عالي الدقة (512×512): لون + بروز normal + خشونة roughness
	# البلاطة الواحدة = 22.6 متر عرض × 16 متر طول
	var n = 512
	var noise = FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.028
	var blotch = noise.get_seamless_image(n, n)

	var fine = FastNoiseLite.new()
	fine.seed = 37
	fine.frequency = 0.22
	var grain_img = fine.get_seamless_image(n, n)

	var img = Image.create(n, n, false, Image.FORMAT_RGB8)
	var height = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rough = Image.create(n, n, false, Image.FORMAT_RGB8)
	var sand = Color("bd905a")

	for y in range(n):
		var z = y * 16.0 / n
		var crack_y = abs(fmod(z + 2.5, 16.0) - 8.0)
		for x in range(n):
			var wx = (x + 0.5) * 22.6 / n - 11.3
			var b = blotch.get_pixel(x, y).r
			var gr = grain_img.get_pixel(x, y).r
			var speck = randf_range(-0.032, 0.032)

			var v = 0.14 + (b - 0.5) * 0.08 + (gr - 0.5) * 0.065 + speck
			var h_val = 0.48 + (gr - 0.5) * 0.45 + speck * 2.2
			var r_val = 0.86 + (gr - 0.5) * 0.14

			# حصى الأسفلت اللامع (يعكس نور الغروب والأنوار)
			if randf() < 0.024:
				v += 0.12
				h_val += 0.22
				r_val -= 0.18

			# أثر الكفرات الغامق والأملس داخل المسارات الثلاثة
			for lane in [-7.0, 0.0, 7.0]:
				var off = abs(abs(wx - lane) - 0.88)
				if off < 0.52:
					var rut = 1.0 - off / 0.52
					v -= 0.032 * rut
					r_val -= 0.28 * rut # لمعة واقعية خفيفة في أثر الكفرات
					h_val -= 0.08 * rut

			# شقوق أسفلت خفيفة عرضية
			var crack_w = abs(sin(wx * 0.65 + b * 4.5) * 0.18)
			if crack_y < 0.045 + crack_w * 0.08 and abs(wx) < 10.2:
				v *= 0.62
				h_val -= 0.28
				r_val = 0.94

			var col = Color(clamp(v, 0.04, 1.0), clamp(v * 1.01, 0.04, 1.0), clamp(v * 1.06, 0.04, 1.0))

			# خطوط الطريق (صفراء جانبية + بيضاء متقطعة) مع تقشّر طبيعي
			var wear = clamp(0.68 + b * 0.42 - randf() * 0.18, 0.42, 0.96)
			if abs(abs(wx) - 10.3) < 0.16:
				col = col.lerp(Color("f0bd2e"), wear)
				h_val += 0.10 * wear
				r_val = lerp(r_val, 0.62, wear)
			elif abs(abs(wx) - 3.5) < 0.12 and fmod(z, 8.0) < 3.0:
				col = col.lerp(Color("e6e6de"), wear)
				h_val += 0.10 * wear
				r_val = lerp(r_val, 0.60, wear)

			# رمل صحراوي ناعم زاحف على أطراف الأسفلت
			var edge = clamp((abs(wx) - 10.50 + (b - 0.5) * 1.55) / 0.80, 0.0, 1.0)
			col = col.lerp(sand, edge)
			r_val = lerp(r_val, 0.96, edge)
			h_val = lerp(h_val, 0.52 + (gr - 0.5) * 0.2, edge)

			img.set_pixel(x, y, col)
			var hc = clamp(h_val, 0.0, 1.0)
			height.set_pixel(x, y, Color(hc, hc, hc, 1.0))
			var rc = clamp(r_val, 0.35, 1.0)
			rough.set_pixel(x, y, Color(rc, rc, rc))

	height.bump_map_to_normal_map(3.5)
	return [finish_texture(img), finish_texture(height), finish_texture(rough)]

func make_sand_textures():
	var n = 256
	var noise = FastNoiseLite.new()
	noise.frequency = 0.018
	noise.seed = 7
	var warp = noise.get_seamless_image(n, n)
	var img = Image.create(n, n, false, Image.FORMAT_RGB8)
	var height = Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in range(n):
		for x in range(n):
			var w = warp.get_pixel(x, y).r
			# أعداد صحيحة للموجات حتى تتكرر البلاطة بدون فواصل
			var ripple = sin((float(y) * 22.0 / n + float(x) * 3.0 / n + w * 2.4) * TAU) * 0.5 + 0.5
			var col = Color("c79a62").lerp(Color("e3b777"), clamp(ripple * 0.55 + (w - 0.5) * 1.1 + 0.25, 0.0, 1.0))
			var g = randf_range(-0.03, 0.03)
			img.set_pixel(x, y, Color(col.r + g, col.g + g, col.b + g))
			var h = ripple * 0.7 + w * 0.3
			height.set_pixel(x, y, Color(h, h, h, 1.0))
	height.bump_map_to_normal_map(3.0)
	return [finish_texture(img), finish_texture(height)]

func make_shadow_texture():
	var img = Image.create(64, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(64):
			var q = Vector2(abs(x - 31.5) - 17.0, abs(y - 63.5) - 45.0)
			var d = Vector2(max(q.x, 0.0), max(q.y, 0.0)).length()
			var a = 1.0 - smoothstep(0.0, 15.0, d)
			img.set_pixel(x, y, Color(0, 0, 0, a * 0.62))
	return finish_texture(img)

func make_skid_material(color):
	var img = Image.create(32, 8, false, Image.FORMAT_RGBA8)
	for y in range(8):
		for x in range(32):
			var edge = 1.0 - smoothstep(9.0, 15.5, abs(x - 15.5))
			var tread = 0.72 if int(x / 4.0) % 2 == 0 else 1.0
			img.set_pixel(x, y, Color(1, 1, 1, edge * tread * randf_range(0.85, 1.0)))
	var m = StandardMaterial3D.new()
	m.albedo_texture = finish_texture(img)
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

# كثيب غير متماثل: وجه طويل لطيف ووجه قصير حاد
func make_dune_mesh(crest, wiggle):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n = 18
	for j in range(n + 1):
		var v = j * 2.0 / n - 1.0
		for i in range(n + 1):
			var u = i * 2.0 / n - 1.0
			var c = crest + sin(v * 3.2) * wiggle
			var side_h = smoothstep(-1.0, c, u) if u < c else 1.0 - smoothstep(c, 1.0, u)
			var h = side_h * pow(max(1.0 - v * v, 0.0), 1.4)
			st.set_uv(Vector2(u, v) * 2.0)
			st.add_vertex(Vector3(u, h - 0.02, v))
	for j in range(n):
		for i in range(n):
			var a = j * (n + 1) + i
			var b = a + 1
			var d = a + n + 1
			var e = d + 1
			for idx in [a, b, e, a, e, d]:
				st.add_index(idx)
	st.generate_normals()
	return st.commit()

# =========================================================
# البيئة: سماء، شمس، أرض، طريق، وعناصر الصحراء المتكررة
# =========================================================
func scenery():
	glow_tex = make_glow_texture()

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 24.0
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	var world = WorldEnvironment.new()
	world.environment = env
	add_child(world)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

	# أرض فيزيائية مسطحة تتبع السيارة (الصحراء بدون نهاية)
	var sand_tex = make_sand_textures()
	var sand_mat = make_mat(Color.WHITE, 0.95)
	sand_mat.albedo_texture = sand_tex[0]
	sand_mat.normal_enabled = true
	sand_mat.normal_texture = sand_tex[1]
	sand_mat.uv1_scale = Vector3(40, 40, 1)
	sand_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	ground_body = StaticBody3D.new()
	ground_body.position.y = -0.5
	shape(ground_body, Vector3(2000, 1, 2000), Vector3.ZERO)
	add_mesh(ground_body, plane_mesh(Vector2(1600, 1600)), Vector3(0, 0.5, 0), sand_mat, false)
	add_child(ground_body)

	var road_tex = make_road_textures()
	var road_mat = make_mat(Color.WHITE, 1.0, 0.05)
	road_mat.albedo_texture = road_tex[0]
	road_mat.normal_enabled = true
	road_mat.normal_texture = road_tex[1]
	road_mat.normal_scale = 1.25
	road_mat.roughness_texture = road_tex[2]
	road_mat.uv1_scale = Vector3(1, 1200.0 / ROAD_TILE, 1)
	road_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	road_mesh = add_mesh(self, plane_mesh(Vector2(22.6, 1200)), Vector3(0, 0.02, 0), road_mat, false)

	build_chunks(sand_tex)

	skid_mat = make_skid_material(Color(0.025, 0.025, 0.025, 0.72))
	sand_skid_mat = make_skid_material(Color(0.36, 0.23, 0.12, 0.55))

func build_chunks(sand_tex):
	var dune_mat = make_mat(Color("f1d3a6"), 1.0)
	dune_mat.albedo_texture = sand_tex[0]
	var pole_mat = make_mat(Color("70767e"), 0.45, 0.7)
	lamp_head_mat = make_mat(Color("d8d4c4"), 0.4)
	lamp_head_mat.emission = Color("ffd28a")
	lamp_head_mat.emission_energy_multiplier = 3.0
	var post_mat = make_mat(Color("e9e9e4"), 0.6)
	var reflector_mat = make_mat(Color("ff7a1a"), 0.3)
	reflector_mat.emission_enabled = true
	reflector_mat.emission = Color("ff6a00")
	reflector_mat.emission_energy_multiplier = 0.6
	var bush_mat = make_mat(Color("6d7040"), 1.0)
	var rock_mat = make_mat(Color("8d6848"), 1.0)
	var tire_mat = make_mat(Color("151515"), 0.92)
	var pool_mat = glow_mat(Color(1.0, 0.72, 0.38, 0.30), false)

	var dunes = [make_dune_mesh(0.35, 0.18), make_dune_mesh(-0.3, 0.25), make_dune_mesh(0.55, 0.1)]

	var bush_mesh = SphereMesh.new()
	bush_mesh.radius = 0.5
	bush_mesh.height = 0.9
	bush_mesh.radial_segments = 7
	bush_mesh.rings = 3

	var tire_mesh = TorusMesh.new()
	tire_mesh.inner_radius = 0.24
	tire_mesh.outer_radius = 0.46
	tire_mesh.rings = 14
	tire_mesh.ring_segments = 8

	var post_mesh = box_mesh(Vector3(0.12, 0.85, 0.08))
	var ref_mesh = box_mesh(Vector3(0.13, 0.14, 0.09))

	for slot in range(CHUNK_COUNT):
		var chunk = Node3D.new()
		add_child(chunk)
		chunks.append(chunk)

		# عواكس جانبية كل 8 أمتار (MultiMesh لتقليل أوامر الرسم)
		var posts = []
		var refs = []
		for i in range(8):
			for side in [-1.0, 1.0]:
				posts.append(Transform3D(Basis(), Vector3(side * 11.7, 0.42, i * 8.0 + 4.0)))
				refs.append(Transform3D(Basis(), Vector3(side * 11.7, 0.68, i * 8.0 + 4.0)))
		add_multi(chunk, post_mesh, post_mat, posts)
		add_multi(chunk, ref_mesh, reflector_mat, refs)

		# شجيرات صحراوية وصخور
		var bushes = []
		var rocks = []
		for i in range(12):
			var side = -1.0 if randf() < 0.5 else 1.0
			var center = Vector3(side * randf_range(14.0, 42.0), 0.15, randf() * CHUNK_LEN)
			for k in range(3):
				var sc = randf_range(0.45, 1.15)
				var off = Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
				bushes.append(Transform3D(Basis().scaled(Vector3(sc, sc * randf_range(0.6, 1.0), sc)), center + off))
		for i in range(8):
			var side = -1.0 if randf() < 0.5 else 1.0
			var sc = randf_range(0.2, 0.8)
			var rot = Basis.from_euler(Vector3(randf(), randf() * TAU, randf()))
			rocks.append(Transform3D(rot * Basis.from_scale(Vector3(sc * 1.4, sc * 0.7, sc)), Vector3(side * randf_range(13.0, 35.0), 0.05, randf() * CHUNK_LEN)))
		add_multi(chunk, bush_mesh, bush_mat, bushes)
		add_multi(chunk, box_mesh(Vector3.ONE * 0.8), rock_mat, rocks)

		# كثبان رملية مختلفة الأحجام
		for side in [-1.0, 1.0]:
			var dune = add_mesh(chunk, dunes[randi() % dunes.size()], Vector3(side * randf_range(56.0, 100.0), 0, randf() * CHUNK_LEN), dune_mat, false)
			dune.scale = Vector3(randf_range(18.0, 38.0), randf_range(4.0, 13.0), randf_range(22.0, 42.0))
			dune.rotation.y = randf_range(-0.6, 0.6) + (0.0 if randf() < 0.5 else PI)

		# عمود إنارة بالتناوب
		var ls = 1.0 if slot % 2 == 0 else -1.0
		add_mesh(chunk, cyl_mesh(0.11, 6.4), Vector3(ls * 13.0, 3.2, 20.0), pole_mat)
		add_mesh(chunk, box_mesh(Vector3(2.2, 0.1, 0.1)), Vector3(ls * 11.95, 6.35, 20.0), pole_mat, false)
		add_mesh(chunk, box_mesh(Vector3(0.7, 0.16, 0.34)), Vector3(ls * 10.8, 6.3, 20.0), lamp_head_mat, false)
		var pool = add_mesh(chunk, plane_mesh(Vector2(13, 15)), Vector3(ls * 8.5, 0.045, 20.0), pool_mat, false)
		night_nodes.append(pool)
		var halo = QuadMesh.new()
		halo.size = Vector2(2.2, 2.2)
		var h = add_mesh(chunk, halo, Vector3(ls * 10.8, 6.2, 20.0), glow_mat(Color(1.0, 0.75, 0.4, 0.8), true), false)
		night_nodes.append(h)

		# لوحات سرعة ومسافة (على يمين السائق = -X)
		if slot == 1 or slot == 6:
			speed_sign(chunk, "120" if slot == 1 else "140", Vector3(-13.4, 0, 44.0), pole_mat)
		elif slot == 4:
			distance_sign(chunk, "الرياض  ١٢٠\nالدمام  ٤٨٠", Vector3(-15.5, 0, 36.0), pole_mat)

		# كومة كفرات قديمة
		if slot % 3 == 2:
			var tp = Vector3(13.8 if slot % 2 == 0 else -13.8, 0.12, 50.0)
			for k in range(3):
				add_mesh(chunk, tire_mesh, tp + Vector3(randf_range(-0.07, 0.07), k * 0.22, randf_range(-0.07, 0.07)), tire_mat)

	update_chunks(0.0)

func add_multi(parent, mesh, mat, transforms):
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)

func sign_text(parent, text, pos, font_size, color):
	var l = Label3D.new()
	l.text = text
	l.position = pos
	l.rotation_degrees = Vector3(0, 180, 0)
	l.font_size = font_size
	l.pixel_size = 0.008
	l.modulate = color
	l.outline_size = 0
	l.shaded = true
	parent.add_child(l)

func speed_sign(parent, number, pos, pole_mat):
	add_mesh(parent, cyl_mesh(0.07, 2.4), pos + Vector3(0, 1.2, 0), pole_mat)
	var ring = add_mesh(parent, cyl_mesh(0.85, 0.06, 28), pos + Vector3(0, 3.0, 0), make_mat(Color("c62828"), 0.5))
	ring.rotation_degrees.x = 90
	var face = add_mesh(parent, cyl_mesh(0.68, 0.02, 28), pos + Vector3(0, 3.0, -0.035), make_mat(Color("f5f5f0"), 0.5), false)
	face.rotation_degrees.x = 90
	sign_text(parent, number, pos + Vector3(0, 3.0, -0.06), 80, Color("111111"))

func distance_sign(parent, text, pos, pole_mat):
	for dx in [-1.4, 1.4]:
		add_mesh(parent, cyl_mesh(0.08, 2.6), pos + Vector3(dx, 1.3, 0.05), pole_mat)
	add_mesh(parent, box_mesh(Vector3(3.8, 1.7, 0.06)), pos + Vector3(0, 3.3, 0), make_mat(Color("e8e8e8"), 0.5))
	add_mesh(parent, box_mesh(Vector3(3.64, 1.54, 0.02)), pos + Vector3(0, 3.3, -0.04), make_mat(Color("0b6b3a"), 0.5), false)
	sign_text(parent, text, pos + Vector3(0, 3.3, -0.07), 68, Color.WHITE)

# =========================================================
# منطقة اختبار التعليق: مطبات حقيقية لها تصادم
# المسار الأيسر (+X) فاضي لتجربة السرعة
# =========================================================
func build_test_track():
	test_track = Node3D.new()
	add_child(test_track)
	var mat = make_mat(Color.WHITE, 0.7)
	mat.vertex_color_use_as_albedo = true
	# 1) ثلاثة مطبات كاملة: اختبار الأمام ثم الخلف
	for z in [60.0, 78.0, 96.0]:
		add_bump(-10.3, 3.4, z, 1.2, 0.10, mat)
	# 2) مطبات متبادلة يسار/يمين: اختبار ميلان السيارة وتوازنها
	for i in range(8):
		if i % 2 == 0:
			add_bump(0.15, 2.6, 120.0 + i * 5.0, 1.0, 0.09, mat)
		else:
			add_bump(-2.6, -0.15, 120.0 + i * 5.0, 1.0, 0.09, mat)
	# 3) مطبات صغيرة متتالية: اختبار اهتزاز المساعدات
	for i in range(10):
		add_bump(-10.3, 3.4, 178.0 + i * 1.8, 0.45, 0.035, mat)

func add_bump(x0, x1, z, length, height, mat):
	var body = StaticBody3D.new()
	body.position.z = z
	test_track.add_child(body)

	var n = 10
	var profile = []
	for i in range(n + 1):
		var t = float(i) / n - 0.5
		profile.append(Vector2(t * length, height * (1.0 - 4.0 * t * t)))

	var points = PackedVector3Array()
	for p in profile:
		points.append(Vector3(x0, p.y, p.x))
		points.append(Vector3(x1, p.y, p.x))
	for end_z in [-length * 0.5, length * 0.5]:
		points.append(Vector3(x0, -0.1, end_z))
		points.append(Vector3(x1, -0.1, end_z))
	var hull = ConvexPolygonShape3D.new()
	hull.points = points
	var col = CollisionShape3D.new()
	col.shape = hull
	body.add_child(col)

	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stripes = int(ceil((x1 - x0) / 0.6))
	var w = (x1 - x0) / stripes
	for k in range(stripes):
		var color = Color("f2c12e") if k % 2 == 0 else Color("1c1c1e")
		var xa = x0 + k * w
		var xb = xa + w
		for i in range(n):
			var a = profile[i]
			var b = profile[i + 1]
			var normal = Vector3(0, b.x - a.x, -(b.y - a.y)).normalized()
			var quad = [Vector3(xa, a.y, a.x), Vector3(xb, a.y, a.x), Vector3(xb, b.y, b.x), Vector3(xa, b.y, b.x)]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_color(color)
				st.set_normal(normal)
				st.add_vertex(quad[idx] + Vector3(0, 0.022, 0))
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	body.add_child(mi)

func update_chunks(car_z):
	var base_index = floori(car_z / CHUNK_LEN) - 3
	for i in range(CHUNK_COUNT):
		var index = base_index + i
		chunks[posmod(index, CHUNK_COUNT)].position.z = index * CHUNK_LEN

func update_world():
	var p = car.global_position
	ground_body.position = Vector3(snappedf(p.x, GROUND_SNAP), -0.5, snappedf(p.z, GROUND_SNAP))
	road_mesh.position.z = snappedf(p.z, ROAD_TILE)
	update_chunks(p.z)
	# تتكرر منطقة المطبات كل 600 متر
	test_track.position.z = floori((p.z + 300.0) / 600.0) * 600.0
	blob_shadow.position = Vector3(p.x, 0.027, p.z)
	blob_shadow.rotation.y = atan2(car.global_basis.z.x, car.global_basis.z.z)

func apply_time():
	var t = TIMES[time_mode]
	sky_mat.sky_top_color = t["top"]
	sky_mat.sky_horizon_color = t["horizon"]
	sky_mat.ground_horizon_color = t["horizon"]
	sky_mat.ground_bottom_color = t["low"]
	sun.rotation_degrees = t["sun_rot"]
	sun.light_color = t["sun_color"]
	sun.light_energy = t["sun_energy"]
	env.ambient_light_color = t["amb_color"]
	env.ambient_light_sky_contribution = t["amb_sky"]
	env.ambient_light_energy = t["amb_energy"]
	env.fog_light_color = t["fog"]
	env.fog_density = t["fog_density"]
	smoke_light = t["smoke"]
	if fill_light != null:
		fill_light.light_color = t["amb_color"]
		fill_light.light_energy = [0.35, 0.4, 0.15][time_mode]
	var night = time_mode == 2
	lamp_head_mat.emission_enabled = night
	for n in night_nodes:
		n.visible = night

# =========================================================
# آثار الكفرات والدخان
# =========================================================
func spawn_skid(pos, dir):
	if dir.length_squared() < 0.01:
		return
	var node: MeshInstance3D
	if skid_nodes.size() < MAX_SKIDS:
		node = MeshInstance3D.new()
		node.mesh = plane_mesh(Vector2(0.32, 0.78))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		skid_nodes.append(node)
	else:
		node = skid_nodes[skid_idx]
		skid_idx = (skid_idx + 1) % MAX_SKIDS

	node.material_override = sand_skid_mat if abs(pos.x) > 11.0 else skid_mat
	var angle = atan2(dir.x, dir.z)
	node.global_position = Vector3(pos.x, 0.032, pos.z)
	node.rotation = Vector3(0, angle, 0)
	# إطالة القطعة مع السرعة حتى يصير الأثر متصل
	node.scale = Vector3(1, 1, clamp(dir.length() * 0.042 / 0.70, 1.0, 3.6))

func make_tire_smoke(parent):
	var p = CPUParticles3D.new()
	p.position = Vector3(0, -0.32, 0)
	p.emitting = false
	p.amount = 36
	p.lifetime = 1.25
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.direction = Vector3(0, 1, 0)
	p.spread = 48.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0, 0.8, 0)
	p.damping_min = 0.4
	p.damping_max = 1.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 1.1
	p.scale_amount_max = 2.3
	var grow = Curve.new()
	grow.add_point(Vector2(0.0, 0.3))
	grow.add_point(Vector2(0.45, 0.72))
	grow.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = grow
	var fade = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.55, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55), Color(0.86, 0.86, 0.88, 0.28), Color(0.75, 0.75, 0.78, 0.0)])
	p.color_ramp = fade
	var mesh = QuadMesh.new()
	mesh.size = Vector2(1.0, 1.0)
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = glow_tex
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mesh.material = mat
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	smoke_emitters.append(p)

func wheel(x, z, front):
	var w = VehicleWheel3D.new()
	w.position = Vector3(x, -0.24, z)
	w.wheel_radius = 0.36
	w.wheel_rest_length = 0.24
	w.suspension_travel = 0.32
	w.suspension_stiffness = 38.0
	w.suspension_max_force = 22000.0
	w.damping_compression = 0.90
	w.damping_relaxation = 1.35
	w.wheel_roll_influence = 0.24 if front else 0.18
	w.wheel_friction_slip = 3.2 if front else 2.45
	w.use_as_steering = front
	w.use_as_traction = not front
	box(w, Vector3(0.29, 0.72, 0.72), Vector3.ZERO, Color("111111"))
	car.add_child(w)
	if front:
		front_wheels.append(w)
	else:
		rear_wheels.append(w)
		make_tire_smoke(w)
	return w

func hilux():
	if not ResourceLoader.exists(MODEL_PATH):
		return
	var old = car.find_children("*", "MeshInstance3D", true, false)
	var model = load(MODEL_PATH).instantiate()
	var holder = Node3D.new()
	holder.add_child(model)
	car.add_child(holder)
	car_holder = holder
	car_model = model

	var total = AABB()
	var first = true
	var holder_inv = holder.global_transform.affine_inverse()
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var a = (holder_inv * m.global_transform) * m.get_aabb()
		total = a if first else total.merge(a)
		first = false

	var k = 5.2 / max(total.size.x, total.size.z)
	model_scale = k
	var angle = FLIP
	if total.size.x > total.size.z:
		angle += 90
	var turn = Basis(Vector3.UP, deg_to_rad(angle))
	holder.basis = turn.scaled(Vector3(k, k, k))

	var mid = total.get_center()
	var base = Vector3(mid.x, total.position.y, mid.z)
	holder.position = Vector3(0, -0.76, 0) - holder.basis * base

	visual_wheels.clear()
	var wheel_specs = {
		"wheel_01": {"front": true, "spin_dir": 1.0},
		"wheel_04": {"front": true, "spin_dir": -1.0},
		"wheel_02": {"front": false, "spin_dir": 1.0},
		"wheel_03": {"front": false, "spin_dir": -1.0},
	}
	for wname in wheel_specs.keys():
		var wnode = model.find_child(wname, true, false)
		if wnode != null and wnode is Node3D:
			var spec = wheel_specs[wname]
			visual_wheels.append({
				"node": wnode,
				"base_basis": wnode.basis,
				"base_pos": wnode.position,
				"phys": wheel_nodes_phys.get(wname, null),
				"front": spec["front"],
				"spin_dir": spec["spin_dir"],
				"susp_off": 0.0,
			})

	for c in old:
		c.hide()

# =========================================================
# لمعة السيارة (خامات GLB)
# =========================================================
func mesh_aabb_in_car(m):
	return (car.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()

func enhance_materials():
	if car_model == null:
		return
	var cache = {}
	for m in car_model.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		var is_front = mesh_aabb_in_car(m).get_center().z > 0.8
		for s in range(m.mesh.get_surface_count()):
			var src = m.get_active_material(s)
			if src == null or not src is BaseMaterial3D:
				continue
			var mname = src.resource_name.to_lower()
			if mname == "" and m.mesh is ArrayMesh:
				mname = m.mesh.surface_get_name(s).to_lower()
			mname = mname.get_slice(".", 0)
			var key = str(src.get_instance_id()) + ("f" if is_front else "r")
			if not cache.has(key):
				var mat = src.duplicate()
				tune_material(mat, mname, is_front)
				cache[key] = mat
			m.set_surface_override_material(s, cache[key])

# جودة أعلى: تنعيم حواف، ظلال أدق، وإضاءة تعبئة تخص السيارة فقط
func setup_car_quality():
	# WebGL/mobile browsers have a tighter GPU and memory budget than desktop.
	# Keep the original high-quality settings for native builds.
	if OS.has_feature("web"):
		get_viewport().msaa_3d = Viewport.MSAA_2X
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	else:
		get_viewport().msaa_3d = Viewport.MSAA_4X
		RenderingServer.directional_shadow_atlas_set_size(4096, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	if car_model == null:
		return
	for m in car_model.find_children("*", "MeshInstance3D", true, false):
		m.layers = 3 # الطبقة 1 للعالم + الطبقة 2 للسيارة
	fill_light = DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-22, 200, 0)
	fill_light.light_cull_mask = 2
	fill_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill_light)

func set_pbr(mat, metal, rough):
	mat.metallic_texture = null
	mat.roughness_texture = null
	mat.metallic = metal
	mat.roughness = rough
	mat.metallic_specular = 0.5

func tune_material(mat, mname, is_front):
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match mname:
		"body":
			set_pbr(mat, 0.45, 0.24)
			mat.clearcoat_enabled = true
			mat.clearcoat = 1.0
			mat.clearcoat_roughness = 0.03
		"body_secondary":
			set_pbr(mat, 0.35, 0.40)
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.6
			mat.clearcoat_roughness = 0.12
		"chrome":
			set_pbr(mat, 1.0, 0.06)
		"rims":
			set_pbr(mat, 0.92, 0.18)
		"glass":
			set_pbr(mat, 0.6, 0.03)
			mat.albedo_color = mat.albedo_color * Color(0.55, 0.65, 0.75, 1.0)
		"headlights", "headlights_glass":
			set_pbr(mat, 0.5, 0.05)
			if is_front:
				mat.emission_enabled = true
				mat.emission = Color("fff1d0")
				mat.emission_energy_multiplier = 0.0
				head_mats.append(mat)
		"tiers":
			set_pbr(mat, 0.0, 0.92)
		"plastic":
			set_pbr(mat, 0.0, 0.6)

# =========================================================
# الأنوار: أمامية، فرامل، ريوس، إشارات
# =========================================================
# يقرأ مكان مصابيح الموديل حسب اسم العقدة، وإذا ما لقاها يستخدم قيم افتراضية
func lamp_anchor(key, front):
	var fallback = Vector3(0.72, 0.02, 2.58) if front else Vector3(0.86, 0.06, -2.60)
	if car_model == null:
		return fallback
	var total = AABB()
	var found = false
	for m in car_model.find_children("*", "MeshInstance3D", true, false):
		var node = m
		var hit = false
		while node != null and node != car_model:
			if str(node.name).to_lower().contains(key):
				hit = true
				break
			node = node.get_parent()
		if hit:
			var a = mesh_aabb_in_car(m)
			total = total.merge(a) if found else a
			found = true
	if not found or total.size.x < 0.8 or total.size.x > 2.3:
		return fallback
	var z = total.end.z if front else total.position.z
	if (front and z < 1.8) or (not front and z > -1.8):
		return fallback
	return Vector3(total.size.x * 0.5 - 0.11, total.get_center().y, z)

# مصباح صغير = عدسة مضيئة + هالة، ويظهر فقط وهو شغال
func make_lamp(pos, size, color, halo_size):
	var lamp = Node3D.new()
	lamp.position = pos
	car.add_child(lamp)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	add_mesh(lamp, box_mesh(size), Vector3.ZERO, mat, false)
	var q = QuadMesh.new()
	q.size = Vector2(halo_size, halo_size)
	var halo = add_mesh(lamp, q, Vector3(0, 0, sign(pos.z) * 0.06), glow_mat(Color(color.r, color.g, color.b, 0.65), true), false)
	lamp.set_meta("halo", halo)
	lamp.visible = false
	return lamp

func make_omni(pos, color, light_range):
	var o = OmniLight3D.new()
	o.position = pos
	o.light_color = color
	o.omni_range = light_range
	o.light_energy = 0.0
	o.visible = false
	car.add_child(o)
	return o

func setup_car_lights():
	var f = lamp_anchor("headlight", true)
	var r = lamp_anchor("backlight", false)

	for side in [-1.0, 1.0]:
		var spot = SpotLight3D.new()
		spot.position = Vector3(side * f.x, f.y, f.z + 0.08)
		spot.light_color = Color("fff0cc")
		spot.spot_angle_attenuation = 0.8
		spot.spot_attenuation = 0.7
		car.add_child(spot)
		head_spots.append(spot)

		var q = QuadMesh.new()
		q.size = Vector2(0.55, 0.55)
		var halo = add_mesh(car, q, Vector3(side * f.x, f.y, f.z + 0.07), glow_mat(Color(1.0, 0.93, 0.75, 0.8), true), false)
		head_halos.append(halo)

		var rx = r.x + 0.09
		tail_lamps.append(make_lamp(Vector3(side * rx, r.y + 0.05, r.z - 0.012), Vector3(0.10, 0.20, 0.02), Color("ff1408"), 0.42))
		reverse_lamps.append(make_lamp(Vector3(side * rx, r.y - 0.14, r.z - 0.012), Vector3(0.09, 0.06, 0.02), Color("f4f8ff"), 0.35))

		# side = +1 هو يسار السائق، -1 يمين السائق
		var list = left_lamps if side > 0.0 else right_lamps
		list.append(make_lamp(Vector3(side * rx, r.y - 0.06, r.z - 0.016), Vector3(0.10, 0.08, 0.02), Color("ffa000"), 0.48))
		list.append(make_lamp(Vector3(side * (f.x + 0.14), f.y - 0.04, f.z + 0.012), Vector3(0.1, 0.08, 0.02), Color("ffa000"), 0.6))
		list.append(make_lamp(Vector3(side * 1.06, f.y + 0.12, 1.15), Vector3(0.03, 0.05, 0.14), Color("ffa000"), 0.3))

	tail_omni = make_omni(Vector3(0, r.y + 0.1, r.z - 0.45), Color("ff1808"), 5.5)
	reverse_omni = make_omni(Vector3(0, r.y - 0.1, r.z - 0.6), Color("eef4ff"), 7.0)
	apply_headlights()

	blob_shadow = add_mesh(self, plane_mesh(Vector2(3.1, 6.3)), Vector3(0, 0.027, 0), null, false)
	var sm = StandardMaterial3D.new()
	sm.albedo_texture = make_shadow_texture()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.render_priority = -1
	blob_shadow.material_override = sm

func apply_headlights():
	var high = headlight_mode == 2
	for spot in head_spots:
		spot.visible = headlight_mode > 0
		spot.rotation_degrees = Vector3(-2.0 if high else -7.0, 180, 0)
		spot.light_energy = 9.0 if high else 5.0
		spot.spot_range = 65.0 if high else 32.0
		spot.spot_angle = 27.0 if high else 35.0
	for mat in head_mats:
		mat.emission_energy_multiplier = [0.0, 2.2, 4.0][headlight_mode]
	for halo in head_halos:
		halo.visible = headlight_mode > 0
		halo.scale = Vector3.ONE * (1.5 if high else 1.0)

func set_signal(mode):
	signal_mode = SIG_OFF if signal_mode == mode else mode
	signal_armed = false
	blink_on = signal_mode != SIG_OFF
	blink_timer = BLINK_HALF
	play_click(blink_on)

func update_vehicle_fx(delta, brake_amt, drift_on, steer_input):
	# إلغاء الإشارة تلقائيًا بعد اللفة ورجوع الدركسون
	if signal_mode == SIG_LEFT or signal_mode == SIG_RIGHT:
		if steer_input * signal_mode > 0.35:
			signal_armed = true
		elif signal_armed and abs(steer_input) < 0.08:
			signal_mode = SIG_OFF
			blink_on = false
	if signal_mode != SIG_OFF:
		blink_timer -= delta
		if blink_timer <= 0.0:
			blink_timer += BLINK_HALF
			blink_on = not blink_on
			play_click(blink_on)

	var left_on = blink_on and (signal_mode == SIG_LEFT or signal_mode == SIG_HAZARD)
	var right_on = blink_on and (signal_mode == SIG_RIGHT or signal_mode == SIG_HAZARD)
	for l in left_lamps:
		l.visible = left_on
	for l in right_lamps:
		l.visible = right_on

	# أنوار الفرامل حسب ضغط الدواسة أو الجلنط، وإضاءة خلفية خفيفة مع الأنوار
	var braking = max(brake_amt, 0.85 if drift_on else 0.0)
	var running = 0.22 if headlight_mode > 0 else 0.0
	var tail = max(braking, running)
	for l in tail_lamps:
		l.visible = tail > 0.03
		l.get_meta("halo").scale = Vector3.ONE * (0.35 + tail * 1.1)
	tail_omni.visible = braking > 0.03
	tail_omni.light_energy = braking * 3.2

	var reversing = gear == -1
	for l in reverse_lamps:
		l.visible = reversing
	reverse_omni.visible = reversing
	reverse_omni.light_energy = 2.0 if reversing else 0.0

	# لون الدخان: رمادي على الأسفلت وترابي على الرمل
	for em in smoke_emitters:
		var base = Color("e0b980") if abs(em.global_position.x) > 11.0 else Color(0.93, 0.93, 0.95)
		em.color = Color(base.r * smoke_light, base.g * smoke_light, base.b * smoke_light, 1.0)

	btn_left.active = left_on
	btn_right.active = right_on
	btn_hazard.active = signal_mode == SIG_HAZARD and blink_on

# =========================================================
# صوت نقر الإشارة
# =========================================================
func make_click(freq):
	var count = 500
	var data = PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t = i / SAMPLE_RATE
		var v = (sin(t * freq * TAU) * 0.7 + randf_range(-0.3, 0.3)) * exp(-t * 320.0)
		data.encode_s16(i * 2, int(clamp(v, -1.0, 1.0) * 22000.0))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(SAMPLE_RATE)
	w.data = data
	return w

func setup_click_sound():
	tick_wav = make_click(2300.0)
	tock_wav = make_click(1600.0)
	click_player = AudioStreamPlayer.new()
	click_player.volume_db = -8.0
	add_child(click_player)

func play_click(high):
	if click_player == null:
		return
	click_player.stream = tick_wav if high else tock_wav
	click_player.play()

func setup_engine_sound():
	var gen = AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.1
	eng_player = AudioStreamPlayer.new()
	eng_player.stream = gen
	eng_player.volume_db = -6.0
	add_child(eng_player)
	eng_player.play()
	eng_pb = eng_player.get_stream_playback()

func load_loop(file):
	for ext in ["ogg", "wav", "mp3"]:
		var path = "res://sounds/%s.%s" % [file, ext]
		if not ResourceLoader.exists(path):
			continue
		var stream = load(path)
		if stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		else:
			stream.loop = true
		var player = AudioStreamPlayer.new()
		player.stream = stream
		player.volume_db = -80.0
		add_child(player)
		player.play()
		return player
	return null

func setup_real_sounds():
	engine_player = load_loop("engine")
	idle_player = load_loop("engine_idle")
	screech_player = load_loop("screech")

func update_real_sounds():
	if engine_player != null:
		var mix = 1.0
		if idle_player != null:
			mix = clamp((rpm - 1000.0) / 1400.0, 0.0, 1.0)
			idle_player.pitch_scale = clamp(rpm / 900.0, 0.9, 1.8)
			idle_player.volume_db = linear_to_db(max((1.0 - mix) * 0.7, 0.0001))
		engine_player.pitch_scale = clamp(rpm / ENGINE_SAMPLE_RPM, 0.45, 2.4)
		engine_player.volume_db = linear_to_db(max(mix * (0.5 + 0.5 * eng_throttle), 0.0001))
	if screech_player != null:
		var vol = 0.0 if abs(car.global_position.x) > 11.2 else clamp((slide_intensity - 0.15) * 1.3, 0.0, 1.0)
		screech_player.pitch_scale = 0.9 + slide_intensity * 0.2
		screech_player.volume_db = linear_to_db(max(vol * 0.8, 0.0001))

func fill_engine_sound():
	if eng_pb == null:
		return
	var frames = eng_pb.get_frames_available()
	var inc = eng_hz / SAMPLE_RATE
	var sub_inc = (eng_hz * 0.5) / SAMPLE_RATE
	var screech_inc = (1150.0 + slide_intensity * 260.0) / SAMPLE_RATE
	var on_sand_snd = car != null and abs(car.global_position.x) > 11.2
	var screech_vol = 0.0 if on_sand_snd else clamp(slide_intensity, 0.0, 1.0) * 0.24
	var cutoff = lerp(0.11, 0.38, eng_throttle)

	if screech_player != null:
		screech_vol = 0.0
	# صرير مطاط: ضوضاء مفلترة برنين بدل الصفير
	var scr_f = 2.0 * sin(PI * (950.0 + slide_intensity * 250.0 + randf_range(-70.0, 70.0)) / SAMPLE_RATE)

	for _i in range(frames):
		eng_phase = fmod(eng_phase + inc, 1.0)
		eng_sub_phase = fmod(eng_sub_phase + sub_inc, 1.0)
		screech_phase = fmod(screech_phase + screech_inc, 1.0)

		var t = eng_phase * TAU
		var sub_t = eng_sub_phase * TAU

		var cyl_pulse = 0.72 + 0.28 * sin(sub_t)
		var base_wave = sin(t) * 0.50
		var sub_rumble = sin(sub_t) * 0.32
		var harm2 = sin(t * 2.0) * (0.20 + 0.14 * eng_throttle)
		var harm3 = sin(t * 3.0) * (0.08 + 0.12 * eng_throttle)
		var saw = (eng_phase * 2.0 - 1.0) * (0.14 + 0.18 * eng_throttle)
		var grit = (randf() * 2.0 - 1.0) * (0.03 + 0.09 * eng_throttle)

		var raw = (base_wave + sub_rumble + harm2 + harm3 + saw) * cyl_pulse + grit
		var driven = raw * (1.2 + eng_throttle * 0.95)
		var shaped = driven / (1.0 + abs(driven))

		eng_lp1 = lerp(eng_lp1, shaped, cutoff)
		eng_lp2 = lerp(eng_lp2, eng_lp1, cutoff)

		var screech = 0.0
		if screech_vol > 0.005:
			var s_noise = randf() * 2.0 - 1.0
			scr_low += scr_f * scr_band
			scr_band += scr_f * (s_noise - scr_low - 0.11 * scr_band)
			screech = clamp(scr_band * 0.8 + s_noise * 0.12, -1.0, 1.0) * screech_vol

		var out = clamp(eng_lp2 * (0.0 if engine_player != null else 0.82) + screech, -0.95, 0.95)
		eng_pb.push_frame(Vector2(out, out))

func make_rect_btn(layer, text, bg):
	var b = ColorRect.new()
	b.layout_direction = Control.LAYOUT_DIRECTION_LTR
	b.color = bg
	var l = Label.new()
	l.layout_direction = Control.LAYOUT_DIRECTION_LTR
	l.text = text
	l.position = Vector2(10, 6)
	l.add_theme_font_size_override("font_size", 22)
	b.add_child(l)
	layer.add_child(b)
	return b

func make_pedal(layer, text, color, tall):
	var p = PedalSlider.new()
	p.layout_direction = Control.LAYOUT_DIRECTION_LTR
	p.fill_color = color
	p.tall_ribbed = tall
	var l = Label.new()
	l.layout_direction = Control.LAYOUT_DIRECTION_LTR
	l.text = text
	l.position = Vector2(6, 4)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	p.add_child(l)
	layer.add_child(p)
	return p

# =========================================================
# الأزرار العلوية
# =========================================================
func make_hud_button(layer, icon, color):
	var b = HudButton.new()
	b.layout_direction = Control.LAYOUT_DIRECTION_LTR
	b.icon = icon
	b.active_color = color
	layer.add_child(b)
	return b

func setup_hud_buttons(layer):
	btn_left = make_hud_button(layer, "left", Color("5dff6a"))
	btn_hazard = make_hud_button(layer, "hazard", Color("ff5347"))
	btn_right = make_hud_button(layer, "right", Color("5dff6a"))
	btn_light = make_hud_button(layer, "light", Color("64b5f6"))
	btn_time = make_hud_button(layer, "time", Color("ffcc66"))
	btn_cam = make_hud_button(layer, "cam", Color("80deea"))
	btn_4wd = make_hud_button(layer, "4wd", Color("ffab40"))
	btn_load = make_hud_button(layer, "load", Color("d7b98a"))
	refresh_hud_buttons()

func refresh_hud_buttons():
	btn_light.mode = headlight_mode
	btn_light.caption = ["OFF", "LOW", "HIGH"][headlight_mode]
	btn_light.active = headlight_mode > 0
	btn_time.mode = time_mode
	btn_time.caption = TIMES[time_mode]["name"]
	btn_4wd.active = drive_mode > 0
	btn_4wd.caption = ["2H", "4H", "4L"][drive_mode]
	btn_load.active = load_idx > 0
	btn_load.caption = "%d KG" % int(LOADS[load_idx])
	btn_cam.active = cam_orbit
	btn_cam.caption = "ORBIT" if cam_orbit else "CAM"

# المسافة العلوية الآمنة (النوتش / الجزيرة)
func top_inset():
	# Browser canvas does not expose the same native safe-area rectangle.
	# Keep HUD controls inside the responsive canvas on Web exports.
	if OS.has_feature("web"):
		return 0.0
	var win = DisplayServer.window_get_size()
	if win.y <= 0:
		return 0.0
	var s = get_viewport().get_visible_rect().size
	var safe = DisplayServer.get_display_safe_area()
	return clamp(safe.position.y * s.y / win.y, 0.0, s.y * 0.07)

func layout_hud_buttons(s, top):
	var gap = 8.0
	var w = min((s.x - 40.0 - gap * 4.0) / 5.0, 90.0)
	var h = clamp(w * 0.82, 30.0, 70.0)
	var x = 20.0
	var all_hud = [btn_left, btn_hazard, btn_right, btn_light, btn_time, btn_cam]
	w = min((s.x - 40.0 - gap * float(all_hud.size() - 1)) / float(all_hud.size()), 84.0)
	h = clamp(w * 0.88, 30.0, 68.0)
	for b in all_hud:
		b.position = Vector2(x, top + 84.0)
		b.size = Vector2(w, h)
		x += w + gap
	# صف ثاني: الدبل والحمولة
	btn_4wd.position = Vector2(20.0, top + 84.0 + h + gap)
	btn_4wd.size = Vector2(w, h)
	btn_load.position = Vector2(20.0 + w + gap, top + 84.0 + h + gap)
	btn_load.size = Vector2(w, h)

func press_hud_button(pos):
	if btn_4wd.get_global_rect().has_point(pos):
		cycle_drive_mode()
	elif btn_load.get_global_rect().has_point(pos):
		load_idx = (load_idx + 1) % LOADS.size()
		apply_load()
		refresh_hud_buttons()
	elif btn_left.get_global_rect().has_point(pos):
		set_signal(SIG_LEFT)
	elif btn_right.get_global_rect().has_point(pos):
		set_signal(SIG_RIGHT)
	elif btn_hazard.get_global_rect().has_point(pos):
		set_signal(SIG_HAZARD)
	elif btn_light.get_global_rect().has_point(pos):
		headlight_mode = (headlight_mode + 1) % 3
		apply_headlights()
		refresh_hud_buttons()
	elif btn_time.get_global_rect().has_point(pos):
		time_mode = (time_mode + 1) % 3
		apply_time()
		# تشغيل الواطي تلقائيًا عند دخول الليل
		if time_mode == 2 and headlight_mode == 0:
			headlight_mode = 1
			apply_headlights()
		refresh_hud_buttons()
	elif btn_cam.get_global_rect().has_point(pos):
		cam_orbit = not cam_orbit
		orbit_touches.clear()
		orbit_prev_pinch = 0.0
		refresh_hud_buttons()
	else:
		return false
	return true

func cycle_drive_mode():
	var kmh = car.linear_velocity.length() * 3.6
	var next = (drive_mode + 1) % 3
	# ما يعشق الدبل على سرعة عالية
	if next == 1 and kmh > 100.0:
		return
	if next == 2 and kmh > 20.0:
		next = 0
	drive_mode = next
	play_click(drive_mode > 0)
	refresh_hud_buttons()

func setup_cargo():
	var mat = make_mat(Color("9a6b3f"), 0.9)
	var spots = [Vector3(0, 0.42, -1.65), Vector3(0, 0.42, -2.15)]
	for p in spots:
		cargo.append(add_mesh(car, box_mesh(Vector3(1.25, 0.45, 0.45)), p, mat))
	apply_load()

func apply_load():
	var kg = LOADS[load_idx]
	var k = kg / 1000.0
	# الكتلة الإضافية تؤثر في التسارع والفرملة والتعليق عبر محرك الفيزياء.
	car.mass = 1500.0 + kg
	# الحمولة منخفضة داخل الصندوق وقريبة من المحور الخلفي، لا فوق السقف.
	car.center_of_mass = Vector3(0.0, -0.35 - 0.04 * k, 0.22 - 0.22 * k)
	# لا نُليّن النوابض مع الحمولة؛ نزيد معدلها وقوة التحمل تدريجيًا لمنع هبوط المؤخرة.
	for fw in front_wheels:
		fw.suspension_stiffness = 38.0 * (1.0 + 0.08 * k)
		fw.suspension_max_force = 22000.0 * (1.0 + 0.12 * k)
		fw.damping_compression = 0.90 + 0.05 * k
		fw.damping_relaxation = 1.35 + 0.05 * k
	for rw in rear_wheels:
		rw.suspension_stiffness = 38.0 * (1.0 + 0.42 * k)
		rw.suspension_max_force = 22000.0 * (1.0 + 0.55 * k)
		rw.damping_compression = 0.90 + 0.18 * k
		rw.damping_relaxation = 1.35 + 0.12 * k
	for i in range(cargo.size()):
		cargo[i].visible = i < load_idx

func layout_ui():
	var s = get_viewport().get_visible_rect().size
	# الدركسون في اليسار بالأسفل
	var w_sz = min(s.x * 0.40, s.y * 0.21)
	wheel_ui.position = Vector2(s.x * 0.03, s.y * 0.96 - w_sz)
	wheel_ui.size = Vector2(w_sz, w_sz)

	# زر الجلنط (DRIFT) فوق الدركسون
	drift_btn.position = Vector2(s.x * 0.04, s.y * 0.68)
	drift_btn.size = Vector2(s.x * 0.23, s.y * 0.062)
	drift_rect = Rect2(drift_btn.position, drift_btn.size)

	# أزرار القير فوق الدواسات
	gear_down_btn.position = Vector2(s.x * 0.48, s.y * 0.65)
	gear_down_btn.size = Vector2(s.x * 0.22, s.y * 0.062)
	gear_down_rect = Rect2(gear_down_btn.position, gear_down_btn.size)

	gear_up_btn.position = Vector2(s.x * 0.73, s.y * 0.65)
	gear_up_btn.size = Vector2(s.x * 0.22, s.y * 0.062)
	gear_up_rect = Rect2(gear_up_btn.position, gear_up_btn.size)

	# 3 دواسات مثل السيارة القير العادي الحقيقية: كلتش | فرامل | بنزين
	clutch_ui.position = Vector2(s.x * 0.47, s.y * 0.75)
	clutch_ui.size = Vector2(s.x * 0.145, s.y * 0.20)

	brake_ui.position = Vector2(s.x * 0.635, s.y * 0.75)
	brake_ui.size = Vector2(s.x * 0.145, s.y * 0.20)

	gas_ui.position = Vector2(s.x * 0.80, s.y * 0.725)
	gas_ui.size = Vector2(s.x * 0.16, s.y * 0.225)

	# شريط الـ RPM والأزرار بالأعلى
	var top = top_inset()
	hud.position = Vector2(20, top + 18)
	rpm_bar_bg.position = Vector2(20, top + 62)
	rpm_bar_bg.size = Vector2(min(s.x - 40, 320), 12)
	layout_hud_buttons(s, top)

func _process(_delta):
	layout_ui()
	fill_engine_sound()
	update_real_sounds()

func _ready():
	scenery()
	car = VehicleBody3D.new()
	car.mass = 1500.0
	car.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	car.linear_damp = 0.0
	car.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	car.angular_damp = 0.24
	car.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	car.center_of_mass = Vector3(0, -0.35, 0.22)
	car.position = Vector3(0, 1.0, 0)
	shape(car, Vector3(2.04, 0.85, 5.15), Vector3(0, 0.1, 0))
	box(car, Vector3(2.04, 0.7, 5.2), Vector3(0, 0.1, 0), Color.WHITE)

	wheel_nodes_phys.clear()
	for x in [-0.84, 0.84]:
		var fw = wheel(x, 1.70, true)
		var rw = wheel(x, -1.43, false)
		if x > 0.0:
			wheel_nodes_phys["wheel_01"] = fw
			wheel_nodes_phys["wheel_02"] = rw
		else:
			wheel_nodes_phys["wheel_04"] = fw
			wheel_nodes_phys["wheel_03"] = rw

	add_child(car)
	hilux()
	enhance_materials()
	setup_car_quality()
	setup_car_lights()
	build_test_track()
	setup_cargo()

	cam = Camera3D.new()
	cam.fov = CAM_FOV
	cam.near = 0.25
	cam.far = 900.0
	var initial_forward = car.global_basis.z.normalized()
	cam.global_position = car.global_position - initial_forward * CAM_DIST + Vector3.UP * CAM_HEIGHT
	add_child(cam)
	cam.look_at(car.global_position + Vector3.UP * CAM_LOOK_Y)
	cam.make_current()

	var layer = CanvasLayer.new()
	add_child(layer)

	hud = Label.new()
	hud.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hud.position = Vector2(20, 18)
	hud.add_theme_font_size_override("font_size", 32)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	layer.add_child(hud)

	rpm_bar_bg = ColorRect.new()
	rpm_bar_bg.color = Color(0, 0, 0, 0.55)
	layer.add_child(rpm_bar_bg)
	rpm_bar_fill = ColorRect.new()
	rpm_bar_fill.color = Color("4caf50")
	rpm_bar_bg.add_child(rpm_bar_fill)

	# الدركسون
	wheel_ui = SteeringWheel.new()
	wheel_ui.layout_direction = Control.LAYOUT_DIRECTION_LTR
	layer.add_child(wheel_ui)

	# الدواسات الثلاث (كلتش، فرامل، بنزين)
	clutch_ui = make_pedal(layer, "CLUTCH", Color("42a5f5"), false)
	brake_ui = make_pedal(layer, "BRAKE", Color("ef5350"), false)
	gas_ui = make_pedal(layer, "GAS", Color("66bb6a"), true)

	# الأزرار المساعدة
	drift_btn = make_rect_btn(layer, "DRIFT", Color(0.78, 0.18, 0.12, 0.68))
	gear_down_btn = make_rect_btn(layer, "GEAR -", Color(0, 0, 0, 0.52))
	gear_up_btn = make_rect_btn(layer, "GEAR +", Color(0, 0, 0, 0.52))

	setup_hud_buttons(layer)
	apply_time()
	layout_ui()
	setup_engine_sound()
	setup_click_sound()
	setup_real_sounds()

func _input(event):
	if event is InputEventScreenTouch:
		var pos = event.position
		if event.pressed and not event.canceled:
			if press_hud_button(pos):
				return
			if wheel_ui.get_global_rect().has_point(pos) and wheel_ui.touch_id == -1:
				wheel_ui.touch_id = event.index
				wheel_ui.touch_origin = pos
			elif gas_ui.get_global_rect().has_point(pos) and gas_ui.touch_id == -1:
				gas_ui.touch_id = event.index
				gas_ui.update_from_pos(pos)
			elif brake_ui.get_global_rect().has_point(pos) and brake_ui.touch_id == -1:
				brake_ui.touch_id = event.index
				brake_ui.update_from_pos(pos)
			elif clutch_ui.get_global_rect().has_point(pos) and clutch_ui.touch_id == -1:
				clutch_ui.touch_id = event.index
				clutch_ui.update_from_pos(pos)
			elif drift_rect.has_point(pos) and drift_touch_id == -1:
				drift_touch_id = event.index
			elif gear_up_rect.has_point(pos):
				var prev = gear
				gear = min(gear + 1, 5)
				if gear != prev:
					shift_blip = -16.0
			elif gear_down_rect.has_point(pos):
				var prev = gear
				gear = max(gear - 1, -1)
				if gear != prev:
					shift_blip = 22.0
			elif cam_orbit:
				orbit_touches[event.index] = pos
				if orbit_touches.size() == 2:
					var pts = orbit_touches.values()
					orbit_prev_pinch = pts[0].distance_to(pts[1])
		else:
			if event.index == wheel_ui.touch_id:
				wheel_ui.touch_id = -1
			if event.index == gas_ui.touch_id:
				gas_ui.touch_id = -1
			if event.index == brake_ui.touch_id:
				brake_ui.touch_id = -1
			if event.index == clutch_ui.touch_id:
				clutch_ui.touch_id = -1
			if event.index == drift_touch_id:
				drift_touch_id = -1
			if orbit_touches.has(event.index):
				orbit_touches.erase(event.index)
				orbit_prev_pinch = 0.0

	elif event is InputEventScreenDrag:
		var pos = event.position
		if event.index == wheel_ui.touch_id:
			var dx = pos.x - wheel_ui.touch_origin.x
			var max_drag = max(wheel_ui.size.x * 0.55, 65.0)
			wheel_ui.value = clamp(-dx / max_drag, -1.0, 1.0)
		elif event.index == gas_ui.touch_id:
			gas_ui.update_from_pos(pos)
		elif event.index == brake_ui.touch_id:
			brake_ui.update_from_pos(pos)
		elif event.index == clutch_ui.touch_id:
			clutch_ui.update_from_pos(pos)
		elif cam_orbit and orbit_touches.has(event.index):
			orbit_touches[event.index] = pos
			if orbit_touches.size() == 1:
				orbit_yaw -= event.relative.x * 0.0085
				orbit_pitch = clamp(orbit_pitch + event.relative.y * 0.007, -0.04, 1.38)
			elif orbit_touches.size() >= 2:
				var pts = orbit_touches.values()
				var d = pts[0].distance_to(pts[1])
				if orbit_prev_pinch > 1.0:
					orbit_dist = clamp(orbit_dist - (d - orbit_prev_pinch) * 0.025, 1.6, 18.0)
				orbit_prev_pinch = d

func _physics_process(delta):
	var forward = car.global_basis.z
	var right = car.global_basis.x
	var speed_ms = car.linear_velocity.dot(forward)
	var lat_speed = car.linear_velocity.dot(right)
	var kmh = speed_ms * 3.6
	var abs_kmh = abs(kmh)

	var throttle = gas_ui.value     # 0.0 .. 1.0
	var brake_amt = brake_ui.value  # 0.0 .. 1.0
	var clutch_amt = clutch_ui.value # 0.0 = معشّق، 1.0 = مفصول
	var drift_on = (drift_touch_id != -1)
	var steer_input = wheel_ui.value # -1.0 .. +1.0

	# كشف حركة "نتر الكلتش" (Clutch Kick) للتفحيط الواقعي!
	if prev_clutch > 0.65 and clutch_amt < 0.35 and throttle > 0.55 and gear > 0 and gear <= 3:
		clutch_kick_timer = 0.55
	prev_clutch = clutch_amt
	clutch_kick_timer = max(clutch_kick_timer - delta, 0.0)

	# مقاومة هواء واقعية
	if abs(speed_ms) > 1.0:
		var aero_drag = -0.5 * AIR_DENSITY * DRAG_CD * FRONT_AREA * speed_ms * abs(speed_ms)
		var rolling = -sign(speed_ms) * ROLL_RESIST * car.mass * 9.8
		car.apply_central_force(forward * (aero_drag + rolling))

	# عزم المحرك مربوط بتدريج دعسة البنزين والكلتش
	var engaged = clamp(1.0 - clutch_amt * 1.15, 0.0, 1.0)
	# فصل الدبل تلقائيًا مع السرعة
	if drive_mode == 2 and abs_kmh > 42.0:
		drive_mode = 1
		refresh_hud_buttons()
	if drive_mode == 1 and abs_kmh > 105.0:
		drive_mode = 0
		refresh_hud_buttons()
	var range_force = LOW_FORCE if drive_mode == 2 else 1.0
	var range_speed = LOW_SPEED if drive_mode == 2 else 1.0
	var force = 0.0
	if throttle > 0.01 and engaged > 0.01:
		if gear > 0:
			var g_idx = gear - 1
			var top_g = GEAR_TOP[g_idx] * range_speed
			if kmh < top_g:
				var ratio = clamp(1.0 - pow(max(kmh, 0.0) / top_g, 3.0), 0.25, 1.0)
				force = GEAR_FORCE[g_idx] * range_force * ratio * throttle * engaged
				if clutch_kick_timer > 0.0:
					force *= 1.35
		elif gear == -1 and kmh > REVERSE_TOP * range_speed:
			force = REVERSE_FORCE * range_force * throttle * engaged

	car.engine_force = force

	# فرامل متدرجة واقعية + جلنط خلفي فقط
	var front_brake = 82.0 * brake_amt
	var rear_brake = 90.0 * brake_amt
	if drift_on and throttle < 0.2:
		rear_brake = max(rear_brake, 32.0)
	for fw in front_wheels:
		fw.brake = front_brake
	for rw in rear_wheels:
		rw.brake = rear_brake

	# دركسون حساس للسرعة مرتبط مباشرة بالدركسون الدائري
	var max_turn = lerp(0.52, 0.16, clamp(abs_kmh / 155.0, 0.0, 1.0))
	if abs_kmh > 155.0:
		# دركسون أثقل فوق 155 للثبات على السرعات العالية
		max_turn = lerp(0.16, 0.08, clamp((abs_kmh - 155.0) / 105.0, 0.0, 1.0))
	var target_steer = steer_input * max_turn
	car.steering = lerp(car.steering, target_steer, clamp(delta * 10.0, 0.0, 1.0))

	# فيزياء السطح: فرق حقيقي بين الأسفلت والرمل (تماسك + مقاومة + اهتزاز خفيف)
	var on_sand = abs(car.global_position.x) > 11.2
	if on_sand and abs(speed_ms) > 1.2:
		# مقاومة دحرجة أعلى على الرمل
		car.apply_central_force(-forward * speed_ms * (125.0 if drive_mode == 0 else 55.0))
		# مطبات رملية خفيفة تحرّك المساعدات والكفرات بشكل واقعي بدون قلب السيارة
		var bump_strength = clamp(abs_kmh / 90.0, 0.0, 1.0) * 1400.0
		for ww in front_wheels + rear_wheels:
			if ww.is_in_contact():
				var jolt = sin(Time.get_ticks_msec() * 0.022 + ww.position.x * 3.0 + ww.position.z * 2.0)
				car.apply_force(Vector3.UP * jolt * bump_strength * 0.25, car.global_basis * ww.position)

	# تماسك أمامي مختلف بين الزفلت (3.2) والرمل (2.15)
	var front_target_grip = (2.15 if drive_mode == 0 else 2.7) if on_sand else 3.2
	for fw in front_wheels:
		fw.wheel_friction_slip = lerp(fw.wheel_friction_slip, front_target_grip, clamp(delta * 6.0, 0.0, 1.0))

	# تماسك كفرات خلفي تدريجي وواقعي (مع دعم الرمل و Clutch Kick والجلنط)
	var slip_drive = throttle > 0.65 and abs(steer_input) > 0.25 and gear <= 3 and abs_kmh > 20.0
	var rear_target_grip = 2.05 if on_sand else 2.75
	# خفض محدود للتشبث عند استخدام الهاندبريك؛ لا نفرض انزلاقًا جانبيًا اصطناعيًا.
	if drift_on:
		rear_target_grip *= 0.78
	elif clutch_kick_timer > 0.0:
		rear_target_grip *= 0.90
	elif slip_drive:
		rear_target_grip *= lerp(0.96, 0.84, throttle)
	if on_sand and drive_mode > 0:
		rear_target_grip = max(rear_target_grip, 2.15)

	# تفحيط الدعسة: عزم المحرك يغلب تماسك الكفرات في القيرات الواطية
	if throttle > 0.85 and (throttle - prev_throttle) / delta > 3.0:
		stomp_timer = 1.3 # دعسة مفاجئة وقوية
	prev_throttle = throttle
	stomp_timer = max(stomp_timer - delta, 0.0)

	# لكل قير: [قوة اللف، سرعة بداية المسك، سرعة المسك الكامل]
	var spin_table = {-1: [0.28, 12.0, 28.0], 1: [0.42, 25.0, 55.0], 2: [0.30, 45.0, 85.0], 3: [0.18, 65.0, 110.0]}
	var spin_target = 0.0
	if spin_table.has(gear):
		var sp = spin_table[gear]
		var pedal = clamp((throttle - 0.88) / 0.12, 0.0, 1.0)
		var punch = 1.0 if stomp_timer > 0.0 else 0.65
		var surface = 1.10 if on_sand else 1.0
		var speed_fade = 1.0 - smoothstep(sp[1], sp[2], abs_kmh)
		spin_target = clamp(sp[0] * pedal * punch * surface * speed_fade * engaged, 0.0, 0.45)
		if drive_mode > 0:
			spin_target *= 0.55
	wheelspin = move_toward(wheelspin, spin_target, delta * (5.0 if spin_target > wheelspin else 2.0))
	if wheelspin > 0.01:
		# تماسك أقل = الكفر ينزلق، والمؤخرة تطلع إذا لفيت الدركسون
		# تأثير محدود ناتج عن دوران الكفر؛ لا نكسر التماسك بالكامل برمجيًا.
		var spin_grip = lerp(rear_target_grip, 1.75 if on_sand else 2.10, wheelspin)
		rear_target_grip = min(rear_target_grip, spin_grip)

	# دفعة العزم + توزيعه على الكفرات (القوة تنطبق على كل كفر دافع)
	for fw in front_wheels:
		fw.use_as_traction = drive_mode > 0
		if drive_mode == 0:
			fw.engine_force = 0.0
	# القوة لا تُضاعف بسبب التفحيط؛ الكتلة الأعلى تجعل التسارع أبطأ طبيعيًا.
	car.engine_force = force * (0.5 if drive_mode > 0 else 1.0)

	for rw in rear_wheels:
		rw.wheel_friction_slip = lerp(rw.wheel_friction_slip, rear_target_grip, clamp(delta * 6.5, 0.0, 1.0))

	# قراءة الانزلاق الفعلي من محرك الفيزياء
	var min_skid = 1.0
	var any_contact = false
	for rw in rear_wheels:
		if rw.is_in_contact():
			any_contact = true
			min_skid = min(min_skid, rw.get_skidinfo())

	var lat_abs = abs(lat_speed)
	var raw_slide = 0.0
	if any_contact and (abs_kmh > 10.0 or clutch_kick_timer > 0.0):
		var from_skid = clamp((0.88 - min_skid) * 2.2, 0.0, 1.0)
		var from_lat = clamp((lat_abs - 2.0) / 7.0, 0.0, 1.0)
		raw_slide = max(from_skid, from_lat)
		# شدة الانزلاق تُقرأ من الحركة والتلامس الفعليين فقط.
		if on_sand and abs_kmh > 24.0:
			raw_slide = max(raw_slide, clamp((abs_kmh - 24.0) / 80.0, 0.28, 0.68))

	# دخان وصرير حتى من الوقوف وقت لف الكفرات
	if any_contact and wheelspin > 0.2:
		raw_slide = max(raw_slide, wheelspin)

	slide_intensity = lerp(slide_intensity, raw_slide, clamp(delta * 8.0, 0.0, 1.0))
	var smoking = slide_intensity > 0.22
	for em in smoke_emitters:
		em.emitting = smoking

	skid_timer -= delta
	if smoking and skid_timer <= 0.0:
		skid_timer = 0.042
		var vel_dir = car.linear_velocity
		vel_dir.y = 0
		if vel_dir.length() < 1.0:
			vel_dir = forward
		for rw in rear_wheels:
			if rw.is_in_contact():
				spawn_skid(rw.global_position, vel_dir)

	# تحريك الكفرات البصرية (دوران + توجيه + تعليق حقيقي يبقي الكفرات لاصقة بالزفلت!)
	# الكفرات الخلفية تلف أسرع من الأمامية وقت التفحيط
	var spin_dir_sign = -1.0 if gear == -1 else 1.0
	var car_inv = car.global_transform.affine_inverse()
	var spin_mult = 1.0
	wheel_spin = fmod(wheel_spin + (speed_ms / 0.36) * delta, TAU)
	rear_spin = fmod(rear_spin + ((speed_ms * spin_mult + spin_dir_sign * wheelspin * 4.0) / 0.36) * delta, TAU)
	for w in visual_wheels:
		var spin_basis = Basis(Vector3.BACK, (wheel_spin if w["front"] else rear_spin) * w["spin_dir"])
		var b = w["base_basis"] * spin_basis
		if w["front"]:
			b = Basis(Vector3.UP, car.steering) * b
		w["node"].basis = b
		var pw = w["phys"]
		var target_off = 0.0
		if pw != null and pw.is_in_contact():
			var contact_y = (car_inv * pw.get_contact_point()).y
			# مركز الكفر الحقيقي = نقطة تلامس الأرض + نصف القطر (0.36)
			var target_car_y = contact_y + pw.wheel_radius
			var rest_car_y = -0.76 + pw.wheel_radius
			target_off = clamp(target_car_y - rest_car_y, -0.18, 0.22)
		w["susp_off"] = lerp(w["susp_off"], target_off, clamp(delta * 20.0, 0.0, 1.0))
		var bp: Vector3 = w["base_pos"]
		# محور الارتفاع داخل الموديل هو Y، مع تعويض مقياس التصغير model_scale
		var par = w["node"].get_parent()
		w["node"].position = bp + par.global_basis.inverse() * (car.global_basis.y * w["susp_off"])

	# حساب RPM واقعي (إذا ضغطت كلتش + بنزين يطلع الـ RPM لحاله!)
	var g_top_snd = (GEAR_TOP[gear - 1] if gear > 0 else 35.0) * (LOW_SPEED if drive_mode == 2 else 1.0)
	var wheel_rpm = 850.0 + clamp(abs_kmh / g_top_snd, 0.0, 1.0) * 5200.0
	var free_rpm = 850.0 + throttle * 5600.0
	var target_rpm = lerp(wheel_rpm, free_rpm, clutch_amt)
	if clutch_kick_timer > 0.0:
		target_rpm = max(target_rpm, 4800.0)
	if wheelspin > 0.05:
		target_rpm = max(target_rpm, lerp(target_rpm, 6400.0, wheelspin))
	rpm = lerp(rpm, clamp(target_rpm, 800.0, 6800.0), clamp(delta * (7.5 if clutch_amt > 0.5 else 5.5), 0.0, 1.0))

	# تحديث شريط الـ RPM
	var rpm_norm = clamp((rpm - 800.0) / 6000.0, 0.0, 1.0)
	rpm_bar_fill.size = Vector2(rpm_bar_bg.size.x * rpm_norm, rpm_bar_bg.size.y)
	if rpm_norm > 0.82:
		rpm_bar_fill.color = Color("ef5350")
	elif rpm_norm > 0.60:
		rpm_bar_fill.color = Color("ffca28")
	else:
		rpm_bar_fill.color = Color("4caf50")

	# صوت المحرك مرتبط مباشرة بـ RPM ودعسة البنزين
	eng_throttle = lerp(eng_throttle, throttle, clamp(delta * 7.0, 0.0, 1.0))
	shift_blip = lerp(shift_blip, 0.0, clamp(delta * 7.0, 0.0, 1.0))
	var target_hz = 34.0 + rpm_norm * 128.0 + eng_throttle * 18.0 + slide_intensity * 18.0 * throttle + shift_blip
	eng_hz = lerp(eng_hz, clamp(target_hz, 32.0, 205.0), clamp(delta * 9.0, 0.0, 1.0))

	# الأنوار والإشارات والعالم المحيط (بصري فقط)
	update_vehicle_fx(delta, brake_amt, drift_on, steer_input)
	update_world()

	if car.position.y < -5 or car.global_basis.y.y < 0.2:
		car.global_transform = Transform3D(Basis(), Vector3(0, 1.5, 0))
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO

	var names = {-1: "R", 0: "N"}
	var label = names.get(gear, str(gear))
	hud.text = "GEAR: %s   %d km/h   %d RPM" % [label, int(abs_kmh), int(rpm)]

	# كاميرا مطاردة ثابتة أو كاميرا حرة 360°؛ مجال الرؤية لا يتغير مع السرعة
	if cam_orbit:
		cam.fov = 58.0
		var focus = car.global_position + Vector3.UP * 0.75
		var cp = cos(orbit_pitch)
		var offset = Vector3(sin(orbit_yaw) * cp, sin(orbit_pitch), cos(orbit_yaw) * cp) * orbit_dist
		var target = focus + offset
		target.y = max(target.y, 0.14)
		cam.global_position = target
		cam.look_at(focus)
	else:
		cam.fov = CAM_FOV
		var follow_dir = car.global_basis.z.normalized()
		var target = car.global_position - follow_dir * CAM_DIST + Vector3.UP * CAM_HEIGHT
		# تتبع ثابت خلف السيارة: لا تعويض بالسرعة ولا تغيير اتجاه بسبب الانزلاق
		var follow_alpha = 1.0 - exp(-CAM_FOLLOW_SPEED * delta)
		cam.global_position = cam.global_position.lerp(target, follow_alpha)
		cam.look_at(car.global_position + Vector3.UP * CAM_LOOK_Y)
