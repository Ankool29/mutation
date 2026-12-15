class_name Combattant
extends RefCounted
## Simulation d'un combattant (vie, endurance, états), sans affichage.

enum Etat { LIBRE, ATTAQUE, ESQUIVE, CHOC, MORT }
enum Phase { ANTICIPATION, ACTIF, RECUPERATION }

var r: Dictionary  # réglages (data/combat.json)
var pv: float
var endurance: float
var etat := Etat.LIBRE
var phase := Phase.ANTICIPATION
var attaque: Dictionary = {}
var t := 0.0  # temps passé dans l'état
var repos := 0.0  # temps depuis la dernière dépense d'endurance
var a_touche := false  # l'attaque en cours a déjà porté


func _init(reglages: Dictionary) -> void:
	r = reglages
	pv = r.pv
	endurance = r.get("endurance", 0.0)


func avancer(dt: float) -> void:
	t += dt
	repos += dt
	match etat:
		Etat.LIBRE:
			if r.has("endurance") and repos >= r.delai_regen:
				endurance = minf(endurance + r.regen_endurance * dt, r.endurance)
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
			if t >= r.choc:
				_changer(Etat.LIBRE)


func peut_agir() -> bool:
	return etat == Etat.LIBRE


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


func invincible() -> bool:
	return etat == Etat.ESQUIVE and t >= r.esquive.invincible_debut and t <= r.esquive.invincible_fin


func en_anticipation() -> bool:
	return etat == Etat.ATTAQUE and phase == Phase.ANTICIPATION


## Renvoie true si le coup a porté.
func recevoir(degats: float) -> bool:
	if etat == Etat.MORT or invincible():
		return false
	pv -= degats
	if pv <= 0:
		pv = 0
		_changer(Etat.MORT)
	elif not (etat == Etat.ATTAQUE and r.get("armure_pendant_attaque", false) and phase != Phase.RECUPERATION):
		_changer(Etat.CHOC)
	return true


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
