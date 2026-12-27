extends Node
# Réglages sauvegardés. Chaque réglage est une liste de choix qu'on fait défiler.
const FILE := "user://plein_volant.json"
const CHOICES := {
	"aide": ["Forte", "Moyenne", "Légère", "Aucune"],
	"depl": ["Auto", "Auto par bonds", "Stick"],
	"vitesse": ["Tranquille", "Normale", "Réelle"],
	"points": ["7", "11", "15 (2027)", "21 (2026)"],
	"jeux": ["1 set", "2 sets gagnants"],
	"main": ["Droitier", "Gaucher"],
	"angle": ["Normal", "Relevé", "Très relevé", "À plat"],
	"arbitre": ["Voix", "Muet"],
	"confort": ["Vignette", "Sans vignette"],
}
var pick := {"aide": 0, "depl": 0, "vitesse": 0, "points": 1, "jeux": 0, "main": 0, "angle": 0, "arbitre": 0, "confort": 0}
var save := {"niveau": 0, "tournoi": 0, "titres": 0, "smash": 0.0, "victoires": 0, "scores": {}}

func _ready() -> void:
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary:
			for k in d.get("pick", {}):
				if CHOICES.has(k):
					pick[k] = clampi(int(d.pick[k]), 0, CHOICES[k].size() - 1)
			save.merge(d.get("save", {}), true)

func store() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"pick": pick, "save": save}))

func next(key: String) -> void:
	pick[key] = (pick[key] + 1) % CHOICES[key].size()
	store()

func text(key: String) -> String:
	return CHOICES[key][pick[key]]

func assist() -> float:
	return [0.92, 0.65, 0.35, 0.0][pick.aide]

# Le temps du volant est ralenti pour les débutants : même trajectoire, plus de temps pour réagir.
func pace() -> float:
	return [0.72, 0.86, 1.0][pick.vitesse]

func points() -> int:
	return [7, 11, 15, 21][pick.points]

func sets_to_win() -> int:
	return 1 + pick.jeux

func hand() -> int:
	return 1 - pick.main          # 1 = droite, 0 = gauche

func racket_tilt() -> float:
	return [24.0, 38.0, 52.0, 8.0][pick.angle]
