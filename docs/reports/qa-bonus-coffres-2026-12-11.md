# Relecture QA (2e agent) : bonus des coffres, DEC-136 point 2

QA Engineer, 2026-12-11. Branche `prototype-d3`, commits `6bb8ec9` (fusion `1fb96ba`) et `90fb503`. Lus en entier : `ChestBonusService`, `ChestBonusRules`, `Types/ChestBonus`, `Config/EconomyShop.ChestBonus`. Lus dans le diff : `ChestService` (Open, Buy, OpenIce, SendOdds, luckKey), `ItemsV7Service` (ConsumableUse), `CollectionSave` (`cb`), `AlphaSave`, `PotionRules.ValidUse`, `Types/Network`, les crochets du bon (V1, village, sommet), `ChestBonus.spec` et `SaveV8.spec` (pire cas). Spec de référence : `docs/design/BONUS_COFFRES.md`.

**Preuves.**
- RunAll en Play (179 specs, 2 137 / 0) et `ChestBonusMoneyLeft` 60 → 30 après 3 Sommets : résultats donnés par le Studio Director, **pas relancés** par la QA (pas d'outil Studio dans cette session).
- `py -3 -I -X utf8 tools/validation/economy_chest_bonus_sim.py` : « TOUS LES CONTRÔLES PASSENT (26/26) », dont K5 (Config = simulateur).
- Après les correctifs QA : `stylua --check` OK (contenu en LF), `check_top_locals` OK (764 modules), `rojo build` OK pour `test.project.json` et `default.project.json`. **La nouvelle spec n'a pas été exécutée** (statut : généré).

**Bilan : 0 S1, 0 S2, 4 S3.** 2 correctifs appliqués (1 test, 1 constante).

## 1. Réponses aux 6 points

| Point | Verdict | Preuve (lecture du code, sauf mention) |
|---|---|---|
| 1. Remote `ConsumableUse` | Conforme côté serveur. 2 S3 (QA-B3, QA-B4) | Liste fermée : `PotionRules.ValidUse` accepte 1 argument parmi 4 identifiants, testé par `ChestBonus.spec`. Seau : 2 jetons, 0,5/s (`Types/Network`). ItemsV7 éteint : les 4 chemins répondent `"Unavailable"` sans rien dépenser, et l'aurore offerte reste en place. Le ciel du serveur est vérifié **avant** `TakeAuroraGift`, donc un ciel occupé ne consomme pas le cadeau. |
| 2. Atomicité Open / Buy / OpenIce | Conforme | `commit` puis `write`, puis `grantBonuses` (pcall), puis `announce` : tout tient dans un seul pas, sans yield. J'ai vérifié qu'aucune fonction appelée ne yield : `BoostService.Grant`/`store`, `MovementService.SetSpeedBoost`, `ProgressService.GetTreeTotals`, `FeatureGate.IsOn`, `MarkDirty`. Buy : le bonus n'est tiré qu'après `ChestBuyRules.Commit == "Written"`. Si le débit ou l'écriture échoue, rien n'est tiré, donc il n'y a jamais de double don. Si le bonus lève une erreur, l'objet reste donné, sans bonus, et l'anomalie est journalisée. L'objet, le bonus et `cb` sont dans le même profil : une sauvegarde ou une reprise les garde ou les perd ensemble. |
| 3. Plafond du jour | Conforme depuis `90fb503` | Reconnexion : `cb` est maintenant recopié par `AlphaSave.Encode`, et `SaveV8` relit `cb` au pire cas. Autre serveur : protégé par le verrou de session de `PlayerDataService`. Jour UTC : `MoneyUsed` vaut 0 si `day` diffère, et `Advance` réécrit `day`. C'est le comportement voulu (§4 règle 3). Le cas « 20 clés d'affilée » est couvert par `ChestBonus.spec` (critère 7). La reconnexion n'a **pas été jouée** : voir la procédure §3. |
| 4. Afficher = tirer, PolicyService | Conforme au moment de l'affichage. 1 S3 latent (QA-B1) | `View` et `Draw` passent par le même `Resolve`. `ViewKey` renvoie la liste quand l'argent restant, la réserve, les charges, ItemsV7, l'aurore ou le bon changent (contrôle chaque seconde). Buy : `RegionPolicyService.CheckPaidChest` passe avant le prix et le débit. La liste des bonus est envoyée avec les chances des objets (`ChestOdds.bonus`), et les pourcentages sont exacts (poids sur 1 000). |
| 5. Budget de sauvegarde | Pas de compactage de `cb` recommandé | Au plafond du format, `cb` coûte 27 octets (`,"cb":[999999,1000,86400,1]`). Il est déjà compté dans les 24 159 octets. En un seul entier, on gagnerait 6 octets au mieux, ou 9 avec des bornes de jeu (argent ≤ 63, bon ≤ 3 600 s) : ça ne vaut pas un changement de format. Le vrai risque, c'est la marge globale (417 octets, 1,7 %). Proposition au Lead : un détail par champ dans le `print` de `SaveV8`, et un compactage **avant** le prochain champ si la marge passe sous 300 octets. |
| 6. Règle de relecture Encode → AlphaSave | **Test ajouté** | Voir §2. |

## 2. Correctifs appliqués

**Test de la règle de relecture** (`tests/unit/CollectionSave.spec.luau`, nouveau test « règle de relecture… », dans une spec déjà présente dans `RunAll` : aucune ligne à ajouter).
- `fullCollection()` construit une collection où **chaque** champ v6 a une valeur valide différente de son défaut, `cb` compris.
- Une garde fait échouer le test si un futur champ de `CollectionSave.Defaults()` n'y est pas renseigné. Sans cette garde, une sous-clé facultative comme `cb` échapperait au test.
- Le test vérifie que :
  1. chaque sous-clé de `CollectionSave.Encode` se retrouve identique dans `AlphaSave.Encode(...).collection` ;
  2. AlphaSave n'écrit pas d'autre sous-clé que les siennes (`a`, `c`, `s`, `k`) ;
  3. `DefaultCollection` et `decodeCollection` contiennent chaque champ v6 ;
  4. après décodage puis recodage, chaque sous-clé revient identique, sans correction.
- Raisonnement, **non exécuté** : sans la ligne `cb = compact.cb` (l'état d'avant `90fb503`), la vérification 1 échoue. Sans `chestBonus = v6.chestBonus` dans `decodeCollection` ou dans `DefaultCollection`, c'est la vérification 3 qui échoue.
- **À faire par le Studio Director** : RunAll (attendu : 2 138 / 0). Puis le cycle de non-régression : retirer la ligne `cb = compact.cb` de `AlphaSave.Encode`, constater l'échec, remettre la ligne.

**QA-B2 · Nombre magique** (`ChestBonusService.Grant`) : `math.clamp(..., 0, 10)` devient `Chest.MaxOpenBatch` (règle QA m5 : une seule constante). Le comportement ne change pas aujourd'hui (10 = 10). Pas de spec possible sur le service seul.

## 3. Défauts

### S1
Aucun.

### S2
Aucun.

### S3

**QA-B1 · Le bonus est résolu après l'objet, alors que la liste est montrée avant** (lead-luau-developer, `ChestService.commit` et `Buy` ; latent tant que `Features.ItemsV7 = false`)
- `grantBonuses` calcule le contexte **après** `write` : l'objet du coffre est déjà compté.
- Si l'objet est une potion, il peut remplir les charges. Exemple : 9 chocolats sur 10, la liste annonce « 2 chocolats », l'objet tiré est un chocolat (10/10), et le bonus devient 30 éclats (« Full »).
- Si l'objet est `SkyAurora`, il devient possédé et prêt, et le bonus « aurore » devient 60 éclats.
- Pour un lot de 10, tous les objets sont écrits avant les bonus.
- Les replis valent autant que le bonus (contrôle B6 du simulateur), mais le contrat (« le tirage suit EXACTEMENT cette liste ») et le critère 5 ne sont pas tenus dans ces cas.
- Proposition (Lead, à trancher) :
  - soit prendre le contexte **avant** l'écriture de l'objet ; il faudra alors décider du sort d'une charge au-delà de `PotionStackMax` (le format accepte 15) ;
  - soit l'écrire dans la liste (« le bonus tient compte de l'objet reçu ») et dans `Types/ChestBonus`.
