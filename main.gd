extends Node3D

@onready var goobsrc: Node3D = $GooberSource/Goober
@onready var goober_sequence: Node3D = $GooberSequence
@onready var goobers: Node3D = $Goobers

@onready var burgsrc: Node3D = $BurgerSource/Burger
@onready var burgers: Node3D = $Burgers

@onready var game_over_label: Label3D = $GameOverScreen/GameOverLabel
@onready var game_over_button: Button = $GameOverScreen/GameOverButton

@onready var score_label: Label3D = $ScoreLabel

var time := 0.0
var time_of_next_goober := 0.0

var score := 10:
	set(value):
		score = value
		if score > 0:
			score_label.text = "Money: $" + str(score) + ".00"
		else:
			score_label.text = "Money: $(" + str(abs(score)) + ".00)"

var patternj = 0
var patterni = 0
var pattern = [
	1.0, 1.0, 1.0, 2.0,
	0.2, 0.2, 0.2, 2.0,
	0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 2.0,
	0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 4.0,
]

func _physics_process(delta: float) -> void:
	time += delta
	
	var gooberspeed = 3.0 + (patternj * 1.0)
	
	if time > time_of_next_goober:
		var g := goobsrc.duplicate()
		g.set_meta("gs", gooberspeed)
		goobers.add_child(g)
		g.global_position = goober_sequence.get_child(0).global_position
		time_of_next_goober = time + pattern[patterni]
		patterni += 1
		if patterni == len(pattern):
			patterni = 0
			patternj += 1
	
	for goober: Node3D in goobers.get_children():
		if goober.get_meta("stopped", false):
			continue
		var wp: int = goober.get_meta("waypoint", 0)
		var targ: Node3D = goober_sequence.get_child(wp)
		var disp: Vector3 = targ.global_position - goober.global_position
		var gs: float = goober.get_meta("gs", 3.0)
		goober.global_position += disp.normalized() * min(delta * gs, disp.length())
		if disp.length() < 0.1:
			if wp == goober_sequence.get_child_count() - 1:
				get_tree().paused = true
				game_over_label.show()
				game_over_button.show()
			goober.set_meta("waypoint", wp + 1)

	for burger: Node3D in burgers.get_children():
		if burger.get_meta("stopped", false):
			continue
		var ta: Vector3 = burger.get_meta("target", Vector3.ZERO)
		var disp: Vector3 = ta - burger.global_position
		burger.global_position += disp.normalized() * min(delta * 6.0, disp.length())
		if disp.length() < 0.01:
			end_burger(burger)
	
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if time > time_of_last_burger + 0.25:
			time_of_last_burger = time
			var b := burgsrc.duplicate()
			b.set_meta("target", last_mouse_position)
			burgers.add_child(b)
			b.global_position = burgsrc.global_position
			score -= 1


func end_burger(burger):
	if burger.get_meta("stopped", false):
		return
	burger.set_meta("stopped", true)
	var bt := get_tree().create_tween()
	bt.tween_property(burger, "scale", Vector3.ONE * 0.0, 0.5)
	await bt.finished
	burger.queue_free()

var time_of_last_burger := -10.0
var last_mouse_position := Vector3.ZERO

func _on_mouser_input_event(camera: Node, event: InputEvent, event_position: Vector3, normal: Vector3, shape_idx: int) -> void:
	last_mouse_position = event_position

func _on_game_over_button_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_goober_area_area_entered(burger: Area3D, goober: Area3D) -> void:
	if burger.get_parent() == burgsrc:
		return
	
	if goober.get_parent().get_meta("stopped", false):
		return
	if burger.get_parent().get_meta("stopped", false):
		return
	goober.get_parent().set_meta("stopped", true)	
	burger.get_parent().set_meta("stopped", true)
	score += 2
	
	var gt := get_tree().create_tween()
	gt.tween_property(goober.get_parent(), "scale", Vector3.ONE * 1.5, 1.0)
	#
	var bt := get_tree().create_tween()
	bt.tween_property(burger.get_parent(), "scale", Vector3.ONE * 1.5, 1.0)
	#
	await gt.finished
	await bt.finished
	
	#await get_tree().create_timer(1.0).timeout
	
	goober.get_parent().queue_free()
	burger.get_parent().queue_free()
	# TODO nice animation - kablooie!
