# Prise en main Ultra : carrousel, messages à l'écran, bouton Vitesse ×2 (phase U1)

Propriétaire : ui-ux · Relecteurs : lead-luau-developer (branchements, API), qa-engineer (parcours « nouveau joueur ») · Version 0.1 · 2026-12-09
Statut : **§1 et §2 codés le 2026-12-09 ; §3 (tuile Vitesse ×2) codé au lot U1-UI-2 (voir §6) ; statut `généré` : `stylua --check` et `rojo build` réussis, aucun Play.** Décisions du Studio Director (réversibles) : « ligne bleue » = barre de pastilles ; stock du boost Vitesse gardé pour après les skis ; carrousel montré une fois aux joueurs qui ont déjà commencé. Écarts de la livraison : fenêtre 720 × 500 (au lieu de 470, pour loger la zone visuelle de 240 px) ; pas de titre par défaut sur les cartes de message (les textes portent déjà « Objectif réussi : », « Trouvaille de Steve ! ») ; réglage Haut / Bas des messages (`ui.notifications`) pas encore branché ; empreintes de la carte 4 sans éclat renforcé. Cadre : `docs/PLAN_ULTRA.md` phase U1, DEC-071 (point 3), DEC-018 (quelques pressions, jamais bloqué), D12 (cinématiques), mémoire du créateur « garder l'interface actuelle » : **on améliore l'existant, on ne remplace rien** (charte « Nuit de chalet », `RefonteKit`, `Notices`, `StepBar`, tuiles du HUD).
Sources relues : `STYLE_GUIDE.md` v0.2, `HUD.md` v0.2, `GAME_FEEL.md`, `REFONTE_UI.md` §3 à §10, code de `src/client/UI` et `src/client/Controllers`, `Config/InputActions.luau`.

---

## 0. Vocabulaire vérifié dans le code

Les cartes et les messages reprennent les mots que le joueur voit déjà à l'écran.

| Ce dont parlent les amis du créateur | Nom à l'écran (Strings) | Module | Remarque |
|---|---|---|---|
| « améliorer un bâtiment » | invite « [Carré] Améliorer », fenêtre d'amélioration (`Strings.Refonte.Upgrade`), « + beauté » | `UI/UpgradePanel`, `UI/Refonte` | Plaques d'apparence : « +4 beauté » (`UI/PadGuide`) |
| « la beauté » | « Beauté » (`Strings.Beauty.Title`), jauges des 3 lieux | `UI/StationBoardView` (onglet « Station » de Ma station) | |
| **« la ligne bleue »** | ligne d'amélioration à **pastilles** : ronds jusqu'à 10, **barre segmentée** + « 12 / 20 » au-delà | `UI/StepBar` dans `UI/UpgradePanel` et `UI/CrewView` | Segments vides en Givre transparent sur fond Nuit : **la barre vide paraît bleu pâle**, elle devient or en se remplissant. Seul élément **rempli** en bleu : la barre d'XP sous le niveau (`RefonteHud`, remplissage Glacier). Voir question 1. |
| « plus de visites » | « + skieurs », « + skieurs/min », « +6 skieurs ! » | `Strings.Refonte.Upgrade.Effects`, `Hud.Group` | Lignes Publicité, Transports, Partenariats (« Faire venir du monde ») |
| « la capacité » | « + capacité » (`Effects.LiftCapacity`) ; « Trop d'attente ! » (`Hud.Left`) | Téléski de Steve : Perches, Moteur, Câble | |
| « l'arbre de compétences » | « Savoir-faire de Steve », onglet « Arbre » de « Ma station » (croix haut / N), points « ❄ », « L'arbre s'ouvre au niveau 3 » | `UI/SkillTreeView`, `UI/StationMenu` | `EconomyProgression.Tree.OpenLevel = 3` |
| « le guide » | empreintes bleues de la Lueur, chevron, flèche au bord, **« prochain achat »** sous la planche « Réveil de la station » | `UI/PadGuide`, `UI/RefonteHud` (`SetNext`) | Marcel : « Suis les empreintes bleues ! » (`Story.Marcel.Hint.M3`) |
| « la vitesse » | tuile « Vitesse » (boost gratuit de 5 min, `SpeedEndsAt`), chocolat « Vitesse x2 » de la cabane | `UI/RefonteHud`, `UI/DailyGift` | À distinguer de la vitesse ×2 du début (§3) |

---

## 1. Carrousel de prise en main

