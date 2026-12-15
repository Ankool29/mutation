class_name Ennemi
extends Personnage
## Mutant : erre, repère le héros, s'approche et frappe après une anticipation lisible.

var maison := Vector3.ZERO
var errance := Vector3.ZERO
var errance_t := 0.0
var lueur := OmniLight3D.new()  # pustules bioluminescentes, rouges quand il va frapper


func _ready() -> void:
	lueur.omni_range = 2.5
	lueur.position = Vector3(0, 0.3, 0.4)  # éclaire le sol autour, sans brûler le sprite
	add_child(lueur)


func _physics_process(dt: float) -> void:
	vitesse_voulue = Vector3.ZERO
	var d := Vector3.ZERO
	var vivant := cible != null and cible.c.etat != Combattant.Etat.MORT
	if vivant:
		d = cible.global_position - global_position
		d.y = 0.0
	if c.etat == Combattant.Etat.LIBRE:
		if vivant and d.length() < r.portee_attaque:
			face = d.normalized()
			c.attaquer(r.attaque)
		elif vivant and d.length() < r.detection:
			vitesse_voulue = d.normalized() * r.vitesse_poursuite
		else:
			_errer(dt)
	elif c.en_anticipation() and vivant and d.length() > 0.1:
		face = face.slerp(d.normalized(), minf(4.0 * dt, 1.0)).normalized()  # suit lentement : on peut le contourner
	super(dt)
	var alerte := c.en_anticipation()
	lueur.light_color = Color(1.0, 0.15, 0.1) if alerte else Color(0.5, 1.0, 0.3)
	lueur.light_energy = 2.0 if alerte else 0.6
	lueur.visible = c.etat != Combattant.Etat.MORT


func _errer(dt: float) -> void:
	errance_t -= dt
	if errance_t <= 0.0:
		errance_t = randf_range(1.5, 3.0)
		var vers_maison := maison - global_position
		vers_maison.y = 0.0
		var hasard := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		errance = (hasard + vers_maison * 0.3).normalized() if randf() < 0.6 else Vector3.ZERO
	vitesse_voulue = errance * r.vitesse_errance
