# Calendrier des cadeaux : une semaine qui ne se répète pas (propositions)

Version 1.0 · 2026-12-11 · Propriétaire : game-economy-designer · Relecteur : lead-luau-developer
Statut : **proposition**, en attente du créateur. **Rien n'est branché** ; la Config n'a pas changé.
Demande du créateur (2026-12-11) : propositions pour les cadeaux des jours 3 à 7, et « à la fin des 7 jours, un nouveau calendrier commence avec de nouvelles récompenses, plutôt qu'une simple remise à zéro ».
Simulateur : `py -3 -I -X utf8 tools/validation/economy_calendar_weeks_sim.py [-v] [--rapide]`. Il réutilise le modèle de `economy_daily_gifts_sim.py` : 5 profils, avance sur la courbe B et collection v7 sur 200 parties. Exécuté localement le 2026-12-11 : **7/7 contrôles OK**.
Base : `CALENDRIER_CADEAUX.md` §11, c'est-à-dire la Config d'aujourd'hui (1er cadeau : 20 € et Fête de 5 min ; 2e : coffre de glace Épique+ ; 3e : clé de glace ; 14e : clé de glace, DEC-120).

---

## 0. En bref

- **Semaine 1, « L'héritage de Steve »** : donnée une seule fois. Les jours 1 à 3 restent ceux de la Config. Aux jours 4 à 7, la tenue de Steve se complète, puis les skis arrivent au jour 7.
- **Semaine 2, « La vallée se réveille »** : donnée une seule fois, avec 5 nouveaux objets exclusifs et le chien de Steve au 14e cadeau.
- **Après la 2e semaine, des semaines générées.**
  - Elles gardent le même argent et les mêmes coffres que le cycle d'aujourd'hui.
  - Le jour 4 donne 2 chocolats de chance au lieu de la vitesse invisible.
  - Le jour 7 donne une **surprise de la semaine** nouvelle chaque semaine : un titre d'ancienneté, puis une teinte d'hiver, en alternance.
  - **Chaque saison ajoute sa propre semaine écrite à la main.** La 1re saison arrive environ 2 semaines après la sortie (DEC-144 point 6).
- **Argent** : exactement celui de la Config, sur 30 et sur 60 cadeaux, pour les 5 profils. Aucun palier n'est sauté.
- **Collection** : l'avance est la même qu'aujourd'hui, +1,70 semaine, sous le garde-fou de DEC-120 (2,5 semaines).

---

## 1. Règles tenues (contrôlées par le simulateur)

| Règle | Contrôle | Résultat |
|---|---|---|
| Aucun palier sauté. Aucun palier raccourci de plus de 25 % par un cadeau | S1 | aucun sauté ; pire cas 14,8 % (départ rapide, inchangé) |
| Argent ≤ Config, sur 30 et 60 cadeaux, pour les 5 profils | S1 | **identique** : 124,3 min de recette sur 30 cadeaux ; 253,3 sur 60 (joueur central) |
| Plafonds de COFFRES_V7 §18 : seule la Fête ×2 est offerte, au plus 9 min de reste et 30 min par jour ; aucun ×3 à ×5 ; aucun facteur permanent, car le budget est plein | S2 | Fête de 300 s au plus ; aucune vitesse |
| Chocolat de chance : **jamais vendu**. Il vient seulement d'un cadeau gagné, au plus 2 par cadeau (`CocoaMaxCups`). Le plafond ×2,25 (§5.1) borne déjà le pire cas : 2 tasses à chaque ouverture | S3 | 2 chocolats par semaine (jour 4) |
| Collection « pas plus vite », avec l'exception de DEC-120 (≤ 2,5 semaines d'avance) ; mêmes coffres que la Config | S4 | **+1,70 sem.**, comme la Config |
| Pack « Pionnier » (7 jours, DEC-135) : la 1re semaine vaut moins de 60 % du pack ; aucune motoneige, aucune enseigne dorée, aucun véhicule | S5 | 23,3 min contre 50 |
| Chaque objet exclusif n'est donné qu'une fois en 2 ans | S6 | 12 objets, tous différents |
| Les semaines générées ont le même argent, les mêmes Fêtes et les mêmes coffres que le cycle ; leur surprise est déterministe | S7 | oui |

