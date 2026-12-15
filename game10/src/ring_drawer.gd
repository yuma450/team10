extends Node2D

@export var start_radius: float = 300.0
@export var target_radius: float = 130.0 # スピナーの外周に重なるサイズに調整
@export var min_radius: float = 30.0
@export var min_shrink_speed: float = 110.0
@export var max_shrink_speed: float = 260.0
@export var good_tolerance: float = 24.0

var radius: float = 300.0
var shrink_speed: float = 160.0

func _ready() -> void:
	randomize()
	reset_circle()

func _process(delta: float) -> void:
	radius -= shrink_speed * delta
	if radius < min_radius:
		reset_circle()
	queue_redraw()

func reset_circle() -> void:
	radius = start_radius
	shrink_speed = randf_range(min_shrink_speed, max_shrink_speed)
	queue_redraw()

func judge_timing() -> String:
	var diff: float = abs(radius - target_radius)
	var result: String = "MISS"
	if diff <= good_tolerance * 0.5:
		result = "GREAT"
	elif diff <= good_tolerance:
		result = "GOOD"
	reset_circle()
	return result

func _draw() -> void:
	# 狙い目のガイド円（ハンドスピナーに重なる目安）
	draw_arc(Vector2.ZERO, target_radius, 0.0, TAU, 64, Color(1.0, 0.9, 0.2, 0.55), 3.0)
	# 縮んでくる円
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(0.2, 1.0, 0.8), 4.0)
