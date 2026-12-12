# Nouveau début : tour de la place, flèche sur l'objet, dialogues, interface bouton par bouton

Propriétaire : lead-luau-developer (chantier du 2026-12-11, accord du Studio Director pour `src/client/UI/` ; relecture ui-ux).
Statut : **généré** (code écrit ; `stylua --check`, `rojo build` des deux projets et `check_top_locals` passés ; spec `tests/unit/NewStartUi.spec` écrite, **non lancée** ; **non joué**).
Sources : DEC-137 (points 1, 3, 7), DEC-141, DEC-145, DEC-156 point 5, DEC-157, DEC-158, plan précis `docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md` §2.3, §4, §6, textes `docs/narrative/NOUVEAU_DEBUT_TEXTES.md` §2, planche 225.

Tout passe derrière `Features.NewStart` (allumé ; en Studio, `MET_Debug:Invoke("NewStart", false)` remet l'ancien début pour la session). Drapeau éteint : rien ne change.

## 1. Le tour de la place, à sens unique

Ce qui existait (lots 1, 2 et 4) : l'axe, l'arche, le café à gauche, le guichet, la gare aval, la buvette à droite, la navette ; aucun petit décor à plaques (`EconomyProgression.DisabledPads`, 10 décors coupés) ; avant le téléski, seules les plaques OpenSlope, Welcome1 et CafeCrepes existent (`EconomyNewStart.BeforeLift`).

Ajouté : les **empreintes bleues** suivent le tour au lieu d'aller tout droit.
- Tour (`Config/NewStart.PlayerLoop`, mètres) : plaque skieurs (5,9 ; −79) → devant le café (40 ; −60) → passage location / guichet (28 ; −44) puis (28 ; −33) → tapis du guichet (20 ; −33) → gare aval (20 ; −21) → buvette (1 ; −60) → retour. ≈ 153 m, ≈ 19 s à 8 m/s.
- Règle (`Utilities/PlazaLoopRules.Route`) : joueur et cible projetés sur le tour. L'un des deux à plus de 14 m du tour (apparition, quai, pistes, village) : ligne droite, comme avant. Sinon on vise le **prochain point de passage** dans le sens du tour ; la cible elle-même si elle est avant lui. Point atteint à 3,5 m : on vise le suivant.
- **Une seule exception au sens unique** : à rebours si ce chemin fait au plus la moitié du chemin dans le sens du tour (`backwardShare = 0,5`). Cas réel : guichet → café, 36 m à rebours contre 123 m. Mettre `0` donne le sens unique strict (voir les questions).
- Les pas ne montrent toujours que **la prochaine étape utile** (une seule cible, choisie par `PadGuide.chooseTarget`, inchangé).
- Branché dans `UI/PadGuide.drawFootprints` (repère de la vallée : attribut `OriginCFrame`).

## 2. Café réparé dans les 2-3 premières minutes

Déjà livré (lot 4, commit 17c7d259 ; DEC-143, DEC-145) : ordre `OpenSlope, Welcome1, CafeCrepes` puis le téléski ; café achetable station fermée ; prix et primes inchangés. Specs existantes : `NewStart.spec` (ordre, café avant le téléski, réparation du téléski proposée après le café).
`py -I -X utf8 tools/validation/economy_onboarding_sim.py` (2026-12-11) : **café à 0:57** (joueur moyen), 0:56 (rapide), 1:05 (flâneur) ; « TOUS LES CONTRÔLES PASSENT (45) ». Aucun prix changé.

## 3. Plaque = poser, puis flèche (planche 225)

Règle du créateur (2026-12-11) : la flèche verte **est posée sur un objet déjà posé** et ouvre **la fiche d'amélioration de cet objet**, rien d'autre ; elle ne guide pas. Ce sont les **pas bleus** qui guident vers les prochains achats.

Déjà livré (lot 3, `docs/ui/NOUVEAU_DEBUT_FLECHE.md`) : flèche Normale / Qui pulse (une seule, avec contour `Highlight`, un seul dans le monde) / Grise ; pastille 1 à 9+ ; « Réduire les mouvements » : rien ne pulse, contour fixe.
Ajouté : **cliquer ou toucher l'objet entouré** ouvre aussi sa fiche (`UI/UpgradeArrows`, rayon depuis la caméra, objet du contour seulement ; un glissé de plus de 12 px fait tourner la caméra, ce n'est pas un clic ; rien si l'interface est bloquée). Manette : Carré devant l'objet, inchangé.

## 4. Dialogues en bas de l'écran

Déjà livré : bande de sous-titres `UI/SubtitleBar` (bas au centre, zone sûre `CoreUISafeInsets`, texte jamais sous 18 px écran, 4 à 7 s selon la longueur, une réplique à la fois, aucune touche, rien ne bloque ; « Réduire les mouvements » : fondu seul, 0,12 s).
Ajouté : les répliques **N1 à N10** du nouveau début (`Strings.Story.Marcel.Hint`, anglais dans `HintEnglish`), choisies par `MarcelRules.NextNewStart` :

| Réplique | Quand |
|---|---|
| N1 | à l'arrivée (remplace M1) |
| N4 | 1er client au guichet (remplace M6 ; envoie au guichet comme M6) |
| N2 | la plaque skieurs (Welcome1), vue pendant la session, a disparu (achetée) |
| N5 | la réparation du téléski est proposée (`HeritageBoltPending`) |
| N3 | la plaque du café est là et payable |
| N6 | l'accueil finit pendant la session (fin de « L'héritage », téléski accordé) |
| N8 | la flèche verte de l'arche est à l'écran (après N6) |
| N7 | la plaque de la buvette est payable (après N8) |
| N9 / N10 | 10 s sans achat : plaque payable / rien de payable (une par achat) |

