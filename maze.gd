extends Node3D

const N = 15
const CELL = 3.0
var grid: Array = []
var rng = RandomNumberGenerator.new()
var player: CharacterBody3D
var camera: Camera3D
var lamp: SpotLight3D
var monsters: Array = []
var goal: Vector2i = Vector2i(13, 13)
var exit_marker: Node3D
var hud: Label
var shade: ColorRect
var ambient: AudioStreamPlayer
var breath: AudioStreamPlayer
var yaw = 0.0
var pitch = 0.0
var elapsed = 0.0
var stamina = 1.0
var stress = 0.0
var ended = false
var paused_mouse = false
var step_time = 0.0

func _ready():
	rng.seed = 41582
	generate()
	build_world()
	make_player()
	for p in [Vector2i(13, 1), Vector2i(1, 13), Vector2i(11, 11)]:
		make_monster(p)
	make_ui()
	ambient = make_audio(false)
	breath = make_audio(true)
	ambient.play()
	breath.play()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func generate():
	for z in range(N):
		var row = []
		row.resize(N)
		row.fill(1)
		grid.append(row)
	var stack: Array[Vector2i] = [Vector2i(1, 1)]
	grid[1][1] = 0
	while not stack.is_empty():
		var p: Vector2i = stack.back()
		var choices: Array[Vector2i] = []
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var q: Vector2i = p + d * 2
			if q.x > 0 and q.y > 0 and q.x < N-1 and q.y < N-1 and grid[q.y][q.x] == 1:
				choices.append(q)
		if choices.is_empty():
			stack.pop_back()
		else:
			var q: Vector2i = choices[rng.randi_range(0, choices.size()-1)]
			var mid = (p + q) / 2
			grid[mid.y][mid.x] = 0
			grid[q.y][q.x] = 0
			stack.append(q)
	for z in range(2, N-1, 2):
		for x in range(2, N-1, 2):
			if rng.randf() < 0.24:
				grid[z-1][x] = 0

func pos(p: Vector2i) -> Vector3:
	return Vector3(p.x * CELL, 0, p.y * CELL)

func cell_at(p: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi(p.x / CELL), 0, N-1), clampi(roundi(p.z / CELL), 0, N-1))

func material(c: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if emission > 0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m

func box(parent: Node, at: Vector3, size: Vector3, mat: Material, solid: bool = false):
	var mesh = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = size
	mesh.mesh = b
	mesh.material_override = mat
	parent.add_child(mesh)
	mesh.position = at
	if solid:
		var body = StaticBody3D.new()
		parent.add_child(body)
		body.position = at
		var shape = CollisionShape3D.new()
		var s = BoxShape3D.new()
		s.size = size
		shape.shape = s
		body.add_child(shape)

func build_world():
	var wall = material(Color(0.19, 0.22, 0.22))
	var trim = material(Color(0.085, 0.10, 0.105))
	var floor_mat = material(Color(0.12, 0.13, 0.14))
	box(self, Vector3(21, -0.15, 21), Vector3(45, 0.3, 45), floor_mat, true)
	box(self, Vector3(21, 3.7, 21), Vector3(45, 0.25, 45), trim)
	for z in range(N):
		for x in range(N):
			var p = pos(Vector2i(x,z))
			if grid[z][x] == 1:
				box(self, p + Vector3.UP * 1.8, Vector3(CELL,3.6,CELL), wall, true)
				box(self, p + Vector3.UP * 0.16, Vector3(CELL+0.025,0.28,CELL+0.025), trim)
				box(self, p + Vector3.UP * 2.9, Vector3(CELL+0.02,0.055,CELL+0.02), trim)
			elif (x + z * 3) % 7 == 0:
				var light = OmniLight3D.new()
				add_child(light)
				light.position = p + Vector3.UP * 3.1
				light.light_color = Color(0.37, 0.66, 0.72)
				light.light_energy = 0.65
				light.omni_range = 5.2
				box(self, p + Vector3.UP * 3.48, Vector3(0.7,0.045,0.22), material(Color(0.32,0.68,0.72), 1.8))
	var exit_mat = material(Color(0.12, 0.95, 0.45), 2.5)
	var ep = pos(goal)
	box(self, ep + Vector3.UP * 0.025, Vector3(1.7,0.04,1.7), exit_mat)
	box(self, ep + Vector3.UP * 2.9, Vector3(1.6,0.17,0.2), exit_mat)
	var beacon = OmniLight3D.new()
	add_child(beacon)
	beacon.position = ep + Vector3.UP * 2
	beacon.light_color = Color(0.12,0.95,0.45)
	beacon.light_energy = 2
	beacon.omni_range = 5
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.018,0.024,0.032)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.38,0.46,0.52)
	e.ambient_light_energy = 0.32
	env.environment = e
	add_child(env)

