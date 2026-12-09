# Revue QA sécurité et argent : la beauté qui rapporte et niveaux 2-3 du village (DEC-087)

QA Engineer, 2026-12-09 · Branche `prototype-d3`, HEAD `edcc8c3` · Système sensible (argent, achat, sauvegarde) : relecture obligatoire (DEC-071), skill `roblox-security-review`.
Périmètre : specs `docs/design/BEAUTE_QUI_RAPPORTE.md` v0.1 et `docs/design/VILLAGE_NIVEAUX.md` v0.1 (validées : DEC-087) ; fusion Lead `15a0fd3` ; fusion ui-ux `edcc8c3` ; `docs/TechnicalArchitecture.md` § « Beauté qui rapporte et niveaux du village ».
Procédures du Play : `tests/manual/BEAUTE_VILLAGE.md` (TC-BEA-01 à 10, TC-VNV-01 à 10).

## Verdict
**Bon pour le place de test** (Play en `_DEV`) : **aucun défaut bloquant** ; l'achat des niveaux, la sauvegarde v15 et les ventes « en plus » sont autoritaires côté serveur et sans multiplicateur (D11). **5 défauts majeurs** : 1 de code (bannière au chargement, M1), 3 d'écart entre la spec, la simulation et le code, à arbitrer par l'économie (M2, M3, M5), 1 critère d'interface non rempli (M4). Statut du code : *généré* ; rien n'est *vérifié en jeu* ; aucun spec Luau exécuté (pas de runtime hors Studio).

## Preuves réellement obtenues
| Vérification | Commande | Résultat |
|---|---|---|
| Simulation des paliers | `py -I -X utf8 tools/validation/economy_beauty_sim.py` | « TOUS LES CONTRÔLES PASSENT » (12/12) ; central +4,0 % sur 25 min-10 h, pic 1,15 → 1,19, ignore 96,4 % |
| Simulation des niveaux | `py -I -X utf8 tools/validation/economy_village_levels_sim.py` | « TOUS LES CONTRÔLES PASSENT » (11/11), 5 commerces × 2,46 |
| Garde earnRate | `py -I -X utf8 tools/validation/economy_earnrate_guard_check.py` | « TOUS LES CONTRÔLES PASSENT » ; bout à bout pire seuil / recette = 1,86 (sans niveaux ni paliers, voir m5) |
| Construction | `rojo build default.project.json` et `test.project.json` (Rojo 7.7.1) | « Built project » ×2 |
| StyLua | `stylua --check <fichier>` | non concluant : l'arbre de travail est en CRLF (toute la fin de ligne signalée), pas un constat |
| Config = spec | lecture de `EconomyVillage.luau:187-198` et `Economy.luau:400-404` contre les §2 des specs | 12 plaques identiques (prix, ouverture, part × prix, +5), total 53 500 € ; paliers 25/50/75/100, +1 +1 +2 +2, plafond 6, versions 0/0/2/3 |
| Specs Luau | `BeautyTiers.spec`, `VillageLevels.spec`, `BeautyTierUi.spec`, `SaveV8.spec` | **jamais exécutés** : TC « 0 » du test manuel |
| Revue de code | fichiers de la demande | voir ci-dessous |

