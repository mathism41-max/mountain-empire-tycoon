# Point Art : planches 39 à 55 (série 3), 2026-12-07

Auteur : art-blender-artist. Sources : `assets/references/objets/39_…` à `55_…`, consignes du créateur dans `assets/references/objets/README.md`, prompt `PROMPT_CHATGPT_SERIE3.md`. Statut : **document seulement**. Aucun modèle n'a été fait, aucun fichier de `src/` ni de Studio n'a été modifié.
Rappels : ce sont des références visuelles. On ne copie ni texte, ni logo, ni image. Les textes du jeu (enseignes, prix, plaques) sont posés en SurfaceGui, jamais modélisés (Art Bible §22). Échelles : modèles du kit à 1 stud = 0,28 m (avatar ≈ 5 studs) ; distances de jeu en `World.StudsPerMeter` = 2,5 (3 m de jeu = 7,5 studs, 30 m = 75 studs).

## Les 5 choses les plus utiles tout de suite
1. **Plaques d'Émile et empreintes (50)** : la fiche de production est prête (§A). Plaque carrée en bois cerclée de fer, avec un anneau d'état et une lanterne. Modélisation estimée à une demi-journée, quand le Studio Director la lance. Aujourd'hui, le serveur pose encore une dalle unie verte ou jaune.
2. **Tenues du personnel (44)** : fiche §B. Couleurs du corps (BodyColors) et un couvre-chef par métier suffisent pour Léa et les employés de la refonte. Il n'y a rien de lourd à modéliser : 3 petits accessoires de 300 triangles au plus.
3. **Guirlande de fanions (42, 47)** : c'est le seul décor du Réveil qui n'a pas de modèle (`DecorBunting` → `Bunting`). Les 3 autres existent déjà dans le kit (`MET_Decor_SledWood_A`, `MET_Decor_FlagPole_A`, `MET_Decor_Deckchair_A`) et attendent d'être branchés par le Lead. Module de fanions : 300 triangles au plus, aux couleurs des pistes.
4. **Télésiège d'Émile (52)** : les 3 morceaux sont retenus, mais il faut ajouter au siège un **bras de suspente et une pince** (sinon il se lit comme un banc de parc). Les ruines de la gare suivent la planche 30, la gare réparée la planche 27. À faire avant le chapitre 2 (alpha).
5. **Kits façade (43) et chemins (51)** : ils servent de base au Village (DEC-043) et aux bordures des emplacements (DEC-048). On les texture avec les cartes Poly Haven déjà envoyées (`wood_plank_wall`, `rustic_stone_wall_02`, `rough_wood`). À faire après la refonte.

## Planche par planche

**39. Hélicoptère de secours et hélisurface**
- On garde : rouge `Red` #C8282E à bandes blanches, croix blanche, patins, civière orange, plateforme en bois (`WoodDark`) de 0,5 m avec un H blanc, feux ambre (`Light`) et manche à air orange et blanche. L'échelle face à l'avatar est juste (≈ 12 m de long, soit ≈ 43 studs).
- Écarts : la silhouette est très proche d'un hélicoptère civil réel bien connu. Il faut la rendre générique (nez, prise d'air, queue et dérive redessinés). Le texte « SECOURS… » passe en SurfaceGui.
- Budget : hélicoptère ≤ 4 000 triangles (rotors à part, animés côté client), hélisurface ≤ 800, manche à air ≤ 300. Priorité : **après l'alpha**.

**40. Village d'igloos**
- On garde : 3 igloos en blocs, tunnel d'entrée, lumière ambre qui sort de l'entrée, fenêtre de glace, peaux, panneau en bois. Le grand igloo fait Ø 4 m (≈ 14 studs).
- Écarts : la scène est presque toute blanche et bleue. Elle manque de masse sombre (§24) : il faut assombrir l'ombre des entrées et ajouter le panneau, des lanternes, des peaux et des bancs en bois sombre. L'appareillage des blocs passe par la carte de normales, pas par la géométrie. La fenêtre utilise la matière `Ice` ou `Glass`.
- Budget : grand igloo ≤ 1 500, moyen ≤ 1 000, petit ≤ 700, intérieur simplifié ≤ 1 500. Priorité : **après l'alpha**.

