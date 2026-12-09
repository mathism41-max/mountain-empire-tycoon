# Revue performance PS5 et robustesse : éclairage DEC-082 et arbre v2 lot 2 (2026-12-09)

Auteur : qa-engineer. Branche `prototype-d3`, HEAD `368d7ae`. Fusions relues : `934a15f`, `cb73702` (éclairage), `0974e5b` (arbre v2 lot 2, m12, m13).
Méthode : **lecture du code** (skills `roblox-performance-review`, `roblox-security-review`). Aucun test exécuté par le QA dans Studio.

## Preuves disponibles

| Preuve | Source | Statut |
|---|---|---|
| RunAll 954/954 ; nuit 22 h : 112/112 vitres en néon ; coucher orangé ; jour : 0 vitre en néon | Play du Studio Director (commit `368d7ae`) | vérifié en jeu (par le Studio Director) |
| StyLua `--check` sur le contenu commité (LF) des 11 fichiers relus | exécuté par le QA : 11 × `OK` | exécuté localement |
| `rojo build default.project.json` | exécuté par le QA : `Built project`, code 0 | exécuté localement |
| Streaming (sortie / retour d'une vallée), budget de lumières avec plaques, mode bas, temps d'image PS5 | — | **non vérifié** |

Note : `stylua --check` sur la copie de travail signale tous les fichiers ; c'est uniquement la fin de ligne CRLF (`core.autocrlf = true`, `.stylua.toml` en Unix) : le contenu commité est conforme.

## Verdict

**Bon pour la publication sur le place de test** : aucun bloquant. Deux moyens sont à corriger avant la PS5 publique (M1 visible en jeu après un aller-retour loin d'une vallée ; M2 = budget §6 non garanti). Rien de ce qui est relu ne touche à l'argent, à la sauvegarde ni aux Remotes, sauf m13 (dette de skieurs, aucun argent direct, D11).

## 1. Éclairage DEC-082

### Coût par image (lecture)
- `lightingStep` : 10 fois/s (mode bas : 1/s), environ 20 écritures de propriétés (Lighting, Atmosphere, Sky si changé, Bloom, SunRays, teinte), 4 `FindFirstChildOfClass`. Négligeable ; `ClockTime` change de toute façon à chaque pas. Les autres valeurs sont réécrites même identiques (micro-optimisation possible, voir m6).
- `glowStep` : 4 fois/s (bas : 1/s), une boucle sur le registre (`IsDescendantOf` + `LitDuring` par pièce), peinture **seulement au changement**, puis `Counts` (2e boucle) et 2 `SetAttribute` locaux. Pour ≈ 112 vitres + ampoules de toutes les vallées chargées (quelques centaines), quelques milliers d'opérations simples par seconde : OK.
- `budgetStep` : 1/s, une boucle par vallée sur ses lumières + un tri des lampadaires du joueur. OK.
- Aucune Remote, aucun `Heartbeat` ajouté. Le coût réel sur PS5 n'est **pas mesuré** (MicroProfiler / F9 à faire de nuit au-dessus du village).

### Mémoire
- `NightGlow` : références fortes, entrées retirées par `Step` dès que la pièce n'est plus dans `Workspace` (≤ 0,25 s ; bas : ≤ 1 s). Une pièce détruite ne reste donc pas retenue. Même chose pour `valleys[...].all/lamps` (purgés par `budgetStep`). Pas de fuite trouvée.
- Mais retirer une pièce **qui revient** (streaming) pose un problème d'aspect : voir M1.

### M1 — moyen : vitres en néon de jour (ou maisons endormies allumées) après un aller-retour de streaming
- Contexte : `StreamOutBehavior = Opportunistic`, `StreamingTargetRadius = 3072`, bâtiments en `Atomic` (TechnicalArchitecture §6). Une instance qui sort du streaming est **reparentée à nil, pas détruite**, et la **même** instance revient.
- Scénario : de nuit, une vitre `*_Glass` est peinte en néon (`Neon` + couleur de lueur). La vallée sort du streaming (le joueur s'éloigne de plus de 3 072 studs, ou visite une autre vallée) → `NightGlow.Step` retire l'entrée **sans remettre l'aspect d'origine**. Le jour, la vallée revient → `onTaggedGlass` (tag ou nom `*_Glass`) réenregistre la pièce avec `offColor = part.Color`, `offMaterial = part.Material`, c'est-à-dire l'aspect néon. Résultat : état « Day » peint en `Neon` → **vitre en néon le jour**, pour toujours dans la session.
- Variante : la vitre d'une **maison endormie** (pilotée par VillageLifeController avec `on = false`) est reprise par `onTaggedGlass` avec `on = true` (VillageLifeController ne la repasse pas : `done[model]` bloque une nouvelle installation) → la maison endormie s'allume la nuit. Les ampoules de VillageLifeController (guirlandes, lampadaires du village) ne sont pas réenregistrées du tout → figées dans l'état du départ (néon possible le jour).
- Les lampadaires du joueur (genre `Lamp`) ne sont pas touchés : `registerLamp` reprend une couleur éteinte fixe (`LampDarkColor`).
- Correctif proposé (lead-luau-developer, `NightGlow.luau` / `LightingController.luau`) :
  1. Dans `NightGlow.Step`, avant de retirer une entrée : `paint(part, entry, "Off")` sous `pcall` (la pièce repart avec son aspect d'origine ; une réinscription capture alors les bonnes couleurs). Correctif minimal, suffisant pour les vitres `*_Glass`.
  2. Mieux : garder l'entrée « en sommeil » tant que la pièce est hors du monde (ne pas peindre), la retirer seulement sur `part.Destroying` ; au retour, l'état logique (`on`, maison endormie) et l'aspect d'origine sont conservés. Coût mémoire borné par le nombre de pièces streamables (elles existent déjà côté client).
  3. VillageLifeController : rendre `glassSaved` fort (voir m1) pour ne jamais recapturer un aspect néon.
- Cas de test à ajouter : TC-LIGHT-STREAM-01 (ci-dessous).

### M2 — moyen : le budget ≤ 24 lumières par vallée n'est pas tenu « dans tous les cas »
- `LightingController` ne **borne** que les lumières des lampadaires du joueur ; toutes les autres sont seulement **comptées** (`othersOn`). Leur somme n'est bornée par personne :
  - VillageLifeController : quotas `Plates 12 + Lamps 4 + Houses 6 + Tree 1 + Grandma 1 = 24` à lui seul (`Config/Village`, assert `quota == MaxLights`) ;
  - `UI/PadGuide` : une `PointLight` par plaque « disponible / maintien » (`MET_PadLight`, portée 12), plaques sous le dossier de la station de la vallée → comptée, **jamais** soumise à `LightAllowed` (allumée le jour, la nuit **et en mode bas**) ;
  - `SummitService` : `MET_Hearth` (si le sommet est sous la vallée).
- Scénario : nuit, village complet, caméra au-dessus du village (24 lumières de VillageLifeController à moins de `LightsCutStuds`) + 4 plaques disponibles → **28 PointLight** dans la vallée ; `Lights_Valley_<i>` affichera `28/24`. Lampadaires du joueur : 0 (allowance 0). En mode bas : 0 lumière du village, mais les plaques restent allumées.
- Impact : `Lighting.Technology = Future` (BuildMountain), lumières sans ombre : dépassement modéré, non mesuré sur PS5.
- Correctif proposé (lead-luau-developer + ui-ux pour PadGuide) : réserver un quota « Pads » dans `Config/Village.Life.LightQuota` (ex. Plates 12 → 8, Pads 4) et faire passer `PadGuide` par ce quota ; en mode bas (`LightingController.GetLevel() == "Low"`), plaques en néon seul, sans PointLight. Ajouter dans `GetDebug` une alerte quand `othersOn + lampsOn > MaxLightsPerValley`.

### Mode bas
- `Low` : Lighting 1/s, vitres 1/s, `PointLights = false` (VillageLifeController et lampadaires du joueur éteints via `LightAllowed`), pas de Bloom/SunRays animés, étoiles × 0,5, teinte conservée (coucher orangé). Conforme, **sauf** lumières des plaques (M2) et lumières des cinématiques (temporaires, hors périmètre).
- Passage Full → Low en cours de partie : les lumières déjà allumées s'éteignent au contrôle suivant (≤ 1 s). OK.

### Clés faibles restantes sur des Instances
Sous Roblox, une Instance gardée seulement comme clé faible peut disparaître de la table alors qu'elle existe encore (cause du bug du Play du 2026-12-09, corrigé dans `NightGlow`).

| Table | Effet possible | Gravité |
|---|---|---|
| `VillageLifeController.glassSaved` (`__mode = "k"`) | Aujourd'hui presque sans effet (NightGlow garde l'aspect du 1er appel). Combiné à M1 : après retrait de l'entrée NightGlow, une nouvelle capture prend l'aspect courant (néon) comme aspect d'origine. | m1 — mineur |
| `VillageLifeController.done` (`__mode = "k"`) | Perte aléatoire : au prochain ajout du modèle (retour de streaming), l'étape est réinstallée **ou pas** selon le ramasse-miettes → enseigne, fumée, lumière en double (dans les quotas) ou rien. Comportement non déterministe. | m2 — mineur |
| `Cinematic/VillageScene.savedModifier` (`__mode = "k"`) | Si une entrée disparaît pendant qu'une pièce est masquée (`LocalTransparencyModifier = 1`), elle n'est jamais rendue (chemin d'échec ligne ~697 qui parcourt la table) → pièce invisible. Risque faible si la scène garde ses listes de pièces. | m3 — mineur, à vérifier |
| `RateLimiter.buckets` (serveur, clés `Player`) | Seau remis à zéro si l'objet Player est libéré ; en pratique les services gardent le Player en clé forte. Sans effet constaté. | m4 — mineur (note) |
| `SkillTreeRules.indexCache` | Clés = tables de config, pas des Instances. | aucun |

Correctif proposé pour m1 à m3 : tables fortes + purge explicite (`Destroying`, ou parcours avec `IsDescendantOf(Workspace)` comme `NightGlow`), et pour `done` : effacer l'entrée quand le modèle quitte le monde, pour que le retour réinstalle toujours.

### Autres mineurs (éclairage)
- m5 : `watchedValleys` est purgé mais la connexion `DescendantAdded` de l'ancienne vallée n'est pas coupée ; si la même vallée revient, deux connexions → double traitement (idempotent pour les vitres grâce à `NightGlow.Has`, mais `registerLamp` appelé deux fois). Garder la connexion et la couper à la purge.
- m6 : `applyLook` réécrit toutes les propriétés 10 fois/s même inchangées ; comparer au dernier rendu (`shown`) avant d'écrire (gain faible).
- Ordre d'enregistrement VillageLifeController / `onTaggedGlass` : sans risque (Set met à jour `on`, l'aspect d'origine est celui du 1er appel).

## 2. Arbre v2 lot 2

### SkillVisualController (client)
- Mouvements : `BulkMoveTo` avec cache d'angle (rien si inchangé), seulement pour les objets `near` (< 320 studs) et sans « Mouvements réduits ». Tiroir, tampon, volant, tambour : OK. Flash : matière seulement, au changement, **aucune lumière** (M2 de la relecture précédente respecté).
- Particules : `refreshEffects` (1/s) trie les objets par distance et allume au plus **12** repères (`left` décrémenté pour chaque repère voulu, notes comprises), seulement à ≤ 140 studs. Plafond tenu par le code. Remarque : la distance est celle du pivot de l'objet, pas du repère (écart de quelques studs, sans conséquence). Débit max ≈ 12 × 10 particules vivantes : négligeable.
- Notes `♪` : BillboardGui `MaxDistance = 140`, animées seulement si allumées et proches. OK.
- Mémoire : `dropEffects` détruit les Attachments locales au retrait (`untrack`, ou modèle sans parent dans `refreshNear`). OK. `scan` est protégé par `seen` : les Attachments `MET_Effect` créées dans le modèle ne créent pas de doublon d'effets.
- m7 : si le repère n'est pas sous une BasePart, `setEffect` marque l'effet « allumé » sans support et consomme une place du budget (cas théorique).
- m8 : `track()` connecte `DescendantAdded` et `GetAttributeChangedSignal` sans jamais les couper ; un modèle qui sort et revient (streaming, même instance) cumule les connexions (protégées par `tracked[model] == item`, donc sans effet visible ; petite fuite par aller-retour). Garder les connexions dans `Tracked` et les couper dans `untrack`.
- m9 : `reducedMotion()` (pcall) appelé à chaque Heartbeat ; le lire 1/s comme ailleurs.

### SkillVisualService (serveur)
- `onRelief` : un rayon par objet `ground` à sa création (pas par image), repère construit correctement (`right = forward × up`, LookVector conservé dans la pente), repli à plat si pente > 60°. OK.
- `walkFigure` / `addAttach` : le 2e modèle est parenté **avant** `sanitize` → ses éventuelles lumières sont retirées aussi. OK.

### Correctifs m12 / m13 (4e relecture argent / session, DEC-071)
- **m12 juste.** `carriedLeftAt` (départ de CE serveur) comparé au départ lu au chargement (+ 2 s) : A → A sans jeu ailleurs = état exact ; A → B → A = garde appliquée à l'état repris. Cas limite négligeable : si le serveur intermédiaire plante sans sauvegarder `departedAt`, l'état est jugé exact (même résultat qu'avant m12).
- **m13 : juste dans le cas normal, mais la condition « a la cloche » se contourne** (m10, mineur) :
  - `HasRule(player, "EmileBus")` est lu **au chargement** sur le nouveau serveur. Or « Rendre mes ❄ » (`SkillRespec`) est gratuit et rend tous les points.
  - Scénario : serveur A, sonner la cloche (30 skieurs avancés, dette 30) → « Rendre mes ❄ » → quitter → rejoindre B en moins de 480 s : `HasRule` faux → **aucune dette** ; racheter la cloche sur B. Gain : 30 arrivées jamais reprises par cycle de 480 s, au prix de deux changements de serveur et d'un respec. Pas d'argent direct (D11), mais des skieurs qui paient.
  - Correctif proposé : garder la dette « en attente » jusqu'à `departedAt + CooldownSeconds` et la poser dès que le joueur **obtient** la règle `EmileBus` dans cette fenêtre (écoute de `ProgressService.SkillsChanged`, ou vérification à chaque `Tick`) ; une seule fois par session.
  - Non-cumul vérifié : `VisitorService` applique `max(dette actuelle, dette de garde)`, la dette reprise du serveur (`TakeCarriedDebt`) n'est pas additionnée ; borne `GROUP_PENDING_MAX = 60` respectée.
- m11 (design, à confirmer par game-economy-designer) : un joueur honnête qui a la cloche et change de serveur dans les 8 min (coupure réseau sur PS5, « Jouer seul ») reçoit une dette de 30 skieurs et voit « Regroupement 30 » (`BellRegrouping`) sans avoir sonné. Choix « pire cas » assumé par le Studio Director ; vérifier que le texte du HUD ne laisse pas croire à un bug.

## Cas de test à exécuter (procédures manuelles, Studio ou place de test)

```
ID : TC-LIGHT-STREAM-01
Préconditions : place de test, StreamingEnabled, Opportunistic, rayon 3072 ; vallée avec au moins un bâtiment à vitres *_Glass et une maison endormie.
Étapes : 1. Forcer la nuit (bouton admin « Nuit »), attendre la fin du rattrapage (8 s), noter Lighting.MET_GlowNight.
2. Éloigner la caméra / le personnage de plus de 3 100 studs pendant 30 s (la vallée doit sortir du streaming).
3. Revenir au jour (MET_Debug DayCycleSkip), revenir dans la vallée.
Résultat attendu : 0 vitre en Neon le jour ; la maison endormie reste éteinte la nuit suivante.
Résultat obtenu : non exécuté (attendu en échec d'après la lecture, M1).
Statut : Non exécuté
```

```
ID : TC-LIGHT-BUDGET-01
Préconditions : village complet, 4 plaques « disponibles » visibles, nuit.
Étapes : 1. Caméra au-dessus du village. 2. Lire l'attribut Lights_Valley_<i> du script LightingController (ou MET_Debug).
Résultat attendu : <= 24 (budget §6).
Résultat obtenu : non exécuté (attendu > 24 d'après la lecture, M2).
Statut : Non exécuté
```

```
ID : TC-LIGHT-PERF-01 (PS5 ou PC qualité 5)
Étapes : nuit, caméra au-dessus du village, 60 s ; MicroProfiler / F9 : temps d'image, nombre de PointLight actives.
Résultat attendu : pas de chute sous 60 i/s imputable à l'éclairage.
Statut : Non exécuté
```

```
ID : TC-SIG-21 (m13 contourné)
Préconditions : 2 serveurs de test (place de test, DataStores _DEV), cloche débloquée.
Étapes : 1. Serveur A : sonner la cloche, attendre le car. 2. « Rendre mes ❄ ». 3. Quitter, rejoindre B en < 480 s.
4. Racheter la cloche. 5. Lire VisitorService.GetDebugState (arrivalDebt).
Résultat attendu (après correctif) : arrivalDebt = 30.
Résultat obtenu : non exécuté (attendu 0 aujourd'hui, m10).
Statut : Non exécuté
```

## Synthèse des gravités

| ID | Gravité | Sujet | Propriétaire |
|---|---|---|---|
| M1 | moyen | Streaming : vitres néon le jour, maisons endormies allumées | lead-luau-developer |
| M2 | moyen | Budget 24 lumières non borné (plaques, mode bas) | lead-luau-developer + ui-ux (PadGuide) |
| m1–m4 | mineur | Clés faibles restantes (glassSaved, done, savedModifier, RateLimiter) | lead-luau-developer |
| m5, m6 | mineur | Connexion de vallée non coupée ; écritures Lighting inchangées | lead-luau-developer |
| m7–m9 | mineur | SkillVisualController (effet sans support, connexions, reducedMotion par image) | lead-luau-developer |
| m10 | mineur | m13 contourné par respec + changement de serveur | lead-luau-developer (relecture game-economy-designer) |
| m11 | mineur (design) | Dette de pire cas visible pour un joueur honnête | game-economy-designer + ui-ux |