### 1.1 Principe
- **4 cartes, ≈ 20 s au total**, juste après la cinématique d'arrivée du premier lancement. Roblox conseille d'enseigner seulement l'essentiel et d'éviter les longs tutoriels en début de partie : chaque carte = **une idée, une phrase**, le reste s'apprend en jouant (guide, Marcel, indices).
- **Passable à tout moment** (Rond) ; **revoyable** dans Paramètres › Interface › « Revoir la prise en main ».
- Forme : fenêtre `RefonteKit.Window` (même cadre bois, même enseigne, même sélection Lanterne que Ma station). Le jeu reste visible derrière, sous un voile Nuit profonde à 35 % : la caméra de fin de cinématique regarde déjà la 1re plaque.
- Taille de référence 1280 × 720 : fenêtre **720 × 470** centrée dans la zone sûre (marges 64 / 36). Zone visuelle 640 × 280 en haut, titre **34 px**, texte **26 px** (plancher de la charte : 18), aide de touche 20 px. Lisible à 2-3 m.
- Bas de la fenêtre : boutons « Précédent » (caché sur la carte 1), « Passer », « Suivant » (ou « C'est parti ! »), et 4 points d'avancement avec le texte « 2 / 4 » (jamais la couleur seule : point actuel Lanterne 14 px, autres Givre 10 px).

### 1.2 Les 4 cartes

Les textes comptent **15 mots au plus**. L'anglais sert à la future table de traduction (même clé). `{touche}` est remplacé par l'icône du bouton (manette), la lettre (clavier) ou « le bouton 👟 » (tactile), selon `InputController`.

| | Carte 1 | Carte 2 | Carte 3 | Carte 4 |
|---|---|---|---|---|
| **Titre FR / EN** | Plus beau, plus de monde / *Prettier means busier* | Remplis les pastilles / *Fill the pips* | L'arbre de Steve / *Steve's tree* | C'est parti ! / *Let's go!* |
| **Texte FR** | Améliore un bâtiment : il gagne en beauté, et ta station attire plus de skieurs. (14) | Chaque pastille = plus de skieurs et plus d'argent. Monte aussi la capacité ! (12) | Chaque niveau donne des ❄. Dépense-les dans l'arbre pour améliorer toute ta station. (13) | Suis les empreintes bleues jusqu'à la plaque. Pressé ? {touche} : vitesse ×2 ! (11) |
| **Texte EN** | *Upgrade a building: it gets prettier, and your resort draws more skiers.* | *Each pip means more skiers and more money. Raise capacity too!* | *Each level gives ❄. Spend them in the tree to improve your whole resort.* | *Follow the blue footprints to the plate. In a hurry? {key}: speed ×2!* |
| **Où (petite ligne, 20 px)** | [Carré] Améliorer, devant un bâtiment | Dans la fenêtre d'amélioration | Dès le niveau 3 · [croix haut] Ma station › Arbre | (le « prochain achat » réel : icône, nom, prix) |
| **Visuel** | Pictogramme de la buvette dans un cadre bois + jauge « Beauté » (la même que l'onglet Station) | Deux vraies lignes de la fenêtre d'amélioration (`StepBar`) : « Publicité · + skieurs » et « Câble · + capacité », une petite file de skieurs devant un pictogramme de téléski | Barre d'XP + badge « Niv. 3 », mini-sapin de 3 nœuds (forme de `SkillTreeView`), nom et effet lus dans `Strings.Tree.Skills.ACC_01` | Fenêtre réduite en **bandeau bas** : le vrai monde redevient visible, les vraies empreintes s'allument vers la 1re plaque |
| **Animation (boucle courte)** | Le bâtiment sort de la neige (même geste que l'achat d'une plaque), étincelles, « Niv. 2 » en or, la jauge monte de 40 à 70 avec « +30 beauté », deux skieurs arrivent. **3,5 s** | Les pastilles de Publicité se remplissent une à une ; la file grossit, bulle « Trop d'attente ! » (Lanterne + ⏳) ; les pastilles de Câble se remplissent, la file avance, pièces vers « +10,00 € ». **4,5 s** | La barre d'XP se remplit, « Niveau 3 ! +1 ❄ », le flocon vole vers le 1er nœud, qui s'allume en or ; la lumière court le long du trait ; « +2 % d'arrivées » apparaît. **4 s** | Les empreintes s'allument une à une jusqu'à la plaque (`PadGuide`, éclat renforcé 3 s), la lanterne de la plaque s'allume. Bouton « C'est parti ! » choisi d'office. **3 s** |
| **Entrée de la carte** | Glissement de 40 px dans le sens de la navigation + fondu, 0,2 s (Quad Out) | idem | idem | La fenêtre descend et rétrécit en bandeau bas (0,3 s), le voile s'efface |
| **Lecture visée** | 5 s | 5 s | 5 s | 4 s |

Règles des visuels :
- **Mini-scènes faites avec les vraies briques du jeu** (`Icons`, `StepBar`, jauge `Components.setGauge`, badge de niveau) : elles marchent dès le premier jour, sans image à importer, et suivent les changements du jeu (la carte 3 lit le nom et l'effet de la compétence dans `Strings` : la refonte de l'arbre en U2 ne la rendra pas fausse).
- **Option « capture en jeu »** (demandée dans le plan) : une photo du jeu en fond de la zone visuelle (640 × 280, assombrie à 40 %), la mini-scène par-dessus. 3 captures (cartes 1 à 3) faites par le Studio Director dans Studio, **importées par le créateur** (action manuelle : images à téléverser, identifiants à me transmettre). Sans identifiant, fond Nuit uni : rien ne casse.
- Chaque boucle joue **3 fois au plus**, puis l'état final reste affiché (pas d'animation infinie). Aucun son dans les mini-scènes ; aucune vibration.
- **Réduire les mouvements** (Roblox) : pas de glissement ni de rétrécissement, fondu 0,12 s ; mini-scènes affichées directement dans leur état final ; empreintes sans pulsation.

### 1.3 Navigation

| | Manette (PS5 d'abord) | Clavier-souris | Tactile |
|---|---|---|---|
| Suivant | **Croix** (bouton « Suivant » choisi d'office) ; R1 | Entrée, Espace, flèche droite ; clic sur « Suivant » | « Suivant » (≥ 48 px réels) ; balayer vers la gauche |
| Précédent | L1 ; croix gauche puis Croix | Flèche gauche ; clic | « Précédent » ; balayer vers la droite |
| Passer (fermer) | **Rond** | Retour arrière ; clic sur « Passer » | « Passer » |
| Fin | Croix sur « C'est parti ! » | Entrée / clic | « C'est parti ! » |

- Pas de passage automatique (chacun lit à son rythme). Après 4 s sans rien faire sur une carte, l'aide « [Croix] Suivant » rebondit une fois.
- Sons : `UiConfirm` à chaque carte, `UiBack` pour Précédent et Passer, `Reward` sur « C'est parti ! » ; vibration `UiConfirm` (petite, désactivable).
- **Nombre de pressions** : 4 Croix pour tout voir, 1 Rond pour passer (DEC-018).
- Après « Passer », un message d'une ligne (famille Info) : « Tu peux revoir ces conseils : Paramètres › Interface. »
- Le personnage, la caméra et la construction sont gelés pendant le carrousel (comme toute fenêtre de la refonte) ; Croix ne fait pas sauter (sélection `GuiService` active).

### 1.4 Où le brancher (flux actuel)

```
Cinématique « Opening » (21 s ; « OpeningShort » 10 s ; « désactivées » : fondu + bannière « Une lettre de Steve » 3 s)
  -> CinematicController.ArrivalDone
  -> 0,6 s de pause (la caméra se pose derrière l'avatar, regard vers la 1re plaque)
  -> CARROUSEL (si « Onboarding » n'est pas encore vu ; après la bannière dans le cas « désactivées »)
  -> carte 4 : empreintes renforcées vers la 1re plaque, puis Marcel M1 (« Te voilà, {player} ! Marche sur la plaque… »)
  -> 1re plaque achetée -> carte de retour (absence) puis cadeau du jour (règles actuelles inchangées)
```
- Nouveau module `UI/Onboarding` (ui-ux), monté par `UI/Refonte` : dans la boucle à 5 Hz de Refonte, `tryOnboarding()` passe **avant** `tryOfflineCard()` et `tryAutoDaily()`. Conditions : profil chargé (`DataState = Loaded`), `arrivalDone()`, aucune cinématique, aucune fenêtre, aucune carte de la file (`Notices.CardBusy()`), pas encore montré dans la session, « Onboarding » absent de l'attribut `CinematicsSeen` (`CinematicRules.DecodeSeen`).
- Pendant le carrousel : `OfflineCard`, cadeau du jour, cartes et messages de la file (`Notices.AddGate`) et répliques de Marcel (`MarcelLine.SetGate`, qui garde la réplique jusqu'à 120 s) attendent. Rien n'est perdu.
- « Déjà vu » enregistré à la fin **ou** au « Passer » ; une déconnexion en plein carrousel le remontre à la connexion suivante.
- Paramètres : nouvelle ligne d'action « Revoir la prise en main » (valeur « Regarder », comme « Revoir l'arrivée dans la vallée ») dans l'onglet **Interface** de `UI/SettingsScreen` ; l'écran se ferme puis le carrousel s'ouvre (sans renvoyer le « déjà vu »).

---

## 2. Nouveau style des messages à l'écran

### 2.1 Ce qui existe (bonne base, on la garde)
- **File unique** `UI/Notices` + règles pures `Utilities/NoticeRules` (testées) : au plus **une carte** (centre-haut) et **un message d'une ligne** à la fois, priorités, fusion des doublons, retours immédiats aux actions du joueur, attente pendant une cinématique ou une fenêtre.
- Vue actuelle du message (`RefonteHud`) : simple étiquette Nuit cerclée d'or, 26 px, largeur mesurée (`GetTextBoundsAsync`, 240 à 760 px), hauteur automatique (correctif du 2026-12-08 contre le texte coupé).

### 2.2 Ce qui reste à corriger (constaté dans le code)
1. **Textes encore hors de la file** (risque de chevauchement) : `UI/MarcelLine` (ligne du bas, minuteur à lui), `UI/HeritagePrompt` (résultat « Réparé / Dégagé » affiché dans sa propre invite, 3,5 s), `UI/CinematicOverlay.Banner` (coordonnée avec la file, mais style à part).
2. **Texte coupé dans `MarcelLine`** : même montage que l'ancien message du HUD (`AutomaticSize XY` + `TextWrapped` + `UISizeConstraint` 560 px) ; le texte est mesuré sur une ligne puis coupé. Les répliques longues (« Marcel : Pose un télésiège neuf (Triangle, onglet Pistes), puis achète ses sections… », ≈ 110 caractères) sont concernées. À vérifier en Play, correction du même type que celle du HUD.
3. **Durées incohérentes** : 2,5 s fixes (HUD), 4 s (histoire), 3 à 5 s à 28 caractères/s (Marcel, trop rapide pour un enfant qui lit sur la télé).
4. **Pas d'icône ni de famille** : un message d'histoire, un refus et un gain ont la même allure.

### 2.3 La carte de message (nouveau composant `UI/MessageCard`, ui-ux)
- **Forme** : panneau Nuit (transparence 0,1 × réglage de transparence de Roblox), coins arrondis 16 px, contour 2 px de la couleur de la famille ; à gauche, une **pastille ronde de 40 px avec l'icône** ; à droite, un **titre court** facultatif (Bold 22, couleur de la famille) et le **texte** (Bold 26, Neige).
- **Hauteur automatique** : largeur mesurée (280 à 760 px), hauteur calculée, **4 lignes au plus**. Un texte plus long est une faute d'écriture (test de longueur dans `Strings`, 140 caractères au plus pour un message).
- **Apparition** : descend de 12 px, fondu de 0 à 1 et échelle de 0,96 à 1 en 0,2 s (Quad Out) ; l'icône fait un petit pop de 8 %. **Sortie** : fondu et remontée de 8 px en 0,18 s ; le message suivant entre 0,1 s après la fin de la sortie (jamais deux en même temps). **Réduire les mouvements** : fondu seul, 0,12 s.
- **Durée selon la longueur** : `durée = 1,5 s + nombre de caractères / 18`, bornée entre **2,5 s et 7 s** (ex. « +6 skieurs ! » 2,5 s ; 80 caractères 5,9 s ; 113 caractères 7 s). Histoire : 4 s au moins ; refus : 3,5 s au moins (HUD.md).
- **Familles** (couleur + icône + mot, jamais la couleur seule) et **priorités** :

| Famille | Priorité (`Notices.Priority`) | Contour, titre | Icône | Exemples | Son |
|---|---|---|---|---|---|
| Réponse à une action | Action 100, immédiate (inchangé) | Sapin clair (succès) ou Signal + « Impossible : » (refus) | ✓ / ! | « Casiers construit ! », « Encore 12,40 € » | joué par l'appelant (inchangé) |
| **Histoire** | Story **40** | Or, titre « Histoire » ou nom du personnage | lanterne de Steve / carnet | trouvaille, chapitre, Marcel | `StoryMission` |
| **Objectif** | **Objective 35** (nouveau) | Glacier, titre « Objectif » | drapeau / étoile | mission réussie, nouvel objectif, prime de mission | `UiConfirm` |
| Progrès | Level 30, Star 25, Progress 20 (inchangés) | Or | étoile | « Niveau 4 ! +3 ❄ », étoile, palier | inchangé |
| **Argent** | **Money 15** (nouveau) | Sapin clair | pièce | « 1 000 € gagnés ! », prime | aucun (les pièces ont déjà le leur) |
| Info | Info 10 (inchangé, abandonné après attente) | Givre | flocon | « +6 skieurs ! », « Trop d'attente ! » | aucun |

  Ordre de passage : **histoire > objectif > argent**, comme demandé. Une réponse à une action passe toujours tout de suite (DEC-018) ; le message d'histoire repoussé reprend ensuite avec son temps restant (règle déjà dans `NoticeRules`). L'histoire n'est jamais abandonnée.
- **Doublons** : même clé = un seul message, compteur fusionné (« +18 skieurs ! » au lieu de trois « +6 »).
- **Place** : centre-haut, sous la planche et le prochain achat (inchangé) ; le message se place sous la carte visible (inchangé). Le réglage existant `ui.notifications` (Haut / Bas) devient actif : « Bas » = au-dessus de l'invite du bas, à la place de la ligne de Marcel (qui rejoint la file, voir ci-dessous).
- **Marcel rejoint la file** : 3e emplacement « Voix » (une réplique à la fois, priorité Histoire), même carte avec portrait-icône et titre « Marcel », en bas au centre au-dessus de l'invite. Plus aucun texte transitoire hors de `Notices`.
- **Lisible à 2-3 m** : texte 26 px (titre 22, plancher 20 sur la carte), contraste Neige sur Nuit 9,8:1, zone sûre TV 5 %, rien dans le coin haut gauche (menu Roblox).

### 2.4 Modules à modifier

| Module | Propriétaire | Changement |
|---|---|---|
| `src/client/UI/MessageCard.luau` (nouveau) | ui-ux | Composant carte : icône, titre, texte, mesure de la hauteur, entrée et sortie, réduire les mouvements |
| `src/client/UI/RefonteHud.luau` | ui-ux | La vue du message (`SetToastView`) utilise `MessageCard` au lieu de l'étiquette ; position Haut / Bas |
| `src/shared/Utilities/NoticeRules.luau` + `tests/unit/Notices.spec` | Lead | Champ `kind` (famille), priorités Objective 35 et Money 15, durée par défaut selon la longueur (`DurationFor(text, kind)`), emplacement « Voice » |
| `src/client/UI/Notices.luau` | Lead (en-tête du fichier ; relecture ui-ux) | Transmettre famille, titre et icône à la vue ; table `Priority` complétée ; emplacement « Voice » |
| `src/client/UI/MarcelLine.luau` | Lead (en-tête ; relecture ui-ux) | Passer par la file (« Voice ») et par `MessageCard` ; corrige au passage le texte coupé |
| `src/client/UI/StoryHud.luau` | ui-ux | Famille Histoire + titre (chapitre, trouvaille) sur ses 4 appels à `Notices.Toast` |
| `src/client/UI/HeritagePrompt.luau` | ui-ux | Résultat (« Réparé », « Dégagé ») envoyé à la file au lieu de son propre texte |
| `src/client/UI/CinematicOverlay.luau` | ui-ux (écrit par le Lead) | Bannière « Une lettre de Steve » au style `MessageCard` (famille Histoire) |
| `src/client/UI/V1Ui.luau`, `VillageUi.luau`, `SummitUi.luau`, `UpgradePanel.luau`, `CrewView.luau`, `DailyGift.luau`, `SkillTreeView.luau` | ui-ux | Préciser la famille quand ce n'est pas une réponse d'action (objectif, argent, progrès) ; rien à changer sinon |
| `src/client/Controllers/HudController.luau`, `SummitController.luau` | Lead | Même précision de famille sur leurs appels (`showToast`, découverte du sommet) |
| `src/client/UI/Strings.luau` | ui-ux | Titres des familles (« Histoire », « Objectif », « Argent »), textes du carrousel, de la tuile de vitesse |

### 2.5 Une seule consigne à la fois (2e essai du créateur en partie neuve, 2026-12-10 ; statut `généré`)
Constats : après l'achat de la cabane de location, le bandeau du prochain achat gardait « Cabane de location · 8 € » plusieurs secondes ; puis trois messages ensemble (bandeau « Affiche · 6 € », message « Trouvaille de Steve ! … », Marcel « Ça fait la queue ! Au comptoir ») qui se contredisaient ; le message « Niveau 2 ! » recouvrait le bandeau ; « Passer (Retour arrière) » restait en bas à droite pendant le jeu normal. Règles (pures : `UI/OneCueRules`, testées par `tests/unit/OneCue.spec`) :
1. **Bandeau à jour dès l'achat** (`UI/PadGuide`) : une plaque achetée (réponse `PadBuy` ok, ou sortie de l'attribut `PadsVisible`) n'est plus jamais une cible, ni un panneau de prix, ni le prochain achat, même si son modèle reste un instant (15 s au plus) ; le choix de la cible est relancé au tick suivant (0,1 s) au lieu d'attendre le recalcul des 0,5 s.
2. **Même consigne que Marcel** : quand la réplique à l'écran envoie au guichet (M5 à M8 ; `MarcelLine.Topic` = « Counter »), le bandeau dit « Encaisser » et les empreintes vont au guichet, même si une plaque est abordable, tant qu'un client y attend sans personne pour le servir. Sinon, règle d'avant (plaque abordable d'abord ; guichet après 10 s d'attente).
3. **Marcel puis message, jamais ensemble** (`UI/Notices`, deux passes par tick) : la réplique (« Voice ») et un message ordinaire (« Toast ») ne sont jamais à l'écran en même temps ; arrivés ensemble, Marcel passe d'abord, le message attend la fin de la réplique ; une réplique attend la fin d'un message ordinaire déjà à l'écran. Les retours immédiats (réponse à une action du joueur, DEC-018) restent sur-le-champ et ne bloquent rien. Les cartes du centre-haut ne changent pas.
4. **Le message ne couvre jamais les bandeaux du haut** (`UI/RefonteHud`) : il se place sous le plus bas des bandeaux visibles (planche, prochain achat, objectif), mesurés à l'écran, avec un écart de 18 px de référence (plus que sa chute d'entrée de 12 px) ; il se replace quand un bandeau apparaît, disparaît ou quand la bande du haut bouge.
5. **« Passer l'aide »** (`UI/Spotlight`, `Strings.Spotlight`) : le bouton dit ce qu'il passe (« Passer l'aide », clavier « Passer l'aide (Retour arrière) ») et n'est visible que pendant l'aide montrée (faisceau et bulle, ou écran grisé) ; réduite à la petite flèche (après 10 s), l'aide n'a plus de bouton.

À vérifier en jeu (Studio Director, puis PS5) : partie neuve, achat de la cabane : le bandeau passe à la plaque suivante en moins d'une demi-seconde ; file au guichet : Marcel « Au comptoir » et bandeau « Encaisser » ensemble, la trouvaille et « Niveau 2 ! » arrivent après la réplique, sous le bandeau ; aucun « Passer » à l'écran hors de l'aide.

Propositions au Lead (hors zone ui-ux) : `SpotlightController` désactive le contexte « Spotlight » (Rond maintenu, Retour arrière) dans la phase « Arrow » (aucun bouton visible) ; ajouter `OneCue.spec` à `EXPECTED_SPECS` de `tests/unit/RunAll` ; même règle « Passer + nom de ce qui est passé » pour le coup d'œil caméra et la cinématique (`CinematicController`, `Strings.Cinematic.Skip`).

### 2.6 3e essai du créateur (2026-12-10, fenêtre Studio 1734 × 507 ; statut `généré`)
Petits correctifs, aucune refonte ni changement de rythme. Règles pures : `UI/OneCueRules`, testées par `tests/unit/OneCue.spec`.
1. **Gains flottants sous les bandeaux** (`UI/Feedback`, `OneCueRules.FloatTop`) : « +5,00 € » (plaque d'argent) et « +1 XP » passaient derrière le bandeau d'objectif. Même règle que les messages (§2.5 point 4) : un gain dont la colonne croise un bandeau visible du haut (planche, prochain achat, objectif, fournis par `RefonteHud` via `Feedback.SetTopBands`) part sous le plus bas de ces bandeaux (+ 10 px) et descend ; s'il montait dans un bandeau, il descend. Un bandeau qui ne croise pas sa colonne ne change rien. Les gains posés dans le monde (panneaux au-dessus des objets) ne changent pas.
2. **Pas d'invite « Améliorer » pendant le Réveil** (`UI/Refonte.chooseKind`, `OneCueRules.UpgradePrompt`) : juste après « Relancer le téléski », l'invite du bas disait « E Améliorer » alors que la consigne était la cabane. Pendant la phase « Awakening », la consigne est toujours une plaque au sol : l'invite « Améliorer » (et Carré / E vers le panneau d'amélioration) ne s'affiche pas. Elle revient après le Réveil. Aucune consigne du Réveil ne demande une amélioration de bâtiment (vérifié : les objectifs du Réveil sont des plaques `EconomyProgression`).
3. **Accord après un compteur** (`Strings.Fill` → `Strings.Agree`) : « Série : 1 jours ». Quand la valeur d'un `{clé}` vaut 0 ou 1 (français : moins de 2 ; anglais : exactement 1), les mots du modèle qui la suivent passent au singulier s'ils sont dans la liste (`jours`, `skieurs`, `clients`, `pistes damées`, `coffres perdus`, `emplacements restent vides`…, et le verbe après « sur 100 » : « 1 client sur 100 achète »). Un mot hors liste arrête l'accord. Vaut pour les ~370 appels de `Strings.Fill`.
4. **Carte « Bon retour ! » du chargement** : voir `DEMARRAGE.md` §14.
5. **Carte hors ligne « Bon retour ! »** (`MET_OfflineCard`, `UI/OfflineCard`) : se ferme avec Entrée / Entrée du pavé, la Croix (même si la manette est prise après l'ouverture, rien n'étant alors sélectionné), Rond et Retour arrière (inchangés), clic et toucher. Jamais pendant une saisie de texte. Un seul « Super ! » par appui (`OneCueRules.ConfirmKey`).
6. **Petites notifications « comme sur un téléphone »** (demande du créateur : « skieurs par minute » prenait beaucoup de place ; `UI/PhoneNotice`, `Notices.SetPhoneView`, `OneCueRules.PhoneNotice / PhoneDuration / PhoneTop`) : les messages d'information non bloquants arrivent en petit en haut à droite, sans rien retirer.
   - Qui : tout message d'une ligne (`Notices.Toast`, `RefonteHud.Info`, `RefonteHud.Toast`) des familles Info, Argent, Progrès, Réussite. Restent dans la grande carte du centre-haut : refus (famille Error ou ton « error »), objectifs (la consigne) et histoire (trouvailles, chapitres, répliques). Marcel reste en bas. Les cartes (mission, trouvaille, chapitre) ne changent pas.
   - Forme : cartouche papier de 260 px de référence (390 px à 1080p), signet de la couleur de la famille, icône de la famille + texte 20 de référence (30 px à 1080p, plancher 18 px écran comme l'avertissement) qui passe à la ligne (rien n'est coupé).
   - Place : bord droit, marge TV de 64 px, sous la barre de Roblox (`CoreUISafeInsets`) ; si une plaque (argent, réputation, niveau) ou un bandeau (planche, prochain achat, objectif) croise la colonne, la pile passe dessous. À 1280 de référence, la colonne (956 à 1216) est libre au-dessus des boosts (220).
   - Temps : 3 s + 1 s par 40 caractères, 4 s au plus ; entrée par glissement du haut et petite mise à l'échelle (0,22 s), sortie en fondu (0,3 s) ; « Réduire les mouvements » : fondu de 0,12 s seulement.
   - Pile : deux au plus, la plus récente en haut ; file de 6 (abandon après `maxWait` de l'appelant) ; même clé = texte remplacé (« 2,4 skieurs/min » remplace « 2,1 skieurs/min »). Attend pendant une cinématique, une fenêtre (gardes « Toast ») et pendant une réplique de Marcel (Marcel prioritaire) ; une réponse immédiate à une action passe tout de suite (la plus ancienne s'efface). Rien à sélectionner à la manette.
   - Messages convertis (liste du code, 2026-12-10) : cadence « N skieurs/min », « +N skieurs ! » (groupes), « Trop d'attente ! », boost terminé, palier « X gagnés ! », quart de palier de beauté, « Le carnet de Steve est à toi ! », astuce du sprint, « Onboarding passé », coup de feu fini, cloche / levier (arbre v2), car et navettes, ski de nuit, « Game changer disponible », sommet (atouts, VIP), chocolat chaud prêt / en attente, lotissements du village, retours d'achat (`PurchaseJoy` : « … construit ! », paliers, styles), beauté (`BeautyUi`), réussites des vestiges (`HeritagePrompt`, hors refus), découverte du sommet, « Niveau N ! +P ❄ » et les réponses de réussite passées par `RefonteHud.Toast`. Le reste (refus, objectifs, histoire) garde la carte.

À vérifier en jeu (Studio Director, puis PS5) : achat d'une plaque au Réveil : « +5,00 € » et « +1 XP » sous le bandeau d'objectif ; plus d'« E Améliorer » au Réveil ; Cadeau du jour à 1 jour : « Série : 1 jour » ; carte hors ligne fermée à Entrée et à la Croix ; « N skieurs/min » en petite notification en haut à droite, jamais sur l'argent ni l'objectif, deux au plus ; fenêtre 1734 × 507 et télé 1080p.

Proposition au Lead (hors zone ui-ux) : le serveur garde sa marge de 4 studs au tapis du guichet ; l'invite « Encaisser » passe de 5 à 3 studs du centre du tapis (`MAT_RADIUS` de `UI/CounterPrompt` et `UI/PadGuide`, demande du Lead).

---

## 3. Bouton du HUD : Vitesse ×2 du début (DEC-071 point 3)

### 3.1 Emplacement
- **Colonne droite, 2e tuile des boosts** (`HudLayout.BoostY(2)`), à la place de la tuile « Vitesse » actuelle, tant que la vitesse ×2 du début est disponible. Aucune mise en page nouvelle, aucun risque de chevauchement (règles `HudLayout` déjà vérifiées jusqu'à 120 %), loin du joystick et du bouton de saut sur mobile.
- Le boost « Vitesse » de 5 min est caché pendant cette période ; **son stock est gardé** (rien n'est consommé ni perdu). Voir question 2.

### 3.2 Bouton
- **Manette : L1.** Libre en exploration (`Explore` lie Triangle, Carré, croix ×4, L3, R3) ; en construction et dans le plateau « Construire », L1 appartient aux contextes `Build` et `Tray` (prioritaires, Sink) : aucun conflit. Écartés : **L3** (le joueur pousse maintenant le stick à fond pour courir : clics involontaires), **Rond** (fermer une fenêtre), **R1** (gardé libre pour la suite).
- **Clavier : V** (« V comme vitesse », même place en AZERTY et QWERTY ; V n'est lié qu'en construction, au contexte `Build`).
- **Tactile** : toucher la tuile.
- **Conflit à traiter par le Lead** : les fenêtres de la refonte lisent aussi L1 (onglets de Ma station, carte précédente du carrousel). L'action doit être **ignorée quand le jeu est gelé** (fenêtre, menu, Paramètres : `BuildController.IsPaused()`), comme l'est déjà OpenSettings.
- À vérifier en Play : aucun outil (Tool) n'est donné au joueur, sinon la barre d'outils de Roblox utiliserait aussi L1 / R1 sur console.

### 3.3 États (couleur + icône + mot)

| État | Tuile 72 px | Étiquette dessous (120 × 26, 20 px) | Aide de touche |
|---|---|---|---|
| **Désactivée** | Pictogramme 👟 + petit badge « ×2 », fond Nuit, cadre bois | « Vitesse ×2 » en Givre | glyphe L1 / V au coin |
| **Activée** | Même pictogramme, **anneau Sapin clair 3 px**, petites traînées de vitesse dessinées (fixes) | « Activée » en Sapin clair | glyphe L1 / V au coin |
| Disparition (skis reçus) | Fondu et glissement vers la droite, 0,4 s | — | — |

- Le nom « Vitesse ×2 » s'affiche à côté de la tuile la première fois (2 s), comme les autres icônes (règle de `REFONTE_UI.md` §3).
- **Retour à la pression** : pop de 10 % de la tuile, son `UiConfirm` (activée) ou `UiBack` (désactivée), petite vibration (40 ms). La toute première activation affiche un message (famille Info) : « Vitesse ×2 activée. {touche} pour revenir à la normale. »
- Pendant un trajet en télésiège, la dameuse, la construction ou une cinématique, le choix reste mémorisé et reprend à pied : **aucun refus à afficher**.
- Aucun changement de champ de vision (confort) ; effet de neige aux pieds possible plus tard (Lead / Art), coupé par « Réduire les mouvements » et « Effets visuels : désactivés ».
- **Quand les skis arrivent** (premier outil de déplacement, chapitre 2) : la tuile disparaît, un message de la famille Progrès dit « Tes skis prennent le relais de la vitesse ×2 ! », puis la tuile « Vitesse » (boost) revient à sa place.
- Gratuit, sans argent, sans effet sur les revenus (D11).

### 3.4 Ce dont j'ai besoin du Lead (`SpeedController`, client)
- `SpeedController.IsAvailable(): boolean` : vrai tant que le premier outil de déplacement n'est pas débloqué (état décidé par le serveur, lu dans un attribut, par exemple `EarlySpeedAvailable`).
- `SpeedController.IsOn(): boolean` : état **confirmé par le serveur** (attribut, par exemple `EarlySpeedOn`) ; la tuile n'affiche jamais un état deviné.
- `SpeedController.Toggle()` : envoie l'intention ; ne fait rien si indisponible, si le jeu est gelé ou pendant une cinématique. Utilisée par la tuile (tactile, souris) ; la touche (L1 / V, nouvelle action `SpeedToggle` du contexte `Explore` dans `Config/InputActions`) l'appelle aussi.
- `SpeedController.Changed : Signal<(on: boolean, available: boolean)>` : la tuile se met à jour sans boucle.
- Côté serveur (Lead, avec l'économie pour les valeurs) : vitesse à pied et en course au stick, ×2 non cumulable avec le boost Vitesse (plafond), limite de fréquence, choix mémorisé dans la session (et, si le créateur le veut, sauvegardé).
- Contrat dans `src/shared/Types` **avant** que je code la tuile.

---

## 4. Ce que je coderai ensuite (après accord)

| # | Tâche (fichiers ui-ux) | Dépend de | Estimation |
|---|---|---|---|
| 1 | `Strings` : textes FR (et EN en regard) du carrousel, des familles de messages, de la tuile de vitesse | — | 1 h |
| 2 | `MessageCard` + vue du message de `RefonteHud` (familles, hauteur automatique, entrée et sortie, réduire les mouvements) | Lead : `kind` et durées dans `NoticeRules` / `Notices` | 3 h |
| 3 | `StoryHud`, `HeritagePrompt`, bannière de `CinematicOverlay`, familles dans les autres écrans | 2 | 2 h |
| 4 | `Onboarding` : fenêtre, navigation, 4 mini-scènes, branchement dans `Refonte`, ligne « Revoir la prise en main » de `SettingsScreen` | Lead : « Onboarding » dans `Cinematics.SeenIds` et une fonction pour envoyer le « déjà vu » | 6 h |
| 5 | Tuile Vitesse ×2 dans `RefonteHud` (états, disparition, premier message) | Lead : `SpeedController` et son contrat | 2 h |
| 6 | Vérifications `stylua --check` et `rojo build`, liste de contrôle Play pour le QA (parcours nouveau joueur, Réduire les mouvements, taille Télévision 120 %, clavier, tactile) | 1 à 5 | 1 h |
| | **Total ui-ux** | | **≈ 15 h** |

Travail du Lead estimé à ≈ 6 h : `NoticeRules` / `Notices` / tests (2 h), `MarcelLine` dans la file (0,5 h), `SpeedController` + serveur + `InputActions` + contrat (3 h), « déjà vu » du carrousel et ligne des Paramètres (0,5 h).

### Ajouts proposés après la veille (classés, rien de copié)
Constats généraux : la documentation Roblox sur la prise en main recommande d'enseigner l'essentiel, d'amener vite au plaisir et de préférer des tutoriels **contextuels** et des **indices réservés aux joueurs qui bloquent** à un long tutoriel au départ. Les grands jeux de gestion gardent aussi un historique des messages.
1. **Rappel contextuel** : la 1re ouverture de la fenêtre d'amélioration montre en une ligne le message de la carte 2 ; l'ouverture de l'arbre (niveau 3) celui de la carte 3. (1 h)
2. **Historique des 20 derniers messages** dans le Journal (pour relire une réplique de Marcel manquée). (2 h, Lead pour la mémoire de la file)
3. Entrée « Revoir la prise en main » aussi dans l'aide du Journal. (0,5 h)

Sources : [Roblox, Onboarding](https://create.roblox.com/docs/production/game-design/onboarding) ; [Roblox, Onboarding techniques](https://create.roblox.com/docs/production/game-design/onboarding-techniques).

---

## 5. Questions pour le créateur
1. **« La ligne bleue »** : je l'ai comprise comme la **barre de pastilles** de la fenêtre d'amélioration (bleu pâle quand elle est vide). Si tes amis parlaient de la **barre d'XP** sous le niveau (la seule remplie en bleu), la carte 2 change. *Recommandation : la barre de pastilles, puisque leur phrase parle de visites, d'argent et de capacité.*
2. **Boost « Vitesse » de 5 min** (cadeau du jour 4, chocolat de la cabane) pendant que la vitesse ×2 est gratuite : *recommandation : on garde le stock de côté et il resservira après les skis (vitesse à skis), rien n'est perdu.*
3. **Joueurs qui ont déjà commencé** (tes amis) : *recommandation : leur montrer le carrousel une fois à leur prochaine connexion, après l'arrivée ; il se passe d'une pression.*

---

## 6. Lot U1-UI-2 (2026-12-09, statut `généré`)

### 6.1 Tuile Vitesse ×2 (§3)
- Codée dans `UI/RefonteHud` (case du boost « Vitesse », `BoostY(2)`), règles pures dans `UI/SpeedTileRules`, porte dans `UI/Refonte.CanToggleSpeed`.
- **Touche** : celle de `Config/InputActions` (action `SpeedToggle`), relue par la tuile, le carrousel (carte 4) et le message de 1re activation. Aujourd'hui **L1 / G** (entrée du Lead) ; la spec proposait **V** (« V comme vitesse ») : changement d'une ligne proposé au Lead, l'interface suit seule.
- **Conflit L1** : la touche et la tuile ne font rien pendant une cinématique, une fenêtre de la refonte (dont le carrousel, qui lit L1 = précédent, même en bandeau), les Paramètres, un gel, la construction ou la dameuse. Porte relue à chaque appui (pas le cache à 5 Hz). Branchée par `SpeedController.SetInputGate` (petit ajout dans le fichier du Lead, à relire). Menu admin (« Mission » sur L1, contexte Admin prioritaire et Sink) : bloqué par l'Input Action System lui-même, à vérifier en Play.
- Écarts : 1re activation = une fois **par session** (pas de champ sauvegardé) ; pop 5 % ×2 de `UiConfirm` au lieu de 10 % ; vibration 30 ms (profil `UiConfirm`).

### 6.2 Astuce de course
`Strings.Refonte.Hud.SprintTip` par appareil (manette : stick gauche à fond ; clavier : « Garde Z enfoncée… », touche d'avance lue dans la disposition du joueur ; tactile : joystick jusqu'au bord) + anglais en regard. `SprintKey` retiré.

### 6.3 Icônes affichées par une étoile (DEC-073 point 7)
Aucune icône du jeu n'a encore d'image (`Icons` : `image = ""` partout) : tout est un emoji de la police Roblox, et **toute clé absente tombe sur l'étoile**. Clés absentes trouvées (corrigées avec des glyphes déjà utilisés dans `Icons`) :

| Où l'étoile apparaissait | Clé | Repli posé |
|---|---|---|
| Plateau « Construire », onglet Décor, et plaques d'apparence (attribut Icon = genre) | `Tree`, `FirLarge`, `FirSnow`, `Parasol`, `SkiRack`, `BollardLight`, `Snowman`, `Woodpile`, `WelcomeArch` | 🌲 🌲 🎄 ⛱ 🎿 💡 ❄ 🔥 🚪 |
| Plaques d'embauche `HireTickets`, `SecondCounter` (attribut Icon = poste « Tickets ») | `Tickets` | `PadGuide` montre désormais 🙋 (embauche) ; 🎫 en secours |
| Plaques de l'école niv. 2 (`SchoolL2_1/2`), plaques V1 de l'école (`V1Look`), pupitre de la famille School | `School` | ⛷ |
| Pupitre de l'emplacement du grand chalet (famille Summit) | `Summit` | 🏡 |

Garde-fous : `Icons.Has`, avertissement en Studio pour toute clé inconnue (une ligne par clé), test `tests/unit/U1Ui2.spec.luau` qui parcourt la configuration (genres, plaques, apparences, emplacements, V1, village, effets).

Restent des **étoiles voulues** : maîtrise de l'arbre (stade SB), famille « Progrès » des messages, effet « Opens » d'une amélioration, place vide du guidage avant le 1er calcul.

### 6.4 Icônes à créer par l'Art (images 512 × 512, sans texte, lisibles à 36 px)
Priorité 1 (HUD, vues tout le temps, 72 px à l'écran) : `Gift`, `Journal`, `Station`, `Settings`, `Build`, `Party`, `Speed` (chaussure, sert aussi à la tuile ×2), `Coin` (aujourd'hui dessinée en cadres), `Skier`, `Flake`, `Lock`, `Star`, `Notebook`, `Lantern`.
Priorité 2 (approximations de ce lot, 30 à 68 px : cartes du plateau, panneaux des plaques, guidage) : `Snowman`, `Woodpile`, `WelcomeArch`, `SkiRack`, `BollardLight`, `Parasol`, `FirSnow`, `FirLarge`, `Tree`, `School`, `Hire`, `Tickets`.
Priorité 3 : le reste des clés de `UI/Icons` (genres, village, branches de l'arbre, qualités). Renseigner `image = "rbxassetid://…"` suffit : aucun écran à modifier.

### 6.5 Ajout U0-B (mission 7.2, dameuse)
- Ligne d'objectif du haut (celle du grand chalet, le sommet passe devant) pendant la mission 7.2 ouverte, hors conduite : « Pistes damées 1 / 3 » + « Prochaine sortie : la piste bleue » (ou « Toutes tes pistes sont damées ! »), barre de remplissage, icône dameuse. `RefonteHud.SetStoryGoal`, règles pures `UI/GroomGoalRules`.
- Bouton devant le garage : « Damer la piste bleue » ; écran de conduite : « Dameuse · piste bleue » (couleur dite en mot : jamais la couleur seule).
- `Strings.Refonte.Build.DemolishWait` ajoutée (le repli local de `GuidedBuildController` peut être retiré par le Lead).
