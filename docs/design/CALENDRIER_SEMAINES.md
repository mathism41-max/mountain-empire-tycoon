# Calendrier des cadeaux : plus d'argent, de boosts et de coffres (propositions v2)

Version 2.0 · 2026-12-11 (remplace la v1.0 : habits, titres et objets de Steve refusés, « ça me convient pas ») · Propriétaire : game-economy-designer · Relecteur : lead-luau-developer
Statut : **proposition**, en attente du créateur. **Rien n'est branché** ; la Config n'a pas changé.
Demande du créateur : des cadeaux de jeu qui se sentent (argent, boosts, coffres), et seulement quelques objets de collection, en option, aux sommets (jours 7 et 14).
Simulateur : `py -3 -I -X utf8 tools/validation/economy_calendar_weeks_sim.py` (5 profils de joueurs, collection sur 200 parties). Exécuté localement le 2026-12-11 : **10/10 contrôles OK**.
Base : la Config d'aujourd'hui. Les cadeaux 1 et 2 ne changent pas : 20 € + Fête de 5 min + coffre en pin, puis coffre de glace Épique+. La clé de glace du 3e cadeau ne change pas non plus.

---

## 0. En bref

- **A, recommandée, tient toutes les règles.**
  - Sur 30 cadeaux, elle donne **2,3 fois plus** qu'aujourd'hui : 311 minutes de recette au lieu de 135.
  - Une semaine générée (à partir du 15e cadeau) vaut environ **102 minutes de recette** au lieu de 32. Elle contient deux boosts ×3 de 15 min et 8 coffres.
- **La 1re semaine ne peut pas donner plus d'argent.** La règle du pack Pionnier l'en empêche : aujourd'hui, elle vaut déjà 56 % du pack (limite : 60 %). A la remplit donc de **coffres et de chocolats de chance** ; l'argent arrive dès la 2e semaine.
- **B est plus généreuse.** Elle donne des boosts ×3 dès la 1re semaine (504 minutes sur 30 cadeaux). **Son prix :**
  - la 1re semaine vaut **189 % du pack** (règle : moins de 60 %) ;
  - un seul cadeau raccourcit un palier de **37 %** (règle : 25 % au plus).
- **Prix commun à A et à B : le contenu du lancement finit plus tôt.**

| Joueur moyen (30 min par jour) | Aujourd'hui | A | B |
|---|---|---|---|
| Fin du contenu, en heures de jeu | ≈ 25 h 20 | ≈ 21 h | ≈ 18 h 45 |
| Fin du contenu, en jours | ≈ 51 jours | ≈ 42 jours | ≈ 37 jours |

  C'est moins que les « ~29 h gardées » de DEC-144 point 6 : **à trancher par le créateur**. La 1re saison, environ 2 semaines après la sortie, arrive dans tous les cas avant la fin du contenu de ce joueur.

---

## 1. Le calendrier jour par jour (pour le créateur)

« min » = minutes de recette du joueur moyen au moment du cadeau. Les Fêtes et les boosts sont comptés comme si le joueur les lançait tout de suite. Chaque coffre compte l'argent moyen de son bonus (BONUS_COFFRES).

| Cadeau | Aujourd'hui (Config) | **A, recommandée** | B, généreuse |
|---|---|---|---|
| 1 | 20 € + Fête 5 min + coffre en pin (5 min) | inchangé | inchangé |
| 2 | coffre de glace Épique+ | inchangé | inchangé |
| 3 | clé de glace | inchangé | inchangé |
| 4 | pin + vitesse invisible (0 min) | **pin + alpin + 2 chocolats de chance** (0,3 min) | Fête 5 min + pin + alpin + 2 chocolats (5,3 min) |
| 5 | aurore + décor Commun (0,5 min) | **aurore + pin** (0,5 min) | **boost ×3 15 min** + aurore + pin (30 min) |
| 6 | 5 min + Fête 3 min + pin (8 min) | 5 min + Fête 3 min + **alpin** (8,3 min) | comme A |
| 7, sommet | 10 min + aurore + décor Rare (10,4 min) | 10 min + aurore + **sommet** + *option : un décor exclusif* (11,5 min) | 10 min + **boost ×3 15 min** + aurore + sommet + *option* (41,5 min) |
| 8 | Fête 5 min + pin | inchangé | inchangé |
| 9 | Fête 3 min + pin (3 min) | **5 min** + Fête 3 min + pin (8 min) | comme A |
| 10 | 5 min + pin | **10 min** + pin | comme A |
| 11 | pin + vitesse invisible (0 min) | **Fête 5 min + 2 pins + 2 chocolats** (5 min) | **boost ×3 15 min** + 2 pins + 2 chocolats (30 min) |
| 12 | aurore + décor Commun (0,5 min) | **5 min** + aurore (5,5 min) | comme A |
| 13 | 5 min + Fête 3 min + pin (8 min) | **10 min** + Fête 3 min + pin (13 min) | comme A |
| 14, sommet | 10 min + aurore + décor Rare + clé de glace (13,8 min) | **15 min** + aurore + clé de glace + *option : un compagnon ou un monument exclusif* (18,8 min) | 10 min + **boost ×4 12 min** + aurore + clé + *option* (49,8 min) |
| **Semaine générée**, jour 1 | Fête 5 min + pin | Fête 5 min + pin | comme A |
| jour 2 | Fête 3 min + pin | **5 min** + Fête 3 min + pin | comme A |
| jour 3 | 5 min + pin | **10 min** + pin | **boost ×3 15 min** + pin |
| jour 4 | pin + vitesse invisible | **boost ×3 15 min + 2 pins + 2 chocolats** | comme A |
| jour 5 | aurore + décor Commun | **5 min** + aurore | comme A |
| jour 6 | 5 min + Fête 3 min + pin | **10 min** + Fête 3 min + pin | comme A |
| jour 7 | 10 min + aurore + décor Rare | **boost ×3 15 min** + aurore | 10 min + **boost ×4 12 min** + aurore |
| **Valeur d'une semaine générée** | ≈ 32 min, 7 coffres | **≈ 102 min, 8 coffres** | ≈ 138 min, 8 coffres |