Répliques d'événement : 6 s au moins après la précédente (elles accompagnent un geste) ; les autres gardent 20 s. Chacune une fois par session. Toutes passent par la file unique des nouveautés (`Marcel:<id>`, jamais retardées d'une minute).

## 5. L'interface apparaît bouton par bouton

Règles (`UI/HudRevealRules`, appliquées par `UI/Refonte` et `RefonteHud.SetRevealed`) :
- **Toujours là** : l'argent (et ses skieurs), **Paramètres**.
- **Nouveau joueur** : au début, rien d'autre. Après l'accueil (« L'héritage » vue, ou `WelcomeOver`) : **Quêtes**, puis **Carte** (avec la plaque de réputation), à son tour ; **Améliorations** attend l'embauche de Léa (DEC-164, §5 bis), repli 480 s après la fin de l'accueil si Léa n'est toujours pas là (`HudRevealRules.StationFallbackSeconds`, par la file comme avant). Tour donné par la file unique des nouveautés (`Reveal:<clé>` : une nouveauté par minute, 60 s de calme après la cinématique ; Quêtes passe avant le carrousel, DEC-158 « vers 3:00 la 1re quête »). **Construire** apparaît au carnet (phase FreeBuild), jamais verrouillé avant. **Boutique** : après le 1er cadeau (DEC-156, inchangé). Niveau : `LevelVisible` (inchangé).
- Animation d'apparition : rebond depuis 60 % (Back Out, 0,35 s) et son d'ouverture ; « Réduire les mouvements » : apparition directe, son seul.
- Rien ne reste caché : un bouton voulu apparaît sans animation après 180 s si la file ne lui a pas donné son tour.
- **Joueur qui revient** (accueil déjà fini au chargement, « L'héritage » déjà vue, ou carnet reçu) et drapeau éteint : **toute l'interface tout de suite**, sans animation, Construire verrouillé comme avant.
- Décision prise au chargement du profil (`DataState = "Loaded"`) ; avant, les boutons gérés sont cachés (sous l'écran de chargement).

## 5 bis. Le menu Améliorations à l'embauche de Léa (DEC-164, ui-ux, 2026-12-12)

Demande du créateur : « lorsqu'on la débloque [Léa], il faut nous montrer le menu Amélioration ». Léa (7 000 €) arrive vers 5:55, juste après la 1re étoile, avant la buvette.
Règles (`UI/LeaUpgradeRules`, branchées dans `UI/Refonte.tickLeaUpgrade` ; spec `tests/unit/LeaUpgrade.spec`) :
- **Déclencheur** : l'attribut `Crew` passe à « Tickets=1 » **pendant la session** (nouveau début allumé). La base est lue quand l'interface est décidée (1,5 s après le chargement) : Léa déjà embauchée au chargement = rien.
- **Tout de suite** : le bouton Améliorations apparaît avec son rebond (« Réduire les mouvements » : son seul), **avant la file des nouveautés**, une fois. Puis son guide : écran grisé sur le bouton, sa touche (croix haut / N), « **Léa tient le guichet. Améliore ta station ici !** » (`Strings.Spotlight.HintTileStationLea`, anglais dans `English`).
- **Pas de conflit** : jamais pendant une cinématique, un autre guide du projecteur (y compris celui de la plaque de Léa, rangé au tour suivant), un déblocage ou un coffre à l'écran, ni une fenêtre ouverte : on attend la fin. Le guide lui-même passe par `SpotlightController` (notion `HintTileStation` : 3 s, file des nouveautés non rythmée, « Compris » d'un appui).
- **Une seule fois par profil** : c'est la notion `HintTileStation` (bit du champ `guides`, `GuideSeenRules`). Comme Améliorations n'apparaît plus avant Léa, il n'y a qu'**un** écran grisé de présentation sur ce bouton. Guide déjà vu : le bouton apparaît, sans guide.
- **Appui** (Croix sur le bouton éclairé, N, croix haut, clic, toucher) : Ma station s'ouvre sur l'onglet **Équipe** (Léa et ses qualités à améliorer), dans les 90 s après le guide, une fois ; l'Arbre garde la priorité si la 1re compétence est à prendre (guide `HintSkill`).
- **Embauche depuis une fenêtre** (onglet Équipe) : le joueur connaît déjà le menu : le bouton apparaît à la fermeture, sans guide.
- **Joueur qui revient** (tous ses boutons déjà là) et qui embauche Léa pendant cette session : guide seulement, s'il ne l'a jamais vu.

Paramètres à la manette : **croix bas** (exploration), P au clavier, engrenage en tactile. **Options / Start est réservé par Roblox** (il ouvre le menu Roblox, constaté le 2026-12-06, `Config/InputActions`) : on ne peut pas s'en servir.
Les raccourcis (R3 pour la carte, Triangle pour Construire) restent actifs avant l'apparition de leur bouton.

## 6. À vérifier en Play (Studio Director)

1. Profil neuf : `MET_Debug:Invoke("TrialProfile", true)`, puis Play. Au début : argent, skieurs et Paramètres seulement (colonne de gauche vide, pas de réputation).
2. Pas bleus : arche → guichet en passant devant le café ; guichet → café : à rebours (court) ; gare aval → buvette ; buvette → café par l'arche.
3. Répliques N1, N2 (achat de la plaque skieurs), N4, N3, N5, N6, N8 dans l'ordre du jeu, en bas, sans bouton.
4. Après « L'héritage » et la minute de calme : Quêtes, puis Carte + réputation, une par minute, avec le rebond ; Améliorations seulement à l'embauche de Léa (point 7). « Réduire les mouvements » : sans rebond.
5. Clic ou toucher sur l'arche entourée : la fiche de l'arche s'ouvre.
6. Ancien profil (`TrialProfile false`, Play) : toute l'interface tout de suite.
7. DEC-164 : profil neuf, `MET_Debug:Invoke("PadsUntil", "Welcome8")` (ou jouer jusque-là), puis acheter **à pied** la plaque « Embaucher Léa » : Quêtes et Carte sont là, pas Améliorations ; à l'achat, Améliorations rebondit tout de suite, puis 3 s après l'écran grisé « Léa tient le guichet. Améliore ta station ici ! » ; Croix : Ma station s'ouvre sur l'onglet Équipe. Rejouer (Stop, Play) : rien. `PadsUntil "HireTickets"` marche aussi (Léa achetée par la commande pendant la session).