- À régler avant `ItemsV7 = true`.

**QA-B2 · Nombre magique 10** : corrigé (§2).

**QA-B3 · Aucun client n'envoie `ConsumableUse`** (lead-luau-developer + ui-ux)
- `grep ConsumableUse src/client` ne trouve rien. Avec le sac éteint, une potion ou une aurore offerte par un coffre ne pourrait pas être utilisée.
- Aujourd'hui, c'est sans effet : ItemsV7 est éteint, donc ces bonus deviennent des éclats.
- **Bloquant avant d'allumer ItemsV7**. Le cas de l'affiche est le pire : elle est comptée dans le plafond d'argent du jour, alors que le joueur ne peut pas la lancer.

**QA-B4 · `ConsumableUse` ne répond pas quand le seau est vide** (`ItemsV7Service.Start`)
- `Net.OnServerEvent` est appelé sans `onRateLimited`, alors que `ChestBuy` répond `"Busy"` (QA m-A). Le client resterait sans réponse.
- Proposition : passer un 4e argument qui envoie `ActionResult { action = "ConsumableUse", ok = false, error = "Busy" }`.

Remarques sans gravité (bon éteint, ou formulation) :
- **Grande Fête** : le code range 2 charges de Fête dans la réserve, et le joueur les lance une par une. La spec §4 règle 5 parle de « 2 charges lancées ensemble ». La valeur est la même. Il faut aligner le texte de la spec ou celui de l'interface (Économie / ui-ux).
- **Bon sur les niveaux de commerce** (`VillageService`, `VillageLevelRules.CheckBuy`) : la règle 7 exclut « les petites améliorations ». Il faut décider si un niveau de commerce est une « étape de bâtiment » avant d'allumer `CouponEnabled`.
- **Lot de 10 et plafond** : la liste montre l'état pour **un** coffre. Dans un lot, les coffres suivants peuvent passer en éclats (plafond, réserve). C'est cohérent avec « à cet instant », mais une ligne d'aide serait utile (ui-ux).

## 4. Procédure manuelle (non exécutée) : TC-BONUS-01, plafond après reconnexion

Préconditions : place de test, store `_DEV`, coffres allumés.
1. Ouvrir 3 coffres Sommet par MET_Debug et noter `ChestBonusMoneyLeft` (ex. 30).
2. Attendre 15 s (sauvegarde regroupée), quitter, revenir.
3. Attendu : `ChestBonusMoneyLeft` a la même valeur qu'avant le départ, et `MET_Debug` montre `state.day` = jour UTC du jour.

Preuve à joindre : les 2 valeurs de l'attribut et la ligne de log de la sauvegarde.

## 5. Non vérifié

Rien n'a été joué par la QA. La nouvelle spec n'a pas été exécutée. Ni l'achat en € avec PolicyService restreint ni la reconnexion n'ont été testés en Play. L'interface (« Détails », révélation) n'a pas été relue : ce sont des fichiers de menus réservés à d'autres agents.
