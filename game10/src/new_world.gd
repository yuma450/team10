extends Node2D

@onready var spinner: Node2D = $Actor
@onready var ring: Node2D = $RingDrawer
@onready var label: Label = $CanvasLayer/Label

# ゲージ用ノード
@onready var gauge_frame: Control = $CanvasLayer/GaugeFrame
@onready var gauge_fill: ColorRect = $CanvasLayer/GaugeFrame/GaugeFill

@export var speed_boost: float = 8.0      # GOODで増える回転速度
@export var great_boost: float = 12.0     # GREATで増える回転速度
@export var miss_penalty: float = 7.0     # ミスしたときに減る回転速度
@export var friction: float = 3.0         # 自然減速の強さ
@export var burst_speed: float = 100     # この速度を超えるとバースト！

var spin_speed: float = 0.0
var display_speed: float = 0.0            # ゲージ表示用の滑らかな速度
var combo: int = 0
var is_burst: bool = false
var last_status_msg: String = ""

# ゲージ座標計算用
var gauge_base_pos: Vector2 = Vector2.ZERO
var fill_max_height: float = 0.0
var fill_bottom_y: float = 0.0

func _ready() -> void:
	ring.global_position = spinner.global_position

	# エディタ上で配置した満タン時の高さと下端のY座標を記憶
	if gauge_frame:
		gauge_base_pos = gauge_frame.position
	if gauge_fill:
		fill_max_height = gauge_fill.size.y
		fill_bottom_y = gauge_fill.position.y + gauge_fill.size.y
		# 初期状態は速度0なので高さを0にしておく
		gauge_fill.size.y = 0.0
		gauge_fill.position.y = fill_bottom_y

	_update_text("SPACEでタイミング合わせ！")

func _process(delta: float) -> void:
	# 回転と自然減速
	spinner.rotation += spin_speed * delta
	spin_speed = max(spin_speed - friction * delta, 0.0)

	# 毎フレーム、ゲージと速度表示を更新
	_update_gauge(delta)
	_refresh_label()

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

func _update_gauge(delta: float) -> void:
	if not gauge_frame or not gauge_fill:
		return

	# 1. 実際の速度に滑らかに追従させる（急激なカクつき防止）
	display_speed = lerp(display_speed, spin_speed, 12.0 * delta)
	var ratio: float = clamp(display_speed / burst_speed, 0.0, 1.0)

	# 2. 下端（fill_bottom_y）を固定したまま上に向かって伸ばす
	var current_height: float = fill_max_height * ratio
	gauge_fill.size.y = current_height
	gauge_fill.position.y = fill_bottom_y - current_height

	# 3. 進行度に応じた色変化（青 → 緑 → 黄 → バースト直前の赤）
	if ratio < 0.4:
		gauge_fill.color = Color(0.1, 0.85, 1.0)      # 安全域：シアン
	elif ratio < 0.75:
		gauge_fill.color = Color(0.2, 1.0, 0.4)       # 快適域：グリーン
	elif ratio < 0.9:
		gauge_fill.color = Color(1.0, 0.85, 0.1)      # 注意域：イエロー
	else:
		gauge_fill.color = Color(1.0, 0.2, 0.2)       # 危険域（バースト寸前）：レッド

	# 4. バースト寸前（80%以上）でゲージ枠が小刻みに震える演出
	if ratio >= 0.8:
		var shake_power: float = (ratio - 0.8) * 25.0
		gauge_frame.position = gauge_base_pos + Vector2(
			randf_range(-shake_power, shake_power),
			randf_range(-shake_power, shake_power)
		)
	else:
		gauge_frame.position = gauge_base_pos

func _check_burst(normal_msg: String) -> void:
	if spin_speed >= burst_speed:
		is_burst = true
		combo = 0
		# バースト時の挙動：回転を0にして止める
		spin_speed = 0.0
		_trigger_burst_effect()
		_update_text("BURST!! 回しすぎた！")
	else:
		_update_text(normal_msg)

func _trigger_burst_effect() -> void:
	var tween := create_tween()
	tween.tween_property(spinner, "scale", Vector2(1.25, 1.25), 0.08)
	tween.tween_property(spinner, "scale", Vector2(1.0, 1.0), 0.15)

	# バースト時にゲージを一瞬白くフラッシュさせる
	if gauge_frame:
		gauge_frame.modulate = Color(2.5, 2.5, 2.5)
		tween.parallel().tween_property(gauge_frame, "modulate", Color(1.0, 1.0, 1.0), 0.25)

func _update_text(msg: String) -> void:
	last_status_msg = msg
	_refresh_label()

func _refresh_label() -> void:
	if label:
		label.text = last_status_msg
