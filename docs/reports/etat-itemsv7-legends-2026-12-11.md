# État des lieux : drapeaux `ItemsV7` et `Legends` (2026-12-11)

Lead Luau Developer, pour le Studio Director. **Lecture seule** : aucun code modifié. Branche `prototype-d3` (HEAD `82eb3b1`).
Statut des constats : **lecture du code et des documents**. Aucune spec lancée, aucun Play (pas de moteur Luau sur la machine).
Le chiffre du pire cas (24 159 / 24 576 octets) vient du brief : je ne l'ai pas remesuré.

## En bref

| | `ItemsV7` | `Legends` |
|---|---|---|
| Serveur | **Presque fini** : potions, aurore, radio, affiche, pourboire, chance | **Absent** : contrats, Config et champ de sauvegarde seulement, aucun `LegendService` |
| Client / interface | **Manque l'essentiel** : rien n'envoie `ConsumableUse`, aucun minuteur, aucun écran « utiliser / garder » | **Rien** : ni visiteur, ni bulle, ni Album, ni textes |
| Octets ajoutés au pire cas | **0** (déjà compté) | **0** (déjà compté) |
| Travail pour allumer | ≈ 23 à 31 h (Lead, ui-ux, QA) | ≈ 50 à 70 h, plus l'Art |
| Recommandation | **Allumer au lancement**, périmètre réduit et sous conditions (§3) | **1re mise à jour** |

---

## 1. `Features.ItemsV7`

### 1.1 Ce qui est codé (serveur, généré, jamais joué)
- `Services/ItemsV7Service` gère les potions (chocolat, thermos, affiche), l'aurore du serveur, la radio donnée au palier 2 (DEC-107 C), `AddCharges` (thermos du pack Pionnier) et la Remote `ConsumableUse` (DEC-136, sac éteint).
- Règles pures : `Utilities/PotionRules`, `Utilities/AuroraRules`, `Utilities/TipRules`, `Utilities/SpendRules`.
- `Services/LuckService` calcule la chance (aurore, tasses, soir). `Services/CustomerSpend` applique la radio et l'affiche. `MovementService` applique le thermos (CV7-03, `fe5c0eb`).
- Pourboires : `Services/TipService` et `Services/VisitorHitService` (touche décidée par le serveur, pas pendant une cinématique, `7b70f37`).
- `Services/WornV7Service` publie l'aura et l'impact de boule.
- Bonus des coffres : `ChestBonusRules` remplace par des éclats, avec la raison « Off », tout bonus potion ou aurore quand le drapeau est éteint.
- Sauvegarde v23 / v24 (`au`, `pc`, `pa`, `tp`, `vp`, `cb`) : active quelle que soit la valeur du drapeau.
- Tests : `ItemsV7.spec`, `ChestBonus.spec`, `VisitorHit.spec`, pire cas de `SaveV8.spec`. Les commits disent « specs non lancées, non joué ».

### 1.2 Ce qui manque
- **QA-B3 (bloquant)** : aucun client n'envoie `ConsumableUse` (`grep` dans `src/client` : rien) et le sac est éteint. Une fois le drapeau allumé, une potion, une aurore offerte ou les 3 thermos du pack Pionnier **ne pourraient toujours pas servir**. Source : `docs/reports/qa-bonus-coffres-2026-12-11.md`.
- **QA-B1** : le bonus est résolu après l'écriture de l'objet. La liste affichée peut donc différer de ce qui est donné (potion au plafond, aurore tirée). À régler avant d'allumer.
- **QA-B4** : `ConsumableUse` ne répond pas quand le seau est vide (il manque un `"Busy"`).
- **m3** (`security-chests-v7-evenings-2026-12-09.md`, tranché « oui, partout » dans COFFRES_V7 §20.4) : la radio, l'affiche et le soir ne s'appliquent pas encore à la nuit d'hôtel (`EconomyService`) ni au VIP du sommet (`SummitService`). L'écart est faible.
- Interface (ui-ux), rien n'est fait :
  - choix « Utiliser maintenant / Garder » à la révélation (BONUS_COFFRES §4 règle 6, « à trancher par le Lead ») ;
  - un endroit pour boire une potion gardée ;
  - minuteurs des tasses, du thermos et de l'affiche (attributs déjà publiés, lus par personne : `CocoaCups`, `SpeedPotionEnds`, `PosterEnds`, `PotionCharges`) ;
  - bouton et compte à rebours de l'aurore (`AuroraNext`), bandeau « aurore lancée par X » (`AuroraOwner`) ;
  - célébration de la radio (`RadioGiftAt`, lu par personne) ;
  - textes des refus (« Déjà 2 tasses », « Le ciel se repose : encore X min ») : absents de `Strings`.