func make_player():
	player = CharacterBody3D.new()
	add_child(player)
	player.position = pos(Vector2i(1,1)) + Vector3.UP * 0.1
	var shape = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.88
	player.add_child(shape)
	camera = Camera3D.new()
	player.add_child(camera)
	camera.position.y = 1.56
	camera.current = true
	camera.fov = 76
	lamp = SpotLight3D.new()
	camera.add_child(lamp)
	lamp.light_energy = 2.0
	lamp.light_color = Color(0.78,0.87,1)
	lamp.spot_range = 15
	lamp.spot_angle = 34
	lamp.shadow_enabled = true

func sphere(parent: Node3D, at: Vector3, scale_value: Vector3, mat: Material):
	var m = MeshInstance3D.new()
	var s = SphereMesh.new()
	s.radius = 0.5
	s.height = 1
	m.mesh = s
	m.material_override = mat
	parent.add_child(m)
	m.position = at
	m.scale = scale_value

func make_monster(p: Vector2i):
	var root = Node3D.new()
	add_child(root)
	root.position = pos(p)
	var skin = material(Color(0.12,0.065,0.07))
	var eye = material(Color(1,0.07,0.025), 3)
	sphere(root, Vector3(0,1.15,0), Vector3(0.7,1.25,0.48), skin)
	sphere(root, Vector3(0,1.95,0), Vector3(0.55,0.62,0.52), skin)
	for side in [-1,1]:
		sphere(root, Vector3(side*0.13,2.0,-0.23), Vector3(0.11,0.09,0.1), eye)
		sphere(root, Vector3(side*0.48,1.12,0), Vector3(0.22,1.1,0.23), skin)
		sphere(root, Vector3(side*0.21,0.43,0), Vector3(0.23,0.87,0.25), skin)
	monsters.append({"root":root, "target":p, "phase":rng.randf()*6.0})

func next_cell(start: Vector2i, finish: Vector2i) -> Vector2i:
	if start == finish:
		return start
	var queue: Array[Vector2i] = [start]
	var prev = {start:start}
	var i = 0
	while i < queue.size():
		var p = queue[i]
		i += 1
		if p == finish:
			break
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var q: Vector2i = p+d
			if q.x >= 0 and q.y >= 0 and q.x < N and q.y < N and grid[q.y][q.x] == 0 and not prev.has(q):
				prev[q] = p
				queue.append(q)
	if not prev.has(finish):
		return start
	var cur = finish
	while prev[cur] != start and cur != start:
		cur = prev[cur]
	return cur

func make_ui():
	var canvas = CanvasLayer.new()
	add_child(canvas)
	shade = ColorRect.new()
	canvas.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color(0.4,0.015,0.01,0)
	hud = Label.new()
	canvas.add_child(hud)
	hud.position = Vector2(20,18)
	hud.add_theme_font_size_override("font_size", 19)
	hud.add_theme_color_override("font_shadow_color", Color.BLACK)
	hud.add_theme_constant_override("shadow_offset_x", 2)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	var cross = Label.new()
	canvas.add_child(cross)
	cross.text = "·"
	cross.add_theme_font_size_override("font_size", 26)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.position -= Vector2(4,15)

