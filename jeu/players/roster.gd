class_name Roster
# Les adversaires, du débutant au numéro un. Tous fictifs.
const LIST := [
	{"nom": "Lucie Marant", "court": "MARANT", "pays": "Club du quartier", "corps": "femme_a", "maillot": Color("5bbf73"), "bande": Color.WHITE, "short": Color("23303f"), "motif": 2, "chaussure": Color("f0f0f0")},
	{"nom": "Kenji Oshiro", "court": "OSHIRO", "pays": "Régional", "corps": "homme_c", "maillot": Color("f2f4f7"), "bande": Color("d1303a"), "short": Color("d1303a"), "motif": 1, "chaussure": Color("d1303a")},
	{"nom": "Tom Delcourt", "court": "DELCOURT", "pays": "National", "corps": "homme_a", "maillot": Color("1f4fa8"), "bande": Color("f2c230"), "short": Color("15264a"), "motif": 0, "chaussure": Color("f2c230")},
	{"nom": "Naïma Solé", "court": "SOLÉ", "pays": "Top 100", "corps": "femme_b", "maillot": Color("7a2f8f"), "bande": Color("ff8f3a"), "short": Color("1d1626"), "motif": 1, "chaussure": Color("ff8f3a")},
	{"nom": "Idris Bakala", "court": "BAKALA", "pays": "Top 10", "corps": "homme_b", "maillot": Color("e2572b"), "bande": Color("16181f"), "short": Color("16181f"), "motif": 0, "chaussure": Color("e8e8e8")},
	{"nom": "Viktor Aasen", "court": "AASEN", "pays": "Numéro 1 mondial", "corps": "homme_a", "maillot": Color("16181f"), "bande": Color("d9b04a"), "short": Color("16181f"), "motif": 1, "chaussure": Color("d9b04a")},
]
# vite : course max ; reflexe : délai ; ecart : imprécision ; smash : vitesse de sortie ; gentil : joue vers toi
const SKILL := [
	{"nom": "Débutant", "vite": 2.5, "reflexe": 0.42, "ecart": 0.62, "smash": 24.0, "attaque": 0.0, "gentil": 0.9, "rate": 0.13},
	{"nom": "Loisir", "vite": 3.1, "reflexe": 0.34, "ecart": 0.52, "smash": 32.0, "attaque": 0.2, "gentil": 0.6, "rate": 0.1},
	{"nom": "Club", "vite": 3.8, "reflexe": 0.27, "ecart": 0.44, "smash": 42.0, "attaque": 0.4, "gentil": 0.3, "rate": 0.08},
	{"nom": "Expert", "vite": 4.1, "reflexe": 0.22, "ecart": 0.36, "smash": 54.0, "attaque": 0.6, "gentil": 0.1, "rate": 0.065},
	{"nom": "Pro", "vite": 4.5, "reflexe": 0.17, "ecart": 0.28, "smash": 66.0, "attaque": 0.75, "gentil": 0.0, "rate": 0.05},
	{"nom": "Légende", "vite": 4.9, "reflexe": 0.13, "ecart": 0.21, "smash": 80.0, "attaque": 0.85, "gentil": 0.0, "rate": 0.04},
]