- Déjà côté client : ciel de l'aurore (`EveningSkyController`), réplique du visiteur touché (`VisitorController`), rendu des auras et des impacts (`WornFxController`), noms FR/EN des objets, lignes de bonus dans « Détails ».

### 1.3 Seulement spécifié, ou dépendant d'un autre drapeau
- **Les pourboires dépendent aussi de `Features.Snowballs`**, qui est éteint. Sans lancer de boule, aucun visiteur n'est touché. Allumer `ItemsV7` ne rallume donc ni les pourboires ni leur ×1,5 / ×2 des soirées : il faut aussi `Snowballs` (écran de réglage, relecture sécurité, Play à 2 joueurs).
- **Auras et impacts** : aucune Remote d'équipement n'existe (en-tête de `WornV7Service`). Ils restent invisibles même avec le drapeau allumé.
- Visiteurs en plus pendant l'affiche (« effet visuel au choix du Lead », COFFRES_V7 §5.3) : non fait. L'effet d'argent, lui, est codé.
- Documents : `docs/design/COFFRES_V7.md` (§4, §5, §7, §8, §14, §20), `docs/design/BONUS_COFFRES.md`, `docs/design/SOIREES.md` §4.3, DEC-100, DEC-101, DEC-105, DEC-107 C, DEC-136.

### 1.4 Ce que demande l'en-tête de `Features.luau`

| Demandé | État |
|---|---|
| Relecture QA argent et sauvegarde | **Faite pour le serveur.** CV7-01 (`de8199b`), CV7-03 (`7b70f37`, `fe5c0eb`), radio (`security-analytics-policy-radio`), bonus des coffres (`qa-bonus-coffres`). **Restent ouverts : QA-B1, B3, B4.** Le futur chemin client n'a pas été relu. |
| Textes (ui-ux) | **En partie** : noms et lignes de bonus. Manquent l'écran d'utilisation, les minuteurs, les refus et la radio. |
| Play à 2 joueurs | **Pas fait.** Aucune trace dans `tests/manual/`. |
| (Règle G1) Config non provisoire | `EconomyShop.Provisional = false` : OK. |

### 1.5 Estimation pour allumer avant le gel (périmètre réduit : potions, aurore, radio, affiche)

