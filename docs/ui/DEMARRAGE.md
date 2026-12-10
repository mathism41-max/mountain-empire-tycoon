# Séquence au démarrage (ui-ux, 2026-12-10)

Statut : **généré** (code et test écrits, `stylua --check` et `rojo build` passés ; rien lancé dans Studio).
Demande du créateur du 2026-12-10, transmise par le Studio Director. DEC-122 : avertissement « flashs lumineux » branché sur le réglage existant `Settings.comfort.reduceFlashes` (flashs gardés par défaut).

## 1. Objectif
Une entrée « comme dans les grands jeux », courte et toujours passable : le joueur sait tout de suite où il est, ce qui charge et ce qui l'attend. Roblox pénalise les départs en moins de 60 s : rien d'obligatoire au-delà de 3 s, rien de faux (la barre suit le vrai chargement).

## 2. Déroulé et durées
| Étape | Nouveau joueur | Joueur qui revient | Durée normale | Passer |
|---|---|---|---|---|
| Noir de départ | oui | oui | ≤ 1,2 s (dès que le profil dit s'il faut l'avertissement) | — |
| Avertissement « lumières qui clignotent » | 1re partie seulement | 1re fois seulement | 3 s, puis la suite toute seule (le minuteur s'arrête si le joueur pointe un bouton) | Croix / Entrée / Espace = Continuer ; bouton « Réduire les flashs » |
| Chargement (titre, station la nuit, piste, astuces) | oui | oui | 1,6 s minimum, sinon le vrai temps de chargement | Croix / Espace / clic / toucher : astuce suivante et fin de l'attente minimale |
| Barre qui finit sa descente | oui | oui | ≤ 1,2 s | — |
| Fondu au noir puis début guidé (DEC-110, inchangé) | oui | — | 0,45 s | — |
| Station en direct + carte + « Nouveautés » + « Jouer » | — | oui | jusqu'à l'appui, départ tout seul après 20 s (compte à rebours affiché les 10 dernières) | Croix / Entrée / Espace / clic / toucher |
| « Pendant ton absence » puis cadeau du jour | — | oui (écrans existants de `UI/Refonte`) | — | comme avant |

Total pour un joueur normal : avertissement 3 s + chargement 2 à 4 s = **5 à 8 s** ; sans avertissement : 2 à 4 s. Garde-fou : l'écran se retire seul après 60 s si le contrôleur ne le relâche pas.

## 3. Écrans (Carnet de Steve, DEC-076)
- **Décor** (`MET_BootBackdrop`, ordre 60, plein écran) : ciel de nuit en dégradé, lune et halo, étoiles qui scintillent lentement (2 à 4 s, jamais un flash), aurore qui dérive, deux chaînes de montagnes en parallaxe douce (22 s), collines enneigées, sapins, chalets aux fenêtres chaudes, télésiège dont les sièges montent, neige qui tombe, bas assombri pour la lisibilité. Une image peinte par l'Art peut remplacer le décor dessiné (`BootConfig.BackdropImage`).
- **Contenu** (`MET_Boot`, ordre 61, référence 1280×720, zones sûres) : emblème de laiton (deux sommets, aucune marque, DEC-050), titre « Mountain Empire Tycoon », sous-titre « Deviens le maître de la vallée » ; cartouche d'astuce avec tampon ASTUCE / SECRET / BIENTÔT ; rappel de touche (icône manette de la Croix, texte clavier ou tactile selon l'appareil) ; piste de progression qui descend de gauche à droite, damée derrière le petit skieur (veste rouge, bonnet doré, petits nuages de neige), piquets, drapeau d'arrivée, étape réelle et pourcentage ; version en bas à droite.
- **Voile** (`MET_BootVeil`, ordre 63) : noir des fondus.
- **Avertissement** (`MET_BootWarning`, ordre 64) : carte papier, pastille « ! », titre, texte, note « Paramètres > Confort », boutons « Réduire les flashs » et « Continuer » (sélectionné à la manette), minuteur de 3 s.
- **Retour** : plaque de cuir « Bon retour ! / La station de {nom} / ★★★☆☆ 3 / 5 étoiles / 42 skieurs sur les pistes », bandeau « NOUVEAU » d'une ligne, bouton « Jouer » qui pulse (support à part : le bouton garde son échelle de sélection).

## 4. Progression réelle (`UI/BootRules.Progress`)
Somme d'étapes vérifiables dans le client : jeu chargé 15 %, profil 25 %, réglages 5 %, vallée occupée par le joueur 10 %, personnage 5 %, dossier Station 5 %, modèles de la station présents au prorata de l'attribut de vallée `StationModels` 25 %, file de `ContentProvider` vidée 10 %. Plafond 97 % tant que le contrôleur d'arrivée n'a pas fini de charger la station (`HandOff`) ; la barre affichée ne recule jamais et rattrape la cible à vitesse bornée.

