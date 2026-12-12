# Nouveau début : économie des 15 premières minutes (DEC-137, DEC-139, DEC-140)

Dernière mise à jour : 2026-12-12 (v1.8 : DEC-167, pourboire à paliers et car doré, §14 ; v1.7 : DEC-166, 2e guichet après le carnet et téléski par la fiche, §13.10 ; v1.6 : DEC-165, 1re amélioration du téléski en plaque vers 2-3 min, §13.9 ; v1.5 : Léa vers 6 min, demande du créateur, §13.8 ; v1.4 : DEC-163, part automatique au guichet, €/s des plaques, §13 ; v1.3 : DEC-162, coup de pouce de l'ouverture et 7 prix, §12 ; v1.2 : DEC-144, ARCHE-R appliqué, carte des 6 heures courbe B allumée, branchements §11.5 ; v1.1 : DEC-143)
Auteur : game-economy-designer, relecteur des valeurs de `NOUVEAU_DEBUT_PLAN_PRECIS.md` (§4 et §6).
Statut : **validé par le créateur** (DEC-143, 2026-12-11 : oui aux 3 questions du §9), simulation **exécutée localement**. Rien n'a changé en jeu : les valeurs sont dans `src/shared/Config/EconomyNewStart.luau` (`Provisional = false`), un module que **rien ne lit** (il sera branché seulement si `Features.NewStart = true`). Les % de visiteurs des quartiers sont prêts à brancher : la courbe B est recalée (DEC-144, ARCHE-R, garde-fou `QuartersNeedRenownResplit = false`, §11).

Simulateur : `py -3 -I -X utf8 tools/validation/economy_onboarding_sim.py` (section 5 « NOUVEAU DÉBUT »). Sa sortie est au §10.

---

## 0. En une page

| Question | Réponse |
|---|---|
| 1. Heures du §4 | Piste 0:07, arche 0:13, café 0:57, cinématique 1:21 → 2:08. C'est à ±15 s du plan, **sauf le « 1er client après le café »** : 1:07 au lieu de 1:33. Le §4 est à recaler (§2). |
| 2. Café et guichet | **Option (a)** : aucun prix ne change. Le joueur encaisse d'abord les 4 skieurs de l'ouverture, puis répare le café avec cet argent. Les options (b) et (c) lancent la cinématique à 0:33, après un seul client. |
| 3. Salve de 2:22 | **Prime du café ramenée de 4 000 à 1 500 €** (nouveau départ seulement). Les 2 500 € retirés vont à l'embauche de Léa, donc le total des primes ne change pas. Résultat : 3 960 € en poche à la fin du carrousel au lieu de 5 930 €, et 2 achats d'affilée au lieu de 4. |
| 4. Skieurs avant la location | **Ils arrivent avec leurs skis** et paient le forfait seul, comme ceux de l'ouverture. Sinon, 2 skieurs repartent dès la 2e minute. |
| 5. Quartiers 6 à 10 | **Décidé (DEC-143)** : niveaux **48, 51, 54, 57 et 60 de l'arche**, **avec** +3, +4, +5, +6 et +7 % de visiteurs, courbe B allumée à la sortie. Simulé au §11 : tels quels, ces % **accélèrent l'argent** ; avec la renommée recalée (ARCHE-R), ils restent dans le saut. **ARCHE-R choisi (DEC-144) et appliqué** dans `EconomyRenown`. |
| Rythme visé par le créateur | Café 0:57, cinématique finie à 2:08, **Léa à 10:55**, **carnet et Fête ×2 à 12:24** (joueur moyen). |

Questions pour le créateur : §9.

---

## 1. Ce que la simulation modélise

C'est la même base que la simulation de l'accueil (DEC-108, v1.4) : arrivées par accumulateur, 20 s de marche des clients, 2,5 s par client servi à la main, Léa à 15 clients par minute, forfait 500 €, location 300 €, café et 1re étoile. **Quatre choses sont nouvelles :**

- **Le joueur a une position.** Il se déplace entre les points du §2.1 du plan précis à 8 m/s (`Movement.BaseWalkSpeed`, 20 studs/s), avec 15 % de détour (hypothèse). Chaque achat prend 3 s : la plaque ou la fiche, puis la scène de croissance de 2 s.
- **L'ordre du nouveau début.** Les arrivées commencent à Welcome1 (la navette). Avant la fin de la cinématique, seules trois plaques existent : OpenSlope, Welcome1 et CafeCrepes. La Lueur mène ensuite au guichet. OpenTBar est **accordé** à la fin de la cinématique, avec la prime « Ouvre ta station » (+1 000 €). Le téléski est fermé avant : les skieurs paient au guichet, puis attendent à la gare.
- **Léa arrive à sa place dans l'ordre conseillé** (DEC-137 point 8). Avant elle, comme aujourd'hui, la patience est infinie et les arrivées s'arrêtent à 12 clients en attente. La Fête ×2 (300 s) part à l'achat du carnet (`Daily.FirstPartyAtNotebook`).
- **Trois profils** : moyen (3 s par achat, carrousel de 20 s) ; rapide (2 s par achat, il saute la cinématique après 10 s, carrousel de 5 s) ; flâneur (marche ×0,75, 5 s par achat plus 3 s d'hésitation).

**Ce qui n'est pas modélisé :** l'itinéraire réel autour du sapin et de la file (seulement les 15 % de détour), les objectifs d'après la 1re étoile, l'XP et la dameuse. Les heures sont donc à **±15 s**, à confirmer en Play.

La simulation historique (`simulate`, `PROPOSAL`) **n'a pas changé**. Cinq autres simulateurs l'importent, et elle décrit le jeu tant que le drapeau est éteint. Ses 28 contrôles passent toujours.

## 2. Heures du §4 : vérification et recalage

| Étape | Plan (§4) | Simulation, proposition retenue | Écart | Variante (a) du plan, telle quelle |
|---|---|---|---|---|
| OpenSlope | 0:08 | **0:07** | −1 s | 0:07 |
| Welcome1 | 0:12 | **0:13** | +1 s | 0:13 |
| CafeRepair | 0:56 | **0:57** | +1 s | 0:59 |
| Counter (1er client après le café) | 1:33 | **1:07** | **−26 s** | 1:09 |
| Cinematic (départ) | 1:35 | **1:21** | −14 s | 1:10 |
| LiftOpen (fin) | 2:22 | **2:08** | −14 s | 1:57 |

**Pourquoi le « 1er client après le café » arrive plus tôt.** Le 1er skieur régulier (2,2 par minute après Welcome1) atteint le guichet vers 1:07. Le plan supposait 1:33. Avec le déclencheur du plan (1er client, 45 s), la cinématique partirait donc à **1:10**, 11 s seulement après le café, et 25 s plus tôt que prévu.

**Recalage proposé** (déclencheur `CinematicTrigger`) :
- un skieur est envoyé par la réparation du café (`PadSkiers.CafeCrepes = {20}`, 20 s de marche) : c'est le 1er client du café ;
- la cinématique part au **2e** client encaissé après le café (`servedAfter = 2`), au plus tard **40 s** après le café, et dans tous les cas à **2:10** ;
- le 4e skieur de l'ouverture marche **36 s au lieu de 38 s**. Cela supprime une attente de 16 s entre 0:38 et 0:54.

Résultat : la cinématique dure de 1:21 à 2:08, le joueur voit le premier client du café avant l'histoire, et aucune attente ne dépasse 14 s.

**Heures à reporter dans `NewStart.StepOrder`** (champ `plannedSeconds`, analytics seulement) : OpenSlope 7, Welcome1 13, CafeRepair 57, Counter **67**, Cinematic **81**, LiftOpen **128**.

## 3. Ordre café et guichet : option (a)

Il y a 900 € en poche après Welcome1, et le café coûte 2 500 €.

| Variante | Café | Cinématique | En poche à la fin du carrousel | Achats d'affilée | Léa | Carnet | Plus longue attente (0:08 à 3:00) |
|---|---|---|---|---|---|---|---|
| (a) plan du Lead, prix d'aujourd'hui | 0:59 | 1:10 → 1:57 | 5 930 € | 4 | 10:23 | 12:02 | 16 s |
| (b1) café offert | 0:22 | **0:33** → 1:20 | 6 430 € | 4 | 9:26 | 11:08 | 12 s |
| (b2) café à 900 € | 0:22 | **0:33** → 1:20 | 5 530 € | 4 | 9:37 | 11:20 | 12 s |
| (c) départ à 2 600 € | 0:22 | **0:33** → 1:20 | 5 530 € | 4 | 9:37 | 11:20 | 12 s |
| **Retenue** : (a) + §2 + §4 | **0:57** | **1:21 → 2:08** | **3 960 €** | **2** | **10:55** | **12:24** | **14 s** |

**Choix : (a).** Trois raisons :
1. **La 1re leçon est la bonne.** On encaisse 4 skieurs (quatre « dring »), puis on paie le café avec l'argent gagné. Avec (b) ou (c), le 3e cadeau d'affilée ne coûte rien et n'apprend rien.
2. **La cinématique arrive à son heure.** Avec (b) ou (c), elle part à 0:33, après **un seul** client : le joueur n'a presque pas joué avant l'histoire.
3. **Aucun changement d'argent ni de Config.** L'aller-retour guichet puis café fait environ 36 m, soit 5 s de marche. L'ordre des **plaques** reste celui du Studio Director : piste, arche, café.

Les prix de l'arche ne bougent pas (contrôle : Welcome1 à Welcome10 = 600, 1 700, 2 000, 900, 1 220, 1 730, 2 460, 2 000, 4 000, 7 040 €, lus dans la Config).

## 4. Salve de 2:22 : la lisser

Avec les primes d'aujourd'hui, le joueur sort du carrousel avec **5 930 €** et achète 4 choses d'affilée. Le plan, qui comptait autrement, estimait environ 6 500 €. Cet argent vient surtout de la prime du café : 4 000 €, presque 2 minutes de recette à ce moment-là.

**Proposition** (nouveau départ seulement, `EconomyNewStart.Objectives`) :

| Prime | Aujourd'hui | Nouveau départ | Moment |
|---|---|---|---|
| TraceSlope (piste) | 500 € | 500 € | 0:07 |
| OpenStation (téléski accordé) | 1 000 € | 1 000 € | 2:08 |
| BuildRental (location) | 500 € | 500 € | 2:34 |
| **BuildCafe** (café) | **4 000 €** | **1 500 €** | 0:57 |
| **HireFirst** (nouvel objectif : « Embauche ta 1re employée ») | — | **2 500 €** | 10:55 |
| Total | 6 000 € | 6 000 € | déplacées, pas ajoutées |

**Effet :**
- 3 960 € en poche à la fin du carrousel : la location et Welcome2 tout de suite, puis Welcome3 26 s plus tard ;
- 2 achats d'affilée au lieu de 4 ;
- l'argent ne s'entasse jamais plus de 5 s (variante (a) : 10 s).

Les 2 500 € reportés à l'embauche de Léa paient tout de suite la 1re amélioration du guichet (2 500 €, proposée 20 s après elle).

**Repli sans nouvel objectif** (variante R0, simulée) : on retire simplement les 2 500 €. Léa reste à 10:55 et le carnet passe à 12:37, ce qui est encore dans les cibles. Le Lead choisit selon le coût du nouvel objectif (une condition « StaffHired » et un texte).

## 5. Ordre de 3:00 au carnet, et buvette

Ordre conseillé (plaque au sol ou flèche qui pulse ; mêmes identifiants, mêmes prix) :

> location, Welcome2, Welcome3, TBar1, Welcome4, TBar2, TBar3, Welcome5, TBar4, Welcome6, TBar5, Welcome7, CafeCounter, Welcome8, NewSkis, TBar7, TBar8, TBar6, **buvette**, CafeStove, Welcome9, RentalLevel2, **Léa**, CashRegister, SecondCounter, (apparence du guichet), PayTerminal, Welcome10, **carnet** ; puis garage et dameuse.

- Les pastilles du téléski sont réparties entre les Welcome : la file du téléski ne dépasse jamais 2 skieurs, 90 s après l'ouverture.
- CashRegister et PayTerminal équipent Léa : ils passent après elle.
- Le garage et la dameuse passent **après le carnet**, comme le demande le plan (point 13).
- Au carnet, la station a les 31 plaques Work d'aujourd'hui, avec le même multiplicateur d'arrivées (×11,81). La courbe d'après le carnet démarre donc au même endroit.

**La buvette** est le petit endroit **existant `MulledWineStand`** : part de 25 %, 400 € la vente. Il n'y a donc aucun nouvel identifiant sauvegardé. Son prix actuel, 30 000 €, vaut 3,4 min de recette vers 9 min.

- **Proposition : 9 000 €** pour un nouveau départ (environ 1 min de recette à 9:21, un prix d'« étape »). C'est elle qui fait passer Léa de 10:01 à 10:55 et le carnet de 11:43 à 12:24.
- Effet sur la suite : la buvette arrive environ 1 h plus tôt que dans le simulateur long (1 h 21). Cela fait à peu près 350 000 € de plus à 1 h 21, soit environ 2 min de recette d'avance. C'est négligeable sur 6 heures. Estimation à la main, sans simulation.
- **Repli sans changement de prix** (variante Rb, simulée) : la buvette à 30 000 € juste après le carnet, comme 1er but de la Fête ×2. Léa arrive alors à 10:01 et le carnet à **11:43**, un peu avant la cible « 12-15 min ».

## 6. Skieurs avant la location : équipés

**Recommandation.** Tant que la location n'existe pas, les skieurs arrivent **avec leurs skis** et paient le forfait seul, comme les 4 de l'ouverture. La règle « 1 skieur sur 2 sans matériel » démarre à la pose de la location (2:34).

- Si ces skieurs repartaient (variante R-), 2 d'entre eux partiraient entre 1:00 et 2:34. Le joueur verrait des clients tourner le dos pendant qu'il découvre le jeu (anti-frustration) ; Léa et le carnet arriveraient aussi 13 et 14 s plus tard.
- L'argent ne change presque pas : la location n'existe pas encore, donc elle ne rapporte rien à personne.
- **Code** (Lead) : `VisitorRules.NeedsRental` renvoie `false` tant que la station n'a pas de location, et seulement si `Features.NewStart` est allumé. Valeur : `EconomyNewStart.EquippedBeforeRental = true`.

## 7. Quartiers 6 à 10 (§6.7 du plan)

Aujourd'hui, les 5 quartiers (8 maisons chacun) sortent aux **paliers de renommée** 6 à 10 de la courbe B, avec +3, +4, +5, +6 et +7 % de visiteurs. Ces % sont pris **dans** le saut de renommée (DEC-098, option A). La courbe B est éteinte : ils ne sortent donc jamais.

Heures des niveaux de l'arche dans le simulateur long (`economy_v1_content_sim`, lu en lecture seule par un script temporaire ; niveau = les 10 plaques du début + les pastilles suivantes) :

| Niveau de l'arche | Rapide | **Moyen** | Flâneur |
|---|---|---|---|
| 36 | 2 h 50 | 3 h 17 | 3 h 45 |
| 42 | 3 h 13 | 3 h 47 | 4 h 24 |
| 48 | 3 h 47 | **4 h 30** | 5 h 15 |
| 51 | 4 h 14 | **5 h 07** | 6 h 09 |
| 54 | 4 h 32 | **5 h 31** | 6 h 43 |
| 57 | 4 h 49 | **5 h 55** | 7 h 15 |
| 60 | 5 h 04 | **6 h 16** | 7 h 50 |

**Recommandation (option Q1) : niveaux 48, 51, 54, 57 et 60 de l'arche** (étape E), sans aucun % de visiteurs tant que la courbe B est éteinte. Trois raisons :
- **même règle que le reste du village** : c'est l'arche qui fait pousser le village (DEC-137 point 4). Le serveur déduit le quartier des pastilles déjà sauvegardées, sans nouvelle sauvegarde ;
- **ils tombent dans les creux** de la carte des 6 heures (moyen : 4 h 00 → 4 h 29 → 5 h 01, puis 4 h 47 → 5 h 16) : une nouveauté visible toutes les 25 min environ, de 4 h 30 à 6 h 16 ;
- **sans % de visiteurs, l'économie ne bouge pas** : aucun simulateur long à refaire. Il faut seulement vérifier la beauté des maisons avec `economy_beauty_sim.py` au lot 5, si la beauté rapporte de l'argent (BEAUTE_QUI_RAPPORTE).

**Autres options :**
- **Q2** : niveaux 36, 42, 48, 54 et 60 (hypothèse du Lead, étapes D et E). Plus régulier : environ un quartier toutes les 45 à 60 min, de 3 h 17 à 6 h 16. Mais seulement 2 quartiers dans le creux de 4 h à 6 h.
- **Q3** : au nombre de clients (10 000, 15 000, 20 000, 30 000, 40 000). C'est indépendant des achats, mais l'École niveau 2 (20 000) et l'aurore (30 000) utilisent déjà ces seuils : deux nouveautés tomberaient en même temps.
- **Avec les % actuels** (+25 % au total, sans courbe B) : c'est de la recette en plus pendant la dernière heure. Il faudrait refaire la carte des 6 heures, et le joueur rapide finirait plus tôt. **Déconseillé.**

**Si la courbe B est allumée un jour,** il faudra relancer `economy_curve_b_sim.py`. Les % reprendraient leur place dans le saut de renommée, mais ils seraient ouverts par l'arche, et non plus par les paliers.

**Réponse du créateur (DEC-143)** : niveaux 48 à 60 de l'arche, **avec** les % de visiteurs, et courbe B allumée à la sortie. Ces valeurs sont maintenant dans `EconomyNewStart.Quarters` ; la simulation avec la courbe B allumée est au §11.

## 8. Ce qui est écrit, ce qui reste à faire

| Où | Quoi | Statut |
|---|---|---|
| `src/shared/Config/EconomyNewStart.luau` | départ, prix du café et de la buvette, 5 primes, skieurs de l'ouverture et du café, déclencheur, skieurs équipés, ordre, après le carnet | **généré**, `Provisional = false` depuis DEC-143, lu par rien ; contrôle Config ↔ sim : « identiques » |
| `src/shared/Config/EconomyNewStart.luau` (2026-12-11, DEC-143) | `Quarters` (niveaux 48 à 60 de l'arche, +3 à +7 %) et garde-fou `QuartersNeedRenownResplit` (`false` depuis DEC-144) | **généré**, lu par rien ; contrôles N1 à N6 de `economy_newstart_quarters_sim.py` |
| `tools/validation/economy_onboarding_sim.py` | section 5 : 8 variantes, 3 profils, 17 contrôles ajoutés (45 au total) | **exécuté localement**, tout passe |
| Lead, lot 4 | brancher `EconomyNewStart` derrière `Features.NewStart` : primes, objectif `HireFirst`, `PadSkiers.CafeCrepes`, `OpeningSkiers`, déclencheur, `NeedsRental`, prix de pose de la buvette, ordre conseillé | à faire |
| Lead, plan précis §4 | reporter les heures du §2 (`plannedSeconds`) et le déclencheur | à faire (fichier du Lead) |
| Narration | 1er client du café (réplique facultative) ; prime de Léa (texte de l'objectif) | à faire si retenu |
| Lead, lot 5 | quartiers déduits des pastilles de l'arche (`Upgrades.WelcomeSign`, 3 lignes) : maisons qui sortent ; % de visiteurs par l'arche (garde-fou levé, DEC-144 ; règles au §11.5) | à faire |

## 9. Questions pour le créateur (répondues : DEC-143, oui aux 3)

1. **Prix de la buvette** pour un nouveau départ : **9 000 €** au lieu de 30 000 €. Elle arrive alors avant Léa, et le carnet tombe à 12:24. Sinon, on garde 30 000 € et elle vient juste après le carnet ; le carnet tombe alors à 11:43, un peu avant « 12-15 min ».
2. **Prime du café** ramenée de 4 000 à 1 500 €, et **+2 500 € à l'embauche de Léa** (nouvel objectif). Ce n'est pas un prix, mais cela change ce que le joueur reçoit. Le total reste le même.
3. **Quartiers 6 à 10** : par l'arche, aux niveaux 48 à 60, sans % de visiteurs (Q1, conseillé) ; ou aux niveaux 36 à 60 (Q2) ; ou au nombre de clients (Q3). C'est lié à la question déjà ouverte : **allume-t-on la courbe B avant la sortie ?**
4. Pour information : Léa à **10:55** et le carnet à **12:24** pour le joueur moyen. Le joueur sert donc **81 clients à la main** avant Léa : c'est le prix de « Léa à 10-12 min ». Le guichet suit sans peine (24 clients/min à la main pour 11 à 14 arrivées/min), mais **le Play devra dire si c'est trop long**.

## 10. Sortie de la simulation (2026-12-11)

Commande : `py -3 -I -X utf8 tools/validation/economy_onboarding_sim.py`, depuis la racine du dépôt. Code de sortie : 0.

```
=== NOUVEAU DÉBUT (DEC-137) : OpenSlope, Welcome1, café, guichet, cinématique, téléski ===

 variante                                                                 | piste |    W1 |  café | guich. |  ciné |   fin | en poche | salve |   Léa | carnet | perdus | +long
 a  : plan du Lead, prix et primes d'aujourd'hui (café 2 500 €, prime 4 000 €) |  0:07 |  0:13 |  0:59 |   1:09 |  1:10 |  1:57 |   5930 € |     4 | 10:23 |  12:02 |      0 |  16 s
 b1 : café offert (0 €), sinon comme a                                    |  0:07 |  0:13 |  0:22 |   0:32 |  0:33 |  1:20 |   6430 € |     4 |  9:26 |  11:08 |      0 |  12 s
 b2 : café à 900 €, sinon comme a                                         |  0:07 |  0:13 |  0:22 |   0:32 |  0:33 |  1:20 |   5530 € |     4 |  9:37 |  11:20 |      0 |  12 s
 c  : départ 2 600 €, sinon comme a                                       |  0:07 |  0:13 |  0:22 |   0:32 |  0:33 |  1:20 |   5530 € |     4 |  9:37 |  11:20 |      0 |  12 s
 RETENUE : a + prime café 1 500 € (2 500 € à Léa) + client du café + 2e client |  0:07 |  0:13 |  0:57 |   1:07 |  1:21 |  2:08 |   3960 € |     2 | 10:55 |  12:24 |      0 |  14 s
 retenue sans l'objectif de Léa (prime du café 1 500 €, 2 500 € supprimés) |  0:07 |  0:13 |  0:57 |   1:07 |  1:21 |  2:08 |   3960 € |     2 | 10:55 |  12:37 |      0 |  14 s
 retenue, buvette à 30 000 € après le carnet (repli sans changement de prix) |  0:07 |  0:13 |  0:57 |   1:07 |  1:21 |  2:08 |   3960 € |     2 | 10:01 |  11:43 |      0 |  14 s
 retenue, mais les skieurs sans skis repartent avant la location          |  0:07 |  0:13 |  0:57 |   1:07 |  1:21 |  2:08 |   3960 € |     2 | 11:08 |  12:38 |      2 |  14 s

--- Proposition retenue, joueur moyen : chronologie jusqu'au carnet ---
  temps | achat          |    prix | en poche après | arrivées/min
   0:07 | OpenSlope      |     0 € |         1500 € |          1.5
   0:13 | Welcome1       |   600 € |          900 € |          2.2
   0:57 | CafeCrepes     |  2500 € |         1900 € |          2.2
   1:07 |    1er client encaissé après le café
   1:21 |    cinématique « L'héritage » (3 s + 44 s)
   2:08 |    OpenTBar accordé (+1 000 €), téléski ouvert ; puis carrousel (20 s)
   2:34 | RentalCabin    |   800 € |         3660 € |          2.2
   2:44 | Welcome2       |  1700 € |         1960 € |          3.2
   3:10 | Welcome3       |  2000 € |         2080 € |          4.6
   3:22 | TBar1          |   500 € |         1580 € |          4.6
   3:34 | Welcome4       |   900 € |          680 € |          5.1
   3:55 | TBar2          |   700 € |         2700 € |          5.1
   3:59 | TBar3          |  1000 € |         1700 € |          5.1
   4:11 | Welcome5       |  1220 € |          480 € |          5.6
   4:30 | TBar4          |  1520 € |          850 € |          5.6
   4:53 | Welcome6       |  1730 € |          480 € |          7.0
   5:20 | TBar5          |  2210 € |          460 € |          7.0
   5:29 |    1re étoile (+4 000 €)
   5:36 | Welcome7       |  2460 € |         2530 € |          8.9
   5:58 | CafeCounter    |  3500 € |         1220 € |          8.9
   6:17 | Welcome8       |  2000 € |          740 € |         11.2
   6:39 | NewSkis        |  1500 € |         2280 € |         11.2
   6:54 | TBar7          |  3500 € |          960 € |         11.2
   7:20 | TBar8          |  5000 € |           60 € |         11.2
   8:14 | TBar6          |  7500 € |          410 € |         11.2
   9:21 | Buvette        |  9000 € |          830 € |         11.2
   9:48 | CafeStove      |  4500 € |          580 € |         11.2
  10:12 | Welcome9       |  4000 € |          280 € |         14.1
  10:39 | RentalLevel2   |  5500 € |          330 € |         14.1
  10:55 | HireTickets    |  3000 € |         3630 € |         14.1
  10:59 | CashRegister   |  1500 € |         3280 € |         14.1
  11:13 | SecondCounter  |  6000 € |         1080 € |         14.1
  11:21 | LookCounter    |  2500 € |          480 € |         14.1
  11:43 | PayTerminal    |  4500 € |          530 € |         14.1
  12:18 | Welcome10      |  7040 € |         1090 € |         17.7
  12:24 | Notebook       |     0 € |         2990 € |         17.7
  12:35 | Garage         |  4300 € |         2490 € |         17.7
  12:39 | GroomerRestart |  4300 € |          490 € |         17.7
 servis 107 (à la main 81) ; perdus 0 ; en poche : 1:00 1900 €, 2:00 2960 €, 3:00 3020 €, 5:00 480 €, 10:00 1680 €

 Profils : moyen : café 0:57, ciné 1:21-2:08, Léa 10:55, carnet 12:24 ; rapide : café 0:56, ciné 1:20-1:33, Léa 10:10, carnet 11:43 ; flâneur : café 1:05, ciné 1:29-2:16, Léa 12:53, carnet 13:58

=== Contrôles du nouveau début ===
 [OK] §4 : OpenSlope et Welcome1 à ±15 s du plan (0:08, 0:12) et dans leurs fenêtres : 0:07, 0:13
 [OK] §4 : café à ±15 s du plan (0:56) et dans sa fenêtre 0:45-2:00 : 0:57 (variante a : 0:59)
 [OK] §4 recalé (NOUVEAU_DEBUT_ECONOMIE §2) : 1er client après le café entre 1:00 et 1:30, <= 45 s après le café : 1:07
 [OK] §4 recalé : cinématique entre 1:10 et 1:40 (au plus tard 2:10), téléski ouvert avant 3:00, 3 profils : moyen 1:21-2:08 ; rapide 1:20-1:33 ; flâneur 1:29-2:16
 [OK] créateur : café dans les 2 à 3 premières minutes (moyen au plus tard 2:00 ; 3 profils au plus tard 3:00) : moyen 0:57 ; rapide 0:56 ; flâneur 1:05
 [OK] créateur : Léa entre 10:00 et 12:00 (moyen) ; entre 7:30 et 15:00 (rapide, flâneur : x0,75 et x1,25) : moyen 10:55 ; rapide 10:10 ; flâneur 12:53
 [OK] créateur : carnet et Fête x2 entre 12:00 et 15:00 (moyen) ; entre 9:00 et 18:45 (rapide, flâneur) : moyen 12:24 ; rapide 11:43 ; flâneur 13:58
 [OK] 0:08-3:00 : aucune attente > 15 s entre deux récompenses (moyen, rapide ; flâneur 20 s), hors cinématique : moyen 14 s ; rapide 14 s ; flâneur 19 s (variante a : 16 s)
 [OK] salve lissée : au plus 4 000 € en poche à la fin du carrousel, au plus 3 achats d'affilée : 3960 € et 2 achats (variante a : 5930 € et 4)
 [OK] de l'ouverture du téléski au carnet : jamais plus de 90 s sans achat (moyen) : plus long 67 s ; 29 achats
 [OK] l'argent ne s'entasse pas : jamais plus de 10 s avec 1 000 € de plus que l'achat conseillé sans aller l'acheter : 5 s ; tout compris (marche vers l'achat) 24 s ; variante a : 10 s ; flâneur : 25 s
 [OK] aucun client perdu jusqu'au carnet (skieurs sans skis équipés tant que la location n'existe pas) : 0 ; s'ils repartaient (variante R-) : 2 perdus, Léa 11:08, carnet 12:38
 [OK] téléski : file < 12 dès 90 s après son ouverture (capacité >= arrivées) : file max 2
 [OK] au carnet : mêmes 31 plaques Work qu'aujourd'hui (dameuse après le carnet), mêmes prix sauf la buvette : arrivées x11.8099 ; manquantes : []
 [OK] DEC-137 : prix de l'arche inchangés (Welcome1-10 lus dans la Config, aucun dans la proposition) : 600 1700 2000 900 1220 1730 2460 2000 4000 7040
 [OK] primes du début : même total que la Config (500 + 1 000 + 500 + 4 000 = 6 000 €), seulement déplacées : 6000 €
 [OK] Config ↔ simulation : EconomyNewStart.luau = NS_PROPOSAL (lu seulement si Features.NewStart) : identiques

Résultat : TOUS LES CONTRÔLES PASSENT (45)
```

**Trois seuils posés ou redéfinis pour ce modèle** (ils sont dits ici pour ne pas avoir l'air de passer en douce) :
- **Flâneur** : attente de 20 s au plus avant 3:00, contre 15 s pour le moyen et le rapide. Il marche à ×0,75 et hésite 3 s par achat. L'ancienne variante lente (6/5 s) avait droit à 16 s.
- **« L'argent ne s'entasse pas »** : les secondes passées à **marcher vers l'achat conseillé** ne comptent plus, puisque la marche est maintenant modélisée. La valeur « tout compris » est affichée : 24 s.
- **Profils** : Léa et le carnet sont acceptés dans la fenêtre du joueur moyen ×0,75 à ×1,25 (règle des profils de DEC-093).

**Autres simulateurs relancés après le changement** (avant et après : mêmes résultats) :
- `economy_daily_gifts_sim` : 51/51 ;
- `economy_price_scale_sim` : tous les contrôles passent ;
- `economy_progression_check` : 49 ;
- `economy_accel_sim` : tous les contrôles passent ;
- `carte_6_heures_2026-12-11.py` : s'exécute sans erreur ;
- `economy_player_profiles_sim` : **1 échec sur 35, déjà présent avant ce travail**. Il s'agit de « L'hésitant (enfant) : 75 s mortes sur 30 min », sur le début d'aujourd'hui. Ce n'est pas lié au nouveau début.

## 11. Quartiers par l'arche avec la courbe B allumée (DEC-143, DEC-144)

Simulateur : `py -3 -I -X utf8 tools/validation/economy_newstart_quarters_sim.py [--carte]` (environ 1 min). Il **réutilise** `economy_curve_b_sim` (même calage, mêmes joueurs) et compte les pastilles de l'arche : Welcome1 à Welcome10, puis les 50 pastilles suivantes des 3 lignes de `Upgrades.WelcomeSign`. Les montants sont en euros du jeu (×100 de DEC-126).

**DEC-144, réponse A : ARCHE-R est appliqué.** `economy_curve_b_sim.py --write` a réécrit `Config/EconomyRenown.luau` (renommée du palier 6 divisée par 1,12, des paliers 7 à 10 par 1,25 ; `Quarters` avec `archLevel` ; `Enabled = false` inchangé) et `EconomyNewStart.QuartersNeedRenownResplit` est repassé à `false`.

### 11.1 Heures des quartiers et des paliers (ARCHE-R, Config)

| Joueur | Quartiers 6 à 10 (niveaux 48 / 51 / 54 / 57 / 60) | Palier 6 | Palier 7 | Fin du contenu |
|---|---|---|---|---|
| Rapide | 3 h 51, 4 h 44, 5 h 16, 5 h 41, 5 h 58 | 4 h 24 | 6 h 06 | 25 h 14 |
| **Moyen** | **4 h 23, 5 h 24, 6 h 01, 6 h 30, 6 h 49** | 5 h 02 | 6 h 59 | 28 h 59 |
| Prudent | 5 h 10, 6 h 22, 7 h 05, 7 h 40, 8 h 02 | 5 h 56 | 8 h 14 | 34 h 08 |
| Rapide + boosts | 2 h 27, 3 h 00, 3 h 19, 3 h 35, 3 h 45 | 2 h 48 | 3 h 50 | 15 h 37 |

Pour les 4 joueurs, le quartier 6 sort à la fin du palier 5, et les quartiers 7 à 10 **pendant le palier 6**.

### 11.2 Les % restent dans le saut de renommée (avec ARCHE-R)

| | Avant (quartier au palier) | Arche, renommée d'avant (rejeté) | **ARCHE-R (Config)** |
|---|---|---|---|
| Recette du moyen de 7 h à 16 h | référence | **+26 à +39 %** | identique |
| Gagné en tout (moyen) | référence | ×1,29 à 7 h, **×1,77 à 16 h** | identique après 7 h |
| Paliers 7 à 10 (moyen) | 6 h 59, 9 h 59, 15 h 59, 20 h 58 | jusqu'à 7,6 % plus tôt | 6 h 59, 9 h 59, 15 h 59, 20 h 58 |
| Fin du contenu : moyen / rapide / rapide + boosts | 28 h 59 / 25 h 14 / 15 h 37 | 27 h 30 / 23 h 56 / **14 h 49** | 28 h 59 / 25 h 14 / 15 h 37 |
| Contrôles de la courbe B (mêmes seuils) | tous passent | **4 échecs** | tous passent |
| Sauts vus aux paliers 6 et 7 | ×1,67 et ×1,50 | ×1,62 et ×1,44 | **×1,49 et ×1,34** (règle ×1,4 levée au palier 7, DEC-144) |

Chaque quartier amène ses points de visiteurs au moment où il sort : +3, +4, +5, +6 puis +7 points (contrôle N5). Pendant le palier 6, la recette du moyen est de −8 à +3 % de l'ancienne ; ensuite, identique.

### 11.3 Carte des 6 heures, courbe B allumée (refaite le 2026-12-11)

Commande : `economy_newstart_quarters_sim.py --carte` (tableaux tranche par tranche des 3 profils). Même règle de couleurs que `CARTE_6_HEURES.md` §2, tranches de 15 min, de 15 min à 6 h.

**Ce que le simulateur compte comme « vraie nouveauté »** : un bâtiment ou un bloc (école, hôtel, boutiques, grand chalet, village, après-chalet), une ligne d'amélioration qui s'ouvre, un palier, un quartier. **Il ne voit pas** les chapitres, les coffres mis en vente, les branches de l'arbre ni Léa : la carte v2 les avait estimés (marqués (e)). La mesure « sans vraie nouveauté » est donc **pessimiste** ; les mesures d'achats sont fiables.

| Profil | Achats avant 6 h | Plus longue durée sans achat | Recette à 6 h | Gagné à 6 h | Couleurs (15 min-6 h) | Dont 3 h-6 h |
|---|---|---|---|---|---|---|
| Rapide | 927 | 1,8 min | 4,75 Md€/min | 259 Md€ | VERT 75, JAUNE 120, ORANGE 90, ROUGE 60 | VERT 0, JAUNE 75, ORANGE 75, ROUGE 30 |
| **Moyen** | **826** | **2,1 min** | **1,76 Md€/min** | **102 Md€** | VERT 105, JAUNE 75, ORANGE 90, ROUGE 75 | VERT 30, JAUNE 30, ORANGE 75, ROUGE 45 |
| Flâneur (prudent) | 740 | 2,5 min | 733 M€/min | 38,8 Md€ | VERT 90, JAUNE 120, ORANGE 45, ROUGE 90 | VERT 30, JAUNE 30, ORANGE 45, ROUGE 75 |

Comparaison avec la carte v2 (courbe B éteinte, moyen) : VERT 185, JAUNE 85, ORANGE 60, ROUGE 30 sur 6 h ; recette à 6 h 435 k€/min.

**Ce qui va mieux** : les achats. Au moins 72 achats par heure dans chaque tranche du moyen (cible 24), jamais plus de 2,1 min sans achat. Les trous d'achats de 4 h 45 à 6 h de la carte v2 disparaissent (contrôle N6).

**Ce qui va moins bien : les nouveautés.** Toutes les tranches orange ou rouge viennent de la seule mesure « sans vraie nouveauté ». Trous du moyen :
- **2 h 15 → 3 h 00** (après le palier 4 et l'auberge 1 ; seule l'auberge 2 arrive vers 2 h 50) ;
- **3 h 30 → 4 h 45** (après le palier 5 ; seulement 2 lignes de niveau 3 vers 3 h 50 et le quartier 6 à 4 h 23) ;
- **5 h 15 → 6 h 00** (palier 6 ; quartier 7 à 5 h 24 seulement).

Avec la courbe B, les **nouveautés arrivent par paquets** au changement de palier, puis 45 à 90 min de niveaux sans fin. Ce n'est pas réglable par les prix sans changer la courbe : ce sont des **moments à remplir par le contenu hors simulateur** (chapitres 3 à 5, coffre de l'aurore en vente, branches de l'arbre, cadeau visible des paliers, DEC-144 point 3). Proposition pour la narration et la carte des 6 heures : poser un chapitre ou un événement vers 2 h 30, 4 h 00 et 5 h 40 (heures du moyen).

Quartiers dans les 6 premières heures : rapide 5 (comme avant), moyen 2 (4 h 23, 5 h 24 ; contre 4 courbe B éteinte), prudent 1.

### 11.4 Sortie (2026-12-11, après `--write`)

```
=== Contrôles de la courbe B rejoués (mêmes seuils que economy_curve_b_sim) ===
   AVANT    recette/B' 0.87 (20 h) à 1.23 (1 h 30) ; cumul/B' max 1.15 (8 h) ; sans achat 2.2 / 3.0 min ; fins 28 h 59 / 25 h 14 / 15 h 37 ; écrêtage jamais
            tout passe
   ARCHE    recette/B' 0.99 (3 h) à 1.66 (20 h) ; cumul/B' max 1.77 (16 h) ; sans achat 2.1 / 2.5 min ; fins 27 h 30 / 23 h 56 / 14 h 49 ; écrêtage 34 h 40
            ÉCHECS : 2. recette central / B' entre 0,85 et 1,25 ; 2. cumul <= 1,15 × B' après le palier 5 ; 9. rapide + boosts : contenu >= 15 h ; 6. MA1 : jamais écrêté à MaxCents avant 35 h
   ARCHE-R  recette/B' 0.87 (20 h) à 1.23 (1 h 30) ; cumul/B' max 1.15 (8 h) ; sans achat 2.1 / 2.5 min ; fins 28 h 59 / 25 h 14 / 15 h 37 ; écrêtage jamais
            tout passe

Contrôles :
  OK N1. Config ↔ simulation : EconomyNewStart.Quarters = DEC-143 (...) = EconomyRenown.Quarters (mêmes niveaux, mêmes %, même ordre) ; arche de 60 pastilles
  OK N2. EconomyNewStart.Provisional = false (DEC-143)
  OK N3. garde-fou levé (DEC-144) : EconomyRenown recalée (Q de partage p6-p10 = [12, 25, 25, 25, 25]) et QuartersNeedRenownResplit = false ; ARCHE (renommée d'avant) : 4 échec(s)
  OK N4. ARCHE-R (Config) tient la courbe B : paliers 7 à 10 à ±3 % d'AVANT (écart max prudent 0.1 %, autres 0.0 %)
  OK N5. chaque quartier se voit (20 ouvertures)
  OK N6. carte des 6 heures : aucune tranche ROUGE par la mesure « sans aucun achat » ; au moins 24 achats par heure après 3 h (plus longue durée sans achat : rapide 1.8 min, central 2.1 min, prudent 2.5 min)

TOUS LES CONTRÔLES PASSENT
```

### 11.5 Branchements à demander au Lead (et à ui-ux)

1. **Les % des quartiers (DEC-143, DEC-144)**.
   - Facteur des visiteurs = 1 + (somme des `visitorsPct` des `EconomyRenown.Quarters` dont `archLevel` ≤ niveau de l'arche) / 100. Niveau de l'arche = pastilles achetées des 3 lignes de `Upgrades.WelcomeSign`, Welcome1 à Welcome10 comprises (aucun champ de sauvegarde en plus).
   - Ce facteur s'applique à toute recette client et entre dans R_ref, jamais dans le taux d'arrivée (règle de DEC-098).
   - `Tiers[p].quarterVisitorsPct` n'est **plus** le facteur des visiteurs : c'est le Q de partage de la renommée (12, puis 25). Tant que l'arche n'est pas branchée, le lire comme facteur donne exactement l'argent de la courbe B (repli). `RenownTier.QuarterPct` et `QuarterService` (quartier qui sort par l'arche, plus par le palier) sont à changer.
   - **Test à mettre à jour** : `tests/unit/RenownQuarters.spec.luau`, test (b), attend `quarterVisitorsPct` = cumul par palier (3, 7, 12, 18, 25) ; avec ARCHE-R, c'est 12, 25, 25, 25, 25. Le test (a) (facteur = total au palier 10) passe toujours.
   - Mêmes niveaux et mêmes % dans `EconomyNewStart.Quarters` et `EconomyRenown.Quarters` (contrôle N1).
2. **Format court K, M, Md, Bn (DEC-144 point 2)**. Référence : `money_short_k` dans `economy_curve_b_sim.py`, contrôle 11b. Entrée : l'entier de la Config, en euros (DEC-126).
   - < 1 000 : « 650 € » ; puis « 1,00 K € », « 12,4 K € », « 999 K € », « 1,00 M € », « 987 M € », « 1,25 Md € », « 4,20 Bn € », « 999 Bn € », puis « Bd » (10^15) jusqu'à la limite.
   - 3 chiffres significatifs, **arrondi vers le bas** (jamais plus que ce que le joueur a), jamais « e+ ».
   - Anglais : K, M, B, T, Qa (« €12.4K », « €1.25B »).
   - Aujourd'hui, `Format.MoneyShort` ne commence l'abréviation qu'à 1 M€ : ajouter K, et Bd au-delà de Bn. Le montant exact reste dans le détail d'un achat (`Format.Money`).
3. **Bouton « Tout acheter » sur chaque ligne (DEC-144 point 4)**.
   - Un appui = une seule intention envoyée au serveur. Le serveur achète les niveaux suivants **de cette ligne seulement**, au vrai prix de chaque niveau, tant que le solde couvre le niveau suivant.
   - Il s'arrête à la fin de la tranche ouverte (un niveau du palier suivant reste fermé), au niveau maximum de la ligne, ou au plus tard après 100 niveaux (borne de sûreté côté serveur).
   - Il n'y a ni remise ni prix groupé : c'est exactement la somme des achats un par un. L'économie ne change donc pas (les joueurs du simulateur achètent déjà chaque niveau dès qu'ils le peuvent). Un seul son et un seul « +x €/min » cumulé à la fin.
   - Les achats passent par les mêmes contrôles que l'achat d'un niveau (prix lu dans la Config, solde, plafond) ; aucune boucle côté client.

## 12. DEC-162 : argent ×2 au début, rythme gardé (2026-12-12)

Constat du test PS5 des cousins : jeu lent, longue attente avant le café. Décision du créateur : « 2 fois plus
d'argent » au début (« 2 fois plus de visiteurs »), en gardant le rythme des achats ; revoir le prix de départ de
certains bâtiments, dont le café. Simulation : `tools/validation/economy_onboarding_sim.py`, section « DEC-162 ».

### 12.1 Levier retenu : plus par client (« coup de pouce de l'ouverture »), lu au niveau de l'arche

| Levier étudié | Pour | Contre | Verdict |
|---|---|---|---|
| Plus de visiteurs (arrivées ×2) | visible, mot du créateur | avant Léa le joueur sert à la main : 2 fois plus de clients à servir pour le même argent ; un joueur perdu (le cas du test) ne gagne rien de plus ; skieurs en plus à afficher ; pour s'éteindre il faut retirer des skieurs (recul visible) ou affaiblir Welcome6-10 | écarté |
| Facteur qui s'éteint avec le temps | simple | le compteur « par minute » baisse entre deux achats (réparation : aucun achat qui rapporte) ; le joueur en avance garde le même facteur, donc l'avance se cumule | écarté (variante simulée : carnet 1:11 à 3:00 plus tôt) |
| **Plus par client, facteur lu au niveau de l'arche** | chaque client servi rapporte 2 fois plus (moins de service à la main pour le même argent) ; le facteur ne baisse qu'à l'achat d'une plaque de l'arche, qui garde au moins +5 % de recette, donc le compteur ne recule jamais ; un joueur en avance a déjà un facteur plus bas (il se corrige seul) ; déduit des pastilles : aucune sauvegarde, aucune horloge | ne passe pas sur les primes ; à brancher par le Lead | **retenu** |

Facteur par niveau de l'arche (0 à 10) : 2,0 ; 2,0 ; 1,9 ; 1,8 ; 1,72 ; 1,65 ; 1,5 ; 1,35 ; 1,2 ; 1,1 ; 1,0 ; et 1 dès le
carnet. Gain net de chaque plaque de l'arche (arrivées × facteur) : Welcome2 +38 %, W3 +37 %, W4 +6 %, W5 +6 %,
W6 +14 %, W7 +13 %, W8 +12 %, W9 +15 %, W10 +14 %.

### 12.2 Pourquoi pas ×2 pendant les 10 minutes entières

Les prix de l'arche (DEC-137) et des pastilles de ligne (TBar1-8, caisse, terminal, comptoir du café, skis neufs) ne
changent pas : une ligne doit rester croissante (Motor : TBar6 7 500 € puis 9 770 €). Seuls 7 bâtiments peuvent prendre
l'argent en plus. Garder ×2 jusqu'à Welcome5 puis l'éteindre amène le carnet à 9:13-9:22 au lieu de 12:24 (la courbe B
démarrerait 3 min plus tôt : écart à 1 h), et le rattraper demanderait des bâtiments à 15 000-30 000 € avec des attentes
de 50 à 90 s. Le réglage retenu donne ×2 jusqu'à Welcome2, puis un retour progressif à ×1 à Welcome10.

### 12.3 Prix de pose du nouveau départ (Config/EconomyNewStart.PadPrices)

| Bâtiment | Avant | DEC-162 | Acheté (moyen) avant -> après | Pourquoi |
|---|---|---|---|---|
| Café (CafeCrepes) | 2 500 € | 3 000 € | 0:57 -> 0:43 | 3 clients payés double au lieu de 5 ; cible 0:45-1:00 |
| Location (RentalCabin) | 800 € | 2 500 € | 2:34 -> 2:17 | payée par l'argent de la cinématique |
| Buvette (MulledWineStand) | 9 000 € (DEC-143) | 11 500 € | 9:21 -> 5:54 | avancée après le comptoir du café : prend le surplus là où il arrive |
| Poêle du café (CafeStove) | 4 500 € | 8 500 € | 9:48 -> 8:23 | surplus |
| Location niveau 2 | 5 500 € | 10 000 € | 10:39 -> 9:32 | surplus |
| Léa (HireTickets) | 3 000 € | 11 500 € | 10:55 -> 10:12 | reste entre 10 et 12 min (DEC-137 point 8) |
| 2e guichet (SecondCounter) | 6 000 € | 14 500 € | 11:13 -> 11:18 | surplus |

Ordre : la buvette passe de « après la gare du téléski » à « après le comptoir du café » (Config/EconomyNewStart.Order).

### 12.4 Avant / après (simulation du 2026-12-12)

| | Moyen avant | Moyen après | Rapide avant -> après | Flâneur avant -> après |
|---|---|---|---|---|
| Café | 0:57 | 0:43 | 0:56 -> 0:42 | 1:05 -> 0:51 |
| Cinématique | 1:21 | 1:04 | 1:20 -> 1:03 | 1:29 -> 1:11 |
| Léa | 10:55 | 10:12 | 10:10 -> 9:29 | 12:53 -> 12:07 |
| Carnet | 12:24 | 12:16 | 11:43 -> 11:28 | 13:58 -> 13:54 |
| Recette par minute à 2:00 | 1 153 € | 2 306 € (×2,0) | 2 145 -> 5 597 € | 1 153 -> 2 306 € |
| à 5:00 | 4 791 € | 7 187 € (×1,5) | 6 033 -> 9 103 € | 3 440 -> 6 278 € |
| à 10:00 | 10 334 € | 14 701 € (×1,42) | 13 365 -> 14 701 € | 8 770 -> 11 865 € |
| Recette des clients 0-10 min | 49 520 € | 78 784 € (×1,59) | 57 490 -> 90 771 € | 39 110 -> 59 267 € |
| Plus longue attente sans achat (0-10 min, cinématique retirée) | 67 s | 45 s | 62 -> 47 s | 54 -> 54 s |
| Argent au carnet | 2 990 € | 3 719 € | -794 € | -528 € |

Recette par minute = arrivées × dépense d'un client × coup de pouce (ce que le compteur « par minute » devrait montrer).
La suite ne change pas : carnet à -4 à -15 s, argent au carnet à moins de 800 € près, coup de pouce éteint au carnet ;
la courbe B part de 12:41 (`economy_curve_b_sim.CARNET_MIN`), inchangée.

### 12.5 Contrôles changés par DEC-162 (economy_onboarding_sim)

- Café : « ±15 s de 0:56, fenêtre 0:45-2:00 » -> « moyen entre 0:40 et 1:00, 3 profils au plus tard 1:00 ».
- 1er client après le café : « entre 1:00 et 1:30 » -> « entre 0:45 et 1:30 » (il suit le café).
- Cinématique : « entre 1:10 et 1:40 » -> « entre 1:00 et 1:40 » (elle suit le café ; au plus tard 2:10 inchangé).
- Salve : « au plus 4 000 € en poche à la fin du carrousel » -> « au plus 4 000 € × coup de pouce (×2 à ce moment) ».
- Libellé : « mêmes prix sauf la buvette » -> « sauf ceux de PadPrices ».
- Ajoutés : recette ×1,9 / ×1,4 / ×1,2 à 2, 5 et 10 min et ×1,5 sur 10 min ; jamais plus de 45 s sans achat (moyen),
  rapide et flâneur jamais pires qu'avant ; coup de pouce décroissant avec +5 % net par plaque de l'arche ; carnet à
  ±30 s et argent au carnet à ±1 500 € ; aucun prix de ligne dans PadPrices ; Config <-> simulation étendu à tout
  PadPrices et à WelcomeBoost.
- Les variantes historiques (a, b1, b2, c, DEC-143) sont rejouées avec les valeurs d'avant DEC-162 (`NS_BEFORE_162`).

### 12.6 À brancher par le Lead (aucune ligne de code écrite par l'agent économie)

1. **Coup de pouce** : facteur = `EconomyNewStart.WelcomeBoost[min(RenownTier.ArchLevel(data), 10) + 1]`, 1 si le carnet
   est acheté, si `NewStartLayout.IsOn()` est faux, ou si la valeur est invalide. Il multiplie la recette « Customer »
   (forfait, location, café, buvette) dans VisitorService, jamais les primes ni les recettes hors clients.
2. Cumul : « le plus fort s'applique » avec la Fête et les boosts (`max(boost, coup de pouce)` dans le multiplicateur
   de dépense temporaire), pour que la garde earnRate le compte comme le boost actif (sinon un joueur légitime
   dépasse le seuil : recette ×2 sur la R_ref). Pass ×2 Robux : se cumule (facteur permanent), comme pour la Fête.
3. **Prix** : appliquer tout `EconomyNewStart.PadPrices` dans `NewStartProgression.build()` (aujourd'hui seule
   MulledWineStand est lue), clé = identifiant de plaque (MulledWineStand pour la plaque « Buvette ») ; recalculer
   `holdSeconds` (maintien 0,5 s au-delà de 5 000 €).
4. Affichage (ui-ux) : le « +N € » de chaque client montre la recette réelle ; une mention discrète du coup de pouce
   (« Bouche-à-oreille ×2 ») peut accompagner le compteur « par minute » ; à décider par ui-ux.
5. Test Play à prévoir par la QA : café vers 0:45, compteur par minute qui ne recule jamais à l'achat d'une plaque de
   l'arche, facteur 1 au carnet.

## 13. DEC-163 : l'argent rentre tout seul, servir devient un bonus (2026-12-12)

Décision du créateur (DEC-163 point 3) : petit revenu automatique dès la 1re plaque (ordre de grandeur 30 à 40 % de la
recette), le service à la main rapporte le reste, Léa fait passer à 100 %. Coup de pouce ×2 (DEC-162), buvette à
11 500 € après le comptoir du café et cinématique complète : gardés. Simulation : `economy_onboarding_sim.py`, section
« DEC-163 » (3 joueurs : sert tout, sert une demi-minute sur deux, ne sert jamais).

### 13.1 Règle retenue (Config/EconomyNewStart.AutoShare = 0.4)

- Un client qui **arrive** au guichet verse `AutoShare` × sa recette (forfait + location, × coup de pouce ou Fête). Le
  reste est versé quand il est **encaissé** (joueur ou employé). Un client servi rapporte ×2,5 sa part automatique.
- Avant Léa, la file **ne met plus les arrivées en pause** : sinon le joueur qui ne sert jamais s'arrête à 12 clients
  (0 € ensuite). Quand la file dépasse 12 (`Patience.QueueVisibleMax`), le plus ancien part skier avec sa seule part
  automatique (départ normal, il n'est pas « perdu »).
- Après Léa : elle sert tout, donc 100 % (aucun client ne part sans le reste dans la simulation).
- Variante écartée : délai d'attente de 45 s puis départ, avec la pause à 12 gardée : la pause bloque le joueur qui ne
  sert pas (Léa jamais atteinte en 25 min) et le joueur qui sert perd des clients pendant ses achats.

### 13.2 Trois joueurs (profil moyen)

| | DEC-162 (avant) | Sert tout | Sert la moitié | Ne sert jamais |
|---|---|---|---|---|
| Café | 0:43 | 0:40 | 0:54 | 1:34 |
| Location | 2:17 | 2:17 | 2:26 | 3:49 |
| Welcome5 | 3:59 | 3:49 | 4:31 | 8:01 |
| Comptoir du café | 5:10 | 5:18 | 7:00 | 10:49 |
| Buvette | 5:54 | 6:03 | 8:00 | 13:59 |
| Léa | 10:12 | 10:21 | 13:27 | 24:24 |
| Carnet | 12:16 | 12:21 | 15:13 | après 25 min |
| Recette des clients 0-10 min | 78 784 € | 79 478 € | 45 938 € | 17 330 € |
| Plus longue attente sans achat, 0-10 min | 45 s | 45 s | 60 s | 81 s (0:13 -> café) |

Rapide et flâneur (servent tout) : carnet +20 s et +3 s. Le joueur qui sert tout gagne ×4,6 celui qui ne sert jamais
sur les 10 premières minutes ; la courbe B part du même endroit (+5 s, argent au carnet -987 €).

### 13.3 Objectif « un achat toutes les 60 s au plus pour le joueur qui ne sert jamais » : non atteint

Variantes (plus longue attente 0-10 min / Léa / carnet) :

| Part | Sert tout | La moitié | Jamais |
|---|---|---|---|
| 30 % | 46 s, 10:22, 12:21 | 52 s, 13:30, 15:12 | 115 s, Léa après 25 min |
| 35 % | 46 s, 10:22, 12:21 | 54 s, 13:21, 15:05 | 87 s, Léa après 25 min |
| **40 % (retenue)** | 45 s, 10:21, 12:21 | 60 s, 13:27, 15:13 | 81 s, 24:24 |
| 50 % | 49 s, 10:21, 12:25 | 59 s, 12:26, 14:16 | 159 s, 19:41, 21:21 |
| 100 % (servir n'apporte rien) | 75 s | 74 s | 75 s |

Pourquoi : avec 30 à 50 %, le joueur qui ne sert pas gagne 2 à 3 fois moins, donc chaque attente est 2 à 3 fois plus
longue. Son 1er achat payant (café, 3 000 €) demande 6 clients au lieu de 3 (81 s après Welcome1). Le joueur qui sert,
lui, doit garder son café vers 0:40-1:00. À 50 % (exactement ×2 pour celui qui sert), il atteint la buvette avant
10 min et attend 159 s devant ses 11 500 €. Même à 100 %, le mur de la buvette dure 75 s. Les deux demandes (×2 pour
celui qui sert et 60 s au plus pour celui qui ne sert jamais) ne tiennent donc pas ensemble avec ces prix. **Garde-fou
retenu à la place** (contrôle) : le joueur qui ne sert jamais achète au moins une plaque toutes les 4 min (le plus long :
190 s, devant la buvette) et embauche Léa avant 25 min (24:24), puis tout est automatique. Le vrai remède est
d'apprendre à servir : voir §13.6.

### 13.4 Valeurs changées (Config/EconomyNewStart)

| Valeur | Avant (DEC-162) | DEC-163 | Pourquoi |
|---|---|---|---|
| AutoShare | absent (0 %) | 0.4 | haut de la fourchette du créateur ; Léa à 24:24 pour celui qui ne sert jamais (35 % : après 25 min) |
| PadPrices.RentalCabin | 2 500 € | 5 000 € | la part automatique arrive avant le service : plus d'argent à la fin du carrousel (salve de 4 achats sinon) |
| PadPrices.CafeStove | 8 500 € | 8 000 € | garde l'attente avant la buvette sous 45 s pour le joueur moyen (50 s sinon) |
| Cinematic.ServedAfter | 2 | 3 | la part automatique du 3e client de l'ouverture paie le café avant qu'il soit servi : la cinématique partait à 0:53 |
| PadIncomePerSecond | absent | voir §13.5 | « +X €/s » des plaques (DEC-163 point 2) |

WelcomeBoost, buvette (11 500 €), café (3 000 €), Léa (11 500 €), prix de l'arche et des lignes : inchangés.

### 13.5 PadIncomePerSecond (€/s, unité stockée : MoneyDisplay.UnitsPerEuro = 1)

Gain de recette par seconde, sans coup de pouce, quand chaque client est servi, joueur moyen qui suit l'ordre :
Welcome1 18,1 (lance la navette) ; CafeCrepes 1,1 ; RentalCabin 5,4 ; Welcome2 11,1 ; Welcome3 16,1 ; Welcome4 5,5 ;
Welcome5 6,1 ; Welcome6 16,4 ; Welcome7 20,7 ; CafeCounter 11,8 ; Buvette 14,8 ; Welcome8 33 ; NewSkis 4,7 ;
CafeStove 7,4 ; Welcome9 44,6 ; RentalLevel2 5,9 ; **HireTickets 133,6** ; Welcome10 57,7.
Léa = la part du guichet qui devient automatique : (1 - 0,4) × recette à l'embauche. Pour un joueur qui sert déjà
tout, le total ne change pas ; pour celui qui ne sert pas, c'est le vrai gain. Absentes (0) : téléski (TBar*, capacité),
OpenSlope, caisse, terminal, 2e guichet (débit du guichet), apparence, carnet, garage, dameuse. Avec le coup de pouce, le
compteur monte jusqu'à 2 fois plus que la valeur affichée (au choix de ui-ux : multiplier par le facteur courant).

### 13.6 À brancher (Lead) et à décider (ui-ux)

Voir le rapport de l'agent économie du 2026-12-12 (consignes détaillées). En bref : part automatique à l'arrivée au
guichet, reste à l'encaissement, plus de pause des arrivées avant Léa (file plafonnée à 12, le plus ancien part skier),
`ServedAfter = 3`, compteur €/s = argent réellement versé. Proposition ui-ux et narration : après une minute sans servir,
Marcel montre le guichet (« Sers-les : ×2,5 ! »).

### 13.7 Contrôles ajoutés (economy_onboarding_sim)

Part dans 30-40 % et ×2 au moins par client servi ; ×2 au moins sur 0-10 min (sert tout contre jamais) ; carnet ±60 s
de DEC-162 (moyen, rapide, flâneur) et argent au carnet ±1 500 € ; après Léa aucun client sans le reste ; joueur qui ne
sert jamais : une plaque toutes les 4 min au plus et Léa avant 25 min ; Config ↔ simulation pour AutoShare (dans
NS_PROPOSAL) et PadIncomePerSecond. L'objectif « 60 s au plus » est imprimé « NON ATTEINT » sans compter comme
contrôle. Modèle : avec une part automatique, le joueur au guichet part acheter dès qu'il peut (avant : il vidait la
file). Total : 57 contrôles, tous passent.

### 13.8 Léa vers 6 min (demande du créateur, 2026-12-12)

Demande : Léa (HireTickets) « un tout petit peu plus tôt ». Essayé : très tôt (~2:30, trop tôt) puis 10:21 (DEC-163, trop
tard). Cible : **~6 min pour le joueur moyen qui sert**, 7-8 min pour celui qui sert la moitié, 15 min au plus pour
celui qui ne sert jamais ; Léa reste une vraie étape. Gardes : un achat au moins toutes les 45 s (moyen), carnet à
±60 s, courbe B inchangée, tous les simulateurs qui passaient passent encore. Simulation : `economy_onboarding_sim.py`,
section « Léa vers 6 min » (référence d'avant : `NS_BEFORE_LEA6`).

**Ce qui change (Config/EconomyNewStart)**

| Valeur | Avant | Après | Pourquoi |
|---|---|---|---|
| Order : Léa | après RentalLevel2 (26e) | après CafeCounter et Welcome8, avant la buvette (18e) | tombe juste après la 1re étoile (+4 000 € vers 5:38) |
| Order : Welcome8 | après la buvette | avant Léa | sans elle, mur de 51 à 64 s devant la buvette (Léa + apparence du guichet juste avant) |
| PadPrices.HireTickets | 11 500 € | **7 000 €** | ≈ 0,8 min de recette à 5:55 ; le plus gros achat depuis le début (location 5 000 €) |
| PadPrices.RentalLevel2 | 10 000 € | 9 500 € | attente devant elle 49 -> 44 s |
| PadPrices.SecondCounter | 14 500 € | 13 000 € | l'apparence du guichet (20 s après Léa) part à 6:16 au lieu de 10:42 : attente devant le 2e guichet 57 -> 48 s ; carnet toujours après 12:00 |
| PadIncomePerSecond.HireTickets | 133,6 €/s | **84,9 €/s** | (1 - 0,4) × recette sans coup de pouce au moment de l'embauche, plus petite à 5:55 |
| PadIncomePerSecond.Welcome8 | 33 €/s | 29,1 €/s | Welcome8 passe avant la buvette (recette par client plus petite) |

Inchangés : AutoShare 0,4, WelcomeBoost, café 3 000 €, location 5 000 €, buvette 11 500 € (toujours après le comptoir du
café), poêle 8 000 €, prix de l'arche et des lignes, primes (2 500 € à l'embauche de Léa), cinématique. L'ordre de chaque
ligne d'amélioration (arche, téléski, café, location, guichet) ne change pas.

**Avant / après (profil moyen ; plus longue attente sans achat de 0 à 10 min, attente ouverte comprise)**

| Joueur | Léa | Buvette | Carnet | Plus longue attente 0-10 min | Recette des clients 0-10 min |
|---|---|---|---|---|---|
| Sert tout | 10:21 -> **5:55** | 6:03 -> 6:54 | 12:21 -> 12:03 | 45 -> 44 s | 79 478 -> 78 241 € |
| Sert la moitié | 13:27 -> **7:56** | 8:00 -> 8:33 | 15:13 -> 13:36 | 60 -> 49 s | 45 938 -> 59 090 € |
| Ne sert jamais | 24:24 -> **13:09** | 13:59 -> 14:06 | après 25 min -> 18:54 | 81 -> 81 s (0:13 -> café, inchangé) | 17 330 -> 17 330 € |

Profils (servent tout) : rapide Léa 9:45 -> 5:09, carnet 11:48 -> 11:27 ; flâneur Léa 12:03 -> 7:39, carnet 13:57 ->
13:37. Argent au carnet (moyen) +269 €. Plus longue attente de l'ouverture du téléski au carnet (moyen) : 45 -> 48 s
(à 10:16, devant le 2e guichet ; 57 s avec l'ancien prix). Le joueur qui ne sert jamais : plus longue attente avant
Léa 190 -> 113 s.

**Lecture** : Léa arrive au moment où le joueur a le plus d'argent (1re étoile), donc elle ne crée pas de mur. La buvette
recule de 51 s (6:03 -> 6:54) mais reste après le comptoir du café (DEC-163 point 1) ; avec Léa avant la buvette et
Welcome8 après, la buvette tombait vers 6:41 mais le joueur rapide attendait 55 à 64 s. Le carnet avance de 18 à 21 s
(3 profils) : dans ±60 s, et au-dessus de 12:00 pour le moyen ; la courbe B part du même endroit (`CARNET_MIN`
inchangé, argent au carnet dans ±1 500 €). Après Léa, le guichet suit toujours les arrivées : 14,1 arrivées/min pour
15/min après Welcome9 (le plus serré), avant la caisse et le 2e guichet.

Variantes simulées (Léa tout / moitié / jamais ; contrôles en échec) :

| Variante | Léa | Échec |
|---|---|---|
| Léa juste après Welcome7, 5 000 à 11 500 € | 5:19-5:39 / 6:56-7:19 / 11:17-13:12 | 50-75 s d'attente (moyen), rapide jusqu'à 78 s |
| Léa après le comptoir, buvette juste après, 6 000-8 000 € | 5:39 / 7:16-7:23 / 12:22-12:56 | 49-55 s (moyen) ou 58-61 s (rapide) |
| Léa après la buvette, 5 000-11 500 € | 6:30-7:07 / 8:23-9:11 / 15:11-16:46 | trop tard ; jamais > 15 min |
| Léa après Welcome8 et NewSkis, 7 500-8 500 € | 6:06-6:08 / 8:11-8:14 / 13:27-13:43 | la moitié après 8:00 |
| **Retenue** : après CafeCounter + Welcome8, 7 000 € | **5:55 / 7:56 / 13:09** | aucun |

**Contrôles changés ou ajoutés (economy_onboarding_sim)**

- Changé : « créateur : Léa entre 10:00 et 12:00 (moyen) ; 7:30-15:00 (rapide, flâneur) » -> « Léa vers 6:00 : moyen
  entre 5:30 et 6:30 ; rapide et flâneur entre 4:07 et 8:07 (×0,75 et ×1,25) » (remplace DEC-137 point 8 sur ce point).
- Ajoutés : la moitié entre 7:00 et 8:00 et jamais avant 15:00 ; carnet ±60 s d'avant (3 profils) et argent au carnet
  ±1 500 € ; Léa plus chère que toute plaque achetée avant elle (« vraie étape ») ; de l'ouverture du téléski au
  carnet, 60 s au plus sans achat (moyen) ; après Léa, arrivées/min ≤ cadence du guichet jusqu'au carnet.
- Références historiques figées : `NS_ORDER_163` (ordre de DEC-162 et DEC-163), utilisé par `NS_BEFORE_162`,
  `NS_BEFORE_163` et `NS_BEFORE_LEA6`, pour que les avant/après de DEC-162 et DEC-163 ne suivent pas le nouvel ordre.
- Total : 62 contrôles, tous passent.

**À vérifier en Play (QA, ce soir)** : plaque « Embaucher Léa » vers 6:00 après la 1re étoile ; « +84,9 €/s » affiché
(ou × coup de pouce, choix ui-ux) ; Léa sert seule la file jusqu'au carnet ; la buvette vers 7:00. Les tests Luau
`NewStart.spec` lisent `EconomyNewStart.Order` et `PadPrices` dans la Config (aucune valeur copiée) : à relancer.
Conseils et répliques liés à Léa (Marcel, carte d'astuce `HintHire`) : à relire par la narration si l'un d'eux
suppose « après la buvette » ou « vers 10 min ».

### 13.9 DEC-165 : 1re amélioration du téléski en plaque vers 2-3 min (2026-12-12)

Demande (test PS5 du créateur, midi, validée) : « beaucoup d'attente au téléski, et rien ne propose de l'améliorer avant
tard ». Constat : la 1re amélioration du téléski **existe déjà** dans l'ordre du nouveau début : `TBar1` « Perches
rapprochées », 500 €, ligne `Poles` de `Upgrades.TBar`, effet `LiftCapacity` +25 % (intervalle 9 s -> 7,2 s, 6,7 -> 8,3
skieurs montés par minute). Elle tombait à 3:00 (moyen) et 3:30 (joueur qui sert la moitié, celui du test).
**Correction (Lead, 2026-12-12)** : `TBar1` était **déjà une plaque au sol** dans le jeu (règle de `PadPlaces`, devant la
gare aval). Ce n'était pas une pastille de la fiche : la phrase d'origine, tirée du plan précis §7, était fausse. Le Lead
en a fait la seule plaque du téléski (commit `1fd90560`, `Config/NewStart.LiftGroundPads`).

**Ce qui change (Config/EconomyNewStart)**

| Valeur | Avant | Après | Pourquoi |
|---|---|---|---|
| Order : TBar1 | après Welcome3 (7e) | **juste après Welcome2 (6e)** | 2:39 (moyen), 2:48 (moitié) |
| PadPrices.RentalCabin | 5 000 € | **4 750 €** | paie la moitié de TBar1 avancée ; sans lui, attente de 17 s (rapide) entre 0:08 et 3:00 |
| PadPrices.SecondCounter | 13 000 € | **14 500 €** (sa valeur de DEC-162) | le flâneur ne fait plus l'aller-retour arche -> téléski -> arche : son carnet passait 43 s plus tôt que la référence (tolérance 30 s) |
| PadIncomePerSecond | — | inchangé (TBar1 absente = 0) | le téléski n'ajoute aucune recette : les clients paient au guichet (D11) ; afficher un gain en €/s serait faux |

Prix de TBar1 inchangé (500 €) : plaque au sol d'une ligne d'amélioration, son prix est celui de `Upgrades.TBar.Poles` (contrôle
« aucun prix de pastille de ligne dans PadPrices »). Buvette 11 500 € et Léa 7 000 € : fixés par le créateur, jamais
touchés.

**Recherche** : TBar1 après le café (2:16), après la location (2:24), après Welcome2 (2:39) ; location 4 000 à 5 750 €,
poêle 7 500 à 8 750 €, 2e guichet 13 000 à 15 000 €, location niv. 2 9 000 à 10 500 €. Après le café ou la location,
au moins un contrôle échoue toujours (rapide 17-18 s entre 0:08 et 3:00, ou 0-10 min > 45 s, ou carnet du flâneur
> 30 s plus tôt). **Seule combinaison qui passe tout : celle retenue.** Elle est au bord des seuils : tout changement
de prix du début doit relancer le simulateur.

**Avant / après (profil moyen)**

| Joueur | TBar1 | Léa | Carnet | Plus longue attente 0-10 min |
|---|---|---|---|---|
| Sert tout | 3:00 -> **2:39** | 5:55 -> 5:54 | 12:03 -> 12:12 | 44 -> 45 s (à 9:26) |
| Sert la moitié | 3:30 -> **2:48** | 7:56 -> 7:17 | 13:36 -> 13:11 | 49 -> 49 s |
| Ne sert jamais | 6:23 -> 5:08 | 13:09 -> 12:56 | 18:54 -> 18:49 | 81 -> 81 s (0:13, inchangé) |

Profils (servent tout) : rapide TBar1 2:15 -> 1:49 ; flâneur 3:30 -> 3:02. Coût : attente devant le 2e guichet 48 ->
52 s (moyen, à 10:17) ; c'est le « temps mort vers 11 min » du créateur, traité dans `COURBE_EUROS_PAR_SECONDE.md`.

**Contrôles ajoutés (economy_onboarding_sim)** : TBar1 entre 2:00 et 3:00 (moyen qui sert tout et qui sert la moitié),
entre 1:30 et 3:45 (rapide, flâneur) ; TBar1 1re amélioration du téléski de l'ordre, après l'ouverture du téléski ;
Léa et carnet à ±30 s d'avant DEC-165 (3 profils). Référence figée `NS_BEFORE_165` ; `NS_BEFORE_LEA6` garde la
location à 5 000 €. Total : **65 contrôles, tous passent** (exécuté localement le 2026-12-12).

**À coder (Lead)** (fait : commit `1fd90560`, DEC-166 ; voir §13.10) :
1. `TBar1` doit être une **plaque au sol** dans le nouveau début, à la gare aval du téléski de Steve (exception à
   DEC-141 point 1, validée par DEC-165), comme `Welcome1` pour l'arche (`Config/NewStart.ArchGroundPads`). Vérifier
   qu'elle a une place (`PadPlaces`, `spot = "EmileTBar"` ; la spec `NewStart.spec` dit aujourd'hui
   `NewStartLayout.PadAt("TBar1", "TBar") == nil`, « règle de PadPlaces ») et que les pas guides y mènent.
2. Achat : chemin existant `PadService.applyEffect` (effet `Step`) -> `UpgradeService.BuyStep(player, id du téléski
   (objectIdFor "TBar"), "Poles", 500)`, 1re pastille de la ligne ; effet `LiftCapacity` +25 % lu par
   `UpgradeRules.Effect(upgrades, "LiftCapacity")` dans `VisitorService` (cadence du téléski). Rien de nouveau côté
   serveur, aucun identifiant sauvegardé nouveau.
3. Plaque : nom « Perches rapprochées » (Strings existante) ; à la place du « +X €/s », un gain de débit
   (« Téléski +25 % », ou « +1,7 skieur/min au téléski » au moment de l'achat) : choix ui-ux. `TBar2` à `TBar5` restent
   des pastilles de la fiche (flèche « Améliorer »).
4. Specs Luau (`NewStart.spec`) : relire l'ordre et `PadPrices` dans la Config (aucune valeur copiée) ; à relancer.

### 13.10 DEC-166 : 2e guichet après le carnet, téléski par la fiche (2026-12-12, 13 h 27)

Décisions du créateur (DEC-166) : le 2e guichet passe **après le carnet** (temps mort de 11 min,
`COURBE_EUROS_PAR_SECONDE.md` §3) ; `TBar1` reste la **seule plaque** du téléski, ensuite on l'améliore « à sa guise » par
le menu Améliorer. Le Lead a déjà coupé du Réveil **toutes** les pastilles du téléski sauf `TBar1` (commit `1fd90560`,
`NewStartProgression`, `DisabledPads`), réparation `TBar7`, `TBar8`, `TBar6` comprise. Simulation :
`economy_onboarding_sim.py`, section « DEC-166 » (référence d'avant : `NS_BEFORE_166`, la Config après DEC-165).

**Ce qui change (Config/EconomyNewStart.Order ; aucun prix changé)**

| Valeur | Avant | Après | Pourquoi |
|---|---|---|---|
| Order : `TBar2` à `TBar8` | 7 places (4 entre Welcome4 et Welcome7, la réparation après NewSkis) | **retirées toutes ensemble** | une seule plaque au sol (DEC-166). Retirer seulement `TBar2` à `TBar4` changerait les rangs (`TBar4` passerait après `TBar7`) et casserait `NewStart.spec` (Lead) |
| Order : `SecondCounter` | entre CashRegister et PayTerminal | **juste après `Notebook`** (plaque, pendant la Fête ×2) | plus de temps mort vers 11 min. Pas dans `AfterNotebook` : le code coupe ces plaques-là (menu seulement) |

Prix inchangés : location 4 750 €, 2e guichet 14 500 € (DEC-166), Léa 7 000 €, buvette 11 500 €, `PadIncomePerSecond`
(le téléski et le 2e guichet n'y figurent pas).

**Comment le joueur achète le téléski (modèle retenu, dit honnêtement)**

Le jeu ne guide plus vers `TBar2` à `TBar8`. Le simulateur suit les rangs de ligne du jeu (`PadRules.Rank`) et prend comme
**joueur de référence** celui qui ouvre la fiche quand la **file du téléski se voit (6 skieurs ou plus)** : il achète
alors la pastille suivante la moins chère, s'il en a les moyens. C'est le plus réaliste des modèles essayés : le créateur
a lui-même remarqué la file à midi, le guichet n'est qu'à 13 m de la gare, et l'invite « Améliorer » du téléski
s'affiche en s'approchant dès `TBar1` faite (DEC-165 : invites visibles seulement de près). Le joueur moyen achète ainsi `TBar2` à `TBar5` entre 5:29 et 5:50, juste avant Léa. Débit du téléski au
carnet : ×3,05, pour 17,7 arrivées par minute. `TBar7`, `TBar8` et `TBar6` (16 000 €) ne servent plus avant le carnet.

| Comportement devant la fiche (moyen qui sert tout) | Léa | Carnet | Plus longue attente 0-10 min | File max | Pastilles du téléski au carnet |
|---|---|---|---|---|---|
| Dès qu'il peut | 7:08 | 11:56 | 69 s | 0 | 8 |
| File ≥ 4 | 5:39 | 9:55 | 60 s | 4 | 6 |
| **File ≥ 6 (référence)** | **5:34** | **9:38** | **45 s** | **6** | **5** |
| File ≥ 8 | 5:28 | 9:38 | 44 s | 9 | 5 |
| Jamais par la fiche | 5:28 | 9:05 | 45 s | **39** | 1 |

**Risque** : le joueur qui n'ouvre jamais la fiche garde le débit de `TBar1` (8,3 skieurs par minute). La file monte à
36 à 43 skieurs avant le carnet. L'argent ne change pas, car les clients paient au guichet (D11), mais l'attente au
téléski revient : c'est le reproche du test de midi. L'invite « Améliorer » du téléski doit donc se voir quand la file
grossit (ui-ux et narration : Marcel, « Ta file déborde : améliore le téléski ! »).

**Avant / après (profil moyen)**

| Joueur | TBar1 | Léa | Carnet | 2e guichet | Plus longue attente 0-10 min | File du téléski max |
|---|---|---|---|---|---|---|
| Sert tout | 2:39 | 5:54 → **5:34** | 12:12 → **9:38** | 11:09 → 10:06 | 45 → 45 s | 2 → 6 |
| Sert la moitié | 2:48 | 7:17 → **6:40** | 13:11 → 11:14 | 12:12 → 11:45 | 49 → 50 s | 3 → 7 |
| Ne sert jamais | 5:08 | 12:56 → 11:00 | 18:49 → 15:02 | 17:46 → 15:30 | 81 → 114 s (à 9:06) | 1 → 6 |

Profils (servent tout) : rapide Léa 5:07 → 4:29, carnet 11:28 → 8:40 ; flâneur Léa 7:26 → 6:33, carnet 13:28 → 11:19.
Le 2e guichet s'achète 22 à 29 s après le carnet (3 profils). Entre Léa et le carnet, l'attente la plus longue tombe de
52 s (devant le 2e guichet) à 45 s.

**Ce que cela change pour le créateur (à lui montrer)** : le carnet arrive **2:34 plus tôt** (12:12 → 9:38). Il attendait
environ 1 min de plus tôt pour le 2e guichet (11:12). Le reste vient du téléski : le chemin guidé avant le carnet perd
30 500 € d'achats qui ne rapportaient aucun €/s (2e guichet 14 500 €, réparation 16 000 €). Léa reste vers 6 min (5:34,
au bord de la fenêtre 5:30-6:30). Remonter le carnet vers 11 min en montant le prix du poêle et de la location niveau 2
crée des murs de 57 à 75 s : essayé, refusé. Pour retrouver 11-12 min, il faudrait ajouter au chemin guidé des achats
qui rapportent des €/s (par exemple les pastilles suivantes du café ou de la location). C'est du contenu nouveau, à
décider par le créateur.

**Recalage des 6 contrôles qui fixent l'heure du carnet** (accord du créateur, DEC-166). Une ligne chacun :

1. « Carnet et Fête ×2 entre 12:00 et 15:00 » → **entre 9:00 et 12:00** (moyen), même largeur de 3 min ; rapide et
   flâneur ×0,75 et ×1,25 (6:45-15:00). C'est la nouvelle cible issue des 2 décisions, **à confirmer par le créateur**.
2. DEC-162 « carnet à ±30 s et argent à ±1 500 € » : la référence d'avant DEC-162 est mise dans la structure d'aujourd'hui
   (`ns_now` : téléski par la fiche, 2e guichet après le carnet). Tolérances inchangées, sauf l'argent du **flâneur**, borné
   d'un seul côté (au plus +1 500 €). Sa référence, avec les prix bas d'avant DEC-162, garde 12 k€ en poche quand le
   2e guichet ne passe plus avant le carnet. Être moins riche au carnet (-7 402 €) n'accélère pas la courbe B.
3. DEC-163 moyen « carnet à ±60 s et argent à ±1 500 € » : même référence `ns_now`, mêmes tolérances (-4 s, +1 201 €).
4. DEC-163 rapide et flâneur « carnet à ±60 s » : même référence `ns_now`, même tolérance (-9 s, +21 s).
5. « Léa vers 6 min : la suite ne change pas » (carnet à ±60 s sur 3 profils, argent à ±1 500 €) : même référence
   `ns_now`, mêmes tolérances (+2 s, -21 s, -34 s ; +678 €).
6. DEC-165 « Léa et carnet à ±30 s » : même référence `ns_now`, même ±30 s (Léa +6 s, 0 s, -30 s ; carnet -21 s, -7 s,
   +29 s).

Le sens est gardé : chaque décision passée (DEC-162, DEC-163, Léa vers 6 min, DEC-165) ne déplace toujours pas le carnet
au-delà de sa tolérance, dans le jeu tel qu'il est maintenant. Sans recalage, ces contrôles mesuraient la décision du
jour (-2:34), qui est voulue.

**Autres contrôles touchés** :
- « Léa vers 6 min : le joueur qui sert la moitié entre 7:00 et 8:00 » → **entre 6:30 et 8:00, et après le moyen**. Il ne
  paie plus les 4 pastilles du téléski (5 430 €) avant Léa : 7:17 → 6:40, plus près des 6 min voulues par le créateur.
- « Au carnet : mêmes 31 plaques Work » → les mêmes, **sauf les pastilles du téléski achetées par la fiche**. Les
  arrivées restent identiques (×11,81).
- Ajoutés (DEC-166) : `TBar1` seule pastille du téléski de l'ordre et 2e guichet juste après le carnet ; 2e guichet acheté
  au plus 60 s après le carnet (3 profils) ; plus de 45 s sans achat entre Léa et le carnet (moyen) ; file du téléski
  sous 12 jusqu'au carnet pour le joueur de référence (3 profils, et le joueur qui sert la moitié).
- Modèle : rangs de ligne (`ns_line_prereq`, sans effet sur les anciens ordres, sorties d'avant identiques) ; « attente
  ouverte » coupée quand tout l'ordre est acheté (le carnet peut tomber avant 10:00).
- Total : **69 contrôles, tous passent** (exécuté localement le 2026-12-12).

**À vérifier ou à coder (Lead, ui-ux)** :
1. `SecondCounter` est maintenant dans `Order` **après** `Notebook`. Il doit rester une plaque, achetable juste après le
   carnet, et ne pas passer par `AfterNotebook`, que le code coupe. `NewStart.spec` lit l'ordre dans la Config : à
   relancer.
2. Invite « Améliorer » du téléski bien visible quand la file grossit (voir **Risque**).
3. Courbe A (branchée demain) : le palier 1 s'ouvre au carnet, **vers 9:40** et non plus vers 12:40
   (`ARGENT_QUI_ACCELERE.md` §24, point 11).

## 14. DEC-167 : pourboire à paliers et car doré (2026-12-12)

Demande du créateur (DEC-167) : un pourboire à paliers (le plus souvent ×5, parfois ×25, très rarement ×120) et un car doré
(tous ses passagers paient ×10). Premier gros chiffre filmable dès 2-3 min. **Simulation seulement : rien n'est dans la
Config, rien n'est codé.** Simulateur : `economy_onboarding_sim.py`, section « DEC-167 » (200 parties du joueur moyen, 100
du rapide et du flâneur, graine fixe : sortie reproductible). Statut : **exécuté localement le 2026-12-12**, 79 contrôles
(69 d'avant + 10), tous passent.

### 14.1 Règles proposées

| Règle | Valeur |
|---|---|
| Quand | au moment où le client est **servi** (joueur ou Léa), jamais pour un client qui part sans être servi ; le hasard est tiré par le **serveur**, sans aucun lien avec les Robux (aucun achat ne change une chance) |
| Chances par client servi | **×5 : 2 %** ; **×25 : 0,43 %** ; **×120 : 0,01 %** (1 sur 10 000) |
| Premier pourboire | aucun avant le **6e client servi** ; le 6e en donne **toujours un** (au moins ×5) : vers **2:46** pour le joueur moyen |
| Espacement | au plus un pourboire toutes les 6 s (les effets ne se chevauchent pas) |
| Avec les autres multiplicateurs | « le plus fort s'applique » (coup de pouce, Fête, car doré) : jamais de produit. Un ×5 sur un client au coup de pouce ×2 vaut donc ×5, pas ×10 |
| Plafond par palier | en **minutes de recette théorique** de la station : ×25 au plus **1,6 min**, ×120 au plus **5 min**. Un palier trop gros pour le moment est **rétrogradé** au palier du dessous (jamais payé moins que son affichage) |
| Car doré | ×10 ; 1er car vers **8:00** (±45 s), puis **toutes les 12 min** (±45 s) |
| Passagers du car | **max(3, arrivées par minute ÷ 5)** : 3 à 8:00, 3 à 14 skieurs/min, 11 à 52 skieurs/min ; ils arrivent d'un coup et sont **pris sur les arrivées normales** (aucun client en plus) |

Le ×120 est donc **verrouillé tant qu'il vaudrait plus de 5 min de recette** : jamais avant ~30 min de jeu. C'est la façon
de tenir « un ×120 ne doit pas acheter plus de 2 plaques d'un coup au début » : à 3 min, un ×120 vaudrait 843 € (7 min de
recette, **11 plaques**) ; à 10 min 1,4 k € (8 min). Les plaques du début coûtent 0,3 à 0,7 min de recette chacune : aucun
plafond raisonnable ne laisse un vrai ×120 avant le carnet.

### 14.2 Ce que rapporte un pourboire en plus du client normal (joueur moyen)

3 et 10 min : simulation (palier forcé à chaque client, sans plafond) ; 30 et 60 min : modèle (14 → 52 skieurs par minute,
`ARGENT_QUI_ACCELERE` §5.1 ; courbe A' : 5 900 puis 133 500 €/s, `COURBE_EUROS_PAR_SECONDE` §5 ; ces deux valeurs sont
recopiées, sans contrôle d'égalité).

| Palier | 3 min | 10 min | 30 min | 60 min |
|---|---|---|---|---|
| ×5 | 23 € (0,2 min) | 34 € (0,2 min) | 59,8 k € (0,2 min) | 616 k € (0,1 min) |
| ×25 | 169 € (1,4 min) | 264 € (1,6 min) | 359 k € (1,0 min) | 3,7 M € (0,5 min) |
| **×120** | (843 €, 7,1 min : verrouillé) | (1,4 k €, 8,1 min : verrouillé) | **1,8 M € (5,0 min)** | **18,3 M € (2,3 min)** |

**Plafond du ×120 : 5 min de recette, soit 1,8 M € à 30 min et 18,3 M € à 60 min.** À 30 min, c'est un ou deux achats
« d'étape » (1,1 à 4 min chacun) ; à 60 min, moins d'un.

### 14.3 Fréquences obtenues (joueur moyen qui sert)

| Cible du créateur | Résultat |
|---|---|
| 1er ×5 vers 2-3 min | **2:46** (rapide 1:47, moitié 3:06, flâneur 3:15) ; il tombe toujours au 6e client |
| Un ×25 dans les 15 premières minutes pour un joueur sur deux | **48 %** (moitié 43 %, rapide 46 %, flâneur 40 %) |
| Un ×120 pour 1 joueur sur 10 dans sa 1re heure | **10,2 %** : débloqué à 30,2 min, ~1 075 clients servis avant 60 min |
| ×5 sur les 11 premières minutes | environ 3 par partie ; ×25 : 0,36 par partie |

Le joueur qui **ne sert jamais** n'a aucun pourboire avant Léa (11:00) : servir à la main reste un bonus (DEC-163), et Léa
déclenche aussi les pourboires.

### 14.4 Car doré : fréquence et taille

- 1er car vers 8:00, **3 passagers**, **1,7 min de recette** par car ; au plus 2 plaques d'un coup. Ensuite un car toutes
  les 12 min, de plus en plus gros (11 passagers à 52 skieurs/min) : toujours ~2 min de recette.
- Pourquoi si petit : ×10 sur un groupe vaut vite beaucoup (12 passagers à 8:00 = 7 min de recette). Avec 3 passagers, le car
  reste un moment à voir (3 ×10 flottants), pas une ruée vers le carnet.
- Variantes essayées (joueur moyen, carnet, avec les pourboires) : 1er car à 5:00 avec 4 passagers : −137 s ; à 6:00 : −108
  à −133 s ; à 7:00 : −95 s ; **à 8:00 : −58 à −61 s (retenu)** ; à 9:00 : −38 s.

### 14.5 Effet moyen sur les horaires (pourboires + car, par rapport à aujourd'hui)

| Joueur | Léa | Carnet | 2e guichet | Part des pourboires et du car dans les gains (0-11 min) |
|---|---|---|---|---|
| Moyen, sert tout | 5:34 → **−26 s** | 9:38 → **−61 s** | 10:06 → **−80 s** | 21,7 % (pourboires 8,2 %, car 13,5 %) |
| Rapide | 4:29 → −5 s | 8:40 → −41 s | 9:09 → −53 s | 20,5 % |
| Sert la moitié | 6:40 → −8 s | 11:14 → −117 s | 11:45 → −128 s | 22,9 % |
| Flâneur | 6:33 → −23 s | 11:19 → −106 s | 11:41 → −114 s | 23,7 % |
| Ne sert jamais | 11:00 → −1 s | 15:02 → −13 s | 15:30 → −13 s | 8,3 % |

Le carnet du joueur moyen passe de 9:38 à **8:37**. **Cela sort de la fenêtre 9:00-12:00 de DEC-166** : les contrôles
existants mesurent le jeu **sans** pourboire, le nouveau compare à cette référence (au plus 90 s plus tôt). Le rapide tombe à
7:58 (minimum permis 6:45). Le moitié et le flâneur gagnent 1:45 à 2:00 : leur 2e car tombe avant leur carnet. Si le créateur
veut garder le carnet vers 9:30, on peut repousser le 1er car à 9:00 (carnet −38 s) ou recaler les prix (§14.6, point 1).

**Temps de remboursement** (repère DEC-163 : environ 2 min) : les pourboires et le car ajoutent en moyenne **+28 %** de recette
sur les 11 premières minutes (21,7 % des gains). Le remboursement médian du début (7 min pour A', `COURBE_EUROS_PAR_SECONDE`
§6) devient environ **5,5 min** en espérance (÷ 1,28, calcul, non simulé achat par achat). Un achat peut se rembourser en
quelques secondes les jours de chance, mais la médiane ne descend pas à 2 min (voir `COURBE_EUROS_PAR_SECONDE` §7 : la
pente de la courbe fixe le remboursement typique).

### 14.6 Ce qui reste à décider ou à faire

1. **Effet sur la durée du jeu après 15 min (non simulé jusqu'à 60 min, calcul à la main).** Les pourboires valent en moyenne
   +18 % par client (×5 : +8 %, ×25 : +10 %, ×120 : +1 % après 30 min), le car +15 % (1,8 min de recette toutes les 12 min) :
   **environ +33 % de recette moyenne** après le carnet. Sans recalage, la courbe A' avance d'autant : le contenu du lancement
   finirait vers **21 h** au lieu de 28,1 h (estimation), sous la garde des 27 h. À trancher : (a) **recaler** la recette de base
   d'un client (÷ 1,33) pour que l'espérance reste celle d'A', et garder la variance comme « moment à filmer » (recommandé, une
   passe de l'agent économie, avant le branchement) ; (b) **accepter** l'avance et monter les prix des paliers de 33 %.
2. **Lead** : tirage côté serveur à l'encaissement (`Random.new()` serveur, jamais un message du client) ; affichage du montant
   réellement versé ; le garde earnRate doit tolérer un ×120 (5 min de recette, sous `largeCredit` = 40 × R_ref) ; aucun champ
   de sauvegarde (le compteur « 6e client » se déduit des clients servis de la session).
3. **ui-ux et art** : un effet par palier (×5 discret, ×25 pluie de billets, ×120 ralenti et son unique), car doré visible sur la
   place (3 passagers au début : le car doit se voir sans foule).
4. Valeurs à reprendre dans une future table `EconomyNewStart.Tips` / `GoldCar` : celles de `NS_TIPS` et `NS_GOLD` du simulateur
   (plus un contrôle Config ↔ simulation au moment de les écrire).