**Après la 2e semaine** : la semaine générée se répète, avec le même argent, les mêmes boosts et les mêmes coffres. Elle ne redonne jamais un objet exclusif. Ce qui change d'une semaine à l'autre, c'est ce qui sort des coffres. Une **semaine de saison** (thème, objets de la saison) peut remplacer une semaine générée : elle repassera par le simulateur.

**Objets de collection** : seulement aux cadeaux 7 et 14, en option. Le simulateur leur donne une valeur nulle en argent (aucun effet de simulation). Les décors Commun et Rare du catalogue, donnés aujourd'hui aux jours 5 et 7, sont retirés.

---

## 2. Règles tenues par A (contrôlées)

| Règle | Contrôle | A | B |
|---|---|---|---|
| Aucun palier sauté | S1 | 0 | 0 |
| Aucun palier raccourci de plus de 25 % par un cadeau (5 profils) | S1 | **21,5 %** au pire (joueur de 15 min par jour, cadeau 18) | **37,3 %** (cadeau 5) : **ne tient pas** |
| Plafonds des boosts (COFFRES_V7 §18, DEC-144 point 7) : Fête au plus 9 min par cadeau ; boosts gagnés de la Config seulement (×3 15 min, ×4 12 min), au plus 30 min par jour, au plus ×5, un seul à la fois | S2 | oui | oui |
| Chocolat de chance : jamais vendu, au plus 2 par cadeau | S3 | oui | oui |
| Collection : au plus +2,5 semaines d'avance (DEC-120) | S4 | **+1,86 sem.** (aujourd'hui +1,70) | +1,86 sem. |
| Pack Pionnier : 1re semaine sous 60 % du pack (joueur moyen) | S5 | **59 %** (aujourd'hui 56 %) | **189 %** : **ne tient pas** |
| Objets de collection seulement aux cadeaux 7 et 14, en option | S6 | oui | oui |

**Pourquoi pas plus de coffres alpins, du sommet ou de l'aurore** : la collection est la limite. Remplacer 3 pins par 3 alpins chaque semaine donne +4,4 semaines d'avance, et c'est refusé. Ajouter des **pins** coûte peu, car ils donnent surtout des objets Communs : tous les coffres en plus de A (1 pin de plus par semaine, et les coffres de la 1re semaine) font +0,16 semaine. A ajoute donc des pins chaque semaine, et des coffres plus rares seulement pendant la 1re semaine.

**Pourquoi pas de boost dans la 1re et la 2e semaine de A** : un boost ×3 de 15 min vaut 30 min de recette. Pour un joueur de 15 à 20 min par jour, encore aux paliers 4 et 5 (90 min chacun), un seul boost raccourcit le palier de 27 %. Ce n'est plus le cas à partir de la 3e semaine (21,5 % au pire).

---

## 3. Ce que l'argent en plus change

| | Aujourd'hui | A | B |
|---|---|---|---|
| Recette donnée par 30 cadeaux (minutes) | 135 | 311 (×2,3) | 504 (×3,7) |
| Avance sur la courbe B jusqu'à la fin du contenu (joueur moyen) | 3 h 38 | 8 h 00 (**+4 h 22**) | 10 h 15 (**+6 h 36**) |
| Avance, joueur de 15 min par jour | 6 h 35 | 12 h 53 (+6 h 18) | 15 h 31 (+8 h 56) |
| Avance, très actif (2 h par jour) | 1 h 01 | 1 h 28 (+0 h 27) | 3 h 13 (+2 h 12) |
| Paliers | aucun sauté | aucun sauté ; ils arrivent plus tôt d'autant | aucun sauté ; un cadeau raccourcit un palier de 37 % |

- **Qui profite le plus** : les joueurs courts. Pour eux, un cadeau pèse lourd face à leur temps de jeu. C'est voulu pour la fidélité, mais leur contenu finit plus tôt.
- **Les très actifs** ne changent presque pas : un cadeau par jour pèse peu dans 2 h de jeu.
- **Les boosts du calendrier** prennent 15 min sur les 30 min de boosts gagnés permis par jour. Il reste 15 min pour les coffres et les quêtes, et le plus fort s'applique, les autres attendent (COFFRES_V7 §18).

---

## 4. Questions pour le créateur

1. **A (recommandée) ou B ?** B dépasse 2 règles (pack Pionnier et palier raccourci), avec les prix du §2.
2. **Durée du contenu** : avec A, le joueur moyen finit vers 21 h au lieu d'environ 25 h aujourd'hui (DEC-144 point 6 disait « ~29 h gardées »). On accepte, ou on garde les cadeaux d'argent plus bas ?
3. **Options des sommets** : un décor exclusif au cadeau 7, un compagnon ou un monument au cadeau 14 ? Ou rien que des cadeaux de jeu ?

---

## 5. Critères d'acceptation (après l'accord, testables en `_DEV`)

- [ ] Profil neuf : les cadeaux 1 à 14 donnent exactement la colonne choisie du §1. Le 15e donne le jour 1 de la semaine générée, et la semaine générée se répète à l'identique.
- [ ] Un boost ×3 offert s'ajoute à la réserve des boosts gagnés. Il compte dans les 30 min par jour, ne se cumule pas avec un autre temporaire (le plus fort s'applique) et n'est jamais au-dessus de ×5.
- [ ] Une Fête offerte prolonge la Fête active sans dépasser 9 min de reste.
- [ ] 2 chocolats offerts avec 2 tasses déjà actives : ils vont dans le sac, aucun n'est perdu. Le chocolat n'apparaît jamais en vitrine ni à l'atelier.
- [ ] Les coffres offerts ont les mêmes chances et les mêmes bonus que les coffres gagnés ailleurs (plafond de 6 min d'argent de bonus par jour).
- [ ] Après une reconnexion ou un changement de serveur, aucun cadeau n'est redonné (numéro du cadeau = `streak`).
- [ ] `economy_calendar_weeks_sim.py`, `economy_daily_gifts_sim.py`, `skilltree_xp_sim.py` et `economy_progression_check.py` passent avec la Config appliquée.

---

## 6. Sortie du simulateur (2026-12-11, 200 parties)

```
  Config (aujourd'hui) | 30 cadeaux : central  134.9 | avance central 218.3 ; pire palier raccourci 15.4 % ; 1re semaine 27.9 min = 56 % du pack
  A tient tout         | 30 cadeaux : central  311.5 | avance : départ rapide 773.3 (+378.1) | court 651.4 (+341.8) | central 480.4 (+262.1) | long 242.1 (+122.9) | très actif 88.0 (+26.8)
                       | pire palier raccourci : départ rapide 21.5 % (cadeau 18) ; paliers sautés 0 ; 1re semaine 29.5 min = 59 % du pack
  B généreuse          | 30 cadeaux : central  504.5 | avance central 614.6 (+396.2)
                       | pire palier raccourci : départ rapide 37.3 % (cadeau 5) ; 1re semaine 94.5 min = 189 % du pack
  Collection : Config +1.70 sem. ; A +1.86 sem. ; B +1.86 sem.
 [OK] K0 moteur : la Config redonne l'avance de economy_daily_gifts_sim (J8) : +1.70 sem.
 [OK] S1 (A) pire 21.5 %   [OK] S2   [OK] S3   [OK] S4 (A) +1.86 sem.   [OK] S5 (A) 59 %   [OK] S6
 [INFO] B : S1 pire 37.3 % ; S5 189 % du pack
10/10 contrôles OK
```

Essais écartés (même simulateur, script d'exploration non gardé) : 3 coffres alpins à la place de 3 pins chaque semaine (+4,4 semaines de collection) ; un boost ×3 au 11e cadeau (palier raccourci de 27 % pour les joueurs de 15 à 20 min par jour).

Limites :
- Le modèle d'argent est celui de `economy_daily_gifts_sim` : courbe B de l'étape 1, Fêtes et boosts pris tout de suite (le cas le plus fort).
- Les heures de fin du contenu sont des ordres de grandeur.
- Le plaisir réel des boosts et des coffres n'est pas simulé : il est à juger sur PS5.
