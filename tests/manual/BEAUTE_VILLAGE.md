# Test manuel : la beauté qui rapporte et niveaux 2-3 du village (DEC-087)

QA Engineer, 2026-12-09 · Pour : Studio Director (Play dans Studio, **place de test**, store `_DEV` seulement) · Code : `BeautyService`, `VisitorService`, `VillageService`, `BeautyRules`, `VillageLevelRules`, `VisitorRules.BeautyExtras`, `PlayerData` v15 (fusion `15a0fd3`) ; `UI/BeautyUi`, `UI/BeautyTierRules`, `UI/VillageLevelText`, `UI/PadGuide`, `UI/VillageUi`, `UI/StationPanel` (fusion `edcc8c3`) · Specs : `docs/design/BEAUTE_QUI_RAPPORTE.md` §5, `docs/design/VILLAGE_NIVEAUX.md` §6 · Revue : `docs/reports/qa-beaute-village-2026-12-09.md` · Statut : **non exécuté** (procédure).

## Préparation commune
- Play « Clients et serveur », 1 joueur (2 joueurs pour TC-VNV-06). Console serveur : `local D = game:GetService("ServerScriptService").MET_Debug` ; `local p = game.Players:GetPlayers()[1]`.
- Lire les paliers (serveur) : `for _, l in {"Base","Rental","Cafe","Village"} do print(l, p:GetAttribute("Beauty"..l), p:GetAttribute("BeautyTier"..l), p:GetAttribute("BeautyNeed"..l), p:GetAttribute("BeautyEarn"..l)) end`.
- Console client : `local R = game.ReplicatedStorage:FindFirstChild("Remotes", true)` ; Remote `R.PadBuy`.
- Argent : `D:Invoke("Credit", c)` ; solde : `D:Invoke("Cents")`. Achat réel sans contrôle de distance : `D:Invoke("V1Buy", "<padId>")` (passe par `PadService.BuyForDebug`, accepte aussi `Village_N<n>` et `Look_…`).
- Ventes : `D:Invoke("ForceOpen", true)`, `D:Invoke("VisitorsReset")`, `D:Invoke("VisitorsStep", n)` (bilan déterministe), `D:Invoke("Visitors")`.
- **Manque à l'outil** (proposé au Lead, constat m10 de la revue) : aucune commande pour fixer `stats.skiersWelcomed` ni pour `VillageService.SetLevelsForDebug`. Les cas marqués « (N-ième client) » demandent soit ces commandes, soit de longues séries de `VisitorsStep 3600`.

## 0. Tests automatiques (d'abord)
`RunAll` dans le Play. Attendu verts : `BeautyTiers.spec`, `VillageLevels.spec`, `BeautyTierUi.spec`, `SaveV8.spec`, `PlayerData.spec`, `SaveV6/7/9.spec`. Noter la ligne `[SaveV8] … pire cas …` (budget 24 576 octets). Aucun de ces specs n'a encore été exécuté.

## A. Paliers de beauté (BEAUTE_QUI_RAPPORTE §5)

### TC-BEA-01 Seuils et versions (critère 1, en jeu)
1. Profil neuf, Réveil jusqu'au carnet (`D:Invoke("PadsUntil", …)`), buvette réparée. Lire les attributs.
2. Poser des décors autour de la buvette jusqu'à 24, puis 25, 50, 75 (`D:Invoke("Beauty")` pour la valeur exacte).
Attendu : 24 → `BeautyTierCafe` 0 ; 25 → 1 ; 50 → 2 ; 75 sans buvette v2 → 2 et `BeautyNeedCafe` = 2 ; acheter `Look_Cafe_2_<id buvette>` (`D:Invoke("V1Buy", …)`) → 3 dans la seconde, `BeautyNeedCafe` 0 ; beauté 100 sans v3 → 3 et Need 3 ; v3 → 4.

### TC-BEA-02 Buvette : chocolats en plus (critère 2)
Buvette Superbe (`BeautyTierCafe` = 3), `D:Invoke("VisitorsReset")`, noter les chocolats servis, `D:Invoke("VisitorsStep", n)` jusqu'à 100 clients encaissés.
Attendu : exactement 4 chocolats de plus qu'avec la même station au palier 0 (même série de pas), au prix du chocolat, journal `Customer`. Coquet : 1. Sans buvette : 0.

### TC-BEA-03 Pied des pistes (critère 3)
Pied des pistes Charmant, luge des enfants construite (part 30 %). 100 clients encaissés.
Attendu : 32 achats à la luge (au lieu de 30). Avec une part de petit endroit à 99 % : jamais plus de 100 achats sur 100.

