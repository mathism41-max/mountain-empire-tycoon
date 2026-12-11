---
name: tycoon-economy-balancing
description: "Économie de Mountain Empire Tycoon et méthode d'équilibrage : courbe B « paliers de renommée », argent en centimes entiers (limite 2^53), D11 (l'argent vient des clients ; ventes Robux selon DEC-101, DEC-118, DEC-134, DEC-135), boosts gagnés, prix en minutes de revenu, simulateurs tools/validation/economy*.py obligatoires, contrôles Config ↔ simulation, achats décidés par le serveur, coffres et cotes. À utiliser pour fixer, modifier ou relire toute valeur économique ou tout code qui touche l'argent."
---
# Économie de Mountain Empire et équilibrage

> **Mise à jour du 2026-12-09** (Studio Director, sur accord du créateur pour l'ajout de skills) : ajout des règles du projet (courbe B, DEC-093, centimes, simulateurs) et de la section « Côté serveur » réécrite d'après `roblox-simulator-economy` du dépôt gamedev-skills/awesome-gamedev-agent-skills (licence Apache 2.0, fichiers `LICENSE-awesome-gamedev-agent-skills-Apache-2.0.txt` et `NOTICE-awesome-gamedev-agent-skills.txt` dans ce dossier). **Ce qui a été changé dans la source et pourquoi** : renaissances (rebirth) retirées (absentes du GDD) ; calculateur Lune et scripts Luau non repris (outil absent, aucun code téléchargé n'est exécuté ; nos simulateurs Python font ce travail) ; « œufs payants » ramenés à nos coffres (gagnables et achetables avec les mêmes chances, boutique Robux en attente d'un feu vert écrit) ; cibles de rythme remplacées par celles de DEC-093 ; tout boost vendu exclu (D11).

## 1. Règles qui priment (ne jamais les contourner)
- **D11** (DEC-012) : l'argent vient des **clients servis**. Aucun argent ne tombe automatiquement en continu. Primes ponctuelles (objectifs, Guide des Neiges, courses, cadeaux entre amis plafonnés par jour, retour, fin de saison) de **quelques minutes de revenu** chacune, minoritaires. Ventes Robux : **mise à jour du 2026-12-11 (DEC-135)**, voir la ligne « Monétisation » ci-dessous ; la règle d'origine « aucun bonus vendu » est remplacée.
- **Boosts ×3 / ×4 / ×5** (DEC-093 §3, `ARGENT_QUI_ACCELERE.md` §11) : **seulement gagnés en jeu** (coffres, quêtes, piste gratuite du pass saisonnier) ; le plus fort s'applique, les autres attendent ; au plus 30 min par jour en plus de la Fête (×2, 3 min, 30 min par jour). Ils multiplient ce que paient les clients, jamais un revenu automatique. Relever le plafond des multiplicateurs (`SpendMax`, assert « Fête : jamais ×3 » de `EconomyProgression`) se fait avec simulation.
- **Monétisation** (DEC-101, DEC-107 D, DEC-118, DEC-134, **DEC-135** ; remplace « uniquement cosmétiques » de l'audit et DEC-009) : sont permis le pack Pionnier, le VIP, le pass Argent ×2 (déjà décidés) et les coffres en Robux, dont le contenu comprend **des bonus et pas seulement des cosmétiques**, pour les coffres payés comme gagnés. Tout nouvel effet sur l'argent passe par le simulateur (plafonds BonusCap, SpendMax, garde earnRate). Plafond de 5 coffres en Robux par jour dont 2 clés au lancement. Aucune création de produit développeur ou de gamepass réel sans accord écrit du créateur.
- **Prix des clients crédibles** (chocolat ~2 €, forfait débutant ~5 €) ; depuis DEC-093 §2, les prix d'**achat** suivent la courbe, pas le réalisme.
- **Gains hors ligne** : coupés jusqu'à l'alpha (DEC-013), puis 15 à 25 % du revenu de référence, 2 h au plus (DEC-029, DEC-066), garde-fou `Limits.MaxOfflineRefCents`.

## 2. Courbe B « paliers de renommée » (DEC-093, `docs/design/ARGENT_QUI_ACCELERE.md`)
- 11 paliers (0 « Vestiges d'Émile » à 10 « Maître de la vallée »), puis saisons. Dans un palier, le revenu par minute **double** à intervalle régulier ; à chaque palier, **saut ×1,5 à ×1,67**. On change de palier **par un grand achat**, jamais avec le temps ; le serveur déduit le palier de ce que le joueur possède.
- Repères du joueur central : 1 000 €/min vers 23 min ; 1 M€/min vers 3 h 30 ; 500 M€/min à 10 h ; ≈ 36 Md€/min à 29 h. Profils prudent et rapide = temps ×0,75 et ×1,25.
- Les gros montants viennent de **l'affluence** (chaque skieur visible représente un groupe de clients) ; la dépense par client reste crédible (≤ ~250 €).
- Remplace la courbe `393 × (t/25)^0,9` et le tableau « Ordres de grandeur visés » de l'audit. Tous les prix sont recalés sur B (DEC-093 §4).

## 3. Prix en minutes de revenu (règle du §4 d'ARGENT_QUI_ACCELERE)
Un prix s'exprime d'abord en **minutes de recettes du joueur central** au moment prévu de l'achat, puis se convertit en euros.

| Famille | Part des recettes | Intervalle visé | Prix typique |
|---|---|---|---|
| Petits achats (améliorations sans fin, ×1,15 à ×1,25 par niveau) | 45 % | 1 min (< 30 min) → 2,5 min (> 7 h) | 0,3 à 1,1 min |
| Étapes (bâtiments, morceaux de chalet, village, styles) | 35 % | 6 → 12 min | 1,1 à 4 min |
| Grands moments (palier, chalet, exceptions) | 15 % | à chaque palier, ≥ toutes les 45 min | 1 à 6 min |
| Libre (décor, imprévus) | 5 % | — | — |

Cibles de rythme : ≥ 40 achats/h avant 2 h, ≥ 24/h ensuite ; jamais plus de 3 min sans achat (central), 6 min (prudent). Une prime vaut quelques minutes de revenu ; une récompense de coffre ou de quête se chiffre de la même façon.

## 4. Argent en centimes entiers, limite 2^53
- Solde, prix, crédits : **centimes entiers** (DEC-014). Jamais de flottant à virgule pour l'argent, jamais NaN ni infini (nettoyer au chargement et avant la sauvegarde).
- Les doubles Luau sont exacts jusqu'à **2^53 ≈ 9,0×10^15 centimes (≈ 90 000 Md€)**. Chaque addition se borne : `min(solde + crédit, Limits.MaxCents)`. `Limits.MaxCents` vaut aujourd'hui 1e14 ; la courbe B demande **9e15** (étape 2 de DEC-093, à faire par le Lead). Au-delà de 2^53, une petite recette ajoutée à un gros solde disparaît par arrondi.
- Marge : la courbe B tient 2^53 jusqu'à ≈ 65 h de jeu (contrôle 5 de `economy_accel_sim.py`). Un changement de saisons ou de sauts qui fait passer ce seuil sous 58 h est refusé. Au-delà (≈ 4e saison), unité de stockage variable, à décider à ce moment-là.
- Sauvegarde JSON : l'aller-retour exact de `9e15` et de `2^53 − 1` est **à vérifier en Studio** avant de relever `MaxCents` ; budget de sauvegarde 24 576 octets (DEC-065).
- Affichage : format court du §6 d'ARGENT_QUI_ACCELERE (`1,23 M €`, `1,25 Md €`, `4,20 Bn €`), arrondi **vers le bas** (jamais plus que ce que le joueur possède), au plus 9 caractères avant « € ». Piège classique : 999 950 arrondi donne « 1000,0 k » ; arrondir d'abord, puis changer de suffixe si l'arrondi atteint 1 000. Formater côté client pour l'affichage seulement ; ne jamais relire un texte formaté comme un nombre.

## 5. Simulateurs obligatoires et contrôles Config ↔ simulation
- **Avant tout changement de prix, de revenu, de prime, de boost ou de plafond** : lancer les simulateurs concernés de `tools/validation/economy*.py` (Python standard, sans dépendance) : `py -3 -I -X utf8 tools/validation/<script>.py [-v]`, depuis la racine du dépôt. Au minimum : `economy_accel_sim.py` (courbe B, 2^53, earnRate, migration) et le simulateur de la famille touchée (`economy_upgrades_sim.py`, `economy_village*_sim.py`, `economy_grand_chalet_sim.py`, `economy_shop_v2_sim.py`, `economy_v1_content_sim.py`…). Coller la ligne « TOUS LES CONTRÔLES PASSENT » (ou les échecs) dans le rapport : sans sortie, le statut reste « proposé ».
- **Contrôles Config ↔ sim** : plusieurs scripts lisent `src/shared/Config/Economy*.luau` en lecture seule (`economy_progression_check.py`, `economy_upgrades_sim.py`, `economy_construction_spots_check.py`, `economy_earnrate_guard_check.py`…) et vérifient que la Config est exactement la proposition simulée. Les garder : ne jamais dupliquer une valeur de la Config dans un script sans contrôle d'égalité, ne jamais supprimer ou affaiblir un contrôle pour « faire passer », et ajouter un contrôle quand une nouvelle valeur entre dans la Config.
- Un contrôle qui échoue se corrige dans la proposition ou la Config, jamais en desserrant le seuil sans le dire (skill `relecture-code-ia`).
- Propriété : les valeurs de `src/shared/Config/Economy*` et les simulateurs appartiennent au game-economy-designer ; le Lead les reprend dans le code ; relecture par un 2e agent pour l'argent (CLAUDE.md).

## 6. Métriques et stratégies dominantes
- **Temps de rentabilité** = coût / revenu net par minute ; avec la règle du §3, il se lit directement en minutes de revenu.
- **Ratio actif/passif** : l'action directe rapporte 1,5 à 3× l'automatisation sur la même tâche.
- **Stratégie dominante** : pour chaque catégorie, comparer revenu, coût et place. Une option meilleure sur les trois axes à tous les stades est un bug d'équilibrage.
- **Croissance du coût** : améliorations sans fin ×1,15 à ×1,25 par niveau (le prix double tous les 4 à 5 niveaux) ; un coefficient ≥ 1,5 sur une ligne achetée souvent fait exploser les prix (niveau 50 ≈ 637 millions de fois le niveau 0).
- **Gardes anti-triche** : earnRate fondé sur la recette théorique R_ref et largeCredit = `max(300 €, 40 × R_ref)` (ARGENT_QUI_ACCELERE §8) ; un joueur légitime reste sous ~53 % du seuil.

## 7. Côté serveur (d'après `roblox-simulator-economy`, Apache 2.0, modifié)
- **Le client envoie une intention** (« acheter l'amélioration `X` »), **jamais un montant ni un prix**. Le serveur cherche le prix dans la Config, vérifie le solde, débite puis accorde, **sans rien qui cède la main entre la vérification et le débit** (pas de `task.wait`, d'appel DataStore ni d'autre attente) : sinon deux achats passent sur un seul solde.
- Coût à plusieurs monnaies : tout vérifier avant de débiter quoi que ce soit ; refuser un coût négatif, nul quand il ne devrait pas l'être, ou non fini.
- « Tout acheter » : parcourir les vrais prix niveau par niveau jusqu'au solde ou au niveau maximal (jamais de boucle sans borne ; prix ≥ 1 centime).
- **Réparer au chargement, ne jamais planter** : non-nombre, NaN, infini, négatif → 0 ; fraction → arrondi vers le bas ; niveau borné au maximum actuel ; identifiant inconnu retiré ; garder la liste de ce qui a été réparé (journal d'anomalies).
- **Temps hors ligne par l'horloge du serveur seulement** (`os.time()` enregistré au départ) ; horodatage absent ou dans le futur = maintenant (rien à payer) ; borner la durée **avant** de multiplier.
- Limiter le débit de chaque Remote d'achat par joueur (`roblox-security-review`).
- **Coffres et objets aléatoires** : afficher toutes les issues et leurs **cotes réelles en pourcentages** (total 100 %) avant l'ouverture ; afficher et tirer à partir de **la même liste** (après effet d'un éventuel bonus de chance), pour que les cotes affichées et réelles ne divergent jamais ; retirer d'une liste ce qu'un joueur ne peut plus obtenir ; aucune issue « rien » ; doublons convertis en éclats ; ni échange ni revente. Si un coffre devient un jour achetable en Robux : vérifier `PolicyService:GetPolicyInfoForPlayerAsync()` (`ArePaidRandomItemsRestricted`) avant l'achat et masquer l'achat pour ces joueurs ; relire la politique Roblox « paid random items » avant toute mise en ligne.
- Pas de série de connexion punitive, pas de compte à rebours d'achat, pas de faux « presque gagné ».

## 8. Format de proposition
Valeur actuelle → nouvelle valeur (en euros **et** en minutes de revenu au moment visé), justification, sortie des simulateurs avant/après, effet sur les autres catégories, contrôle Config ↔ sim ajouté ou mis à jour.
