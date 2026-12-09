# Relecture QA (2e agent) : courbe B, étape 2 de DEC-093 (2026-12-09)

Auteur : qa-engineer · Base relue : `069fb9f` (fusion de `25c1da0`) · Skills : qa-testing-workflow, relecture-code-ia, tycoon-economy-balancing, roblox-security-review, roblox-data.
Relu en entier : `tools/validation/economy_curve_b_sim.py`, `src/shared/Config/EconomyRenown.luau`, ARGENT_QUI_ACCELERE v2 §0-§25, ECONOMIE_BOUTIQUE_V2 §15, BEAUTE_QUI_RAPPORTE §8, GDD §13. Code lu pour les chemins touchés : `EconomyService`, `EconomyRules`, `OfflineRules`, `OfflineService`, `BoostService`, `StoryRules`, `PlayerData`, `AlphaSave`, `RefonteSave`, `SummitService`, UI `GuideCard`, `OfflineCard`.

## 0. Verdict

**Aucun bloquant tant que `EconomyRenown.Enabled = false`.** Aucun module de `src/` ni de `tests/` ne requiert `EconomyRenown` (recherche : 0 résultat) : rien n'est branché, l'économie actuelle est intacte.
**6 majeurs à régler AVANT d'allumer** : MA1 (2^53 et `MaxCents` atteints par un profil autorisé), MA2 à MA4 (migration), MA5 (remboursements de démolition), MA6 (oublis de la liste §24). **1 majeur de design** à faire trancher (MD1, la part des niveaux sans fin). 11 mineurs.
Statut : **lecture + exécution locale des simulateurs**. Rien dans Studio, rien en Play, aucune sauvegarde touchée.

## 1. Vérifications réellement faites

| Vérification | Commande | Résultat |
|---|---|---|
| Simulateur de l'étape 2 | `py -3 -I -X utf8 tools/validation/economy_curve_b_sim.py` (16 s) | code de sortie 1, **19/22 OK** : les 3 échecs annoncés au §25, avec les mêmes chiffres (0,89-1,23 ; 0,94-1,18 ; 64-92 %) |
| Config = simulateur (K1) | même commande | `OK K1 … identique (hors mise en forme)` |
| Les 22 autres simulateurs | boucle `py -3 -I -X utf8` sur `tools/validation/*.py` | 21 passent (code 0). `economy_sim.py` échoue : « ElementOrder introuvable dans Economy.luau ». **Échec préexistant, sans lien** : `25c1da0` ne touche ni `Economy.luau` ni ce simulateur (6 fichiers modifiés) |
| Format | `stylua --check` sur une copie LF de `EconomyRenown.luau` | `STYLUA_OK` (le fichier est déjà en LF) |
| Branchement | recherche de `EconomyRenown` dans `src/` et `tests/` | aucun consommateur |
| Sonde QA 1 : joueur migré, table de migration, format court | `scratchpad/qa/mig_probe.py` (lecture seule, importe le simulateur) | voir MA2 et m3 |
| Sonde QA 2 : joueur rapide avec boosts jusqu'à 35 h | `scratchpad/qa/boost_probe.py` | voir MA1 |
| Faiblesse du K1 | `py -3 -I -c` sur la normalisation `re.sub(r"[\s,]", "")` | `{ 1_234, 5_678 }` == `{ 1_23, 45_678 }` → True (m7) |

Non vérifié : aller-retour JSON / DataStore de 9e15 et de 2^53 − 1, `tostring` des grands nombres en Luau, `Format.MoneyShort` (pas encore écrit), budget de sauvegarde v17, migration. Tout cela demande Studio, sur le place de test et `MET_PlayerData_DEV`.

## 2. Conforme