func make_audio(is_breath: bool) -> AudioStreamPlayer:
	var rate = 22050
	var duration = 4.0 if is_breath else 8.0
	var count = int(rate * duration)
	var data = PackedByteArray()
	data.resize(count * 2)
	var noise = 0.0
	for i in range(count):
		var t = float(i) / rate
		var v = 0.0
		if is_breath:
			noise = noise * 0.88 + rng.randf_range(-1,1) * 0.12
			var envelope = pow(maxf(0, sin(TAU*t*0.5)), 1.5) + 0.65*pow(maxf(0,-sin(TAU*t*0.5)), 2)
			v = noise * envelope * 0.85
		else:
			var fade = minf(1.0, minf(t*2, (duration-t)*2))
			v = fade * (0.11*sin(TAU*55*t) + 0.065*sin(TAU*82.5*t) + 0.04*sin(TAU*110*t + 1.8*sin(TAU*0.25*t)))
		data.encode_s16(i*2, int(clampf(v,-1,1)*32767))
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	var audio = AudioStreamPlayer.new()
	add_child(audio)
	audio.stream = stream
	audio.volume_db = -18 if is_breath else -14
	return audio

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			paused_mouse = not paused_mouse
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused_mouse else Input.MOUSE_MODE_CAPTURED
		if event.keycode == KEY_R and ended:
			get_tree().reload_current_scene()
	if event is InputEventMouseMotion and not paused_mouse and not ended:
		yaw -= event.relative.x * 0.0023
		pitch = clampf(pitch - event.relative.y * 0.0023, -1.35, 1.35)
		player.rotation.y = yaw
		camera.rotation.x = pitch

func _physics_process(delta):
	if not player or ended or paused_mouse:
		return
	elapsed += delta
	var direction = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): direction.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1
	direction = direction.normalized()
	var sprint = Input.is_key_pressed(KEY_SHIFT) and stamina > 0.04 and direction.length() > 0
	stamina = clampf(stamina + delta * (-0.27 if sprint else 0.14), 0, 1)
	var move = (player.basis * Vector3(direction.x,0,direction.y)).normalized() * (5.2 if sprint else 3.2)
	player.velocity = Vector3(move.x, -4, move.z)
	player.move_and_slide()
	if direction.length() > 0:
		step_time += delta * (12 if sprint else 8)
		camera.position.y = 1.56 + sin(step_time)*0.025
	else:
		camera.position.y = lerpf(camera.position.y, 1.56, delta*5)
	var nearest = 100.0
	for m in monsters:
		var root: Node3D = m.root
		var target: Vector2i = m.target
		if root.position.distance_to(pos(target)) < 0.12:
			target = next_cell(target, cell_at(player.position))
			m.target = target
		var dest = pos(target)
		root.position = root.position.move_toward(dest, delta * (2.15 + minf(elapsed/100,0.7)))
		var facing = player.position - root.position
		facing.y = 0
		if facing.length() > 0.1:
			root.rotation.y = atan2(-facing.x, -facing.z)
		root.position.y = 0.04 * abs(sin(elapsed*8 + float(m.phase)))
		nearest = minf(nearest, root.position.distance_to(Vector3(player.position.x,0,player.position.z)))
	stress = move_toward(stress, clampf(1.0-nearest/12.0,0,1), delta*1.8)
	shade.color.a = stress*0.17 + stress*0.035*(0.5+0.5*sin(elapsed*(5+stress*10)))
	breath.volume_db = -29 + stress*21 + (1-stamina)*5
	breath.pitch_scale = 0.85 + stress*0.45 + (1-stamina)*0.13
	ambient.volume_db = -17 + stress*5
	lamp.light_energy = 2 + 0.12*sin(elapsed*17)*stress
	hud.text = "MAZE CHASE    |    Find the green exit\nStamina  %d%%    Stress  %d%%\nWASD  Move    Shift  Run    Mouse  Look    Esc  Release" % [roundi(stamina*100), roundi(stress*100)]
	if nearest < 0.85:
		finish(false)
	elif cell_at(player.position) == goal:
		finish(true)

func finish(won: bool):
	ended = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.text = ("You escaped." if won else "The creatures caught you.") + "\nPress R to restart."
	ambient.stop()
	breath.stop()
