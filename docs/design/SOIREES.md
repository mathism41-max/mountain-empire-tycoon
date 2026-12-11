# Soirs orangés et soirs violets (DEC-105) — proposition à valider

Propriétaire : game-economy-designer. Version 0.1 du 2026-12-09. Statut : **proposition, à faire valider par le
créateur**. Simulation : `tools/validation/economy_evenings_sim.py` (11/11 contrôles). Rien n'est encore dans la Config.
Liens : DEC-105 (soirs), DEC-101 (bonus d'argent permis), `docs/design/COFFRES_V7.md` (aurore, chocolat, plafond ×2,25,
radio, affiche, pourboires, pass ×2, BonusCap).

## 1. En bref

| | Soir orangé | Soir violet |
|---|---|---|
| Quand | chaque cycle | en moyenne 1 soir sur 6 (à la place de l'orangé) |
| Durée | ≈ 3 min (16 h 45 → 19 h 30 du cycle) | même durée |
| Chance de variantes (givré, diamant) | +25 % | +75 % |
| Dépense des clients | +10 % | +20 % |
| Pourboire (boule de neige) | ×1,5 | ×2 |
| Visiteurs | humeur « Coucher de soleil » (bulles, photos, cosmétique) | le prochain visiteur légendaire arrive au début du soir |

Idée : l'orangé est le petit rendez-vous de chaque cycle (« c'est le soir, j'ouvre mes coffres »), le violet est
l'événement qu'on raconte (« j'ai eu un diamant pendant un soir violet »). Les deux restent des bonus doux : le joueur
qui ne joue jamais au soir ne perd presque rien (+1,8 % de recette en moyenne).

## 2. Durée et place dans le cycle

- Cycle actuel lu dans `Config/EconomyAlpha.DayCycle` : 15 min de jour (7 h → 19 h), 5 min de nuit, soit 20 min ;
  1 h de jeu = 75 s le jour, 25 s la nuit.
- **Le soir va de 16 h 45 à 19 h 30 du cycle** : 2 min 49 s de fin de jour + 12 s de début de nuit = **181 s
  (≈ 3 min), 15 % du temps**, un soir toutes les 20 min. Il couvre les étapes « Coucher » (17,4 h et 18,5 h) et
  « Crépuscule » (19 h) de `Config/DayLighting` et l'allumage des lumières (18,2 h → 19,3 h).
- Les bonus démarrent et s'arrêtent net (le serveur décide), mais l'éclairage reste fondu (DEC-105). Un petit
  bandeau « Soir orangé » / « Soir violet » et une icône dans le HUD montrent que les bonus sont actifs (ui-ux).

## 3. Fréquence du soir violet

- **1 soir sur 6 en moyenne** (≈ un toutes les 1 h 50), **jamais deux de suite**, **jamais plus de 8 orangés d'affilée**
  (≈ 2 h 40). Simulé : 17,8 % des soirs (1 sur 5,6) ; 51 % de chances d'en voir un en 1 h de jeu, 82 % en 2 h.
- **Tirage déterministe par numéro de cycle** (`hash("MET_PurpleEvening_v1" .. cycle)`, cycle = numéro de période de
  20 min depuis `AnchorOffset`) : tous les serveurs ont le même ciel au même moment, rien à sauvegarder, pas de
  triche possible en changeant de serveur. Le contrôle « 8 orangés au plus » se calcule en relisant les 8 cycles
  précédents.
- Essais écartés : 1 sur 3 (un par heure : plus rare du tout) ; 1 sur 10 (un joueur d'1 h par jour en voit un tous
  les 3 à 4 jours).

## 4. Cumuls

### 4.1 Chance de variantes (givré, diamant)
Le soir est **une source de plus, additive, dans le même plafond ×2,25** que l'aurore et le chocolat (COFFRES_V7 §4-5).
Les secrets ne sont jamais touchés.

| Cas | Givré (2 % de base) | Diamant (1/1000 des Lég. ou mieux) |
|---|---|---|
| Soir orangé seul | 2,5 % | 1 sur 800 |
| Soir violet seul | 3,5 % | 1 sur 571 |
| Soir orangé + 2 tasses | 3,5 % | 1 sur 571 |
| Soir violet + 2 tasses | 4,5 % (plafond) | 1 sur 444 (plafond) |
| Aurore + n'importe quel soir | 4,5 % (plafond) | 1 sur 444 (plafond) |

- Joueur très actif qui ouvre tout au soir orangé (facile : chaque cycle) : diamants 1,46 → **1,94 par an** (reste
  « 1 ou 2 par an »). Tout au soir violet : 2,8 par an, sous le pire cas déjà validé de l'aurore + chocolat (3,3).
- Joueur régulier : 0,06 → 0,09 diamant par an au soir orangé ; la règle « 1 diamant en 5 ans environ » tient.
- L'aurore pendant un soir violet ne cumule pas au-delà du plafond : c'est voulu, le plafond est la seule limite.

### 4.2 Argent : dépense des clients
- Orangé +10 %, violet +20 % de la recette **« Customer »** (comme la radio et l'affiche) : ce n'est **pas une prime**,
  BonusCap (35 %) n'est pas touché. Un soir orangé rapporte 0,3 min de recette en plus, un violet 0,6 min.
- Effet moyen : **+1,78 %** de recette. Fin du contenu (courbe B) : central 29 h → 28 h 30 ; avec la radio 25 h 58 ;
  rapide avec la radio 20 h 47 (> 20 h).
- **Garde earnRate** : le soir est **temporaire**, il entre dans le **facteur de boost actif** (comme l'affiche et la
  Fête), jamais dans R_ref. Pire minute (pass ×2, radio, boost ×5, affiche, soir violet, arbre, nocturne, pointe) :
  0,53 du seuil. Si le Lead oublie de compter le soir : 0,61 (pas de faux positif, mais la marge baisse).
- Multiplicateur maximal d'une minute : ×15,8 (×13,2 sans le soir), écrêté par `Limits.MaxCents` comme tout crédit.
- Essais écartés : +25 % / +50 % (+4,5 % en moyenne, le soir devient une obligation) ; +50 % / +100 % (+8,9 %).

### 4.3 Pourboires (boule de neige)
- Montant ×1,5 au soir orangé (6 s de R_ref), ×2 au soir violet (8 s). **Mêmes plafonds** que COFFRES_V7 §8 : 1 par
  visiteur toutes les 5 min, 12 par fenêtre de 60 min, 6 par minute, visiteurs de sa station seulement.
- Les pourboires restent des primes (raison « Tip », CountsAsBonus). Mitrailleur qui garde ses 12 pourboires de
  l'heure pour un soir violet : 4,0 % de la recette (2,0 % sans soir) ; part des primes au plus 31 % (< 35 %).
- earnRate avec la pire minute de pourboires du soir violet (6 × 8 s) : 0,57 du seuil.

### 4.4 Visiteurs
- **Soir orangé** : humeur « Coucher de soleil » purement visuelle (les visiteurs s'arrêtent pour regarder, bulles
  photo, chocolat chaud en main). Aucun effet sur la satisfaction ni sur la note : pas de malus caché le reste du temps.
- **Soir violet** : si aucun visiteur légendaire n'est venu depuis 10 min, **le prochain arrive au début du soir** ; la
  visite suivante repart de 25 ± 5 min. Le soir violet avance les visites (+10 % de visites par heure au plus), il n'en
  crée pas en plus ; la prime d'un légendaire reste payée une seule fois (1re demande exaucée).
- Tant que `Features.Legends` est éteint, le soir violet n'a que ses trois autres bonus.

### 4.5 Pass ×2, radio, affiche, Fête, boosts
Tous se multiplient avec la dépense du soir (pass et radio dans R_ref ; affiche, Fête, boosts et soir dans le boost
actif). Aucun ne change la durée ou la fréquence du soir. Le pass ×2 n'agit pas sur la chance de variantes (règle
anti pay-to-win inchangée).

**2026-12-11 (soirs allumés au lancement, revue de la carte des 6 heures)** : limite de cumul : groupe des temporaires
(Fête…) × affiche × soir ≤ ×2,40 (`EconomyShop.ChestBonus.MaxPartyPoster`, `SpendRules.CapTemporary`), contrôle A4b
d'`economy_chest_bonus_sim.py` (BONUS_COFFRES §11). Le soir ne tombe jamais à l'aube : il ne touche pas la nuit
d'hôtel (COFFRES_V7 §23).

## 5. Valeurs à donner au Lead (proposition, `Config/EconomyAlpha` ou une `Config/Evenings`)

```
Evenings = {
  FromClock = 16.75, ToClock = 19.5,           -- heure du cycle
  PurpleOneIn = 6, PurpleMaxOrangeRun = 8, PurpleNeverTwice = true, PurpleSalt = "MET_PurpleEvening_v1",
  Orange = { LuckPct = 25, SpendPct = 10, TipMult = 1.5, LegendCall = false },
  Purple = { LuckPct = 75, SpendPct = 20, TipMult = 2.0, LegendCall = true },
  LegendMinGapSeconds = 600,
}
```

## 6. Critères d'acceptation

1. Le soir commence à 16 h 45 et finit à 19 h 30 du cycle (181 s ± 1 s), sur le serveur, quel que soit le client.
2. Deux serveurs ont le même type de soir au même cycle ; sur 20 000 cycles : 1 sur 5 à 1 sur 7 violets, aucun
   violet double, aucune série de plus de 8 orangés (test unitaire du tirage).
3. Chance de variantes : soir + aurore + 2 tasses = ×2,25 exactement ; les secrets ne changent pas.
4. La dépense du soir est créditée en raison « Customer », pas en prime ; elle n'entre pas dans BonusCap.
5. earnRate : le soir multiplie le boost actif ; aucune alerte avec pass, radio, boost ×5, affiche et soir violet.
6. Pourboire : montant ×1,5 / ×2 pendant le soir ; plafonds 5 min, 12 par 60 min et 6 par minute inchangés.
7. Soir violet : visite légendaire appelée au début du soir seulement si la dernière date de plus de 10 min.
8. Le HUD affiche le type de soir et ses bonus pendant toute sa durée, et rien en dehors.

## 7. Questions pour le créateur

1. Les valeurs du tableau §1 conviennent-elles (surtout +25 % / +75 % de chance de variantes) ?
2. Soir violet 1 sur 6 (≈ un toutes les 1 h 50) : bon rythme, ou un peu plus rare (1 sur 8) ?
3. Le soir violet doit-il être annoncé une minute avant (« Le ciel rosit… ») pour que le joueur prépare ses coffres ?
4. Faut-il un objet ou une récompense « Vu 10 soirs violets » dans l'album (cosmétique seulement) ?