- **D11** : la renommée et l'affluence multiplient ce que paient les clients ; les boosts ×3/×4/×5 viennent seulement du jeu (`Boosts.Earned`, `DailyCapSeconds = 1 800`, `MaxMultiplier = 5`) ; aucun Robux. Les prix de la boutique restent en argent du jeu.
- **Unités** : tous les prix de la Config sont des centimes entiers (écrits par `lua_int`). Plus gros prix : 82,8 Md€ (8,28e12 centimes). `MaxCents` proposé : 9e15 < 2^53 = 9,007e15.
- **Table de migration** (56 lignes) : `oldCumCents` strictement croissant, `balanceFactor` et `newCumCents` croissants, facteur égal à 1 avant 10 min (sonde 1). Le contrôle 10 n'en testait que 5 points.
- **Format court** (spécification Python `money_short`) : arrondi vers le bas, vérifié aux bornes (sonde 1) : `99 999 999` centimes → `999 999 €` ; `999 999 999` → `9,99 M €` ; `99 999 999 999` → `999 M €` ; `8 999 999 999 999 999` → `89,9 Bn €` ; jamais « e+ ». Aucun arrondi vers le haut n'est visible.
- **Gardes de crédit actuelles** : `Refund` et `Debug` ne comptent pas dans `totalEarned` (`EconomyRules.luau:65-79`). Une boucle achat-démolition ne gonfle donc ni `totalEarned` ni l'heure équivalente de la migration.
- **Version de sauvegarde plus récente** : rejet (Kick, aucune écriture) (`PlayerDataService.luau:9`, `PlayerData.luau:749`). Un ancien serveur ne peut pas réécrire un profil déjà migré.
- **Hors ligne** : la référence est mesurée sans boost (`OfflineService.luau:128`). Un départ pendant la Fête ne double rien (voir m2 pour les nouveaux boosts).

## 3. Défauts

### Majeurs (avant `Enabled = true`)

