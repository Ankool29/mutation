# Robot de test : règles de combat, puis 20 s de partie automatique sans écran.
# godot --headless --path . -s res://tools/test_combat.gd
extends SceneTree

var echecs := 0
var scene: Node
var images := 0
var degats_max := 0.0


func verifier(ok: bool, quoi: String) -> void:
	if not ok:
		echecs += 1
		print("ÉCHEC : ", quoi)


func _init() -> void:
	var reg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/combat.json"))
	# Esquive : invincible au milieu, pas au tout début
	var h := Combattant.new(reg.heros)
	verifier(h.esquiver(), "esquive possible")
	h.avancer(0.01)
	verifier(not h.invincible(), "pas invincible au tout début")
	h.avancer(0.1)
	verifier(h.invincible() and h.recevoir(10) == Combattant.Resultat.RATE and h.pv == reg.heros.pv, "coup esquivé")
	h.avancer(1.0)
	verifier(h.etat == Combattant.Etat.LIBRE, "fin d'esquive")
	# Endurance : on finit par ne plus pouvoir frapper, puis elle remonte
	var coups := 0
	while h.attaquer(reg.heros.attaques.lourde) and coups < 20:
		coups += 1
		h.avancer(2.0)
	verifier(coups >= 3 and coups <= 5, "endurance épuisée après quelques coups lourds (%d)" % coups)
	h.avancer(0.0)
	h.avancer(1.0)
	h.avancer(1.0)
	verifier(h.attaquer(reg.heros.attaques.legere), "endurance revenue")
	# Garde : parade dans la fenêtre, blocage après, garde brisée sans endurance
	var g := Combattant.new(reg.heros)
	g.garder()
	g.avancer(0.05)
	verifier(g.recevoir(28) == Combattant.Resultat.PARE and g.pv == reg.heros.pv and g.endurance == reg.heros.endurance, "parade au bon moment")
	g.avancer(0.5)
	verifier(g.recevoir(28) == Combattant.Resultat.BLOQUE and g.pv == reg.heros.pv and g.endurance < reg.heros.endurance, "blocage coûte de l'endurance")
	g.recevoir(28)
	g.recevoir(28)
	g.recevoir(28)
	verifier(g.etat == Combattant.Etat.CHOC and g.duree_choc == reg.heros.garde.brise, "garde brisée")
	# Mutant : insensible aux coups pendant l'anticipation, puni pendant la récupération
	var m := Combattant.new(reg.mutant)
	m.attaquer(reg.mutant.attaque)
	m.avancer(0.1)
	m.recevoir(20)
	verifier(m.etat == Combattant.Etat.ATTAQUE, "armure pendant l'anticipation")
	m.avancer(0.8)
	m.avancer(0.01)
	m.recevoir(20)
	verifier(m.etat == Combattant.Etat.CHOC, "choc pendant la récupération")
	var m2 := Combattant.new(reg.mutant)
	m2.attaquer(reg.mutant.attaque)
	m2.desequilibrer()
	verifier(m2.etat == Combattant.Etat.CHOC and m2.desequilibre, "déséquilibré même en attaque")
	# Partie automatique
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)


func _physics_process(_dt: float) -> bool:
	images += 1
	var heros: Heros = scene.heros
	var mutant: Ennemi = scene.mutant
	degats_max = maxf(degats_max, mutant.r.pv - mutant.c.pv)
	# Le robot avance vers le mutant, esquive ses attaques et frappe pendant sa récupération.
	var d := mutant.global_position - heros.global_position
	heros.entree = Vector2(d.x, d.z).normalized() if d.length() > 1.4 else Vector2.ZERO
	if mutant.c.en_anticipation() and mutant.c.t > 0.45:
		heros.action("esquive")
	elif d.length() < 1.6 and heros.c.endurance > 20:
		heros.action("legere")
	if images == 1200:
		verifier(degats_max > 0 or mutant.c.etat == Combattant.Etat.MORT, "le mutant a été touché")
		verifier(heros.c.pv < heros.r.pv or mutant.c.etat == Combattant.Etat.MORT or degats_max > 0, "combat engagé")
		print("Partie : héros pv %d, dégâts infligés max %d" % [heros.c.pv, degats_max])
		print("Tests : %d échec(s)" % echecs)
		quit(1 if echecs > 0 else 0)
	return false
