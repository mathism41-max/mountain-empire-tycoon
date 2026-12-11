# Séquence au démarrage (ui-ux, 2026-12-10)

Statut : **généré** (code et test écrits, `stylua --check` et `rojo build` passés ; rien lancé dans Studio).
Retouches du 2026-12-10 (Play du Studio Director, décision du créateur) : **généré**, voir §12.
Demande du créateur du 2026-12-10, transmise par le Studio Director. DEC-122 : avertissement « flashs lumineux » branché sur le réglage existant `Settings.comfort.reduceFlashes` (flashs gardés par défaut).

## 1. Objectif
Une entrée « comme dans les grands jeux », courte et toujours passable : le joueur sait tout de suite où il est, ce qui charge et ce qui l'attend. Roblox pénalise les départs en moins de 60 s : rien d'obligatoire au-delà de 3 s, rien de faux (la barre suit le vrai chargement).

## 2. Déroulé et durées
| Étape | Nouveau joueur | Joueur qui revient | Durée normale | Passer |
|---|---|---|---|---|
| Noir de départ | oui | oui | ≤ 1,2 s (dès que le profil dit s'il faut l'avertissement) | — |
| Avertissement « lumières qui clignotent » | 1re partie seulement | 1re fois seulement | 3 s, puis la suite toute seule (le minuteur s'arrête si le joueur pointe un bouton) | Croix / Entrée / Espace = Continuer ; bouton « Réduire les flashs » |
| Chargement (titre, station la nuit, piste, conseils de jeu) | oui | oui | 1,6 s minimum, sinon le vrai temps de chargement | Croix / Espace / clic / toucher : astuce suivante et fin de l'attente minimale |
| Barre qui finit sa descente | oui | oui | ≤ 1,2 s | — |
| Fondu au noir puis début guidé (DEC-110, inchangé) | oui | — | 0,45 s | — |
| Station en direct + carte + « Nouveautés » + « Jouer » | — | oui | jusqu'à l'appui, départ tout seul après 20 s (compte à rebours affiché les 10 dernières ; en pause tant que la page « Nouveautés » est ouverte, puis repart de zéro) | Croix / Entrée / Espace / clic / toucher ; Triangle / N / clic sur le bandeau : page « Nouveautés » |
| « Pendant ton absence » puis cadeau du jour | — | oui (écrans existants de `UI/Refonte`) | — | comme avant |

Total pour un joueur normal : avertissement 3 s + chargement 2 à 4 s = **5 à 8 s** ; sans avertissement : 2 à 4 s. Garde-fou : l'écran se retire seul après 60 s si le contrôleur ne le relâche pas.

## 3. Écrans (Carnet de Steve, DEC-076)
- **Décor** (`MET_BootBackdrop`, ordre 60, plein écran) : ciel de nuit en dégradé, étoiles qui scintillent lentement (2 à 4 s, jamais un flash), aurore qui dérive, neige qui tombe, bas assombri pour la lisibilité ; et, dans un cadre à part (`Scenery`), lune et halo, deux chaînes de montagnes en parallaxe douce (22 s), collines enneigées, sapins, chalets aux fenêtres chaudes, télésiège dont les sièges montent. Une image peinte par l'Art peut remplacer ce décor dessiné (`BootConfig.BackdropImage`, rangée dans `Scenery`).
  - **Sous l'avertissement** : `Scenery` caché (fond sombre simple : ciel, étoiles, neige sous le voile à 94 %) ; il revient sous le voile qui s'éclaircit.
  - **Station du joueur en direct derrière** (retour) : `Scenery` et le ciel s'effacent (0,7 s ; 0,15 s en mouvements réduits) puis `Scenery` est caché pour de bon ; restent des étoiles discrètes (transparence ≥ 0,72, sans scintillement), une aurore légère et la neige. Plus de CanvasGroup (image floue). Retour du Play du 2026-12-10 : les losanges dessinés par-dessus la vraie station faisaient bon marché.
- **Contenu** (`MET_Boot`, ordre 61, référence 1280×720, zones sûres) : emblème de laiton (deux sommets, aucune marque, DEC-050), titre « Mountain Empire Tycoon », sous-titre « Deviens le maître de la vallée » ; cartouche d'astuce avec tampon ASTUCE / SECRET / BIENTÔT ; rappel de touche (icône manette de la Croix, texte clavier ou tactile selon l'appareil) ; piste de progression qui descend de gauche à droite, damée derrière le petit skieur (veste rouge, bonnet doré, petits nuages de neige), piquets, drapeau d'arrivée, étape réelle et pourcentage ; version en bas à droite.
- **Voile** (`MET_BootVeil`, ordre 63) : noir des fondus.
- **Avertissement** (`MET_BootWarning`, ordre 64) : carte papier 820 × 452, pastille « ! », titre (40), texte (24), note « Paramètres > Confort » (20), boutons « Réduire les flashs » et « Continuer » (sélectionné à la manette), minuteur de 3 s. Tailles FIXES (`BootConfig.TextSizes`) : le titre est le plus grand texte de la carte (1,67 × le texte ; il était ajusté à sa boîte et sortait plus petit que le texte).
- **Retour** : titre du jeu remonté (0,16, sans sous-titre) ; plaque de cuir 720 × 226 « Bon retour ! » (40) / « La station de {nom} » (jusqu'à 52) / ★★★☆☆ (36) 3 / 5 étoiles / 42 skieurs sur les pistes (26) ; bandeau « NOUVEAU » 980 × 60 (ligne de la version, 24, deux lignes au plus) avec « [Triangle] Tout voir » à droite ; bouton « Jouer » qui pulse (support à part : le bouton garde son échelle de sélection). Pixels de référence 1280 × 720, × 1,5 sur une télé 1080p : « Bon retour ! » 60 px, nom jusqu'à 78 px, lignes 39 px.
- **Tailles et télé** : les plafonds `UITextSizeConstraint` sont en pixels écran et ignorent `UIScale` (piège de `roblox-ui`) ; `UI/TextCaps.Follow` les multiplie par l'échelle de chaque écran du démarrage (borné à 100). Avant : 22 px écran pour « Bon retour ! » à 1080p.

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

## 8. Bandeau « Nouveautés » et page « Nouveautés »
Une ligne par version (`Strings.Boot.News[NewsId]`), montrée une fois au joueur qui revient, puis « déjà vu ». Triangle (manette), N (clavier), clic ou toucher sur le bandeau ouvrent la page « Nouveautés ».

**Page « Nouveautés »** (`UI/NewsPage`, règles `UI/NewsRules`, textes `Strings.News` ; décision du créateur du 2026-12-10 : « on garde que les astuces conseils de jeu ; les teasers et les secrets à l'endroit où tu le souhaites, peut-être paramètres, mise à jour ») :
- Ouverture : Paramètres > Interface > « Nouveautés » (par-dessus les Paramètres, qui ignorent ses touches et la ferment s'ils se ferment) ; bandeau « NOUVEAU » du retour (le départ automatique attend).
- Panneau de bois de la cabane (MenuKit.DressBoard, 1000 × 600, ordre 66), onglets en flèche [L1] Nouveau > Bientôt > Secrets de la vallée [R1], phrase d'entrée, feuille de papier épinglée, une fiche par ligne avec tampon encré (NOUVEAU vert, BIENTÔT or, SECRET bleu ; le mot est écrit, jamais la couleur seule). Textes en taille fixe 24 (36 px à 1080p).
- « Nouveau » : la ligne de chaque version (`Strings.Boot.News`), la courante d'abord avec « Version 1.0.0 » (aucune date). « Bientôt » : B01 à B09 (`BootConfig.Teasers`, textes inchangés) ; une annonce disparaît quand son drapeau `untilOn` est allumé (B09 avec `Leaderboards`, B03 `Companions`, B04 `Races`, B07 `Evenings`, B08 `Snowballs`). « Secrets de la vallée » : S01 à S06 (`BootConfig.Secrets`). États vides écrits (`Strings.News.Empty`).
- Manette : 1re fiche choisie à l'ouverture, croix haut / bas pour défiler, L1 / R1 entre sections, Rond ferme ; section vide : « Fermer » devient choisissable ; à la fermeture la sélection revient à l'écran du dessous. Souris : onglets, molette, « Fermer », Retour arrière. Toucher : onglets, glisser, « Fermer ». Mouvements réduits : pas d'entrée animée. Pas de Robux, pas de date. Chaque nouvelle version : changer `BootConfig.Version` et `BootConfig.NewsId` (« News2 »…), ajouter le texte en français et en anglais **et** l'identifiant dans `Config/Cinematics.SeenIds` (sinon le bandeau n'apparaît pas : il reviendrait à chaque session). Les identifiants s'accumulent vers le plafond de 32 : proposition au Lead d'un champ de réglages « dernière version vue » avant la 10e mise à jour.

## 9. Astuces (à valider par le créateur)
Chargement (révisé le 2026-12-11, voir §16) : les 12 conseils de jeu seulement (T01 à T12, `BootConfig.Tips`), 90 caractères au plus, deux dans la voix du carnet de Steve (« Carnet de Steve : « … » »), ordre mélangé chaque session ; l'astuce des quêtes n'apparaît que si elles sont allumées (`requires`). Les 9 annonces et les 6 secrets (textes inchangés, toujours dans `Strings.Boot.Tips`) sont dans la page « Nouveautés » (§8). Aucune date, aucun contenu payant, aucun secret de la bible §12.

## 10. Démonstration (Studio, barre de commande, client)
`require(game.Players.LocalPlayer.PlayerScripts.Client.UI.LaunchUiDemo).Boot()` (nouveau joueur), `.BootReturning()` (joueur qui revient ; Triangle sur le bandeau ouvre la page), `.BootNoWarning()`, `.News()`, `.NewsSoon()`, `.NewsSecrets()`, `.HideAll()`. Progression imitée, aucun envoi, caméra non touchée.

## 11. Limites
- Pas de `ReplicatedFirst` dans `default.project.json` : l'écran de chargement par défaut de Roblox reste visible avant le nôtre. Proposition au Lead : mapper un petit script `ReplicatedFirst` qui appelle `ReplicatedFirst:RemoveDefaultLoadingScreen()` et pose un fond de nuit plein écran jusqu'à `BootScreen.Show`.
- La station en direct derrière la carte n'est visible qu'après le chargement (caméra figée haute) ; pendant le chargement, c'est le décor dessiné.
- Le nom affiché vient du nom du joueur (« La station de {nom} ») : aucune marque, conforme à DEC-050, à confirmer par le créateur.

## 12. Retouches du 2026-12-10 (Play du Studio Director, décision du créateur)
1. Chargement : conseils de jeu seulement ; annonces et secrets dans la page « Nouveautés » (§8, §9).
2. Décor dessiné caché sous l'avertissement, effacé quand la station du joueur est en direct derrière (§3).
3. Titre de l'avertissement 40 > texte 24 ; carte « Bon retour ! » agrandie ; plafonds de texte à l'échelle de l'écran (§3, `BootConfig.TextSizes`, `UI/TextCaps`).
4. Invite au sol quand le solde ne suffit pas : « Acheter · 20 € » gardé (grisé) et sous-titre rouge d'encre « Il te manque 16 € » (`Strings.PadPrompt`, `RefonteHud.SetPrompt` champ `note`, rempli par `UI/Refonte` pour les boutons au sol et les emplacements). Le verbe et le prix montent dans le haut du cadre (36 px), la note prend le bas (22 px) : cadre inchangé (400 × 68), aucun chevauchement nouveau.
5. Tests : `BootSequence.spec` (conseils seuls au chargement, tailles de texte), `NewsPage.spec` (sections, B09 retirée avec les classements, textes, parité, invite « Il te manque »), ajoutée à `EXPECTED_SPECS`.

À vérifier en jeu (Studio Director, puis PS5) : `TextBounds` du titre de l'avertissement et de « Bon retour ! » à 1920 × 1080 ; aucune forme dessinée derrière la carte de retour ; page « Nouveautés » à la manette seule (ouverture depuis les Paramètres et depuis le bandeau, L1 / R1, Rond, sélection rendue).

## 13. 2e essai du créateur en partie neuve (2026-12-10, fenêtre Studio 1734 × 507 ; statut `généré`)
Constat : titre de l'avertissement grand, mais texte et surtout libellés « Réduire les flashs » / « Continuer » minuscules, plus petits qu'avant `TextCaps` (échelle de l'écran ≈ 0,62 : les plafonds multipliés par 0,62 tombaient à 16 px). Corrections :
1. `UI/TextCaps` : un plafond `UITextSizeConstraint` ne descend **jamais** sous sa valeur de base (facteur = max(1, échelle)) ; il grandit toujours sur la télé (× 1,5). Corrige aussi la carte « Bon retour ! » et les onglets et boutons de la page « Nouveautés » sur un petit écran (même régression).
2. `TextCaps.Floor(texte, px)` : plancher en pixels **écran** des textes en taille fixe (TextSize = max(base, plancher / échelle)) ; ne change rien à l'échelle 1 et au-delà.
3. Avertissement : planchers `BootConfig.TextFloors` (titre 26, texte 18, note 15, boutons 20 px écran) ; boutons : plafond 26 de référence (≥ texte 24) et plancher 20 (≥ texte 18), donc **libellé toujours ≥ texte**, à toutes les échelles ; boîtes élargies à 360. La carte est une liste (pastille, titre, texte, note, boutons, minuteur) dont la hauteur suit le contenu : un texte agrandi ne passe jamais sous les boutons. Coins de laiton hors de la liste.
4. Page « Nouveautés » : planchers sur le texte des fiches (18, la fiche grandit), l'introduction (18), la version (14) et le message de section vide (20).
5. Tests : `OneCue.spec` (facteur des plafonds, planchers, bouton ≥ texte de 0,47 à 2).

Mesures attendues dans Studio (fenêtre 1734 × 507) : texte ≈ 18 px, libellés ≈ 20-22 px, titre ≈ 26 px ; à 1920 × 1080 : texte 36, libellés ≈ 39, titre 60 (inchangé).

## 14. 3e essai du créateur (2026-12-10, fenêtre Studio 1734 × 507 ; statut `généré`)
Carte « Bon retour ! » du chargement (avant « Jouer ») : « Bon retour ! » et le nom de la station toujours minuscules. Cause : textes ajustés à leur boîte (TextScaled), la boîte de 52 px de référence ne faisait que 32 px à l'échelle 0,62. Correctif (`UI/BootScreen.buildReturn`, `UI/BootConfig.TextFloors`) : même règle de taille minimale que l'avertissement (§13) :
- planchers en pixels écran (MinTextSize) : « Bon retour ! » 26 et nom 26 (= titre de l'avertissement), étoiles et lignes 18 (= texte), bandeau « Nouveautés » 15 (= note) ;
- boîtes plus hautes pour les tenir : « Bon retour ! » 64, nom 74, étoiles 46, lignes 40 (référence) ; plaque 720 × 256 (au lieu de 226), centrée à 47,5 % de la hauteur, entre le titre remonté (bas à 211) et le bandeau « Nouveautés » (haut à 478) ;
- à 0,62 : « Bon retour ! » ≈ 40 px (au lieu de 32), nom ≈ 46 px (au lieu de 38) ; à 1080p rien ne change (les plafonds limitaient déjà le texte).
Testé (règles) par `tests/unit/OneCue.spec` ; à vérifier en jeu dans la fenêtre 1734 × 507 et à la télé.

## 15. Test PS5 du créateur en partie neuve (2026-12-10, 35 min ; statut `généré`)
Astuces « trop rapides pour être lues ». Cause : le temps de lecture d'une astuce (et `MinLoadingSeconds`) courait sous le voile de chargement plein écran (`MET_LoadingVeil`) ; le voile se lève quand la station est prête, donc juste avant `HandOff` : l'astuce restait environ 1 s visible, et une astuce « échue » sous le voile était remplacée dès le lever.
Correctif (`UI/BootScreen`, `UI/BootConfig.TipReadSeconds = 3`) :
- le temps de lecture d'une astuce ne compte que quand elle est vraiment à l'écran (phase Chargement ou Prêt ET voile levé) ; il repart de zéro au lever du voile ;
- plus de nouvelle astuce après `HandOff` (celle qu'on lit reste jusqu'au noir) ;
- `HandOff` attend que l'astuce à l'écran ait été visible 3 s (rien de plus si c'est déjà le cas ; au plus 3,5 s ; la Croix, Entrée, Espace ou un clic passent toujours). Le chargement lui-même n'est pas rallongé : l'attente ne commence qu'une fois tout prêt et ne dépasse jamais 3,5 s.

## 16. Chargement de 20 à 25 s avec astuces lisibles (demande du créateur, 2026-12-11 ; statut `généré`)
Le créateur veut un chargement de 20 à 25 s, utile pour tout charger, pendant lequel il lit **au moins 2 astuces**. Le Lead s'occupe du chargement (phases, progression, durée : `ArrivalLoader`, `ArrivalRules`, `CinematicController`, `Config/Streaming`) ; ui-ux s'occupe de l'écran.
- **Astuces** : 12 au plus (§9), chacune **6 à 7 s** à l'écran (`BootRules.TipSeconds` : 6 s + 1 s pour 80 caractères au-delà de 40, plafond 7 s). Ordre mélangé chaque session.
- **Fondu doux** (skill motion-design, papier calme) : sortie 0,35 s Sine In, entrée 0,5 s Sine Out avec une montée de 6 px (Quint Out). Le tampon ASTUCE ne clignote pas (il ne fond que si la famille change). Un jeton annule un fondu dépassé (appui rapide sur la Croix). « Réduire les mouvements » : fondus de 0,15 s, sans montée.
- **Au moins 2 astuces lues** : `HandOff` attend que `BootConfig.MinTipsRead` (2) astuces aient été montrées à l'écran, la dernière depuis `TipReadSeconds` (3 s) (`BootRules.TipsReadEnough`). Avec un chargement de 20 à 25 s, c'est déjà fait (3 astuces environ) : ce n'est qu'un filet pour un chargement court ; au plus 15 s ; la Croix, Entrée, Espace, un clic ou un toucher passent toujours (DEC-018 : jamais bloqué).
- **Le temps de lecture ne compte que sous un écran visible** (§15) : si le voile plein écran (`MET_LoadingVeil`, Lead) reste levé pendant les 20 à 25 s, les astuces ne sont pas vues. **Le voile doit se lever sur l'écran de chargement dès qu'il est construit** (ou montrer lui-même les astuces) : point à régler par le Lead.

### Progression du chargement : contrat proposé au Lead
| Attribut **local** du joueur (posé par le client, jamais lu par le serveur) | Type | Sens |
|---|---|---|
| `ArrivalProgress` (`BootConfig.ProgressAttribute`) | number 0..1 | avancement du chargement d'arrivée ; 1 = tout est chargé. Peut monter par paliers : la barre affichée rattrape en douceur (`BootRules.Step`), ne recule jamais. |
| `ArrivalStage` (`BootConfig.StageAttribute`), facultatif | string | une clé de `Strings.Boot.Stages` : `Connect`, `Profile`, `Valley`, `Station`, `Ready` (toute autre valeur est ignorée). |
Si le Lead déclare ces noms dans `ClientContract.PlayerAttributes` (`ArrivalProgress`, `ArrivalStage`), ce sont eux qui sont lus. La fin reste `BootScreen.HandOff` (barre à 100 %, inchangé).

**Repli tant que l'attribut n'existe pas** (`BootRules.Target`) : la barre suit les étapes réelles (§4), mais jamais plus vite qu'une courbe qui avance avec le temps (ease-out, 97 % au bout de `BootConfig.LoadSeconds` = 22 s, `BootRules.TimeCurve`) : elle ne file plus à 90 % pour s'arrêter ensuite. Valeur du Lead présente : elle prime (bornée à 0..1).

Vérifications : `stylua --check`, `rojo build` des deux projets ; spec `tests/unit/BootSequence.spec.luau` (temps de lecture 6 à 7 s, astuces lues, courbe et cible de la barre) écrite, **non lancée** ; rien vu en Play.