Pourquoi l'argent ne bouge pas : les nouvelles récompenses sont des objets **sans effet de simulation** (tenue, décor, titre, teinte, compagnon), plus des chocolats. Les coffres restent exactement ceux de la Config, donc leur contenu et leurs bonus (BONUS_COFFRES) ne changent pas non plus.

---

## 2. Semaine 1 : « L'héritage de Steve » (cadeaux 1 à 7, une seule fois)

| Cadeau | Contenu proposé | Différence avec la Config | Écran de la veille « Demain : … » |
|---|---|---|---|
| 1 | 20 € + Fête de 5 min + coffre en pin + **bonnet de Steve** (DEC-110 A) | aucune (le bonnet attend le champ cosmétique du Lead) | — |
| 2 | coffre de glace Épique+, seul | aucune | « le coffre de glace de Steve » |
| 3 | clé de glace (Légendaire+), seule | aucune (CALENDRIER_CADEAUX §11, à confirmer) | « la clé de glace de Steve » |
| 4 | **écharpe de Steve** (tenue 2/3) + **2 chocolats de chance** + coffre en pin | remplace la vitesse invisible | « l'écharpe de Steve » |
| 5 | coffre de l'aurore + décor Commun + **titre « Ami de Marcel »** | ajoute le titre | « un coffre de l'aurore » |
| 6 | 5 min de recette + Fête de 3 min + coffre en pin + **veste rouge de Steve** (tenue 3/3) | ajoute la veste | « la veste de Steve » |
| 7 (sommet) | 10 min + décor Rare + coffre de l'aurore + **skis en bois de Steve** + **titre « Héritier de Steve »** | ajoute les skis et le titre | « le grand cadeau de la semaine » |

- **Repli du jour 7**, si l'Art ne livre pas les skis : la **cabine-œuf de Steve**, un monument fixe sur la place. Simulé : même argent.
- DEC-119 disait « pas de skis au calendrier **pour l'instant** ». Je les repropose au sommet, parce que c'est là qu'ils comptent le plus : la tenue complète d'abord, puis les skis. C'est au créateur de trancher.

---

## 3. Semaine 2 : « La vallée se réveille » (cadeaux 8 à 14, une seule fois)

Argent, Fêtes et coffres : ceux du cycle de la Config, jour pour jour. Thème : Marcel et la vieille gare se réveillent avec la station.