### TC-BEA-04 Location : skis de test (critère 4) et rattachement réel
1. Noter la position de la location (`Rental_A`, `_B` ou `_C`) et `D:Invoke("Beauty")` : le guichet (`Counter`) et le panneau sont-ils rattachés à la location, au pied des pistes ou à rien ?
2. Acheter le guichet v2 (`Look_Counter_2`) : `BeautyNeedRental` repasse-t-il à 0 ?
3. Refaire avec la location sur `Rental_B` puis `Rental_C`.
Attendu (spec) : Location Carte postale = 3 skis de test sur 100 clients dont 50 déjà équipés. **À relever** (constat M5) : avec quel(s) emplacement(s) la location peut atteindre Superbe ; texte affiché quand elle ne le peut pas.

### TC-BEA-05 Village : un achat de plus à tour de rôle (critère 5)
`D:Invoke("VillageBuyAll")`, puis atteindre Village Superbe (beauté ≥ 75 ET un commerce niveau 2 : constat M2, il faut ~10 plaques de niveau). 100 clients.
Attendu : 4 achats de plus, un par commerce à tour de rôle. Noter si la patinoire est dans le tour (question m9).

### TC-BEA-06 Station fermée, Fête (critère 6)
1. Station fermée (`D:Invoke("ForceOpen", false)`) : 60 pas → aucune vente « en plus » (`BeautyEarn*` retombent à 0 en 5 min).
2. Fête active : ventes en plus × 2 ; Fête + Coup de feu : × 2, jamais × 3.

### TC-BEA-07 Démolition et reconnexion (critère 7)
1. Lieu à 100 dont la version 3 vient d'un objet SECONDAIRE (ex. point photo v3 rattaché au pied des pistes, `Look_PhotoSpot_3_<id>`) : `D:Invoke("Remove", <id du point photo>)` → palier 3 dans la seconde, remboursement inchangé (règle E3-04), rien d'autre ne change. (Démolir la buvette elle-même retire le lieu « Café » entier : palier 0, attendu.)
2. Démolir un décor qui fait passer sous 75 : palier 2 dans la seconde, aucune bannière.
3. `D:Invoke("Save")`, Stop, Play : mêmes paliers qu'avant (aucun champ sauvegardé en plus).

### TC-BEA-08 Bannière : jamais au chargement (constat M1)
1. Profil avec le village complet (`VillageBuyAll` : beauté du village 25) et au moins un lieu Charmant. `Save`, Stop, Play.
Attendu (spec) : **aucune** bannière « ★ Coquet ! » ni « Charmant ! » à l'arrivée. **Obtenu attendu avec le code actuel : bannière du village (et peut-être du pied des pistes) à chaque connexion** → défaut à confirmer, noter le texte exact.
2. En jeu, poser un décor qui fait gagner un palier : bannière une fois, son, étincelles. En perdre un : aucune bannière.

