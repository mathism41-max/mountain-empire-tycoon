# Sensation de jeu — retours visuel, sonore et vibration (DEC-020)

Propriétaire : ui-ux · Relecteurs : lead-luau-developer (intégration), qa-engineer (critère 19) · Version 0.1 · 2026-12-06
Cadre : `docs/Decisions.md` DEC-020, GDD §4 « Sensation de jeu » et critère d'acceptation 19. Code : `src/client/UI/Feedback.luau`, sons : `src/client/UI/FeedbackSounds.luau`.
Statut : **généré** (`stylua --check` et `rojo build` OK). Rien n'est branché ni vérifié en jeu.

## 1. Principe
Une seule ligne par événement dans les contrôleurs : `Feedback.Play(nom, contexte?)`. Le module joue en même temps :
- **Visuel** : « pop » d'échelle de l'élément d'interface concerné (ou petite secousse pour un refus), texte flottant court (montant, « Offert », « Niv. 2 ») et gerbe de particules de neige ou d'or à l'endroit de l'objet.
- **Son** : un son court (≤ 2 s), non positionnel, dans le groupe Effets ou Interface.
- **Vibration** : une ou plusieurs impulsions de la manette, seulement si la manette est l'entrée active.

Le module **affiche seulement** : il n'envoie rien au serveur et ne touche jamais l'argent. Couper un retour (réglage) ne change rien au jeu (critère 19).

