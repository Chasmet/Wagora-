extends Node3D
## Aura originale : halo radial, scintillements 3D, lumière réelle et ondes défensives.
## Parent recommandé : BoneAttachment3D sur l'os "body" de Nim.
signal mode_changed(mode: StringName)
signal pulse_started(power: float)

enum Quality { LOW, MEDIUM, HIGH }
@export var quality: Quality = Quality.MEDIUM
@export_range(0.0, 2.5, 0.05) var energy_multiplier := 1.0
@export var enable_world_light := true
@export var reduce_motion := false
@export var light_shadows := false
@export var aura_radius := 0.29

@onready var corona: MeshInstance3D = $Corona
@onready var motes: MultiMeshInstance3D = $Motes
@onready var light: OmniLight3D = $WorldLight

const CORONA_SHADER = preload("nim_corona.gdshader")
const MOTE_SHADER = preload("nim_mote.gdshader")
const MODES = {
	&"idle": [0.46, 0.65, 0.73, 1.85, Color("#9476ff"), Color("#ffda88"), 0.72],
	&"guide": [0.78, 1.25, 1.00, 3.10, Color("#829cff"), Color("#ffe4aa"), 1.05],
	&"flight": [0.57, 0.82, 0.83, 2.10, Color("#8e72ff"), Color("#ffdf92"), 1.10],
	&"warn": [0.68, 0.95, 0.92, 2.45, Color("#ab82ff"), Color("#ffd079"), 0.90],
	&"defend": [1.06, 1.70, 1.13, 3.35, Color("#9e8dff"), Color("#fff1b1"), 1.30],
	&"rest": [0.20, 0.26, 0.55, 1.15, Color("#7166cf"), Color("#efce8c"), 0.40],
}
var current_mode: StringName = &"idle"
var pulse_progress := -1.0
var pulse_power := 0.0
var _time := 0.0
var _state: Array = MODES[&"idle"].duplicate()
var _corona_mat: ShaderMaterial
var _mote_mat: ShaderMaterial
var _spin_accum := 0.0
var _mote_count := 0
# CPU-side submitted positions also allow headless QA (dummy renderer has no GPU buffers).
var _submitted_mote_positions := PackedVector3Array()

func _ready() -> void:
	_corona_mat = ShaderMaterial.new()
	_corona_mat.shader = CORONA_SHADER
	corona.material_override = _corona_mat
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * aura_radius * 2.0
	corona.mesh = quad
	corona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	corona.extra_cull_margin = aura_radius
	_mote_mat = ShaderMaterial.new()
	_mote_mat.shader = MOTE_SHADER
	_rebuild_motes()
	light.shadow_enabled = light_shadows
	light.visible = enable_world_light
	light.omni_attenuation = 1.65
	_update_visuals(0.0, true)

func _rebuild_motes() -> void:
	_mote_count = [8, 20, 32][quality]
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * 0.032
	mesh.material = _mote_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = _mote_count
	_submitted_mote_positions.resize(_mote_count)
	motes.multimesh = mm
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.custom_aabb = AABB(Vector3(-0.65,-0.65,-0.65), Vector3(1.3,1.3,1.3))
	_update_motes()

func set_quality_level(level: Quality) -> void:
	quality = level
	if is_node_ready():
		_rebuild_motes()

func set_mode(mode: StringName) -> void:
	if not MODES.has(mode):
		push_warning("Nim Aura : mode inconnu %s" % mode)
		return
	if current_mode != mode:
		current_mode = mode
		mode_changed.emit(mode)

func trigger_pulse(power: float = 1.0) -> void:
	pulse_power = clampf(power, 0.0, 1.5)
	pulse_progress = 0.0
	pulse_started.emit(pulse_power)

func _process(delta: float) -> void:
	_time += delta
	if pulse_progress >= 0.0:
		pulse_progress += delta / 1.10
		if pulse_progress >= 1.0:
			pulse_progress = -1.0
			pulse_power = 0.0
	_update_visuals(delta, false)

func _update_visuals(delta: float, snap: bool) -> void:
	var target: Array = MODES[current_mode]
	var alpha := 1.0 if snap else 1.0 - exp(-delta * 5.2)
	for i in [0,1,2,3,6]:
		_state[i] = lerpf(float(_state[i]), float(target[i]), alpha)
	for i in [4,5]:
		_state[i] = Color(_state[i]).lerp(Color(target[i]), alpha)
	# Slow organic breathing, never a strobe.
	var breath := 0.0 if reduce_motion else sin(_time * TAU / 3.8) * 0.65 + sin(_time * TAU / 6.7) * 0.35
	var wave := pulse_power * (1.0 - pulse_progress) * sin(PI * pulse_progress) if pulse_progress >= 0.0 else 0.0
	var motion := 0.0 if reduce_motion else wave
	var outer: Color = _state[4]
	var inner: Color = _state[5]
	_corona_mat.set_shader_parameter("outer_color", outer)
	_corona_mat.set_shader_parameter("inner_color", inner)
	_corona_mat.set_shader_parameter("aura_intensity", clampf(float(_state[0]) * (1.0 + breath * 0.15) * energy_multiplier, 0.0, 1.6))
	_corona_mat.set_shader_parameter("breath", breath)
	_corona_mat.set_shader_parameter("wave_progress", -1.0 if reduce_motion else pulse_progress)
	_corona_mat.set_shader_parameter("wave_strength", pulse_power * energy_multiplier)
	corona.scale = Vector3.ONE * (float(_state[2]) * (1.0 + breath * 0.055) + motion * 0.28)
	light.visible = enable_world_light
	light.light_color = inner.lerp(outer, 0.38)
	light.light_energy = (float(_state[1]) * (1.0 + breath * 0.13) + motion * 1.25) * energy_multiplier
	light.omni_range = float(_state[3]) + motion * 0.35
	_mote_mat.set_shader_parameter("sparkle_strength", minf(1.6, float(_state[6]) * energy_multiplier))
	_spin_accum += delta
	if snap or _spin_accum >= 1.0 / 30.0:
		_spin_accum = 0.0
		_update_motes()

func _update_motes() -> void:
	if not is_instance_valid(motes) or motes.multimesh == null:
		return
	var mm := motes.multimesh
	var time := 0.0 if reduce_motion else _time
	var spread := aura_radius * float(_state[2])
	for i in _mote_count:
		var seed := float(i) * 2.39996323
		var layer := (float(i % 5) - 2.0) / 2.0
		var angle := seed + time * (0.18 + float(i % 4) * 0.067) * (1.0 if i % 2 == 0 else -1.0)
		var radius := spread * (0.66 + 0.39 * float(i % 7) / 6.0)
		var y := layer * spread * 0.77 + sin(seed + time * 0.85) * spread * 0.16
		var pos := Vector3(cos(angle) * radius, y, sin(angle) * radius)
		var sparkle := 0.55 + 0.45 * sin(time * 1.5 + seed)
		var pulse_scale := 0.0 if reduce_motion else maxf(pulse_power * (1.0 - maxf(pulse_progress,0.0)), 0.0)
		var scale_factor := (0.54 + 0.52 * sparkle) * (1.0 + pulse_scale * 0.18)
		var tint := Color(_state[4]).lerp(Color(_state[5]), float(i % 6) / 5.0)
		tint.a = 0.35 + sparkle * 0.57
		_submitted_mote_positions[i] = pos
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * scale_factor), pos))
		mm.set_instance_color(i, tint)
