extends Node3D
## Wrapper autonome du GLB. Expose play_action() pour l'IA et les cinématiques.
const AURA = preload("NimAura.tscn")

@export var mobile_quality := 1
@export var enable_world_light := true
@export var reduce_motion := false
var aura: Node3D
var animation_player: AnimationPlayer
var attachment: BoneAttachment3D

func _ready() -> void:
	var skeletons := $Model.find_children("*", "Skeleton3D", true, false)
	var players := $Model.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty() or players.is_empty():
		push_error("Nim : squelette ou lecteur GLB manquant.")
		return
	var skeleton: Skeleton3D = skeletons[0]
	animation_player = players[0]
	if skeleton.find_bone("body") < 0:
		push_error("Nim : os body manquant.")
		return
	attachment = BoneAttachment3D.new()
	attachment.name = "LuminousBodyAnchor"
	skeleton.add_child(attachment)
	attachment.bone_name = "body"
	aura = AURA.instantiate()
	aura.quality = clampi(mobile_quality, 0, 2)
	aura.enable_world_light = enable_world_light
	aura.reduce_motion = reduce_motion
	attachment.add_child(aura)
	aura.position = Vector3(0, 0.012, 0)
	animation_player.animation_started.connect(_on_animation_started)
	animation_player.animation_finished.connect(_on_animation_finished)
	for clip in [&"Nim_Idle_Hover", &"Nim_Fly_Forward", &"Nim_Fly_Fast", &"Nim_Fly_Left", &"Nim_Fly_Right", &"Nim_Fly_Backward", &"Nim_Rest"]:
		if animation_player.has_animation(clip):
			animation_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	play_action(&"Nim_Idle_Hover")

func play_action(action: StringName) -> void:
	if is_instance_valid(animation_player) and animation_player.has_animation(action):
		# Explicit retrigger for successive defensive actions.
		if animation_player.current_animation == action and action in [&"Nim_Light_Pulse", &"Nim_Defensive_Attack", &"Nim_Warn"]:
			animation_player.stop()
		animation_player.play(action, 0.14)

func _on_animation_started(clip: StringName) -> void:
	if not is_instance_valid(aura):
		return
	match clip:
		&"Nim_Light_Pulse":
			aura.set_mode(&"guide")
			aura.trigger_pulse(0.72)
		&"Nim_Defensive_Attack":
			aura.set_mode(&"defend")
			aura.trigger_pulse(1.20)
		&"Nim_Warn":
			aura.set_mode(&"warn")
			aura.trigger_pulse(0.45)
		&"Nim_Rest":
			aura.set_mode(&"rest")
		&"Nim_Inspect", &"Nim_Curious":
			aura.set_mode(&"guide")
		&"Nim_Fly_Forward", &"Nim_Fly_Fast", &"Nim_Fly_Left", &"Nim_Fly_Right", &"Nim_Fly_Backward", &"Nim_Enter_Wagon", &"Nim_Exit_Wagon":
			aura.set_mode(&"flight")
		_:
			aura.set_mode(&"idle")

func _on_animation_finished(_clip: StringName) -> void:
	play_action(&"Nim_Idle_Hover")