## Points demandés
| Point | Constat (revue de code) | Statut |
|---|---|---|
| Achat serveur autoritaire | `PadBuy(padId)` : chaîne validée et limitée par `Net` (`RefonteRequests.PadBuy`), 0,4 s après un succès (`PadService.luau:607-613`) ; `VillageService.buyLevel` (`:1143-1219`) : profil, vallée occupée par CE joueur, quarantaine, verrou de cinématique, `VillageLevelRules.CheckBuy` (index 1..12, `Owned`, prochaine plaque du commerce, prérequis, N-ième client lu dans `stats.skiersWelcomed` du profil, fonds), distance serveur à SA plaque, prix lu dans la Config | conforme |
| Ordre et conditions | `NextOf` + `PrerequisiteMet` : niveau 3 seulement après le niveau 2 fini, étape 2 après l'étape 1, commerce construit (`vg`) | conforme (test unitaire écrit, non exécuté) |
| Double achat | bit `vn` écrit AVANT `TryDebit` (synchrone, aucun yield trouvé), défait sur la valeur courante si refus ; une 2e requête voit `Owned` | conforme |
| Plaque d'une autre vallée | l'identifiant `Village_N<n>` n'est pas lié à une vallée ; la distance est mesurée à la plaque de la vallée du demandeur et seul son profil est écrit | conforme (TC-VNV-06) |
| Migration v14 → v15 | `PlayerData.luau:547-555` : `vn = 0`, aucun gain rétroactif ; re-migration d'un v14 qui porte `vn` refusée (erreur → Kick, aucune écriture) ; v14 plus ancien refuse un v15 (`NewerVersion`) ; `Sanitize` après `vg` (`:946`) : illisible → 0, bits au-delà écartés, orphelins gardés | conforme (voir m4) |
| Budget de sauvegarde | +`,"vn":4095` = 10 octets au pire cas, ajouté au pire cas de `SaveV8.spec` (budget 24 576 o, DEC-065 ; dernier pire cas mesuré ~19 965 o) | conforme sur le papier, mesure à faire (TC « 0 ») |
| Effet sur les acheteurs, D11 | `VisitorRules.BeautyExtras` (`:1044-1114`) : compteurs déterministes par lieu, ventes au prix du petit endroit / location / chocolat / commerce, crédit `Customer` dans `report.earned`, × `spendMultiplier` (borné ×2, jamais ×3), rien sans encaissement ; niveaux = part × prix qui REMPLACE (`VillageRules.Env`) ; aucune XP par vente, aucun argent direct | conforme |
| Garde earnRate | inchangée (journalisation seule) ; marge mesurée 1,86 sans les nouveautés ; avec +16 % (niveaux, 10 h) et +4 % (paliers) ≈ 1,54 > 1 | conforme (justification incomplète : m5) |
| Rien du client | aucune Remote ne porte une beauté ; paliers calculés par `BeautyService` depuis la station sauvegardée ; attributs en lecture seule | conforme (critère §5 n° 9) |
| LightQuota et emprise | `quietLevelPiece` (`VillageService.luau:575-587`) détruit les `Light`, coupe `CanCollide/CanTouch/CanQuery` ; pièces sans `VillagePlate` (pas d'effets vivants) ; étage seulement avec le repère `StoreyBase` | conforme dans le code ; **positions non vérifiées** (TC-VNV-10) |
| Debug | `SetLevelsForDebug` / `ResetForDebug` gardés par `IS_STUDIO` et `CanResetProfile()` (`_DEV` ou mémoire) | conforme (non branchés à MET_Debug : m10) |
| Textes = valeurs | plaques et messages lus dans `Config/EconomyVillage.Levels` (`VillageLevelText.Effect`) ; noms courts ≤ 18 caractères ; paliers et points lus dans `Economy.Beauty` ; `Strings.VillageLevels.Order` contrôlé au chargement | conforme, sauf M5, m1, m7, m11 |

## Constats

### M1 (majeur, code) : bannière « palier gagné » à chaque connexion
`BeautyService.luau:191-198` envoie `BeautyTier` dès que le palier dépasse le calcul précédent de la session. Au chargement, `Lifecycle` démarre les services par ordre alphabétique : le `ProfileLoaded` de `BeautyService` (`:282`) calcule d'abord avec la beauté du village inconnue (0), puis celui de `VillageService` (`:1584` → `publish` → `pushBeauty` `:877-885` → `SetVillageBeauty` `:266-275`) recalcule avec la vraie valeur : le palier du village « monte » et la bannière part. Tout joueur dont le village vaut ≥ 25 (les 5 décors fixes, ou des niveaux) verra « ★ Coquet ! » ou plus à chaque arrivée ; même risque pour le pied des pistes si les remontées arrivent après le 1er calcul. Contraire au contrat (`Types/Beauty`, « jamais au chargement »). Déduit du code, **non reproduit** : TC-BEA-08.
- Correctif proposé (Lead) : dans `BeautyService`, ne pas émettre de bannière tant que la base de la session n'est pas posée : par ex. drapeau `seeded[player]` mis par le 1er `SetVillageBeauty` (ou un délai de grâce de quelques secondes après `ProfileLoaded`) ; avant, `tiersOf` est remplacé sans événement. Test unitaire : séquence « Recompute sans village puis SetVillageBeauty(25) » → aucun événement.

### M2 (majeur, spec / simulation / code) : le village n'atteint pas les paliers simulés
La simulation compte pour le village un « décor libre du joueur » (`economy_beauty_sim.py:74-90`, `village_decor` 30 / 50 / 70) qui n'existe pas dans le code : la beauté du village = décors fixes (25) + 5 par niveau (`VillageService.luau:880`), Embellir (`ve`) n'est pas codé. Conséquences en jeu, qui correspondent au profil « ignore » de la sim : Coquet ~2 h 48, Charmant ~7 h 34, Superbe ~8 h 29 (au lieu de 1 h 05, 1 h 24, 3 h 38), **Carte postale impossible** (85 au plus) ; « le 1er commerce au niveau 2 ouvre Superbe » (VILLAGE_NIVEAUX §1.4) est faux (il faut aussi 75 de beauté, soit ~10 plaques). Le gain annoncé (+4,0 % central) est donc surestimé pour le village. Avec les 12 niveaux, l'interface conseille « Encore 15 beauté pour Carte postale : améliore les commerces du village » (`BeautyTierRules.luau:148-149`, `Strings.luau:910`) alors qu'il n'y a plus rien à acheter.
- Correctif proposé : game-economy-designer relance la sim avec le modèle du code (sans `village_decor`) et tranche : coder Embellir (DEC-070) ou un autre apport (+3 à +5 de plus), ou abaisser l'exigence du village ; ui-ux : tant que 100 est inatteignable, ne pas promettre Carte postale (texte « Superbe, le plus beau palier du village pour l'instant »).

