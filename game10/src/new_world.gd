extends Node2D

@onready var spinner: Node2D = $Actor
@onready var ring: Node2D = $RingDrawer
@onready var label: Label = $CanvasLayer/Label

@export var speed_boost: float = 8.0      # GOODで増える回転速度
@export var great_boost: float = 12.0     # GREATで増える回転速度
@export var miss_penalty: float = 7.0     # ミスしたときに減る回転速度
@export var friction: float = 2.5         # 自然減速の強さ
@export var burst_speed: float = 35.0     # この速度を超えるとバースト！

var spin_speed: float = 0.0
var combo: int = 0
var is_burst: bool = false

func _ready() -> void:
	ring.global_position = spinner.global_position
	_update_text("SPACEでタイミング合わせ！")

func _process(delta: float) -> void:
	# 回転と自然減速
	spinner.rotation += spin_speed * delta
	spin_speed = max(spin_speed - friction * delta, 0.0)

	# スペースキー入力
	if Input.is_action_just_pressed("ui_accept"):
		var result: String = ring.judge_timing()

		if result == "GREAT":
			is_burst = false
			spin_speed += great_boost
			combo += 1
			_check_burst("GREAT!! コンボ: %d" % combo)
		elif result == "GOOD":
			is_burst = false
			spin_speed += speed_boost
			combo += 1
			_check_burst("GOOD! コンボ: %d" % combo)
		else:
			# ミスしたら回転速度を減らす
			spin_speed = max(spin_speed - miss_penalty, 0.0)
			combo = 0
			_update_text("MISS! 減速した...")

func _check_burst(normal_msg: String) -> void:
	if spin_speed >= burst_speed:
		is_burst = true
		combo = 0
		# バースト時の挙動：回転をガクッと落とす（0にして止める例）
		spin_speed = 0.0
		_trigger_burst_effect()
		_update_text("BURST!! 回しすぎた！")
	else:
		_update_text(normal_msg)

func _trigger_burst_effect() -> void:
	# ここにバースト演出（画面を少し揺らす、色を変える、SEを鳴らすなど）を追加できる
	var tween := create_tween()
	tween.tween_property(spinner, "scale", Vector2(1.25, 1.25), 0.08)
	tween.tween_property(spinner, "scale", Vector2(1.0, 1.0), 0.15)

func _update_text(msg: String) -> void:
	if label:
		label.text = "%s\n速度: %.1f / %.1f" % [msg, spin_speed, burst_speed]