## 5. Branchements (fichiers hors de la zone ui-ux : modifications minimales, à relire par le Lead)
- `src/client/Controllers/BootController.luau` (nouveau) : `Init` monte `BootScreen.Show` (réglages, `SpotlightController.MarkSeen`, `InputController`). Son nom le fait initialiser avant `CinematicController`. En Studio, l'attribut `MET_SkipBoot = true` sur Workspace saute l'écran.
- `CinematicController` : `require` de `UI/BootScreen` ; `playFirstArrival` appelle `HandOff("First")` après le chargement (personnage figé pendant l'avertissement) et `Release()` quand l'ouverture démarre ou quand les cinématiques sont désactivées ; `playReturnArrival` appelle `HandOff("Return", { root })` au lieu de `ArrivalScreen.Reveal` si l'écran est actif ; `Release()` de sécurité après l'arrivée.
- `Config/Cinematics.SeenIds` : `FlashWarning` et `News1` ajoutés (18 identifiants sur 32).
- `UI/OfflineCard` (ui-ux) : le montant défile (`Motion.CountUp`) et une pluie de 14 billets verts tombe sur la carte (`BootRules.BillRain`) ; rien en « Réduire les mouvements ».

## 6. Sons et musique
Seulement des sons déjà dans le jeu : piano de nuit (`BootConfig.MusicId`, même piste que `MusicController`) en fond doux pendant le chargement (nommée `MET_CinematicMusic` : la musique du jeu se tait), cloche de remontée (`StationOpen`) puis souffle qui monte (`BoostOn`) sur « Jouer » pendant que la musique enfle, puis s'efface en 4 s pour laisser la musique du jeu. Volumes multipliés par les réglages Musique et Effets ; « Sons d'action » coupé = pas de cloche.

## 7. Accessibilité et confort
- « Réduire les mouvements » (`Motion.IsCalm`) : décor immobile (pas de parallaxe, de neige, de sièges, d'aurore ni de scintillement), pas de travelling de caméra, pas de pulsation, fondus de 0,15 s au plus, pas de pluie de billets.
- Aucun clignotement : les seules variations de lumière durent 2 s ou plus.
- Taille d'interface : le réglage du joueur est appliqué si on le passe à l'écran (`getUiScalePreference`, non branché pour l'instant : taille 1 pendant le démarrage).
- Manette : Croix partout ; l'avertissement est un groupe de sélection fermé (gauche / droite seulement).

## 8. Bandeau « Nouveautés »
Une ligne par version (`Strings.Boot.News[NewsId]`), montrée une fois au joueur qui revient, puis « déjà vu ». Chaque nouvelle version : changer `BootConfig.Version` et `BootConfig.NewsId` (« News2 »…), ajouter le texte en français et en anglais **et** l'identifiant dans `Config/Cinematics.SeenIds` (sinon le bandeau n'apparaît pas : il reviendrait à chaque session). Les identifiants s'accumulent vers le plafond de 32 : proposition au Lead d'un champ de réglages « dernière version vue » avant la 10e mise à jour.

## 9. Astuces (à valider par le créateur)
29 textes en français et en anglais (`Strings.Boot.Tips`), 90 caractères au plus, ordre mélangé chaque session puis alterné Astuce, Bientôt, Astuce, Secret. Les annonces « Bientôt » d'une fonction déjà sortie disparaissent seules (`untilOn` = drapeau de `Config/Features`) ; l'astuce des quêtes n'apparaît que si elles sont allumées (`requires`). Aucune date, aucun contenu payant, aucun secret de la bible §12.

## 10. Démonstration (Studio, barre de commande, client)
`require(game.Players.LocalPlayer.PlayerScripts.Client.UI.LaunchUiDemo).Boot()` (nouveau joueur), `.BootReturning()` (joueur qui revient), `.BootNoWarning()`, `.HideAll()`. Progression imitée, aucun envoi, caméra non touchée.

## 11. Limites
- Pas de `ReplicatedFirst` dans `default.project.json` : l'écran de chargement par défaut de Roblox reste visible avant le nôtre. Proposition au Lead : mapper un petit script `ReplicatedFirst` qui appelle `ReplicatedFirst:RemoveDefaultLoadingScreen()` et pose un fond de nuit plein écran jusqu'à `BootScreen.Show`.
- La station en direct derrière la carte n'est visible qu'après le chargement (caméra figée haute) ; pendant le chargement, c'est le décor dessiné.
- Le nom affiché vient du nom du joueur (« La station de {nom} ») : aucune marque, conforme à DEC-050, à confirmer par le créateur.