### M3 (majeur, économie à arbitrer) : les niveaux gonflent la beauté de la STATION
`BeautyRules.WithVillage` (`:159-171`, antérieur à DEC-087) ajoute la beauté du village à celle de la station (moyenne des 3 lieux + village, bornée à 100). Elle passe de +25 au plus à **+85** : une station aux lieux médiocres atteint 100 avec les niveaux. Lecteurs touchés : terme Beauté de la satisfaction (+10 au plus, `VisitorRules.luau:209`, `NoteRules.luau:121`), note du Guide (`GuideService.luau:181`), objectif `StationBeauty` (Station de carte postale). La spec dit ces effets « inchangés » et ne les a pas resimulés (BEAUTE §2.3, §4 limites).
- Correctif proposé : arbitrage game-economy-designer ; options : borner l'apport du village à la station (ex. `min(village, 25)`) ou faire du village un 4e lieu de la moyenne. Test : station aux 3 lieux à 20 + village 85 → beauté de la station attendue selon l'option choisie.

### M4 (majeur, critère non rempli) : plaque d'apparence muette sur le palier
Critère §5 n° 8 et §2.5 : « chaque plaque d'apparence dit le palier qu'elle ouvre ou « Look seulement » ». Non fait (`docs/ui/BEAUTE_PALIERS_UI.md` §4 : il manque au client le lieu de l'objet). C'est la cause d'origine de DEC-073 point 7 (« +4 beauté ne veut rien dire »).
- Correctif proposé : Lead pose sur les plaques `Look_*` un attribut `LookPlace` (lieu de rattachement calculé par `BeautyRules.PlaceOf`) et `LookOpensTier` (palier ouvert, 0 = look seulement) ; ui-ux affiche « +4 Beauté → Superbe : +2 clients sur 100 » ou « Look seulement : le lieu est déjà Carte postale ».

### M5 (majeur, spec / interface) : la location n'a pas de bâtiment à améliorer
La location n'a aucune cible d'apparence (`LookRules.TargetOfKind("Rental")` = nil). Ses paliers 3 et 4 dépendent d'un AUTRE objet amélioré à ≤ 30 m et plus proche d'elle que des autres lieux. La sim suppose le guichet (`Counter`, (20 ; −60) m) : il est à 29,2 m de `Rental_A`, hors de portée de `Rental_B` (50,6 m) et `Rental_C` (70,7 m), et peut être capté par le pied des pistes. Le conseil affiché « Passe un bâtiment de la location en version « Bois » » (`Strings.luau:916`) envoie le joueur chercher une plaque qui n'existe pas.
- Correctif proposé : game-economy-designer décide (donner des versions à la location, ou déclarer le guichet « bâtiment de la location » quel que soit l'emplacement) ; ui-ux : texte « Passe en version « Bois » un objet près de la location (guichet, casiers, point photo) ». Relevé en Play : TC-BEA-04.

### Mineurs
- **m1** `BeautyTierRules.luau:238-244` (aperçu de pose) : le serveur ne publie la version manquante que si la beauté suffit déjà ; un décor qui fait passer la buvette (déjà en Bois) de 70 à 80 affiche « · Superbe avec la version « Bois » » au lieu de « · Superbe ! ». Correctif : publier aussi `BeautyVersion<Lieu>` (`PlaceTier.version`) et le comparer à `TierVersion`.
- **m2** `StationPanel` : seul le lieu mis en avant affiche l'effet et le €/min ; le critère §5 n° 8 demande chaque jauge. Correctif (ui-ux) : ligne courte par lieu (« ★★ · ≈ +4 €/min »).
- **m3** `BeautyRules.luau:324-340` : la moyenne divise toujours par 5 min, seau en cours compris : affichage sous-estimé jusqu'à ~20 % en régime, et montée lente pendant 5 min après la connexion ou un nouveau palier. Correctif : diviser par la durée réellement couverte.
- **m4** `VillageLevelRules.luau:297-365` : un bit orphelin gardé par `Sanitize` compte +5 de beauté et, s'il est le dernier du commerce, impose sa part × prix (ex. `CafeL3b` seul → 40 % × 3,50 €). Seulement sur une sauvegarde corrompue. Correctif : `BeautyPoints` et `ShopOf` ignorent un bit dont `PrerequisiteMet` est faux (le bit reste sauvegardé).
- **m5** Garde earnRate : le commentaire (`VisitorService.luau:82-86`) et `economy_earnrate_guard_check.py` ne comptent ni les niveaux du village (× 2,46 sur les commerces) ni les paliers. Marge actuelle suffisante (≈ 1,54), mais à intégrer au script (game-economy-designer).
- **m6** `BEAUTE_QUI_RAPPORTE.md` §0 et §4 : chiffres périmés (pic 1,24 → 1,28 et +3,9 % ; la sim donne aujourd'hui 1,15 → 1,19 et +4,0 %, ignore 96,4 %). Mise à jour par game-economy-designer.
- **m7** `VillageLevelText.Effect` : « 30 sur 100 » ne compte pas la compétence « part des boutiques du village » ajoutée après (`VillageRules.Env`) ; la part réelle peut être plus haute. Cosmétique (même règle que les plaques du village).
- **m8** Compétence `VillageBeauty` (`EconomyProgression.luau:316`, `:453`) : aucun lecteur dans `src/` (grep). Antérieur à DEC-087 ; piste possible pour M2.
- **m9** `VisitorRules.luau:1099-1113` : la patinoire (commerce `Rink`) entre dans le tour de rôle de l'achat « en plus » du village ; la spec dit « commerces construits ». À confirmer par l'économie (TC-BEA-05).
- **m10** Outillage : `SetLevelsForDebug` non branché à MET_Debug, et aucune commande pour fixer `stats.skiersWelcomed` : les cas « N-ième client » (15 000 à 65 000) sont très longs en Play. Proposé au Lead : `D:Invoke("VillageLevels", n)` et `D:Invoke("Welcomed", n)` (Studio + `CanResetProfile`).
- **m11** `Strings.VillageLevels.BuiltStep` : la 1re étape d'un niveau en 2 étapes donne aussi +5 de beauté mais le message ne le dit pas. Cosmétique.

## Ce qui reste à prouver (Play, `_DEV`)
TC « 0 » (specs Luau, mesure de sauvegarde), TC-BEA-08 (M1), TC-BEA-04 (M5), TC-VNV-02 (prix exact, débit unique), TC-VNV-09 (migration sur un vrai profil `_DEV`), TC-VNV-10 (positions, lumières, emprise, captures).
