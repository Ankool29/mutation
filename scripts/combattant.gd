class_name Combattant
extends RefCounted
## Simulation d'un combattant (vie, endurance, états), sans affichage.

enum Etat { LIBRE, ATTAQUE, ESQUIVE, CHOC, MORT, GARDE }
enum Phase { ANTICIPATION, ACTIF, RECUPERATION }
enum Resultat { RATE, TOUCHE, BLOQUE, PARE }

var r: Dictionary  # réglages (data/combat.json)
var pv: float
var endurance: float
var etat := Etat.LIBRE
var phase := Phase.ANTICIPATION
var attaque: Dictionary = {}
var t := 0.0  # temps passé dans l'état
var repos := 0.0  # temps depuis la dernière dépense d'endurance
var a_touche := false  # l'attaque en cours a déjà porté
var duree_choc := 0.0
var desequilibre := false  # paré : prend une riposte


func _init(reglages: Dictionary) -> void:
	r = reglages
	pv = r.pv
	endurance = r.get("endurance", 0.0)


func avancer(dt: float) -> void:
	t += dt
	repos += dt
	match etat:
		Etat.LIBRE, Etat.GARDE:
			if r.has("endurance") and repos >= r.delai_regen:
				var vitesse: float = r.regen_endurance * (r.garde.regen if etat == Etat.GARDE else 1.0)
				endurance = minf(endurance + vitesse * dt, r.endurance)
		Etat.ATTAQUE:
			var a := attaque
			if t >= a.anticipation + a.actif + a.recuperation:
				_changer(Etat.LIBRE)
			elif t >= a.anticipation + a.actif:
				phase = Phase.RECUPERATION
			elif t >= a.anticipation:
				phase = Phase.ACTIF
		Etat.ESQUIVE:
			if t >= r.esquive.duree:
				_changer(Etat.LIBRE)
		Etat.CHOC:
			if t >= duree_choc:
				_changer(Etat.LIBRE)


func peut_agir() -> bool:
	return etat == Etat.LIBRE or etat == Etat.GARDE


func attaquer(a: Dictionary) -> bool:
	if not peut_agir() or not _depenser(a.get("endurance", 0.0)):
		return false
	_changer(Etat.ATTAQUE)
	attaque = a
	phase = Phase.ANTICIPATION
	a_touche = false
	return true


func esquiver() -> bool:
	if not peut_agir() or not _depenser(r.esquive.endurance):
		return false
	_changer(Etat.ESQUIVE)
	return true


func garder() -> void:
	if etat == Etat.LIBRE:
		_changer(Etat.GARDE)


func lacher() -> void:
	if etat == Etat.GARDE:
		_changer(Etat.LIBRE)


func invincible() -> bool:
	return etat == Etat.ESQUIVE and t >= r.esquive.invincible_debut and t <= r.esquive.invincible_fin


func en_anticipation() -> bool:
	return etat == Etat.ATTAQUE and phase == Phase.ANTICIPATION


## de_face : l'attaquant est devant (la garde ne protège que de face).
func recevoir(degats: float, de_face := true) -> Resultat:
	if etat == Etat.MORT or invincible():
		return Resultat.RATE
	if etat == Etat.GARDE and de_face:
		if t <= r.garde.fenetre_parade:
			return Resultat.PARE
		endurance -= degats * r.garde.cout
		repos = 0.0
		if endurance <= 0.0:  # garde brisée
			endurance = 0.0
			_changer(Etat.CHOC)
			duree_choc = r.garde.brise
		return Resultat.BLOQUE
	pv -= degats
	if pv <= 0:
		pv = 0
		_changer(Etat.MORT)
	elif not (etat == Etat.ATTAQUE and r.get("armure_pendant_attaque", false) and phase != Phase.RECUPERATION):
		_changer(Etat.CHOC)
	return Resultat.TOUCHE


## Paré par l'adversaire : déséquilibré, même pendant une attaque.
func desequilibrer() -> void:
	if etat == Etat.MORT:
		return
	_changer(Etat.CHOC)
	duree_choc = r.desequilibre
	desequilibre = true


func _depenser(cout: float) -> bool:
	if cout <= 0:
		return true
	if endurance <= 0:  # comme dans Dark Souls : on agit tant qu'il en reste un peu
		return false
	endurance = maxf(endurance - cout, 0.0)
	repos = 0.0
	return true


func _changer(e: Etat) -> void:
	etat = e
	t = 0.0
	duree_choc = r.choc
	desequilibre = false