**MA1 : un profil autorisé par DEC-093 dépasse 2^53 et atteint presque `MaxCents` avant 35 h** (cat. §4, 2^53)
- Où : `economy_curve_b_sim.py:1090-1094` (contrôle 6), ARGENT §0 (« tient jusqu'à environ 65 h ») et §22.
- Scénario (sonde 2) : le profil « rapide + boosts » du simulateur (Fête et ×5 tous les jours) a **gagné 103 Bn€ à 35 h, soit 115 % de 2^53**. Son **solde atteint 83,7 Bn€, soit 93 % de `MaxCents`**. Il finit le contenu à 15 h 39, puis il épargne à environ 76 Md€/min. Le contrôle 6 ne mesure que le rapide sans boost (42,5 Bn€). Le « 65 h » ne concerne que le prix d'un achat de 10 min, pas le cumul.
- Effet en jeu : `stats.totalEarned += cents` (`EconomyService.luau:200`) n'est pas plafonné pendant la partie. Au-delà de 2^53, les additions deviennent inexactes, puis la valeur est ramenée à 2^53 au chargement (`PlayerData.luau:916`). Les stats et le futur classement « Wealth » sont faux. Vers 36 h, `ApplyCredit` **refuse en entier** chaque recette qui franchirait le plafond (`EconomyRules.luau:44`). Le solde se fige, avec une anomalie `balanceCap`, alors que la spec §7 demande une addition plafonnée (`min(solde + crédit, MaxCents)`).
- Correctif proposé : (économie) contrôle 6 sur le profil boosté, y compris l'épargne après la fin du contenu ; (Lead) addition plafonnée de `totalEarned`, `customerEarned` et `bonusEarned` (au plus 2^53 − 1) ; au plafond, écrêter le crédit plutôt que le refuser, et prévenir le joueur ; décider tout de suite de l'unité de stockage des stats (euros entiers), au lieu d'attendre « la 4e saison ».

**MA2 : la migration ne borne pas les montants** (cat. §4, sauvegarde)
- Où : ARGENT §10 et §23, `EconomyRenown.luau:1395-1457` (`Migration`).
- Scénarios :
  1. **Solde sans lien avec `totalEarned`** : solde de départ, crédits `Debug` sur `_DEV` (non comptés comme gagnés), épargne. Pour un joueur qui a tout épargné, (ancien cumul × facteur) / nouveau cumul vaut **1,3 à 5,3** (sonde 1) : son solde migré dépasse jusqu'à 5 fois tout l'argent gagné sur B'. Un solde de debug de 1e14 multiplié par 3,0e6 (dernière ligne) donne 3e20 : au-delà de 2^53 et de `MaxCents`.
  2. **Au-delà de la table** : avec `totalEarned` > 16,4 M€ (dernière ligne, t = 29 h), la spec ne dit pas quoi faire (extrapoler ou borner).
  3. **Flottant** : `solde × balanceFactor` (4 décimales) n'est pas un entier. Aucun arrondi n'est écrit, alors que le décodeur ne borne qu'à `Limits.MaxCents` (`PlayerData.luau:1028`).
  4. **Ordre** : si la migration passe avant le relèvement de `MaxCents` (1e14), le solde est tronqué au chargement suivant (`sanitizeInteger`).
- Correctif proposé : `nouveau = min(floor(solde × F(t)), newCum(t), MaxCents)`, avec t borné à la table ; `MaxCents` relevé dans la même version de schéma ; tests sur les bornes (voir §5). Le plafond `newCum(t)` est un choix d'économie, à faire valider par game-economy-designer.

**MA3 : la migration oublie `customerEarned`, `bonusEarned` et `paid`** (cat. §4)
- `customerEarned` et `bonusEarned` ne sont pas convertis : seul `totalEarned` l'est (§23). Or `StoryRules.BonusCap(customerEarned, bonusEarned)` (`StoryRules.luau:411`, appelé par `StoryService.luau:392`) borne les primes à 35 %. Après la migration, les primes passent à l'échelle B (× TierScale, jusqu'à × 1,3 million) alors que `customerEarned` reste à l'ancienne échelle. Le plafond D11 est atteint tout de suite : **plus aucune prime pour un testeur migré**, pendant longtemps. Et `totalEarned ≠ customerEarned + bonusEarned`.
- `paid` (prix payé de chaque objet) n'est pas converti, alors que §10 dit « les remboursements de démolition se font aux nouveaux prix ». Le code rembourse `paid`, et non le prix actuel (`EconomyRules.RefundFor`, `:370`). Les deux textes se contredisent ; voir aussi MA5.
- Correctif proposé : convertir `customerEarned` et `bonusEarned` dans le même rapport que `totalEarned` (garder la somme) ; choisir une règle pour `paid` (le recalculer aux prix B, ou garder l'ancien et corriger §10) et l'écrire dans la spec.

**MA4 : migration sans idempotence écrite ni retour arrière** (cat. §2, roblox-data)
- La spec ne dit pas ce qui empêche une 2e conversion. Une 2e passe multiplierait encore le solde (× 3e6 au pire). Repasser `Enabled` à false après une migration **ne revient pas en arrière** : on garderait des soldes × F avec les anciens prix, donc une richesse quasi illimitée.
- Correctif proposé : migration = montée de version du schéma (v16 → v17), faite dans le même `UpdateAsync` que le chargement, uniquement si `Enabled = true` ; drapeau `renownMigratedAt` ; copie des 5 valeurs d'avant (solde, 3 cumuls, version) dans le profil (≈ 60 octets), ou procédure écrite de restauration par versions du DataStore (`ListVersionsAsync` / `GetVersionAsync`, sur `_DEV` d'abord). Règle : ne jamais repasser `Enabled` à false sans cette restauration. Le place publié reste soumis à l'accord du créateur (DEC-093 point 4).

**MA5 : les remboursements de démolition restent bornés par l'ancienne Config, et la règle des niveaux sans fin n'est pas écrite** (cat. §4, M1)
- Où : `EconomyRules.MaxPaid` (`:324-333`) = max(`Economy.RefundCeilings`, `FullPrice`, `PaidCeiling`). Tout est lu dans les Config d'origine (ex. `Cafe = 20_000`, 200 €). `ClampPaid` s'applique au `paid` relu de la sauvegarde.
- Scénario : avec les prix B branchés sans mettre ces plafonds à jour, un café payé en M€ est **ramené à l'ancien plafond au rechargement**. La démolition rembourse alors quelques centaines d'euros au lieu de 100 %. Cette liste n'apparaît pas dans §24.
- Niveaux sans fin (§24.7) : la spec ne dit pas s'ils entrent dans `paid` (comme les pastilles, `StationLedger.AddPaidThenPay`), ni s'ils restent sur la ligne après une démolition. **Si un niveau est remboursé à 100 % et reste acquis, on gagne de l'argent et de l'affluence sans limite** : M1 du lot G1 en pire. De plus, la garde earnRate (R_ref = recette théorique d'après ce qui est possédé) monte avec l'affluence. Elle ne verrait donc pas cet abus.
- Ouvreurs : `UP:Chair/Sections#3` est une pastille du télésiège. Si le télésiège peut être démoli (non vérifié), la renommée resterait acquise (palier « sauvegardé », voir m4) alors que le prix est remboursé.
- Correctif proposé : (économie) une règle écrite, de préférence « niveaux sans fin et ouvreurs jamais remboursés », comme les plaques du village et les blocs du grand chalet ; (Lead) plafonds de remboursement lus dans `EconomyRenown` quand `Enabled = true` ; palier et affluence recalculés au chargement à partir de ce qui est possédé ; borne de vraisemblance pour R_ref : au plus k × `Tiers[p].refEndCents` × après-chalet.

**MA6 : 5 endroits manquent dans la liste §24 du Lead** (cat. §2, §4)
| Fichier:ligne | Constante | Effet si on l'oublie |
|---|---|---|
| `Utilities/AlphaSave.luau:152` | décodage `away.refCents` borné à `Limits.MaxOfflineRefCents` | Si le plafond devient « par palier » sans toucher au décodeur, la référence hors ligne est tronquée à 15 000 €/min à chaque chargement : gains hors ligne écrasés |
| `Utilities/OfflineRules.luau:58`, `:146` | même plafond global | Il faut le plafond du palier du joueur (`Tiers[p].offlineRefCapCents`) |
| `Services/SummitService.luau:796`, `:1319` | `VipPayout(…, Limits.MaxOfflineRefCents)` | La suite VIP du grand chalet reste plafonnée à 15 000 €/min : récompense négligeable dès le palier 3 |
| `Utilities/RefonteSave.luau:56` | `SCHEMA.MaxCents = 1e14` codé en dur (`paid` du personnel, `refCentsPerMin`) | Constante en double : elle ne suivra pas `Limits.MaxCents` |
| `client/UI/GuideCard.luau:50`, `OfflineCard.luau:45` | `MAX_CENTS = 1e12` (affichage) | La carte hors ligne affiche au plus 10 Md€ alors que le crédit peut atteindre 2,43 Bn€ (propriétaire : ui-ux) |

### Majeur de design (à faire trancher par le créateur, ce n'est pas un défaut technique)

**MD1 : le contrôle 7 échoue, et la fin de partie part presque toute dans 6 lignes de niveaux.** De 81 à 92 % de l'argent part dans les niveaux sans fin aux paliers 7 à 10 (cible : 80 % au plus). Après 21 h, sur 82 achats par heure, environ 74 sont des niveaux sans fin. Pour le joueur : beaucoup de clics sans nouveau contenu visible, et un risque de lassitude en fin de partie. Le §25 donne l'alternative : remonter la part de l'après-chalet de 12 à 20-35 %, ce qui fait passer l'attente maximale à 3,5-6 min. À trancher par le créateur. Dans les deux cas, ui-ux prévoit un « monter de N niveaux » (le rythme de 217 achats par heure avant 1 h, un achat toutes les 17 s, se joue mal à la manette).

Gravité réelle des 2 autres échecs : **mineure**.
- **Contrôle 2, fidélité dans un palier** : 1,23 à 1 h 30. Le joueur gagne un peu plus que prévu au début du palier 3, puis l'écart se referme. Le rythme reste sous les cibles (2,2 min au plus sans achat), et la fin du contenu tombe toujours à 29 h 03.
- **Contrôle 2, cumul** : 1,18 à 1 h 30, même cause, toujours en faveur du joueur.

Je propose de les accepter avec une tolérance écrite (1,25), ou de lisser les premiers niveaux sans fin du palier 3.

### Mineurs

| # | Cat. | Fichier:ligne | Défaut | Correctif proposé |
|---|---|---|---|---|
| m1 | §4 | `OfflineRules.luau:61`, `StoryRules.luau:413`, `EconomyRules.luau:373` | Produits intermédiaires > 2^53 avec les montants B : `ref × pct × secondes` jusqu'à 1,46e18 ; `3 500 × (customer + bonus)` jusqu'à 1,4e19 ; `paid × 100` au-delà de 9e13. Erreur ≤ 1 centime après arrondi, mais ce n'est plus un calcul exact | Diviser avant de multiplier (`ref // 100 * pct …` avec reste), ou accepter ± 1 centime par écrit, avec un test unitaire aux bornes |
| m2 | §4 | `OfflineService.luau:128`, `BoostService.luau:113` | La référence hors ligne ne retire que la Fête et le Coup de feu. Si les boosts gagnés ×3 à ×5 ne passent pas par `GetSpendMultiplier`, partir pendant un ×5 donne un hors-ligne × 5. La règle de cumul (Fête ×2 avec un ×5 : ×5 ou ×10 ?) n'est écrite nulle part ; §8 suppose le maximum | Écrire : multiplicateur appliqué = max(Fête, Coup de feu, boost gagné) ≤ `MaxMultiplier`, divisé dans la référence hors ligne ; test unitaire |
| m3 | §4 | `EconomyRenown.Endless` | Prix d'un niveau = `firstPriceCents × growth^(6j+i)` : un flottant. Le simulateur l'arrondit à 3 chiffres (`nice`, `:163`), mais la Config ne dit rien de cet arrondi. Si le client le recalcule, `pow` peut différer d'un ulp et faire tomber l'arrondi de l'autre côté | Ajouter `RoundSignificant = 3` dans la Config ; calcul côté serveur seulement, ou table de prix pré-calculée |
| m4 | §2 | `EconomyRenown.luau:15` contre ARGENT §24.6 | « Palier déduit des objets possédés » contre « déduit … et se sauvegarde » | Recalculer le palier au chargement (le sauvegarder seulement pour l'affichage, sans autorité) |
| m5 | doc | ARGENT §10 contre §23 / Config | Le tableau du §10 (× 29 à 1 h, × 251 à 3 h, × 4 621 à 6 h) est périmé (Config : × 16,7, × 239, × 4 541). Le critère du §14 (« valeurs du tableau du §10 à ± 1 % ») prendrait un résultat attendu faux | Mettre le §10 à jour, ou renvoyer le §14 à `EconomyRenown.Migration` |
| m6 | §3 | `economy_curve_b_sim.py:1106-1107` | **Contrôle 8 toujours vrai** : `(5 - 1) * 10 * 1.05 <= 45` est une constante ; il ne lit ni la Config ni la simulation | Lire `Boosts.Earned` et `MaxMultiplier` dans la Config générée, et mesurer le gain réel d'un ×5 de 10 min dans la simulation |
| m7 | §3 | `:1040` | K1 retire toutes les virgules : `{ 1_234, 5_678 }` et `{ 1_23, 45_678 }` (listes `Looks`) sont jugés identiques | Ne retirer que les espaces et les virgules finales (`,}` → `}`), ou formater le texte généré avec StyLua puis comparer exactement |
| m8 | §3 | `:1115-1117` et `:1111-1114` | Contrôle 11 : longueur seulement, pas l'arrondi vers le bas. Contrôle 10 : 5 points, pas la table de la Config | Ajouter les cas aux bornes de la sonde 1 ; vérifier la table entière |
| m9 | §3 | `:1129-1154` | Calage non convergé : écart 0,037 après 10 itérations pour un seuil de 0,01 (sortie ligne 1) | Le signaler dans les contrôles, ou augmenter le nombre d'itérations |
| m10 | §4 | ARGENT §8 et §22 | La nouvelle formule earnRate n'a plus le terme « car d'Émile » (`BusSkiers`, `EconomyRules.luau:527`) | Le garder, ou prouver dans `economy_earnrate_guard_check.py` que 4 × R_ref le couvre |
| m11 | §4 | ECONOMIE_BOUTIQUE_V2 §15 | Primes fixes × TierScale lues au moment du versement : attendre le palier suivant pour récupérer une quête rapporte × 1,5 à × 2 | TierScale lu au moment du tirage de la quête, sauvegardé avec elle |

Observation de design (sans gravité) : en ignorant village et apparence, il ne reste que 7 à 13 % de la recette (l'effet se multiplie d'un palier à l'autre). Le village devient presque obligatoire, plus que « toujours rentable » (BEAUTE §8).

## 4. Sauvegarde (DEC-065, 24 576 octets)

Non mesuré. Ce qui augmente au pire cas : chaque champ d'argent passe de 15 à 16 chiffres (`MaxCents` 9e15) ; 12 nombres de quête passent de 10 à 16 chiffres (`SchemaMaxQuestCount` 2^53 − 1, environ 72 octets) ; nouveaux champs : 6 niveaux sans fin (≤ 384), 61 achats d'après-chalet (masque de bits), stock de boosts, secondes de boost du jour, drapeau et copie de migration (MA4). La marge rapportée au G1 est de 2 364 octets : elle devrait suffire, mais il faut **re-mesurer** le pire cas de `SaveV8.spec` après le relèvement. À faire aussi en Studio : vérifier `JSONEncode`/`JSONDecode` de 9e15 et de 2^53 − 1, et `tostring` d'un objectif de quête de 16 chiffres (attribut texte : risque d'écriture `e+15`).

## 5. Cas de test à écrire (pas exécutés : place de test, `MET_PlayerData_DEV`)

| ID | Cas | Attendu |
|---|---|---|
| TC-CB-01 | Profils fabriqués avec `totalEarned` = 500 € / 26 700 € / 821 000 € / 3 M€ / 20 M€, solde = 10 min de recette | Valeurs de `EconomyRenown.Migration` à ± 1 % ; 20 M€ borné à la dernière ligne ; entiers |
| TC-CB-02 | Recharger 2 fois le même profil migré | Solde et cumuls identiques au 1er chargement (idempotence) |
| TC-CB-03 | Solde de debug 1e14, `totalEarned` 1 000 € | Solde ≤ min(newCum, `MaxCents`), aucune anomalie de décodage au chargement suivant |
| TC-CB-04 | Profil migré : trouvaille d'Émile ou prime de quête | Prime versée (plafond D11 calculé sur des cumuls convertis), MA3 |
| TC-CB-05 | Profil migré : démolir un café acheté avant la migration, puis un café acheté au prix B | Remboursement selon la règle choisie (MA3, MA5), jamais ramené à l'ancien plafond |
| TC-CB-06 | Acheter un niveau sans fin, démolir l'objet, reconstruire | Solde et affluence : aucun gain net (MA5) |
| TC-CB-07 | Solde à `MaxCents` − 1 €, recette de 10 € | Crédit écrêté ou refusé selon la règle écrite ; message au joueur (MA1) |
| TC-CB-08 | Partir pendant un boost ×5, revenir 2 h plus tard | Référence hors ligne sans boost (m2) |
| TC-CB-09 | Restauration d'un profil migré (copie ou version du DataStore) | Profil d'avant, octet pour octet (MA4) |
| TC-CB-10 | `Format.MoneyShort` : cas aux bornes de la sonde 1 | Mêmes chaînes que `money_short`, arrondi vers le bas |

## 6. Limites

- Rien n'a été exécuté dans Studio. Les deux sondes sont des scripts Python de lecture qui réutilisent le simulateur : elles montrent des effets **dans le modèle**, pas sur le serveur.
- Non vérifiés : la démolition du télésiège d'Émile (MA5, ouvreur) ; le comportement de `JSONEncode` et de `tostring` sur les grands nombres.
- Propriétaires des correctifs : game-economy-designer (MA1 contrôle, MA2 plafond `newCum`, MA3 règle `paid`, MA5 règle de remboursement, MD1 avec le créateur, m5 à m11 dans le simulateur et la spec) ; lead-luau-developer (MA1 à MA6 dans le code, m1 à m4) ; ui-ux (MA6 cartes, MD1 achat groupé) ; Studio Director (MD1 et migration du place publié, avec le créateur).