**41. Base de chiens de traîneau**
- On garde : traîneau en bois clair à toile rouge (très réussi), niche-chalet enneigée, poteaux reliés par une corde, gamelles.
- Écarts : la « petite cabane d'accueil » manque (on ne voit qu'un panneau sous abri) ; on la tirera de la cabane du kit. Les textes générés sont illisibles et passeront en SurfaceGui. Pas de chiens modélisés : au plus une silhouette sobre, plus tard.
- Budget : traîneau ≤ 1 200, niche ≤ 500, poteaux et corde ≤ 300, panneau ≤ 300. Priorité : **après l'alpha**.

**42. Podium de compétition**
- On garde : podium en bois à 3 marches avec chiffres dorés (Or #FFC857, `Metal`), chronomètre à affichage ambre, trophées, barrières en bois. Les **fanions** donnent le modèle `Bunting` dont la refonte a besoin.
- Écarts : l'arche gonflable fait doublon avec `MET_Sign_FinishArch_A` (damier, §28.4). On ne garde qu'un portique d'arrivée, ou l'arche gonflable seulement pendant l'événement. Les fanions jaunes sont hors palette : on n'utilise que les couleurs des pistes (vert, bleu, rouge, noir).
- Budget : fanions ≤ 300 par module de 4 m, podium ≤ 600, chronomètre ≤ 300, trophée ≤ 400, arche ≤ 1 500. Priorité : **fanions maintenant (refonte)**, le reste **après l'alpha** (événements, §13).

**43. Kit modulaire de façade** (consigne : style plus plat, à texturer comme le reste)
- On garde la liste des pièces : murs en pierre, en planches verticales et en rondins, fenêtres simple et double, porte, baie, balcon ouvragé, coin, pan de toit, pignon à chevrons, cheminée, et l'exemple de chalet assemblé.
- Écarts : le dessin est plat avec des traits noirs (interdit par §1). On texture avec les cartes Poly Haven déjà envoyées et on bisaute les arêtes. Les vues de côté sont incohérentes, on les ignore. Les rondins forment un style à part : un seul par secteur (§3). Toit à 32-38° (§22). Grille proposée : module de 4 m × un étage de 12 studs.
- Budget : mur ≤ 200, fenêtre ≤ 300, balcon ≤ 800, pan de toit ≤ 600, cheminée ≤ 400 ; bâtiment assemblé ≤ 10 000. Priorité : **alpha** (Village, hôtel), pas pendant la refonte.

**44. Tenues du personnel** : planche presque transposable, voir la fiche §B. Priorité : **refonte maintenant**.

**45. Hôtel standard (3 étages)**
- On garde : rez-de-chaussée en pierre, 2 étages en bois sombre, balcon filant, 2 lucarnes éclairées, auvent d'entrée avec lanternes, porte-skis. C'est le bon niveau entre la location et le lodge de luxe.
- Écarts : la vue de côté est incohérente (elle devrait montrer le pignon). Le toit est trop plat (≈ 25°) : il faut 32-38°. L'enseigne passe en SurfaceGui. Échelle : porte de 7 studs, étages de 12 studs.
- Budget : ≤ 10 000 (assemblé avec le kit 43). Priorité : **alpha / Village**.

**46. Boutique de souvenirs**
- On garde : petit chalet en pierre et bois, vitrine éclairée, enseigne en bois, présentoir à cartes, banc (`MET_Decor_Bench_A` réutilisé), guirlande.
- Écarts : la vue de côté est incohérente (pignon absent). Le contenu de la vitrine devient un plan texturé (image originale, peu de géométrie). Le texte passe en SurfaceGui. Les cartes postales ne montrent aucune photo réelle.
- Budget : ≤ 4 000. Priorité : **alpha / Village**.

**47. Kiosque à crêpes et boissons chaudes**
- On garde : kiosque de 3 × 2 m (≈ 11 × 7 studs), grand volet relevé, comptoir éclairé, ardoise, tasses fumantes (particules), tonneaux, tables hautes, guirlande. Le comptoir est bien calé à hauteur de poitrine de l'avatar.
- Écarts : les prix de l'ardoise sont illisibles et passeront en SurfaceGui. L'auvent change entre la face et le côté. Le contraste chaud et froid est très bon (référence pour la buvette).
- Budget : kiosque ≤ 2 500, table haute ≤ 300, tonneau ≤ 300. Priorité : **alpha** (petit commerce, et un candidat pour un bouton « petit plus »).

**48. Gare de village et petit train**
- On garde : gare en pierre et bois avec horloge et quai couvert, locomotive rouge et voiture crème, crémaillère, chariot à bagages, butoir.
- Écarts : les proportions du train changent d'une vue à l'autre. La locomotive rappelle des modèles ferroviaires réels et doit être rendue générique. L'enseigne passe en SurfaceGui. Le train sera animé côté client, sans physique.
- Budget : gare ≤ 8 000, locomotive ≤ 3 000, voiture ≤ 2 500, module de voie de 8 m ≤ 200, chariot ≤ 800. Priorité : **après la refonte, avec le Village** (DEC-043).

**49. Jardin des neiges pour enfants**
- On garde : tapis roulant sous tunnel transparent, arches de slalom, ours en bois, cabane du moniteur, barrière basse.
- Écarts : la barrière multicolore enfreint la règle d'une seule couleur vive par objet (§20). On la fait en bois, avec des modules unis aux couleurs des pistes. Le tunnel est en `Glass` peu transparent, avec peu de pièces.
- Budget : module de tapis de 4 m ≤ 600, arche ≤ 300, barrière ≤ 200 par module, ours ≤ 800, cabane ≤ 2 500. Priorité : **après l'alpha** (spécialisation Familiale).

**50. Plaques d'achat d'Émile et empreintes** : voir la fiche §A. Priorité : **refonte maintenant**.

**51. Kit de chemins, clôtures et escaliers** (consigne : plus plat, à texturer)
- On garde : dalles pavées enneigées (droite, virage, croisement), escaliers en pierre de 5 marches et en bois, clôture en bois (droite, coin, portillon), muret, bordure de neige, lampadaire bas (proche de `MET_Decor_BollardLight_A`).
- Écarts : le dessin est plat. On texture avec `rustic_stone_wall_02` et `rough_wood` et on bisaute. Les modules font 4 m (≈ 14 studs) pour s'assembler.
- Usage : chemins du Village, et **bordures des emplacements de DEC-048** (le joueur voit où il peut construire).
- Budget : dalle ≤ 300, escalier ≤ 400, clôture ≤ 150, portillon ≤ 300, muret ≤ 250. Priorité : **alpha** (juste après la refonte).

**52. Vieux télésiège d'Émile (3 morceaux)** (consigne : les morceaux sont bons, la vue 3/4 est à ignorer)
- On garde :
  - le moteur rouillé à engrenages (≈ 1,2 m) ;
  - la poulie à 6 rayons tordue (Ø ≈ 1,8 m, ≈ 6,5 studs) ;
  - le siège double en bois fendu, vert sapin écaillé, armature tordue.
- Écarts : le siège n'a ni bras de suspente ni pince : il faut les ajouter pour qu'il se lise comme un télésiège. Il fait 2 studs par place, soit ≈ 4,5 studs. La gare suit la planche 30 (ruines) puis la 27 (gare réparée), pas la cabane perchée de la 3/4. La rouille utilise une texture Poly Haven CC0 en SurfaceAppearance (objets héros de l'histoire).
- Il faut une nouvelle couleur de palette « peinture vert sapin » (#3C6B4E proposé, clé `PaintFir`), à ajouter au moment du modèle.
- Budget : moteur ≤ 1 500, poulie ≤ 800, siège ≤ 900 ; avec les versions réparées, environ le double. Priorité : **alpha** (chapitres 2 et 3, DEC-049).

**53. Arche d'entrée de la station**
- On garde : 2 piliers en pierre, poutre en bois massif, lanternes, guirlande, sapins décorés, panneau d'altitude. Elle fait 8 × 6 m (≈ 29 × 21 studs).
- Écarts : `MET_Landmark_WelcomeArch_A` existe déjà (lot A). La planche sert à en faire une v2 plus massive. Les lettres sculptées et l'altitude passent en SurfaceGui. Il n'y a pas de route dans le jeu : l'arche se pose sur le chemin d'arrivée.
- Budget : ≤ 3 000. Priorité : **alpha, basse** (c'est l'amélioration d'un objet qui existe).

**54. Kit de rochers et falaises** (consigne : plus plat, à texturer)
- On garde : petit, moyen et gros rocher, amas, falaise droite et falaise d'angle raccordables, éperon, neige sur les faces du dessus.
- Écarts : le kit a déjà 5 rochers et 2 falaises (P2, P3). La planche est trop « low poly à facettes » (§23). On garde les grandes faces, mais avec des biseaux, un léger bosselage et la texture de roche. La couleur de la roche est `Rock` #7A7D84 (pas #8C8C88, réservé à la pierre de maçonnerie). Seuls l'**amas**, l'**éperon** et la **falaise d'angle** sont nouveaux.
- Budget : rocher de 600 à 1 200, amas ≤ 2 000, falaise ≤ 4 000. Priorité : **alpha, basse**.

**55. Kit de mobilier de chalet** (consigne : plus plat, à texturer)
- On garde la liste complète (salon, repas, chambre, décor) et le salon assemblé éclairé par le feu, très juste pour §8.
- Écarts : le dessin est plat avec des traits. On texture le bois, le cuir et le tissu. Le plaid rouge est la seule couleur vive. La « photo encadrée » utilise une image originale, aucun visage réel. Échelle : à recaler sur l'avatar de 5 studs (assise ≈ 1,6 stud, table ≈ 2,6 studs).
- Budget : meuble de 300 à 800, cheminée ≤ 1 200, salon complet ≤ 6 000. Priorité : **après l'alpha** (intérieurs ; chalets personnels bloqués par D9).

---

## A. Fiche de production : plaques d'Émile et empreintes de guidage (planche 50)

### A.1 Ce qui existe aujourd'hui (lu dans le code, rien n'est modifié)
- **Serveur** (`src/server/Services/PadService.luau`, `makePlaque`) : `Model` `Station/Pad_<PadId>` qui contient **une seule `Part`** « Plate » de 5 × 0,1 × 5 studs (2 m × `StudsPerMeter` 2,5), en `SmoothPlastic`. Elle est verte (80, 170, 90) pour la voie « chantier » (`Work`) et jaune (230, 190, 70) pour le « petit plus » (`Small`), sans collision. Attributs : `PadId`, `Lane`, `Price`, `HoldSeconds`, `Icon`, `Condition`, `State` (`Open` / `Locked`). Deux plaques au plus, aux emplacements `PadWork` (x 12, z −66 m) et `PadSmall` (x 28, z −66 m), soit 40 studs d'écart. La plaque achetée est **détruite** au `publish` suivant.
- **Client** (`src/client/UI/PadGuide.luau`) :
  - états d'affichage `Locked`, `TooExpensive`, `Ready`, `Holding` ;
  - panneau flottant à +8 studs, visible jusqu'à 100 studs (40 m) ;
  - « sur la plaque » = rayon de 5 studs ;
  - **empreintes** : 18 `Part` au plus, en `Neon`, couleur `Glow` #6FD0FF, de 0,9 × 0,08 × 1,5 studs ; un pas tous les 3,5 studs, en quinconce à ±0,6 ;
  - transparence des empreintes : 0,3 en temps normal, 0,65 pour une cible pâle, 0,05 pour l'indice des 10 s ; elles s'effacent à moins de 7,5 studs (3 m) ;
  - chevron flottant au-dessus de la cible, flèche au bord de l'écran.
- `tools/studio/` ne contient rien sur les plaques.
- La spécification UI (`docs/ui/REFONTE_UI.md` §5-6, maquettes validées par DEC-045) décrit un **disque de planches de Ø 3 m**, un anneau de couleur d'état et une lanterne. La planche 50 montre une **dalle carrée de 2 m** à coins de fer. C'est la question 1 ci-dessous ; la fiche suit la planche (carrée) et garde l'anneau et la lanterne de la maquette.

### A.2 Dimensions (studs)
| Pièce | Petit plus (`Small`) | Chantier (`Work`) |
|---|---|---|
| Dalle (bois + cadre de fer) | 6 × 6 × 0,4 (dessus à +0,15 au-dessus de la neige) | 8 × 8 × 0,4 |
| Anneau d'état (bande lumineuse, en retrait de 0,3 du bord) | 0,35 de large, 0,05 au-dessus du bois | 0,45 de large |
| Coins en fer forgé | 4 équerres de 1,2 × 1,2 | 4 équerres de 1,5 × 1,5 |
| Lanterne sur poteau | 1 lanterne, poteau de 4 studs, à 0,8 stud du coin arrière droit, hors de la dalle | **2 lanternes** (coins arrière) |
| Panneau flottant (existant) | +8 studs | +8 studs |
- Proposition au Lead et à l'ui-ux : le rayon « sur la plaque » de `PadGuide` (5 aujourd'hui) devient **demi-côté + 1** (4 pour `Small`, 5 pour `Work`). Les 40 studs entre les deux emplacements laissent la place aux lanternes.
- Avatar de 5 studs : la petite dalle fait 1,2 fois la hauteur de l'avatar (comme sur la planche, 2 m pour un avatar de 1,5 m), celle du chantier 1,6 fois.

### A.3 Matières et couleurs (Art Bible §20 et charte « Nuit de chalet » v0.3)
Une MeshPart par matière (§21), recolorées sur place. Il n'y a pas de SurfaceAppearance sur les pièces qui changent de couleur (§21, point 5).
| Pièce (suffixe) | Matière Roblox | Couleur |
|---|---|---|
| `_Wood` dalle de planches | `WoodPlanks` | selon l'état (ci-dessous) |
| `_Iron` cadre et coins rivetés | `Metal` | `Iron` #2A2D33 (contraste 12,8:1 sur la neige : c'est lui qui découpe la plaque de loin) |
| `_Glow` anneau d'état | `Neon` | selon l'état |
| `_Timber` poteau de la lanterne | `Wood` | `Timber` #4A3020 |
| `_Cage` lanterne | `Metal` | `Iron` #2A2D33 |
| `_Light` flamme | `Neon` (allumée) / `Glass` (éteinte) | #FFB65C allumée / `GlassDark` #2B3A4F éteinte |
| Icône et prix gravés | SurfaceGui sur la face du dessus (pas de texte en géométrie) | encre `Timber` #4A3020 ; cadenas et prix en `Locked` #7C879B quand c'est verrouillé |
Mesuré (contraste WCAG sur la neige #F4F7FB) : le vert `Pine` #6EE09A fait 1,5:1, l'or #FFC857 1,4:1 et la `Glow` #6FD0FF 1,6:1. Ces couleurs ne se lisent **pas seules sur la neige**. Elles sont donc toujours bordées par le fer sombre (plaque) ou par un contour Nuit (empreintes, §A.6).

### A.4 Les états et leur lecture à 3 m et à 30 m
Les états suivent ceux du code (`Locked`, `TooExpensive`, `Ready`, `Holding`) et y ajoutent l'état « achetée » de la planche, qui ne dure qu'un instant. Un état ne se lit jamais par la couleur seule : on combine **icône, lanterne allumée ou éteinte, anneau présent ou absent, mouvement**.

| État | Bois | Anneau | Lanterne | À 3 m (7,5 studs, sous les pieds) | À 30 m (75 studs) |
|---|---|---|---|---|---|
| **Verrouillée** (`Locked`) | gris `Locked` #7C879B | éteint (masqué) | éteinte | cadenas gravé, prix en gris, coins de fer | dalle grise sans lumière ; le panneau dit « cadenas + ★★ » |
| **À acheter, trop cher** (`TooExpensive`) | `WoodLight` #8A5A34 | Or #FFC857, transparence 0,6, fixe | éteinte | icône de l'objet et prix gravés, lueur dorée faible | dalle brune à liseré doré ; le panneau dit « encore 18 s » (la jauge qui se remplit reste sur le panneau) |
| **À acheter, disponible** (`Ready`) | `WoodLight` #8A5A34 | `Pine` #6EE09A, respiration lente (transparence 0,1 ↔ 0,35, période 1,6 s ; fixe si « réduire les mouvements ») | **allumée** + 1 `PointLight` (#FFB65C, portée 12, luminosité 1,5) | anneau vert vivant, flamme | **la lanterne allumée**, le liseré vert, le chevron et les empreintes qui y mènent |
| **Achat en cours** (`Holding`, plus de 50 €) | `WoodLight` | `Lantern` #FFB65C, opaque | flamme qui grandit (taille × 1,5) | l'anneau passe à l'orange chaud | — |
| **Achetée** (instant, environ 1,2 s) | bois clair #B9824F (`WoodLight` de la charte) | éteint | encore allumée 0,6 s | tampon « Émile » (image SurfaceGui, encre `Red` #C8282E à 30 % de transparence) | — |
- La plaque achetée s'enfonce ensuite dans la neige (−0,6 stud en 0,6 s, bouffée de poudreuse `Purchase`), puis l'objet sort (REFONTE_UI §6). Comme le serveur détruit la plaque achetée, cet état doit être joué par une **copie locale** côté client (proposition à l'ui-ux).
- Lumière : une seule `PointLight` par plaque, seulement pour `Ready` et `Holding`. Deux plaques au plus, donc dans la règle des lumières (§27.4).
- Manette et télévision : la lecture de loin repose sur la lanterne (verticale et lumineuse) et sur le panneau flottant existant (prix ≥ 28 px en 720p). Le dessus de la dalle est très écrasé par la perspective au-delà de 20 m. La gravure n'est utile qu'à moins de 10 m.

### A.5 Modèles à produire (noms, budgets)
| Modèle | Pièces | Budget |
|---|---|---|
| `MET_Pad_Plate_Small` | `_Wood`, `_Iron`, `_Glow` | ≤ 400 triangles |
| `MET_Pad_Plate_Work` | `_Wood`, `_Iron`, `_Glow` | ≤ 500 |
| lanterne intégrée à la plaque (voir Art Bible §29) | `_Timber`, `_Cage`, `_Light` | ≤ 250 |
| `MET_Pad_Footprint_A` | semelle et talon séparés en un seul maillage, plus le contour | ≤ 60 |
| `MET_Pad_GuideArrow_A` (dernière empreinte, flèche au sol vers la plaque) | un seul maillage | ≤ 40 |
- Proposition au Lead (PadService) : cloner un modèle de `ReplicatedStorage` au lieu de créer la `Part`. Proposition à l'ui-ux (PadGuide) : poser les couleurs d'état **localement** (`TooExpensive` et `Ready` ne sont connus que du client).
- Le même langage visuel pourra servir aux **emplacements de DEC-048** : une dalle grise « libre » avec un contour bleu glacier, comme dans `CINEMATIQUE_OUVERTURE_V2.md`.

### A.6 Empreintes de guidage
- **Forme** : un maillage d'empreinte de chaussure, semelle et talon séparés, de 1,1 × 1,8 studs (au lieu du pavé de 0,9 × 1,5), à plat à +0,05 stud. Un **maillage plutôt qu'un décalque** : le décalque ne brille pas et `Neon` exige une forme pleine.
- **Couleur** : on garde la `Glow` #6FD0FF de la charte (cyan, distinct du bleu des pistes #2F6FD6, que les jalons utilisent déjà). On ajoute un **contour** : une 2e empreinte plus grande de 0,15 stud, 0,02 stud plus bas, en `SmoothPlastic` `Night` #1B2A4E, transparence 0,4. Elle donne un contraste de 13:1 sur la neige. À tester en Studio côte à côte avec la variante de la planche (`Neon` #2F6FD6 sans contour), en qualité haute et basse.
- **Espacement** : on garde celui du code (un pas tous les 3,5 studs, quinconce à ±0,6, 18 au plus). Les deux premières empreintes, près de l'avatar, ont une transparence de +0,3 (fondu). La dernière avant la plaque est remplacée par `MET_Pad_GuideArrow_A`.
- **Brillance** : une vague qui part de l'avatar vers la plaque. Transparence = base + 0,2 × sin(2π × (t / 1,2 − i / 6)), calculée dans la boucle existante à 10 Hz (pas de boucle par image, pas de Tween par empreinte). Base : 0,3 en temps normal, 0,65 pour une cible pâle, 0,05 pour l'indice des 10 s (amplitude de la vague 0,1). Si « réduire les mouvements » est actif : pas de vague.
- Coût : 36 pièces côté client au plus (18 empreintes et 18 contours), uniquement pendant le Réveil.

---

## B. Fiche courte : tenues du personnel (planche 44)

**Méthode sans modélisation** : PNJ R15 avec `BodyColors` (torse et bras = veste, jambes = pantalon, tête = teintes de peau variées) et **un couvre-chef** par métier. Il faut seulement 3 accessoires, chacun ≤ 300 triangles : `MET_Char_Helmet_A` (casque avec masque), `MET_Char_Beanie_A` (bonnet), `MET_Char_Goggles_A`. Plus tard, en v1, les vues à plat de la planche se transposent presque telles quelles en **vêtements classiques** (Shirt/Pants, gabarit 585 × 559) : bandes, croix, logo. Le logo dépend de la question 2.

| Métier (poste) | Veste | Pantalon | Tête | Détails v1 (vêtement classique) |
|---|---|---|---|---|
| Pisteur-secouriste | `Red` #C8282E | #1A1A1A | casque `Red` #C8282E (variante gris `Roof` #3B3F46) + masque | croix blanche #F2F2EE dans le dos, petite croix sur la poitrine. Blanc sur rouge seulement : jamais rouge sur blanc (emblème protégé) |
| Moniteur de ski | `PisteBlue` #2F6FD6 | #1A1A1A | casque #2F6FD6 + masque à verre bleu, gants bleus | emblème montagne blanc dans le dos (avec le nom selon la question 2) |
| Perchman (téléski) | `Orange` #E8772E haute visibilité | #1A1A1A | bonnet #E8772E | bandes réfléchissantes gris clair #D8DDE3 au torse et aux bras |
| Conducteur de dameuse | combinaison `Steel` #8E959C (une seule couleur) | idem | casque `Roof` #3B3F46 + masque, gants gris | bandes `Yellow` #F2C230 aux bras, au torse et aux chevilles (la planche montre un jaune-vert fluo, hors palette) |
**Postes de la refonte (CrewService : `Tickets`, `Rental`, `Bar`), absents de la planche** : proposition d'une « tenue d'accueil » dans le même esprit.
- **Léa, au guichet** : doudoune `Night` #1B2A4E, écharpe crème `FabricCream` #EDE3CF, pantalon #3B3F46, **bonnet de laine `Red` #C8282E avec le crayon** (CINEMATIQUE_OUVERTURE_V2 : « crayon dans le bonnet »).
- **Location** : même doudoune, bonnet `PisteBlue`.
- **Buvette** : pull crème #EDE3CF, tablier `Red` #C8282E.
- Les métiers « futurs » de l'onglet Équipe (moniteur, pisteur, conducteur) reprennent le tableau ci-dessus. La compétence `EQU-06 Uniformes d'Émile` pourrait débloquer une variante d'époque (vestes `PaintFir` #3C6B4E, écusson), ce qui fait le lien avec le télésiège de 1962.
- Lisibilité : une seule couleur vive par personne, et une silhouette de tête distincte par famille (casque rond = pistes, bonnet = accueil et remontées).

## Questions pour le créateur (2 au plus)
1. **Forme de la plaque d'achat** : la planche 50 montre une dalle **carrée** en bois et fer, la maquette validée un **disque** de Ø 3 m. Recommandation de l'Art : la dalle carrée de la planche, avec l'anneau et la lanterne de la maquette, et une lueur **verte** pour « disponible », comme dans la charte (l'or reste pour « trop cher, se remplit »). La planche montre une lueur dorée.
2. **« ALPIKA »** devient-il le nom affiché de la station (dos des moniteurs, arche d'entrée, hélicoptère, podium) ? Sinon, on n'utilise que l'emblème de la montagne, sans texte. Le point du 2026-12-07 (`point-art-priorites-2026-12-07.md`) excluait encore ALPIKA du jeu.
