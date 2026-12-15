# Capture d'écran du prototype : xvfb-run godot --path . -s res://tools/capture.gd -- /tmp/capture.png
extends SceneTree

var images := 0
var scene: Node


func _init() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)


func _process(_dt: float) -> bool:
	images += 1
	scene.heros.c.pv = scene.heros.r.pv  # le rendu logiciel est lent : le héros ne doit pas mourir avant la photo
	if images == 20:  # rapproche le mutant pour la photo
		scene.mutant.position = scene.heros.position + Vector3(2.5, 0, -0.5)
	if images == 90:
		var chemin := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/capture.png"
		root.get_texture().get_image().save_png(chemin)
		print("héros pv ", scene.heros.c.pv, " pos ", scene.heros.position, " mutant ", scene.mutant.position, " hud ", scene.hud.size)
		quit()
	return false
