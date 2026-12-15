extends Node3D
## Prototype de l'étape 1 : construit la salle (data/salle.txt), place le héros et le mutant,
## gère la caméra, les arrêts sur image et les réapparitions.

const INCLINAISON := -50.0  # degrés ; les sprites prennent la même inclinaison
const DISTANCE := 9.0
const SOL := 0
const MUR := 1
const CAISSE := 2
const MURET := 3  # rangée proche de la caméra : basse pour ne pas cacher le jeu

var reglages: Dictionary
var heros := Heros.new()
var mutant := Ennemi.new()
var camera := Camera3D.new()
var hud := Hud.new()
var depart_heros := Vector3.ZERO
var depart_mutant := Vector3.ZERO
var secousse := 0.0
var neon_clignotant: OmniLight3D


func _ready() -> void:
	Engine.time_scale = 1.0
	reglages = JSON.parse_string(FileAccess.get_file_as_string("res://data/combat.json"))
	_environnement()
	_construire_salle()
	heros.preparer(reglages.heros, load("res://sprites/heros.png"), Color(0.85, 0.9, 1.0), INCLINAISON)
	mutant.preparer(reglages.mutant, load("res://sprites/mutant.png"), Color(0.6, 1.0, 0.4), INCLINAISON)
	add_child(heros)
	add_child(mutant)
	heros.position = depart_heros
	mutant.position = depart_mutant
	mutant.maison = depart_mutant
	mutant.face = Vector3.LEFT
	heros.cible = mutant
	mutant.cible = heros
	heros.coup_porte.connect(_arret)
	mutant.coup_porte.connect(_arret)
	heros.mort.connect(_heros_mort)
	mutant.mort.connect(_mutant_mort)
	camera.rotation_degrees.x = INCLINAISON
	camera.fov = 40.0
	add_child(camera)
	camera.position = _vise()
	var calque := CanvasLayer.new()
	add_child(calque)
	hud.heros = heros
	hud.mutant = mutant
	calque.add_child(hud)


func _vise() -> Vector3:
	var a := deg_to_rad(-INCLINAISON)
	return heros.position + Vector3(0, sin(a), cos(a)) * DISTANCE


func _process(dt: float) -> void:
	camera.position = camera.position.lerp(_vise(), 1.0 - exp(-8.0 * dt))
	if secousse > 0.0:
		secousse -= dt / maxf(Engine.time_scale, 0.05)
		camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.05
	if neon_clignotant:  # un néon fatigué, pour faire vivre la salle
		neon_clignotant.light_energy = 0.3 if randf() < 0.05 else 2.5


func _arret(duree: float) -> void:
	secousse = 0.15
	Engine.time_scale = 0.05
	await get_tree().create_timer(duree, true, false, true).timeout
	Engine.time_scale = 1.0


func _heros_mort() -> void:
	hud.dire("VOUS ÊTES MORT", 3.0)
	await get_tree().create_timer(2.5, true, false, true).timeout
	get_tree().reload_current_scene()


func _mutant_mort() -> void:
	hud.dire("Mutant vaincu", 2.0)
	await get_tree().create_timer(reglages.mutant.reapparition, true, false, true).timeout
	mutant.reapparaitre(depart_mutant)


func _environnement() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.33, 0.42)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.07, 0.08)
	env.fog_density = 0.02
	# Flou de profondeur façon maquette (HD-2D) : net autour du héros.
	var attr := CameraAttributesPractical.new()
	attr.dof_blur_far_enabled = true
	attr.dof_blur_far_distance = DISTANCE + 3.0
	attr.dof_blur_far_transition = 5.0
	attr.dof_blur_near_enabled = true
	attr.dof_blur_near_distance = DISTANCE - 3.5
	attr.dof_blur_near_transition = 2.0
	attr.dof_blur_amount = 0.06
	var we := WorldEnvironment.new()
	we.environment = env
	we.camera_attributes = attr
	add_child(we)


func _construire_salle() -> void:
	var lignes := FileAccess.get_file_as_string("res://data/salle.txt").strip_edges().split("\n")
	var grille := GridMap.new()
	grille.cell_size = Vector3.ONE
	grille.cell_center_y = false
	grille.mesh_library = _bibliotheque()
	add_child(grille)
	for z in lignes.size():
		var ligne: String = lignes[z]
		for x in ligne.length():
			var centre := Vector3(x + 0.5, 0, z + 0.5)
			var p := Vector3i(x, 0, z)
			grille.set_cell_item(Vector3i(x, -1, z), SOL)
			match ligne[x]:
				"#": grille.set_cell_item(p, MUR)
				"b": grille.set_cell_item(p, MURET)
				"N":
					grille.set_cell_item(p, MUR)
					_neon(centre, lignes, x, z)
				"C": grille.set_cell_item(p, CAISSE)
				"T": _cuve(centre)
				"H": depart_heros = centre
				"M": depart_mutant = centre
	var taille := Vector3(lignes[0].length(), 3.0, lignes.size())
	_particules(taille * 0.5, taille, 60, Vector3(0, 0.03, 0), Color(0.6, 1.0, 0.5, 0.6), 0.04)  # spores


