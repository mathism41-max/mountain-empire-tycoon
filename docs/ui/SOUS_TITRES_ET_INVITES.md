# Sous-titres façon cinéma et invite au-dessus de l'objet (test PS5 du 2026-12-10)

Propriétaire : ui-ux · Relecteurs : lead-luau-developer (branchements, contextes d'entrée), qa-engineer (Play PS5) · Version 0.1 · 2026-12-10
Statut : **`généré`** : `stylua --check` (fichiers touchés) et `rojo build` des deux projets réussis ; tests purs écrits (`tests/unit/SubtitlesPrompts.spec.luau`), **non exécutés** (pas d'exécuteur Luau hors de Studio) ; **aucun Play**.

Demandes du créateur après son test PS5 :
1. « Je veux absolument que les sous-titres soient au milieu, en bas, comme au cinéma. »
2. « Ajouter le bouton au-dessus de l'objet, c'est une bonne idée… faut juste pas qu'ils se chevauchent. »

Cadre : DEC-018 (jamais bloqué sans savoir quoi faire), DEC-076 (Carnet d'Émile), DEC-050 (pas de marque), DEC-103 (monde vivant, sobre), skill `motion-design` (papier, sobriété), manette PS5 d'abord.

---

## 1. Sous-titres façon cinéma (`UI/SubtitleBar`, règles `UI/SubtitleRules`)

### 1.1 Ce qui change
- **Toutes les répliques** passent par l'emplacement « Voice » de la file unique `UI/Notices` (une à la fois) et s'affichent **en bas au centre** :
  - Marcel (`UI/MarcelLine`, `UI/PlanUnlockPage`) : déjà dans « Voice », seule la vue change (la carte de papier `MessageCard` est remplacée par la bande).
  - Répliques des missions (Marcel, Steve, Firmin, « Un client », « Une cliente » : `Open`, `Done`, rumeurs, indices de `UI/StoryHud.sayLine`) : passaient par la carte du **haut** (`Notices.Toast`) ; elles passent maintenant par `Notices.Voice`.
  - Trouvailles, « Chapitre N », « Fin du chapitre N » restent des messages du haut (ce ne sont pas des répliques).
- **Durée inchangée** : 2 s + longueur / 14 caractères par seconde, entre 5 et 10 s (`SubtitleRules.Duration`, même règle que `Notices.Voice` et `StoryHud`).

### 1.2 Maquette (télévision 1080p, référence 1280 × 720)
```
                                   (jeu)

                          ╭─────────────╮
                          │   Marcel    │   ← onglet de cuir, Kalam 20 (≥ 16 px écran), couleur fil, filet de laiton
 ╭────────────────────────┴─────────────┴────────────────────────╮
 │   Le vieux télésiège de Steve… Trente ans qu'il dort, mais    │ ← Builder Sans gras 23, crème
 │          ses pylônes tiennent encore debout.                   │   sur encre de nuit à 30 %
 ╰────────────────────────────────────────────────────────────────╯
          [ invite du bas ou barre d'objets, s'il y en a une ]       ← la bande se pose au-dessus
 ─────────────────────── marge 36 px (zone sûre TV) ───────────────
```
- **Nom** : `title` du message (« Marcel »), sinon « Nom : » en tête du texte (`SubtitleRules.Split` : 2 à 24 caractères, sans guillemets, chiffres ni ponctuation de fin). Le nom n'est jamais répété dans la ligne. Sans nom : bande seule.
- **Bande** : largeur estimée d'après le texte, entre 320 et `SubtitleRules.Width` (760 au plus ; bords gauche et droit de 250 px gardés libres pour le panneau des skieurs jusqu'à la taille Télévision) ; hauteur automatique, retour à la ligne, **jamais coupée**. Coins 10 px, filet de laiton 1 px (55 % transparent).
- **Lisibilité** : texte 23 px de référence (≈ 35 px à 1080p, au-dessus des 26 px de la règle télé ; 15 % sous l'ancienne carte, comme le créateur l'a demandé le 2026-12-10), crème `PaperLight` + léger contour noir ; fond `#140E09` à 30 % de transparence. Contraste **calculé** (non mesuré) sur la neige blanche : ≈ 7:1. `GuiService.PreferredTransparency` respecté (0 = bande opaque).
- **Planchers en pixels écran** (Play du 2026-12-10 à 1734 × 507, `docs/reports/img/play-soustitres-1-2026-12-10.jpg` : échelle ≈ 0,66, onglet « Marcel » en Kalam 18 ≈ 12 px, presque illisible) : `SubtitleRules.Sizes(échelle)` ; onglet du nom **20** de référence (30 px à 1080p), jamais sous **16 px écran** (au-dessus des 14 px demandés : Kalam paraît plus petite qu'une police droite) ; ligne **23** (inchangée), jamais sous **18 px écran** (plancher PC de `game-ui-design`). Comparaison avec le HUD à la même échelle : ligne ≥ texte courant du HUD (Body 22, ligne fine 18, étiquettes 18) à toute échelle ; à 0,66 la ligne (≈ 18,5 px) dépasse aussi les chiffres de la réputation (26 × 0,66 ≈ 17 px) ; à 1080p elle reste sous les chiffres du HUD (35 px contre 39), choix gardé : réduction de 15 % voulue par le créateur. Hauteur de l'onglet = nom + 10. Relu à chaque réplique et quand l'échelle change.
- **Place** : `ScreenInsets = CoreUISafeInsets` + marge 36 px ; la bande monte au-dessus de tout ce qui occupe le bas et la croise en largeur (`SubtitleBar.AddObstacle`, relu 5 fois par seconde pendant une réplique) : invite du bas (`RefonteHud.PromptGui`), barre d'objets (`EquipBar.Gui`), sac (`GadgetBag.Gui`), bouton de réparation (`RepairButton.Gui`), invite d'un vestige (`HeritagePrompt.Gui`). Jamais plus haut que 45 % de l'écran.
- **Mouvement** : entrée = fondu + montée de 10 px (Quint Out, 0,25 s) ; réplique suivante déjà à l'écran = le texte se fond sur place (0,12 s) ; sortie = fondu + descente de 6 px (Quad In, 0,15 s) ; changement de hauteur = glissement 0,15 s. « Réduire les mouvements » : fondu seul, 0,12 s, aucun déplacement.
- **Gardes inchangées** : une réplique demandée pendant une cinématique, une fenêtre ou un gel attend (`MarcelLine.SetGate`) ; pendant une réplique, les messages du haut et les petites notifications attendent (règle « une seule consigne », `OneCueRules`) ; pas de boules de neige pendant un dialogue (`Notices.StoryShowing`).
- Écran `MET_Subtitles` (DisplayOrder 8, comme l'ancienne `MET_MarcelLine`, qui n'existe plus).

## 2. Invite au-dessus de l'objet (`UI/WorldPrompt`, règles `UI/WorldPromptRules`)

### 2.1 Pourquoi pas `ProximityPrompt`
Le jeu n'a **aucun** `ProximityPrompt` : les invites sont maison (`UI/Refonte.chooseKind` choisit déjà **une** cible pour Carré / E ; `UI/HeritagePrompt` une autre pour les vestiges). Passer à `ProximityPrompt.Style = Custom` demanderait de créer des prompts côté serveur ou client sur chaque objet, de refaire le choix de la cible et les contextes d'entrée du Lead : réécriture inutile. `WorldPrompt` ne change **que la place** de l'invite ; cible, touches (`Config/InputActions`) et intentions envoyées ne bougent pas.

### 2.2 Règles
- **Une seule invite à l'écran** : chaque propriétaire propose la sienne (`WorldPrompt.Set(owner, spec)`), seule celle du propriétaire prioritaire est montrée. Ordre = ordre des contextes d'entrée (`Interact` 1 600 au-dessus de `Heritage` 1 500, tous deux sur Carré / E) : **l'invite montrée est toujours celle que la touche déclenche**. Effet de bord voulu : l'invite d'un vestige (en bas, à -176 px) ne s'affiche plus en même temps que l'invite de la refonte (chevauchement possible avant).
- Parmi les cibles d'un propriétaire, c'est lui qui choisit (la plus proche ou la plus prioritaire : guichet > plaque > emplacement > cloche/levier > sommet > bâtiment, inchangé).
- **Au-dessus de l'objet** si l'invite entière tient dans la zone sûre TV (5 % de chaque bord) sans toucher : le HUD fixe (`RefonteHud.Covers`), la bulle d'un client (`CounterPrompt`), les sous-titres, la barre d'objets, le sac, le bouton de réparation. **Sinon en bas de l'écran** (l'ancienne invite, inchangée) : objet hors champ, caméra trop proche, HUD dessus. Hystérésis 12 px + 0,3 s avant de changer de place (pas de clignotement) ; une nouvelle cible prend sa place tout de suite.
- Les **panneaux de prix des plaques** s'effacent derrière l'invite flottante (`PadGuide` lit `WorldPrompt.Covers`, comme pour le HUD) : l'invite redit le verbe et le prix.
- **Relecture QA du 2026-12-10 soir** (`docs/reports/qa-lots-soir-2026-12-10.md`) :
  - **S3-7** : `Enabled` n'est écrit que quand le souhait de `WorldPrompt` change (`WorldPromptRules.WriteEnabled`), plus à chaque tick. Une invite éteinte par un autre module (UiHider au début de « L'héritage » ou de l'arène) reste éteinte ; les propriétaires passent à leur invite du bas (cachée avec le HUD) ; quand UiHider la rend, la garde recoupe une invite périmée puis la place est recalculée (`ExternalChange`, comparé à la valeur : marche en signaux différés). `WorldPrompt.SetSuppressed(on)` : appelé par l'arène des coffres ; **proposé au Lead** dans `UiHider.Begin / End` (une invite proposée APRÈS le début d'une cinématique n'est vue par aucune garde).
  - **S3-8** : la bande des répliques est un obstacle testé de sa place actuelle **jusqu'à sa place la plus basse** (`SubtitleBar.Covers`, `SubtitleRules.SweptRect`) : une invite flottante qui touchait la bande posée en bas reste en bas tant que la réplique est là (fini le saut haut / bas toutes les 0,6 à 0,8 s).
  - **S3-9** : sans image de touche (`GetImageForKeyCode` vide), la touche est **dessinée** (carré, rond, croix, triangle en traits couleur fil ; `WorldPromptRules.PadFallback`), jamais un caractère « □ » qui dépend de la police ; autres touches : texte ASCII court (« L1 »).
- **Point d'ancrage** (`WorldPrompt.AnchorAbove`, `WorldPromptRules.AnchorY`) : centre de la boîte de l'objet, 0,8 stud au-dessus de son haut, borné entre pied + 3,5 et pied + 8 studs (jamais au toit d'un grand bâtiment). Guichet : comptoir + 5 studs (sous la bulle du client à + 10).

| Cible | Propriétaire | Point d'ancrage |
|---|---|---|
| Encaisser (guichet) | Interact | comptoir + 5 studs |
| Acheter (plaque au sol) | Interact | plaque + 3,5 studs |
| Construire ici (emplacement) | Interact | au-dessus du modèle de l'emplacement |
| Sonner la cloche / Tirer le levier | Interact | au-dessus de la cloche ou du levier (`SignatureUi.Offer.model`, ajouté) |
| Améliorer (bâtiment) | Interact | au-dessus du bâtiment (borné) |
| Sommet (descendre, longue-vue, soirée) | Interact | **aucun** (pas de position dans `SummitUi.Offer`) : invite du bas |
| Réparer / Dégager un vestige, vieux télésiège (info) | Heritage | au-dessus du vestige |
| Boulon du téléski (« Maintiens pour réparer ») | — | **inchangé** : grand bouton central de `RepairButton` (mini-jeu de maintien, piloté par `HeritageBoltController`) |

### 2.3 Maquette
```
            ╭──────────────────────────────╮
            │ (□)  Acheter         20 €    │   ← papier, bord de laiton 3 px ; verbe Kalam 28, prix Merriweather 26
            │      Il te manque 16 €       │   ← note (rouge d'encre), seulement si besoin
            ╰──────────────◆───────────────╯   ← pointe vers l'objet
                       [ plaque ]
```
- **Touche** selon `UserInputService.PreferredInput` (relu au changement) : manette = glyphe de Roblox `GetImageForKeyCode(ButtonX)` (Carré sur PS5) dans une pastille de cuir ; clavier = « E » couleur fil ; **tactile = aucune touche, l'invite est un bouton** (≥ 45 px réels au plus petit écran). Souris : clic sur l'invite. Invite d'information (vieux télésiège) : sans touche.
- Vestige : petit titre (nom du vestige, Kalam 18, encre douce) au-dessus du verbe ; confirmation avant de dégager = verbe « encore : confirmer » + note or foncé avec « Rond : annuler » ; bord rouge si refus, or foncé si confirmation (jamais la couleur seule : la note le dit).
- Taille constante à l'écran quelle que soit la distance, dessinée en pixels de référence 720 × `Components.worldScale` (Taille d'interface comprise) ; `AlwaysOnTop` ; `MaxDistance` 160 studs.
- **Mouvement** : nouvelle cible = l'invite « se pose » (échelle 0,6 -> 1, Back Out 0,22 s, depuis la pointe) ; même cible = mise à jour sur place ; la pastille de la touche respire doucement (1 -> 1,06, Sine, 0,9 s) tant que l'action est possible : **le seul élément ambiant**. Refus = petite secousse (Feedback « Refuse », sur l'invite flottante si elle est montrée). « Réduire les mouvements » : rien ne bouge.
- Coût : un seul `BillboardGui` (`MET_WorldPrompt`) et une `Attachment` sous `Terrain` ; boucle à 10 Hz seulement tant qu'une invite est proposée ; `GetBoundingBox` gardé 2 s par objet.

## 3. Veille (écrans équivalents, rien de copié)
- Sous-titres : conventions du cinéma et des services de vidéo (2 lignes, centrées en bas, fond sombre réglable) ; grands jeux console récents (nom du personnage au-dessus ou devant la ligne, taille et opacité du fond réglables, option de couleur par personnage).
- Invites : jeux d'aventure en monde ouvert sur console (une seule invite visible, accrochée à l'objet le plus proche ou visé, glyphe de la manette, pointe vers l'objet) ; style par défaut des `ProximityPrompt` de Roblox (touche + verbe + nom d'objet, maintien en anneau).

## 4. Propositions pour le créateur (classées)
1. **Paramètres › Interface › Sous-titres** : taille (Normale, Grande, Très grande), opacité du fond (0 à 100 %), nom du personnage (oui / non). Champ de sauvegarde à ajouter par le Lead (`SETTINGS_SPEC`).
2. **Couleur par personnage** sur l'onglet du nom (Marcel cuir, Steve rouge d'écharpe, Firmin vert sapin), toujours avec le nom écrit.
3. **Paramètres › Interface › Invites au-dessus des objets** (oui / non : `WorldPrompt.SetEnabled`).
4. Sommet : donner une position à chaque offre de `SummitUi` (panneau, longue-vue, salon) pour que ces invites flottent aussi.
5. Boulon du téléski : petite étiquette flottante « Maintiens R2 » au-dessus de la gare aval en plus du grand bouton (à voir avec le Lead).

## 5. À vérifier en Play (Studio Director, puis PS5 du créateur)
Captures attendues dans `docs/reports/` (nommer `play-soustitres-<n>.png`). Mesurer d'abord (`AbsolutePosition` / `AbsoluteSize`), puis capturer.

**Sous-titres**
1. Partie neuve, réplique M1 de Marcel : bande en bas au centre, onglet « Marcel » au-dessus, texte crème entier. *Capture 1* (télé 1080p). Mesure : `PlayerGui.MET_Subtitles.Root.Subtitle` centré (écart < 2 px), bas à ≥ 36 px de référence du bas de la zone sûre.
2. Pendant la réplique, debout près d'un guichet ou d'une plaque où l'invite passe **en bas** (caméra très proche) : la bande se pose au-dessus de l'invite, sans chevauchement (`Subtitle` bas < `Prompt` haut). *Capture 2.*
3. Barre d'objets visible (skis) + réplique : la bande au-dessus de la barre. *Capture 3.*
4. Mission avec répliques « Firmin : … » ou rumeur « Un client : « … » » : l'onglet dit « Firmin » / « Un client », la ligne ne répète pas le nom ; aucune réplique de mission dans la carte du haut. *Capture 4.*
5. Durée : une réplique de ~90 caractères reste ≈ 8,4 s (chronomètre) ; deux répliques de suite : la 2e remplace la 1re sans chevauchement.
6. Taille d'interface 200 % et taille Télévision : texte entier, bande jamais sur le panneau des skieurs. *Capture 5.*
7. « Réduire les mouvements » (Paramètres de Roblox) : fondu seul.
8. Cinématique : aucune réplique pendant ; celles demandées reprennent après.
8 bis. (2026-12-10 soir) Fenêtre Play basse (~1734 × 507) : `MET_Subtitles.Root.Subtitle.Name.Text.TextSize × MET_Subtitles.Root.UIScale.Scale` ≥ 16 et `Band.Line.TextSize × Scale` ≥ 18 ; « Marcel » lisible sur la capture. Télé 1080p : nom 30 px, ligne ≈ 35 px ; redimensionner la fenêtre pendant une réplique : tailles relues sans saut de place.

**Invite au-dessus de l'objet**
9. Plaque abordable à 5-10 m, face à elle : « (□) Acheter 20 € » au-dessus de la plaque, pointe vers elle, panneau de prix caché tant qu'ils se toucheraient ; aucune invite en bas. *Capture 6* (manette : glyphe Carré PlayStation).
10. Plaque trop chère : verbe et prix en encre douce, « Il te manque … € » en rouge dessous. *Capture 7.*
11. Guichet avec client : invite au-dessus du comptoir, **sous** la bulle du client, sans la toucher. *Capture 8.*
12. Vestige (vieille buvette / clôture) : titre + « Réparer : … » ou « Dégager (…) » au-dessus ; 1re pression sur la clôture = confirmation dans la même invite ; Rond annule. *Capture 9.*
13. Deux cibles à portée (plaque + vestige) : **une seule** invite, celle de la plaque (Carré achète) ; jamais deux invites. *Capture 10.*
14. Tourner la caméra jusqu'à ce que l'objet sorte de l'image ou passe sous la bande du haut : l'invite repasse en bas de l'écran (après 0,3 s), puis remonte quand l'objet revient, sans clignoter.
15. Changer d'appareil sans relancer (manette -> clavier -> tactile en Device Simulator) : glyphe -> « E » -> invite sans touche, touchable. *Capture 11* (téléphone).
16. Clic souris / toucher sur l'invite flottante : même effet que Carré / E.
17. Sommet (panneau « Descendre ») : invite en bas de l'écran comme avant.
18. Après la cinématique « L'héritage » : aucune invite périmée ne reste au-dessus d'un objet.

## 6. Fichiers
- Nouveaux : `src/client/UI/SubtitleBar.luau`, `SubtitleRules.luau`, `WorldPrompt.luau`, `WorldPromptRules.luau`, `tests/unit/SubtitlesPrompts.spec.luau`.
- Modifiés : `UI/MarcelLine` (vue « Voice » = `SubtitleBar`), `UI/StoryHud` (`sayLine` -> `Notices.Voice`), `UI/RefonteHud` (`Prompt.anchor`, `Prompt.id`, invite flottante, obstacle HUD), `UI/Refonte` (points d'ancrage, obstacles), `UI/HeritagePrompt` (invite flottante « Heritage », `Gui()`), `UI/PadGuide` (panneau caché derrière l'invite), `UI/CounterPrompt` (bulles = obstacles), `UI/SignatureUi` (`Offer.model`), `UI/EquipBar`, `UI/GadgetBag`, `UI/RepairButton` (`Gui()` en lecture seule).
- Aucun changement de contrôleur, de `Config/InputActions`, de contrat ni du serveur.