### TC-BEA-09 Affichage (critère 8)
Ma station › Station, carte Beauté : 4 lignes avec étoiles ; titre « Beauté N · rapporte ≈ +x €/min » ; ligne du lieu mis en avant avec l'effet et le montant.
Comparer « ≈ +x €/min » au relevé : `BeautyEarn<Lieu>` (centimes/min) et au bilan de `VisitorsStep 300`. Noter l'écart dans les 5 premières minutes (constat m3).
Aperçu de pose d'un décor près d'une buvette déjà en v2 qui fait passer 70 → 80 : texte affiché (constat m1 : « Superbe avec la version Bois » alors qu'elle est déjà en Bois ?).
Plaque d'apparence (`Look_*`) : dit-elle le palier qu'elle ouvre ou « Look seulement » ? (constat M4 : non fait.)

### TC-BEA-10 Requêtes forgées (critère 9)
Client : `R.PadBuy:FireServer("Look_Cafe_3_999999")`, `R.PadBuy:FireServer(string.rep("A", 200))`, `R.PadBuy:FireServer({})`.
Attendu : refus ou rejet `invalid`, aucun palier ni attribut changé ; aucune Remote ne reçoit une beauté (vérifier `Remotes` : rien qui porte « Beauty »).

## B. Niveaux 2 et 3 du village (VILLAGE_NIVEAUX §6)

### TC-VNV-01 Plaque grise avant le N-ième client, requête forgée (critère 1) (N-ième client)
1. `D:Invoke("VillageBuyAll")`, `D:Invoke("Credit", 10000000)`. Plaque `Pad_Village_N1` devant le café : grise, « 15 000 clients ».
2. Client : `R.PadBuy:FireServer("Village_N1")` à côté de la plaque → `Locked`, solde inchangé, `p:GetAttribute("VillageLevels")` = 0.
3. `R.PadBuy:FireServer("Village_N7")`, `("Village_N13")`, `("Village_N01")`, `("Village_N0")` → `Locked` / `Invalid`, aucun débit.

### TC-VNV-02 Achat : prix exact, débit unique, double achat, ordre (N-ième client)
Après le 15 000e client : `R.PadBuy:FireServer("Village_N1")` au bord de la plaque.
Attendu : `ok`, `cost = 150000`, −1 500,00 € une fois ; `VillageLevels` = 1 ; message « Niveaux 1 / 12 ». Puis `for i=1,10 do R.PadBuy:FireServer("Village_N1") end` → `Owned` ou rejet `rate`, aucun débit.
Solde à 1 499 € : refus `Funds`, `VillageLevels` inchangé (bit défait).
Distance : à 20 m de la plaque → `TooFar`. Plaque d'un autre joueur (2 joueurs, TC-VNV-06).

### TC-VNV-03 Ventes du café niveau 2 (critère 2)
100 clients encaissés (`VisitorsStep`) avant / après la terrasse : 25 achats à 2,00 € → 30 à 2,50 € (sans compétence « part des boutiques » ; sinon + ses points). Journal `Customer`. Station fermée : 0.

### TC-VNV-04 Niveau 3 en 2 étapes (critère 3) (N-ième client)
Café L2 acheté, 55 000e client : `Village_N6` (véranda) → dépense moyenne 1,075 € par client au café ; `Village_N7` → 40 % × 3,50 €. `Village_N7` avant `N6` → `Locked`.

### TC-VNV-05 Ordre des niveaux (critère 4)
Avec 60 000 clients et le niveau 2 de la boutique de souvenirs non acheté : la plaque de niveau 3 n'apparaît pas (`Station/Pad_Village_N8` absent), `R.PadBuy:FireServer("Village_N8")` → `Locked`.

### TC-VNV-06 Autre vallée
2 joueurs. Joueur A debout sur la plaque `Village_N1` de B, envoie `Village_N1` → `TooFar` (distance mesurée à SA plaque) et rien ne change chez B.

### TC-VNV-07 Beauté +5 et reconnexion (critère 5)
`BeautyVillage` avant / après chaque plaque : +5 exactement, une seule fois (re-envoi = `Owned`). `Save`, Stop, Play : `VillageLevels`, `BeautyVillage`, parts des commerces identiques. Tout le village + 12 niveaux : `BeautyVillage` = 85, `BeautyTierVillage` = 3 ; noter le conseil affiché pour Carte postale (constat M2).
Noter aussi `StationBeauty` avant / après (constat M3 : la beauté du village s'ajoute à celle de la station).

### TC-VNV-08 Déplacement et pas de remboursement (critère 6)
Restaurant niveau 2 : « Déplacer » (onglet Village) → pièces de niveau suivent le bâtiment, `VillageLevels` inchangé, aucun crédit.

### TC-VNV-09 Migration v14 → v15 (store `_DEV`)
1. Profil v14 de test (copie d'un profil `_DEV` d'avant la fusion) : chargement → `schemaVersion` 15, `vn` 0, aucune correction, rien d'autre changé (`D:Invoke("GetProfile")`).
2. Enregistrement étiqueté v14 qui porte `vn` (fabriqué dans le store `_DEV` uniquement) : chargement refusé (`MigrationFailed`, Kick), aucune écriture.
3. `vn` illisible (`-1`, `1.5`, `"x"`) : 0 et correction ; `vn = 8191` : 4095 et correction « bits ».

### TC-VNV-10 Pièces de niveau, lumières, emprise
Avec les 12 niveaux (`SetLevelsForDebug` quand il sera branché, sinon achats réels) :
- Aucune pièce ne traverse une autre plaque, un lampadaire, la rue, la porte d'un commerce ; aucune ne bloque l'avatar (CanCollide faux) ; la plaque de niveau est visible et accessible devant chaque façade.
- Nombre de `Light` sous `Station/Village` identique avant / après (`#` des descendants `IsA("Light")`) ; quotas `LightQuota` inchangés.
- Étage : posé seulement si le modèle porte le repère `StoreyBase`, toit d'origine caché ; sinon absent sans erreur.
- Console serveur : aucun `warn` « Aspect absent » ni « visuel en erreur ».
Capture par commerce pour la revue Art.