func _bibliotheque() -> MeshLibrary:
	var lib := MeshLibrary.new()
	_element(lib, SOL, Vector3(1, 1, 1), "sol", false)
	_element(lib, MUR, Vector3(1, 2.5, 1), "mur", true)
	_element(lib, CAISSE, Vector3(0.9, 0.9, 0.9), "caisse", true)
	_element(lib, MURET, Vector3(1, 0.5, 1), "mur", true)
	return lib


func _element(lib: MeshLibrary, id: int, taille: Vector3, texture: String, solide: bool) -> void:
	var m := BoxMesh.new()
	m.size = taille
	m.material = _materiau(texture)
	var tr := Transform3D(Basis(), Vector3(0, taille.y / 2.0, 0))  # posé sur le bas de la case
	lib.create_item(id)
	lib.set_item_mesh(id, m)
	lib.set_item_mesh_transform(id, tr)
	if solide:
		var s := BoxShape3D.new()
		s.size = taille
		lib.set_item_shapes(id, [s, tr])


func _materiau(nom: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://textures/%s.png" % nom)
	m.normal_enabled = true
	m.normal_texture = load("res://textures/%s_n.png" % nom)
	m.uv1_triplanar = true  # une texture par mètre sur toutes les faces, sans dépliage
	m.uv1_world_triplanar = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.85
	return m


func _lumineux(couleur: Color, energie: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.emission_enabled = true
	m.emission = Color(couleur, 1.0)
	m.emission_energy_multiplier = energie
	if couleur.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _neon(centre: Vector3, lignes: PackedStringArray, x: int, z: int) -> void:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nz < 0 or nz >= lignes.size() or nx < 0 or nx >= lignes[nz].length() or not ".HMCT".contains(lignes[nz][nx]):
			continue
		var vers := Vector3(d.x, 0, d.y)
		var tube := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.08, 0.08, 0.8) if d.x != 0 else Vector3(0.8, 0.08, 0.08)
		b.material = _lumineux(Color(0.7, 0.95, 1.0), 4.0)
		tube.mesh = b
		tube.position = centre + vers * 0.54 + Vector3(0, 2.0, 0)
		add_child(tube)
		var l := OmniLight3D.new()
		l.light_color = Color(0.6, 0.85, 1.0)
		l.light_energy = 2.5
		l.omni_range = 7.0
		l.shadow_enabled = true
		l.position = centre + vers * 0.9 + Vector3(0, 2.0, 0)
		add_child(l)
		if neon_clignotant == null:
			neon_clignotant = l
		return


func _cuve(centre: Vector3) -> void:
	var verre := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.42
	cyl.height = 2.0
	cyl.material = _lumineux(Color(0.3, 1.0, 0.5, 0.55), 1.5)
	verre.mesh = cyl
	verre.position = centre + Vector3(0, 1.1, 0)
	add_child(verre)
	for h in [0.1, 2.15]:  # socle et couvercle
		var bague := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.5
		c.bottom_radius = 0.5
		c.height = 0.2
		c.material = _materiau("caisse")
		bague.mesh = c
		bague.position = centre + Vector3(0, h, 0)
		add_child(bague)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.5
	s.height = 2.3
	forme.shape = s
	forme.position.y = 1.15
	corps.add_child(forme)
	corps.position = centre
	add_child(corps)
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 1.0, 0.5)
	l.light_energy = 2.0
	l.omni_range = 6.0
	l.shadow_enabled = true
	l.position = centre + Vector3(0, 1.2, 0.8)
	add_child(l)
	_particules(centre + Vector3(0, 1.1, 0), Vector3(0.5, 1.8, 0.5), 12, Vector3(0, 0.6, 0), Color(0.7, 1.0, 0.7, 0.8), 0.05)  # bulles


func _particules(centre: Vector3, taille: Vector3, nombre: int, gravite: Vector3, couleur: Color, grain: float) -> void:
	var p := GPUParticles3D.new()
	p.amount = nombre
	p.lifetime = 6.0
	p.preprocess = 6.0
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = taille / 2.0
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = 0.02
	m.initial_velocity_max = 0.1
	m.gravity = gravite
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(grain, grain)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mq.albedo_color = couleur
	mq.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = mq
	p.draw_pass_1 = q
	p.position = centre
	p.visibility_aabb = AABB(-taille / 2.0 - Vector3.ONE, taille + Vector3.ONE * 2.0)
	add_child(p)