| Rôle | Tâches | Heures |
|---|---|---|
| Lead | QA-B1 (contexte pris avant l'objet), QA-B4, contrôleur client `ConsumableUse` (intention et réponse `ActionResult`), m3 (hôtel, sommet), lecture de `RadioGiftAt`, RunAll en Studio et corrections | 9 à 12 |
| ui-ux | « Utiliser / Garder » à la révélation, petit panneau « Potions » (sans le sac), minuteurs dans le HUD, aurore (bouton, compte à rebours, bandeau), textes des refus, carte de la radio, FR et EN | 8 à 11 |
| QA | Relecture du chemin client et des correctifs (argent, Robux du pack), Play à 2 joueurs : 2 aurores, 3e tasse, thermos, affiche ×1,2, radio au palier 2, thermos du Pionnier, minuteurs après reconnexion | 5 à 7 |
| Économie | Relancer la carte des 6 heures **avec la radio** (le script ne la mentionne pas). COFFRES_V7 §20.1 annonce environ −9 % sur la durée du contenu. | 1 à 2 |

---

## 2. `Features.Legends`

### 2.1 Ce qui est codé
- Contrats : `Types/Legend` (15 visiteurs, raretés, 15 demandes, 10 conditions d'arrivée, Album sur 30 bits).
- Config : `Config/Legends` (`Provisional = false`, 25 ± 5 min, visite de 5 min, dès le 1 000e client). Récompenses : `Config/EconomyShop.Vip`.
- Contrôle `LiveChecks.Legends`. Champ de sauvegarde `legends` (v16, `LiveSave.WithLegend`). Payeur `"Vip"` dans `EconomyService`.
- `PlayEvents` émet si `Legends` est effectif.
- `EveningRules.ShouldCallLegend` et le signal `EveningService.PurpleStarted` existent, **sans abonné**. C'est sans danger : le signal tire dans le vide.
- Les quêtes `QJ25` et `QH15` (`VipSatisfied`) sont exclues tant que le drapeau est éteint (`QuestRules`).

### 2.2 Ce qui manque (presque tout)
- **Serveur** : `LegendService` n'existe pas. Il faut :
  - le planning : temps de station ouverte, pas pendant les 25 premières minutes ni pendant une cinématique, un visiteur à la fois, les inconnus d'abord ;
  - les 10 conditions d'arrivée et les 15 demandes ;
  - des **mesures qui n'existent pas encore** : longueur de la file du téléski, départs fâchés de la file du guichet, zones place / hôtel / belvédère ;
  - la dépense ×5, la prime, le coffre et le souvenir à la 1re demande exaucée ;
  - l'écriture de l'Album, l'abonnement à `PurpleStarted` ;
  - les commandes MET_Debug (sans elles, les attentes de 25 min ne se testent pas) et les specs.
- **Client** : un visiteur R15 dédié (étoile dorée, chemin d'arrivée, dialogue de proximité). Rien n'existe.
- **ui-ux** : ligne d'arrivée, boîte de dialogue, demande dans la carte d'objectif, Album des légendes (15 pages, tampon doré), carte de 1re récompense. Clés `Strings.Vip.<Id>.*` (CLIENTS_VIP_V2 §4) : environ 135 clés FR, plus l'EN. Aucune n'est écrite.
- **Art** : 15 tenues et leurs accessoires (CLIENTS_VIP_V2 §5). Non modélisés.
- **Encore ouvert** :
  - CLIENTS_VIP_V2 §6 : 6 questions au créateur, sans réponse dans `Decisions.md` ;
  - souvenirs exclusifs (§3 bis) : au stade de proposition ;
  - V03 « à mesurer en Play », V06 à confirmer (économie).
- Documents : `docs/narrative/CLIENTS_VIP_V2.md`, `docs/design/ECONOMIE_BOUTIQUE_V2.md` §6, `docs/design/SOIREES.md` §4.4, DEC-105, D12 (cinématique du visiteur légendaire).

### 2.3 Ce que demande l'en-tête de `Features.luau`
`Legends` n'a pas de ligne propre. La règle G1 s'applique donc : lot du service, relecture QA, Config non provisoire, Play.
- Config : OK.
- Lot du service : **non écrit**.
- Relecture QA : **impossible tant que le service n'existe pas**.
- Play : non fait.

### 2.4 Estimation

| Rôle | Heures |
|---|---|
| Lead (service, mesures, visiteur client, specs, MET_Debug) | 24 à 32 |
| ui-ux (Album, dialogue, carte, environ 270 textes FR et EN) | 12 à 16 |
| QA (argent, Album, Play à 2 joueurs sur des sessions longues) | 6 à 8 |
| Art (15 tenues) et créateur (6 questions) | en plus |

Total : **environ 50 à 70 h**, sur 4 à 5 jours avant le gel, en concurrence avec la boutique, les coffres et les tests chronométrés. **Pas réaliste.**

---

## 3. Sauvegarde

- **ItemsV7 : 0 octet ajouté au pire cas.** `SaveV8.spec` met déjà `au`, `pc` (plafond), `pa` (4 × 2^31−1), `tp`, `vp` et `cb` au plafond, possède tout l'ordre figé (radio comprise) et réserve les places jusqu'à 256. Sur un profil réel, allumer remplit des champs déjà écrits à zéro : environ **+60 octets** (estimation d'après `CollectionSave.Encode` : `pa` +36, `tp` +11, `au` +9, `pc` +3). Cela reste sous le pire cas.
- **Legends : 0 octet ajouté au pire cas.** `data.legends = LiveSave.LegendsMax` y est déjà. Sur un profil réel : au plus **+9 octets** (de `0` à `1073741823`).
- **Risques restants** :
  - Si les souvenirs (§3 bis) deviennent des objets du catalogue, ils entrent dans la réserve de 256 places : 0 octet. S'ils deviennent un champ à part, il faut les mesurer.
  - Un futur champ « dernière visite » persistant (non prévu : `Types/Legend` garde la visite en mémoire) coûterait environ 20 octets, sur une marge de **417 octets**.
  - QA-B1 : si l'on autorise une charge au-delà de `PotionStackMax`, le format accepte jusqu'à 15. Pas d'octet en plus.

## 4. Risques au lancement si `ItemsV7` reste éteint
1. **Pack Pionnier (99 R$, DEC-107)** : il donne 3 thermos **impossibles à boire** (`qa-boutique-quetes-horsligne-2026-12-10.md`, « Avant d'allumer RobuxShop : ItemsV7 allumé »). C'est du contenu payé qui n'est pas livré.
2. **Coffre de l'Aurore (129 R$, DEC-135)** : 60 % de sa table de bonus (aurore 30 %, 2 chocolats 30 %) devient des éclats « Off ». Son identité, « la chance et le ciel », disparaît.
3. Potions et aurore **tirées comme objets** des coffres (allumés le 26/12) : elles sont possédées mais inutiles.
4. Pas de radio au palier 2 : le contenu dure environ 9 % de plus que dans les simulations de la boutique. Ce n'est pas grave en soi, mais il faut le savoir.
5. À vérifier par le Studio Director : le coffre de l'Aurore vendu en Robux donne des « chocolats de chance ». La règle du Studio de DEC-107 (18:24 UTC) dit « aucune potion de chance […] dans un produit Robux ». DEC-135 point 5 l'assouplit-elle ? Je ne tranche pas.

## 5. Recommandation
- **`ItemsV7` : allumer au lancement, en périmètre réduit.** Potions, aurore, radio et affiche. Les pourboires restent dormants derrière `Snowballs`, sans code à séparer.
  - Conditions : QA-B1, B3 et B4 corrigés, chemin client et écrans ui-ux livrés **avant le 13/12** ; relecture QA et Play à 2 joueurs **avant le 15/12**.
  - Repli si ce n'est pas tenu le 14/12 au soir : garder le drapeau éteint et demander au créateur de remplacer les 3 thermos du Pionnier par 3 boosts de vitesse (`BoostService`, déjà livrables). C'est un changement de produit, donc il faut son accord.
  - L'économie arbitre les potions et l'aurore dans les coffres (objets inertes, ou retirés du lancement, avec les simulateurs).
- **`Legends` : attendre la 1re mise à jour.** Rien n'est écrit côté service ni côté interface, des questions du créateur sont ouvertes et l'Art n'a rien. Le soir violet garde ses 3 autres bonus, comme SOIREES §4.4 le prévoit. Aucun texte en jeu ne promet un visiteur légendaire (astuce B07 vérifiée). On peut laisser `PurpleStarted` sans abonné.