Contexte possible : `gui` (élément qui saute ou se secoue, ancre du texte), `worldPosition` (point du monde), `text` (déjà mis en forme par l'appelant avec `Format.Money`), `strength` (0 à 1).

## 2. Table des événements du prototype
Intensité de vibration : 0 à 1 avant le réglage du joueur (plancher appliqué 0,12, voir §5). « Large » = moteur grave (grondement), « Small » = moteur aigu (tic). Durées en millisecondes ; « puis » = pause entre deux impulsions.

| Événement (`nom`) | Quand | Visuel | Son (clé) | Vibration (moteur, intensité, durée) | Anti-répétition |
|---|---|---|---|---|---|
| Étape de pose (`PlacePoint`) | Fanion de départ ou d'arrivée posé, gare du bas posée, tracé calculé | Gerbe de 6 flocons au point ; pop 6 % | Tic de neige (`Tick`), vol. 0,5, ± 5 % de hauteur | Small 0,20 · 40 ms | 0,05 s |
| Pose offerte (`Place`) | Décoration offerte acceptée par le serveur | Gerbe de 14 flocons ; texte or « Offert » | Toc feutré (`Place`), 0,7 | Large 0,35 · 80 ms | 0,1 s |
| Achat (`Purchase`) | Piste, téléski, bâtiment ou décoration payants acceptés | Gerbe de 18 flocons ; texte blanc « -71,60 € » ; pop 12 % | Toc + petite caisse (`Purchase`), 0,8 | Large 0,45 · 90 ms, puis 50 ms, Small 0,30 · 50 ms | 0,1 s |
| Refus (`Refuse`) | Tout message de refus (aperçu local ou serveur) | Petite secousse (± 3°, 0,2 s) du message ; jamais de flash rouge plein écran | Deux notes graves douces (`Refuse`), 0,55 | Small 0,30 · 50 ms, puis 60 ms, Small 0,30 · 50 ms | 0,4 s |
| Démolition remboursée (`Remove`) | Démolition acceptée | Gerbe de 12 grains de poudreuse gris-bleu ; texte vert « +16,50 € » | Souffle + pièces (`Remove`), 0,7 | Large 0,30 · 120 ms | 0,15 s |
| Amélioration (`Upgrade`) | Amélioration acceptée | Gerbe de 24 étincelles bleu glacier ; texte or « Niv. 2 » ; pop 15 % | Arpège montant de 3 notes (`Upgrade`), 0,8 | Small 0,30 · 60 ms, puis 40 ms, Large 0,50 · 110 ms | 0,2 s |
| Prime d'objectif (`ObjectiveReward`) | `ObjectivesCompleted` augmente | Pop 18 % du panneau du solde (le « +5,00 € » existant s'affiche à côté) | Carillon 2 notes + pièces (`Reward`), 0,85 | Large 0,50 · 90 ms, puis 60 ms, Small 0,40 · 70 ms | 0,3 s |
| Étoile (`Star`) | `Stars` augmente | Pop 22 % de la ligne d'étoiles ; 40 étincelles d'or si un point du monde est donné | Cloches, courte fanfare (`Star`), 0,9 | 3 impulsions montantes : Large 0,40 · 80, Large 0,60 · 80, Large 0,80 · 160 (pauses 70 ms) | 1 s |
| Cadeau (`Gift`) | `GiftsPending` augmente (après le message de l'étoile) | Pop 15 % de la ligne d'étoiles | Grelots (`Gift`), 0,8 | Small 0,35 · 60 ms, puis 50 ms, Small 0,35 · 60 ms | 0,5 s |
| Revenu client (`VisitorIncome`) | Un instantané de visiteurs contient un paiement | Aucun en plus : la pièce flottante de `VisitorController` existe déjà | Petite pièce très discrète (`Coin`), 0,35, ± 8 % de hauteur | **Aucune** (trop fréquent : la manette vibrerait sans arrêt) | 0,25 s |
| Station ouverte (`StationOpen`) | `StationOpen` passe à vrai pendant la session | Pop 20 % de l'état de la station ; 50 flocons si un point du monde est donné | Cloche de remontée (`StationOpen`), 0,9 | Large 0,60 · 200 ms, puis 100 ms, Small 0,40 · 120 ms | 2 s |
| Interface : valider (`UiConfirm`) | Futurs menus et Paramètres | Pop 5 % du bouton | Clic (`UiConfirm`), groupe Interface, 0,5 | Small 0,15 · 30 ms | 0,05 s |
| Interface : retour (`UiBack`) | Futurs menus et Paramètres | — | Clic grave (`UiBack`), groupe Interface, 0,45 | — | 0,05 s |

Règles communes : deux vibrations ne se chevauchent jamais (80 ms minimum entre deux) ; au plus 6 textes flottants à la fois ; textes flottants de taille fixe en pixels (lisibles même en vue d'ensemble de construction, caméra à ~390 studs) ; particules à taille proportionnelle à la distance de la caméra ; parties d'ancrage invisibles, ancrées, sans collision ni requête, détruites après 2,3 s.

## 2 bis. Événements de la phase 3 (GDD v1.3 §10.2 à §10.4, critère 14 ; 2026-12-06)
Joués par les modules de l'ui-ux (`PHASE3_UI.md`), pas par les contrôleurs. Sons de la **bibliothèque gratuite de Roblox** (Creator Store, créateurs « Roblox » et « ProSoundEffects », prix 0 : rien à importer), identifiants relevés par la recherche du Creator Store le 2026-12-06, **non écoutés** : à valider à l'oreille (vider la clé coupe le son).

| Événement | Quand (qui le joue) | Visuel | Son (clé : identifiant) | Vibration | Anti-répétition |
|---|---|---|---|---|---|
| `GroomDone` | Passage terminé avec la piste entièrement damée (`GroomerScreen`, `GroomerController.Ended`, `completed`) | 40 flocons sur l'avatar ; texte glacier « +5 Neige » | `GroomDone` : 15675043410 « Roblox_UI_Tonal_Stinger » (Roblox) | Large 0,45 · 120 ms, puis 80 ms, Small 0,45 · 90 ms | 2 s |
| `GroomRumble` | Dameuse qui avance (`GroomerScreen`, état `Driving` + accélérateur) | — | aucun (le moteur appartient au modèle de la dameuse : à faire par l'Art ou le Lead) | Large 0,15 · 160 ms, toutes les 0,45 s | 0,45 s |
| `Recolor` | Attribut `Colors` du modèle changé après « Appliquer » (`PaletteScreen`) | 16 étincelles glacier sur l'objet ; texte or « Couleurs ! » | `Recolor` : 17208402198 « Roblox GUI - Spraypaint » (Roblox) | Small 0,30 · 70 ms | 0,2 s |
| `PlaceBeauty100` | Beauté d'un lieu de < 100 à 100 en jeu (`StationPanel`) | Pop 22 % de la jauge ; 36 étincelles d'or au lieu ; « Magnifique ! » | `PlaceBeauty100` : 9126073001 « Synth Sparkle Tone High Pitch Bell Tone Ding » (ProSoundEffects) | Small 0,35 · 60 ms, puis 60 ms, Large 0,55 · 140 ms | 1 s |

Autres sons gratuits de Roblox repérés pour les clés vides du prototype (non écoutés, au choix du propriétaire) : `UiConfirm` 17208396156 « Roblox GUI - Select » ou 15675059323 « Roblox_UI_Bright_Click » ; `UiBack` 17208186900 « Roblox GUI - Back » ; `Purchase` 10066947742 « RBLX UI Purchase (SFX) » ou 17208380755 « Roblox GUI - Purchase » ; `Refuse` 17208353912 « Roblox GUI - Negative » ; `Gift` 17208361335 « Roblox GUI - Notification High » ; `Coin` 9113849492 « Coins Or Keys Jingle 6 » (ProSoundEffects).

## 2 ter. Événements de l'histoire (GDD v1.4 §11.3 ; `PHASE3_UI_HISTOIRE.md` §5 ; 2026-12-07)
Joués par `UI/StoryHud`. **Sons existants seulement** (clés déjà présentes, aucun nouveau fichier). Les vestiges réutilisent `Purchase` (réparation, « -100,00 € ») et `Remove` (dégagé).

| Événement | Quand | Visuel | Son (clé) | Vibration | Anti-répétition |
|---|---|---|---|---|---|
| `StoryFindMoney` | Trouvaille d'argent (fin de mission), quand l'enveloppe s'ouvre | Pop 20 % du bandeau ; 3 pièces dessinées qui sortent ; « +104,50 € » en Or | `Reward` | Large 0,50 · 90 ms, puis 60 ms, Small 0,45 · 60, puis 50 ms, Small 0,35 · 60 | 1 s |
| `StoryFindSouvenir` | Trouvaille souvenir | Pop 15 % ; une carte sort de l'enveloppe ; nom du souvenir | `Gift` | Small 0,35 · 60 ms, puis 70 ms, Large 0,40 · 120 | 1 s |
| `StoryMission` | Nouvelle mission (ligne du HUD) | Pop 10 % de la ligne | `UiConfirm` | Small 0,25 · 50 ms | 0,5 s |

## 3. Réglages (écran Paramètres, voir `SETTINGS_SPEC.md`)
| Réglage | Valeurs | Défaut | Effet dans `Feedback` |
|---|---|---|---|
| Vibrations | Activées / Désactivées | Activées | `vibration` : plus aucune impulsion ; une séquence en cours s'arrête |
| Intensité des vibrations | 25 / 50 / 75 / 100 % | 100 % | `vibrationIntensity` multiplie chaque impulsion |
| Sons d'action | Activés / Désactivés | Activés | `sounds` |
| Volume des effets / de l'interface | 0 à 100 % par pas de 10 | 100 % | Volume des groupes `MET_Effects` et `MET_Interface` (SoundService) |
| Effets visuels | Complets / Réduits / Désactivés | Complets | Réduits : pop à moitié, aucune particule, textes gardés ; Désactivés : ni pop, ni texte, ni particule (les messages du HUD restent) |
| Réduire les flashs (Confort) | Oui / Non | Non | Particules sans lueur et deux fois moins nombreuses |
| Réduire les secousses (Confort) | Oui / Non | Non | Plus de secousse sur les refus |

**« Réduire les mouvements » de Roblox** (`GuiService.ReducedMotionEnabled`, lu à chaque événement) : ni pop, ni secousse, ni montée du texte (fondu sur place). Les particules restent (pas de mouvement de caméra ni d'interface) mais suivent « Réduire les flashs ». Les vibrations ne changent pas (sensation tactile, pas un mouvement à l'écran) : à revoir si le propriétaire le souhaite.

API : `Feedback.SetSettings(patch)` (champs absents ou mal typés ignorés), `Feedback.GetSettings()`, `Feedback.DefaultSettings()`. Tant que l'écran Paramètres n'existe pas, les valeurs par défaut s'appliquent.

## 4. Sons : recherches à faire dans la Toolbox (par le propriétaire)
Règles : sons **gratuits de la bibliothèque Roblox** (onglet Audio de la Toolbox, filtrer par « Roblox » comme créateur quand c'est possible) ou sons originaux importés ; aucun fournisseur payant ; écouter en entier, garder ≤ 2 s, sans voix ni musique connue. Après import, copier l'identifiant (« rbxassetid://… ») dans `src/client/UI/FeedbackSounds.luau` à la clé indiquée. Une clé laissée vide = pas de son, sans erreur.

| Clé | Recherches proposées (Toolbox > Audio) | Durée visée | Caractère |
|---|---|---|---|
| `Tick` | « snow step », « soft click », « pop small » | ≤ 0,15 s | sec, doux |
| `Place` | « wood knock soft », « place object », « thud soft » | ≤ 0,4 s | feutré, mat |
| `Purchase` | « cash register short », « coin purchase », « buy item » | ≤ 0,6 s | positif, pas criard |
| `Refuse` | « error soft », « denied low », « wrong buzzer soft » | ≤ 0,4 s | jamais agressif, 2 notes graves |
| `Remove` | « whoosh short », « snow poof », « coins drop » | ≤ 0,7 s | souffle + pièces |
| `Upgrade` | « level up short », « upgrade chime », « power up » | ≤ 0,8 s | montant, brillant |
| `Reward` | « reward chime », « achievement short », « coins jingle » | ≤ 1 s | carillon |
| `Star` | « success fanfare short », « bells win », « star collect » | ≤ 1,5 s | le plus festif |
| `Gift` | « sleigh bells », « jingle short », « gift open » | ≤ 0,8 s | grelots d'hiver |
| `Coin` | « coin pickup », « coin single » | ≤ 0,2 s | très discret (joué souvent) |
| `StationOpen` | « bell ring », « ski lift bell », « church bell short » | ≤ 2 s | cloche claire |
| `UiConfirm` | « ui click », « button click » | ≤ 0,1 s | neutre |
| `UiBack` | « ui back », « click low » | ≤ 0,1 s | plus grave que UiConfirm |

Cohérence : choisir une même « famille » (bois, neige, cloches, grelots) pour donner une identité sonore alpine ; harmoniser les volumes en jeu (le revenu client doit rester en fond).

## 5. Vibrations : état de l'API Roblox (vérifié le 2026-12-06)
- **`HapticService`** (`SetMotor`, `IsVibrationSupported`, `IsMotorSupported`, `GetMotor`) : la page de référence la marque désormais **remplacée** par `HapticEffect` (« For new work, use HapticEffect instead »), mais les méthodes existent toujours. `Enum.VibrationMotor` : `Large`, `Small`, `LeftTrigger`, `RightTrigger`, `LeftHand`, `RightHand` (les deux derniers pour la VR).
- **`HapticEffect`** (API recommandée, sortie complète annoncée le 16 septembre 2025) : instance avec `Type` (`Enum.HapticEffectType` : `Custom`, `UIHover`, `UIClick`, `UINotification`, `GameplayExplosion`, `GameplayCollision`), `Looped`, `Position`, `Radius`, `Play()`, `Stop()`, `SetWaveformKeys({FloatCurveKey})` (temps en millisecondes, intensité 0 à 1), événement `Ended` (novembre 2025). Fonctionne « sur tous les appareils compatibles, comme les manettes de console » ; non pris en charge : manettes sur macOS 15+ et manettes branchées sur mobile. « Sur certains clients, une intensité inférieure à 0,1 peut ne rien déclencher » : d'où le plancher 0,12. Les boutons ont aussi `HoverHaptic` et `ClickHaptic` (utile pour les futurs menus).
- **Choix du module** : `HapticEffect` de type `Custom` (courbe construite à partir des impulsions du §2), et **repli automatique** sur `HapticService:SetMotor` si sa création échoue. La constante `HAPTIC_BACKEND` (en tête de `Feedback.luau`) permet de forcer `"Motor"` si le test PS5 montre que `HapticEffect` ne vibre pas (un développeur l'a signalé sur le DevForum). `HapticEffect` ne permet pas de choisir le moteur : la colonne « moteur » ne sert qu'au repli.
- **Gâchettes adaptatives PS5 : non accessibles.** Aucune API Roblox ne permet de régler la résistance des gâchettes de la DualSense ; il n'existe que des demandes de fonctionnalité de développeurs sur le DevForum. Les valeurs `LeftTrigger` / `RightTrigger` de `VibrationMotor` correspondent à des moteurs de vibration dans les gâchettes (manettes Xbox), pas à la résistance adaptative ; leur effet sur PS5 est inconnu (à tester, non utilisé). L'annonce PlayStation d'avril 2026 cite les vibrations de la DualSense pour Roblox, sans API pour les développeurs.
- **À vérifier en jeu sur PS5** (Studio Director) : (1) une impulsion se sent avec `HapticEffect` parenté à `Workspace` sans `Position` ; (2) sinon, passer `HAPTIC_BACKEND` à `"Motor"` et retester ; (3) `UserInputService.PreferredInput` vaut bien `Gamepad` sur PS5.

Sources : [HapticService](https://create.roblox.com/docs/reference/engine/classes/HapticService), [HapticEffect](https://create.roblox.com/docs/reference/engine/classes/HapticEffect), [Enum.HapticEffectType](https://create.roblox.com/docs/reference/engine/enums/HapticEffectType), [Enum.VibrationMotor](https://create.roblox.com/docs/reference/engine/enums/VibrationMotor), [FloatCurveKey](https://create.roblox.com/docs/reference/engine/datatypes/FloatCurveKey), [Annonce : publication des effets haptiques](https://devforum.roblox.com/t/full-release-you-can-now-publish-haptic-effects-in-your-experience/3660577), [Mise à jour du système haptique](https://devforum.roblox.com/t/introducing-new-updates-to-the-haptics-system/4067702), [Demande : gâchettes adaptatives DualSense](https://devforum.roblox.com/t/adding-dualsense-adaptive-triggers-haptic-feedback-and-xbox-trigger-haptics-to-roblox-api/3257385), [Blog PlayStation, avril 2026](https://blog.playstation.com/2026/04/14/an-upgraded-version-of-roblox-launches-on-ps5-today/), [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService).

## 6. Intégration (à faire par le Lead Luau ; `BuildController`, `HudController`, `VisitorController` ne sont pas modifiés par l'UI/UX)

**BuildController**
1. Après `local Strings = require(...)` (l. 75) : `local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))`
2. Après `worldAt` (≈ l. 539) :
```lua
-- Point du monde pour la sensation de jeu (UI/Feedback) : la visée actuelle, 6 studs au-dessus du sol.
local function feedbackPoint(): Vector3?
	local current, aim = valley, target
	if current == nil or aim == nil then
		return nil
	end
	return worldAt(current, aim.p, aim.groundY + 6)
end
```
3. `confirm()` : après chaque `table.insert(tracePoints, current.p)` (départ en mode simple ≈ l. 1776, point en mode avancé ≈ l. 1797), après `liftBottom = current.p` (≈ l. 1803) et après `setRoute(route)` (≈ l. 1786) : `Feedback.Play("PlacePoint", { worldPosition = feedbackPoint() })`
4. `onActionResult` (≈ l. 1863-1882), à la fin de chaque branche réussie, après le `message(...)` :
   - `SlopePlace`, `LiftPlace`, `BuildPlace` payant : `Feedback.Play("Purchase", { worldPosition = feedbackPoint(), text = Format.Money(-(result.cost or 0)) })`
   - `BuildPlace` offert : `Feedback.Play("Place", { worldPosition = feedbackPoint(), text = Strings.Feedback.Offered })`
   - `BuildUpgrade` : `Feedback.Play("Upgrade", { worldPosition = feedbackPoint(), text = Strings.FeedbackLevel(result.level or 2) })`
   - démolition (`elseif result.ok then`) : `Feedback.Play("Remove", { worldPosition = feedbackPoint(), text = "+" .. Format.Money(result.refund or 0) })`
   - Les refus ne sont **pas** joués ici (voir HudController, point 3) pour ne jamais les jouer deux fois.

**HudController**
1. Après `local Strings = require(...)` (l. 33) : `local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))`
2. `refreshWallet` : dans `if lastCompleted ~= nil and completed > lastCompleted then`, après `showToast(...)` : `Feedback.Play("ObjectiveReward", { gui = refs.Wallet })`
3. `Start` : remplacer `BuildController.Message:Connect(showToast)` par
```lua
BuildController.Message:Connect(function(text: string, tone: string)
	showToast(text, tone)
	if tone == "error" then
		Feedback.Play("Refuse", { gui = refs.Toast })
	end
end)
```
4. `refreshStation` : dans `if lastStars ~= nil and stars > lastStars then`, après `showToast(...)` : `Feedback.Play("Star", { gui = refs.StationLine })` ; dans `if lastGifts ~= nil and gifts > lastGifts then`, après le `task.delay(...)` : `task.delay(TOAST_SECONDS, Feedback.Play, "Gift", { gui = refs.StationLine })`
5. `Start`, gestionnaire de `StationOpen`, dans `if ... and sawClosed then`, après `openedUntil = ...` : `Feedback.Play("StationOpen", { gui = refs.StationState })`
6. Fin de `Start` : `Feedback.Preload()`

**VisitorController**
1. Après `local Strings = require(...)` (l. 38) : la même ligne `require` de `Feedback`.
2. `onSnapshot`, après les trois `spawnCoin(...)` : `if decoded.passes + decoded.rentals + decoded.cocoas > 0 then Feedback.Play("VisitorIncome") end`

Amélioration possible (Lead, plus tard) : utiliser `result.id` pour placer l'effet sur le modèle posé plutôt qu'à la visée.

## 7. Procédure de test (Studio Director, place greybox)
1. Remplir au moins `Purchase` et `Refuse` dans `FeedbackSounds.luau`.
2. Manette PS5 : `ResetProfile`, chemin court (Triangle, R1, Croix) → piste : flocons + « -71,60 € » + son + vibration double ; téléski : idem ; « Station ouverte » : pop de l'état, cloche, vibration longue ; prime d'objectif : pop du solde.
3. Refus (`Debit` puis R1) : secousse du message, son grave, double tic ; appuyer 5 fois vite : un seul effet toutes les 0,4 s.
4. Paramètres (en attendant l'écran : barre de commande client `require(game.Players.LocalPlayer.PlayerScripts.Client.UI.Feedback).SetSettings({ vibration = false })`) : plus aucune vibration, le jeu est identique.
5. Roblox « Réduire les mouvements » activé : plus de pop ni de secousse, textes en fondu.
6. Clavier-souris et tactile : effets visuels et sons, aucune vibration.
7. Critère 19 du GDD : vérifier chaque ligne du §2 une fois.

## 8. Animations d'interface : `UI/Motion` (lot G2, 2026-12-09)

Fusion du TweenUtils de Gemini V2 (`docs/gemini/PLAN_INTEGRATION_V2.md` §1). Règles pures : `UI/MotionRules`, testées par `tests/unit/Motion.spec.luau`.

| Fonction | Rôle | Branché sur |
|---|---|---|
| `Motion.CountUp(label, de, à, { format?, duration? })` | Compteur qui défile (entiers ; `Format.Money` par défaut, formateur injecté), dans les deux sens, 0,45 s jusqu'à 100 € puis +0,15 s par facteur 10 (0,9 s au plus). Un 2e appel repart de la valeur affichée (`Motion.CountShown`). | Solde du HUD (`RefonteHud`, gains et achats) |
| `Motion.FlyTo(objet, de, à, { arc?, duration?, accelerate?, shrink?, onArrive? })` | Objet qui vole en arc (Bézier). Positions dans le repère du parent : `Motion.ToLocal` (corrige l'échelle PS5). | Pièce/billet qui arrive au solde (`RefonteHud.FlyCoin` : guichet, employés, cadeau, sommet) ; **nouveau** : billet qui part du solde vers la plaque achetée (`RefonteHud.SpendNote`, appelé par `PadGuide` si la plaque est à l'écran) |
| `Motion.Slide(gui, "Up"/"Down"/"Left"/"Right", { distance?, duration? })` | Panneau qui glisse à sa place. Sous un `UIListLayout`/`UIGridLayout` : fondu si CanvasGroup, sinon rien. | Prêt pour la boutique, les coffres, les quêtes (pas encore branché) |
| `Motion.Cancel(objet)` | Arrête tout (compteur : valeur finale ; panneau : à sa place). | — |

Non repris de Gemini : `FormaterCentimes` (doublon de `Format.Money`), `Pop` (2e UIScale qui écraserait l'échelle PS5 : le pop reste celui de Feedback), `Shake` (écrivait Position : la secousse reste la rotation de Feedback). Tables fortes nettoyées à la fin, à l'annulation et sur `Destroying` (jamais de clés faibles sur des Instances, revue QA m4).

**Calme** (rien ne bouge, valeur finale tout de suite) : « Réduire les mouvements » de Roblox, OU Confort « réduire les secousses », OU effets d'action « Désactivés ». Le style Carnet de Steve (DEC-076) ne change pas : même billet vert, mêmes sons (le billet de l'achat est muet, le son reste celui de « Purchase »).

Test en Play : acheter une plaque à l'écran (billet du solde vers la plaque, solde qui descend en défilant), servir au guichet (pièce vers le solde, solde qui monte), puis activer « Réduire les mouvements » : plus de vol, solde direct.

## 3e essai du créateur (2026-12-10)
Texte flottant à l'écran ancré sur un élément du haut (plaque d'argent, niveau) : s'il croise un bandeau visible du haut (planche, prochain achat, objectif ; `Feedback.SetTopBands`), il part sous le plus bas de ces bandeaux (+ 10 px) et descend, au lieu de passer derrière (`OneCueRules.FloatTop`). Voir `PRISE_EN_MAIN_ULTRA.md` §2.6 point 1.