| Cadeau | Contenu proposé (en plus du cycle) | Cycle de la Config ce jour-là |
|---|---|---|
| 8 | **plaque émaillée « Station de Steve, 1962 »** à poser sur l'arche | Fête de 5 min + pin |
| 9 | **titre « Pionnier de la vallée »** | Fête de 3 min + pin |
| 10 | **lunettes de glacier de Steve** (accessoire d'avatar) | 5 min de recette + pin |
| 11 | **2 chocolats de chance** + carte postale animée de Marcel (sur l'écran « Demain ») | pin (la vitesse invisible est retirée) |
| 12 | **guirlande de fanions de la vieille gare** (décor) | décor Commun + aurore |
| 13 | **cloche de l'ancienne gare** (décor Épique, elle sonne au 100e client de la session) | 5 min + Fête de 3 min + pin |
| 14 (sommet) | **le chien de Steve** (compagnon, CALENDRIER_CADEAUX §3 A), arrivé avec la clé de glace du 14e cadeau (DEC-120) | 10 min + décor Rare + aurore + clé de glace |

- **Repli du 14e cadeau** : la **statue de Steve sculptée par Marcel**, un monument. Elle coûte environ 0,5 jour d'Art, contre environ 2 jours pour le chien (rig à 4 pattes et 6 animations).
- Le chien reste à 0 € : il n'est ni vendu, ni dans un coffre (§3 A de CALENDRIER_CADEAUX).

---

## 4. Après la 2e semaine : rotation ou génération ?

| Option | Ce que le joueur reçoit à partir du 15e cadeau | Collection (avance du régulier) | Coût | Avis |
|---|---|---|---|---|
| R0. Remise à zéro (aujourd'hui) | le même cycle chaque semaine, avec la vitesse invisible au jour 4 | +1,70 sem. | 0 | ce que le créateur ne veut pas |
| Rotation de semaines écrites | les semaines 1 et 2 recommencent | — | 0 | **écartée** : les objets exclusifs reviendraient (S6), ou bien les semaines seraient vides d'objets |
| **R1. Semaines générées : titre et teinte (recommandée)** | squelette du cycle ; jour 4 : 2 chocolats ; jour 7 : une surprise **nouvelle** chaque semaine, en alternance un titre d'ancienneté (« 3 semaines », « 1 mois », … « 1 an ») puis une teinte d'hiver pour un objet déjà possédé (lampadaires, cabine, arche) | **+1,70 sem.** (aucun objet de collection en plus) | titres : texte seulement ; teintes : environ 12 recoloriages | **recommandée** |
| R2. Titre, teinte et 60 éclats toutes les 3 semaines | comme R1, avec des éclats une semaine sur 3 | +2,25 sem. | 0 de plus | possible, mais elle mange presque toute la marge de DEC-120 |
| R3. Un objet manquant chaque semaine | 1 objet Commun ou Rare qui manque à la collection | +2,46 sem. (+2,58 sur 60 parties) | 0 | **écartée** : à la limite du garde-fou, et elle vide les coffres de leurs surprises |

**Ma recommandation : R1, avec une semaine écrite par saison.**
- **Le cycle reste la colonne vertébrale.** Argent, Fêtes et coffres sont tenus par les contrôles de la courbe B, de la collection et du pack. On ne les touche pas.
- **La surprise de la semaine se calcule à partir du numéro du cadeau.** Elle est la même pour tout le monde, et les joueurs peuvent en parler entre eux. Il n'y a rien à sauvegarder en plus du numéro du cadeau, sauf l'objet reçu (1 bit par titre ou teinte).
- **Chaque saison remplace une fois une semaine générée par sa propre semaine écrite.** La semaine de la 1re saison, environ 2 semaines après la sortie, est à écrire avec la narration et l'Art. Elle passera par ce simulateur avant d'entrer dans la Config.
- **Quand la liste des teintes est épuisée** (12 teintes, environ 6 mois), la surprise devient 25 éclats. Ce n'est pas simulé à part, mais c'est borné par R2 : 60 éclats toutes les 3 semaines donnent +2,25 semaines.
- **Un jour manqué ne fait rien perdre** (règle de DEC-110) : le joueur reçoit le cadeau suivant, pas celui du jour du calendrier.

---

## 5. Coûts de production (estimations, à confirmer par l'Art et le Lead)

| Objet | Art | Code |
|---|---|---|
| écharpe, veste, lunettes (accessoires d'avatar) | environ 1 jour pour les 3 | identifiants exclusifs, environ 0,25 jour |
| skis en bois (ou cabine-œuf en repli) | 0,5 jour (cabine : 1 jour) | 0,5 jour |
| plaque émaillée, guirlande, cloche | environ 1 jour pour les 3 | `GrantGift` existant ; la cloche sonne au 100e client, environ 0,25 jour |
| chien de Steve (ou statue en repli) | environ 2 jours (statue : 0,5 jour) | environ 1,5 jour |
| 4 titres, 12 teintes | teintes : environ 1 jour | 1 bit par objet ; surprise déterministe par numéro de cadeau, environ 0,5 jour |
| écrans « Demain : … » | — | ui-ux, environ 0,5 jour |

Sauvegarde : 12 identifiants exclusifs et 12 bits de teinte, hors de l'ordre figé des coffres (comme les objets du pack). Le Lead vérifie le budget de sauvegarde (DEC-065).

---

## 6. Questions pour le créateur

1. **Jours 4 à 7** : la tenue de Steve (écharpe, veste) et les skis au jour 7, ou la cabine-œuf en repli ?
2. **Semaine 2** : oui au thème « La vallée se réveille » ? Au 14e cadeau, le chien de Steve ou la statue ?
3. **Après la 2e semaine** : R1 (recommandée), R2 ou une autre idée ?
4. **Semaine de la 1re saison** : on l'écrit avec la narration dès maintenant ?

---

## 7. Critères d'acceptation (après l'accord, testables en `_DEV`)

- [ ] Profil neuf : les cadeaux 1 à 14 donnent exactement les tableaux des §2 et §3. Le 15e donne le cycle (Fête de 5 min + pin), sans aucun objet exclusif.
- [ ] La recette d'une minute de référence est la même au centime près avec et sans chaque objet exclusif ou teinte (effet nul).
- [ ] Le cadeau 21 (jour 7 de la semaine 3) donne le titre « 3 semaines », et le cadeau 28 la 1re teinte. La surprise dépend seulement du numéro du cadeau ouvert : même résultat après une reconnexion ou un changement de serveur, et jamais deux fois.
- [ ] Un cadeau de 2 chocolats avec 2 tasses déjà actives : les tasses vont dans le sac, aucune n'est perdue ni refusée à l'ouverture.
- [ ] Aucun objet du calendrier n'apparaît en vitrine, à l'atelier, dans un coffre ou dans un produit Robux. `PotionLuckCocoa` n'est jamais en vitrine.
- [ ] `economy_calendar_weeks_sim.py`, `economy_daily_gifts_sim.py`, `skilltree_xp_sim.py` et `economy_progression_check.py` passent avec la Config appliquée.

---

## 8. Sortie du simulateur (2026-12-11, 200 parties)

```
=== Collection (moteur v7, 200 parties, joueur régulier ; avance par rapport au calendrier v7) ===
  Config (référence)                                             | médiane sem.  46, 185/200 en 1 an, moyenne  45.7 (avance +1.70 sem.)
  semaines 1 et 2 écrites + R1 titre / teinte (recommandée)      | médiane sem.  46, 185/200 en 1 an, moyenne  45.7 (avance +1.70 sem.)
  semaines 1 et 2 écrites + R2 titre / teinte / éclats 60        | médiane sem.  45, 189/200 en 1 an, moyenne  45.2 (avance +2.25 sem.)
  semaines 1 et 2 écrites + R3 objet manquant chaque semaine     | médiane sem.  45, 189/200 en 1 an, moyenne  45.0 (avance +2.46 sem.)
 [OK] S1 argent sur 30 et 60 cadeaux <= Config (5 profils, toutes les variantes) ; aucun palier sauté ; aucun palier raccourci de plus de 25 % : recommandé 30 cadeaux, central 124.3 min contre 124.3 ; 60 cadeaux, central 253.3 contre 253.3 ; pire palier raccourci 14.8 %
 [OK] S2 seule la Fête ×2 est offerte : <= MaxRemainingSeconds et <= DailyCapSeconds ; aucune vitesse (invisible) dans les cadeaux proposés ; aucun facteur permanent : Fête max 300 s ; reste max 540 s
 [OK] S3 chocolats de chance : au plus CocoaMaxCups par cadeau, seulement par un cadeau gagné (aucun prix) ; ... CocoaMaxCups 2 ; chocolats par semaine (recommandé) [2, 2, 2, 2]
 [OK] S4 mêmes coffres que la Config (30 premiers cadeaux) ; avance moyenne du régulier <= 2,5 sem. (DEC-120) pour la recommandée : recommandée +1.70 sem. ; Config +1.70 sem.
 [OK] S5 pack « Pionnier » (7 jours, DEC-135) : ... 1re semaine 23.3 min de recette, pack 20 min + 30 min de ×2
 [OK] S6 chaque objet exclusif n'est donné qu'une fois en 2 ans ; aucune semaine générée ne redonne un exclusif : 12 objets exclusifs, tous différents
 [OK] S7 semaines générées : même argent, mêmes Fêtes et mêmes coffres que le cycle ; surprise déterministe par numéro de semaine
7/7 contrôles OK
```

Limites : le plaisir réel d'un compagnon, d'une teinte ou d'un titre n'est pas simulé (à juger sur PS5). Le modèle d'argent est celui de `economy_daily_gifts_sim` (courbe B de l'étape 1), comme pour CALENDRIER_CADEAUX.
