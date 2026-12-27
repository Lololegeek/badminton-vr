# Plein Volant

Badminton réaliste en VR pour Quest, fait avec Godot 4.7.2. Physique du volant en plumes, adversaires animés en direct, règles officielles, simple, double, tournoi et entraînement.

## Installer

Récupère `badminton.apk` dans **Releases**, puis envoie-le sur le casque (mode développeur activé) avec SideQuest, Meta Quest Developer Hub ou `adb install -r badminton.apk`. Le jeu apparaît dans la bibliothèque, rubrique « Sources inconnues ».

## Jouer

- La raquette est dans ta main forte. Le jeu t'amène au volant, tu frappes.
- Service : tape le volant tenu dans l'autre main.
- Menu : touche les boutons du doigt, ou vise et appuie sur la gâchette.
- Pause : bouton menu, B ou Y. Mains nues : poing libre levé au-dessus de la tête.
- Réglages : aide à la visée, déplacement (auto, bonds, stick), vitesse du volant, points, gaucher, angle de la raquette.

Mets la sangle, et fais de la place autour de toi.

## Développer

Ouvre `jeu/` dans Godot 4.7.2. Sans casque : la souris bouge la raquette, clic droit pour regarder.

- `physics` vol du volant, tir balistique, contact raquette ; `rules` score et arbitrage
- `players` squelette, jambes, gestes, cerveau des bots ; `human` joueur, raquette, aide, déplacement
- `arena` salle ; `modes` match, tournoi, entraînement ; `ui` menus ; `hands` mains
- `tests` : `godot --headless --fixed-fps 72 --path jeu res://tests/run.tscn -- match=2` (ou `joueur=0`, `exercice=smash`, `physique=1`)

Chaque envoi sur `main` refabrique l'APK (onglet Actions). Sans les secrets `CLE_APK` et `MDP_APK`, chaque APK a une signature différente : désinstalle l'ancien avant d'installer le nouveau.

Corps et mains générés à partir des données MakeHuman (CC0) par `outils/athletes.py`. Joueurs, marques et sons sont inventés.
