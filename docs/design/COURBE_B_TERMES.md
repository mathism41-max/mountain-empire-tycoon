# Courbe B : les termes à rediscuter avant de l'allumer

Dernière mise à jour : 2026-12-11 (v1.1 : réponses du créateur, DEC-144)
Auteur : game-economy-designer. Pour la conversation avec le créateur (DEC-143 : « courbe B allumée à la sortie, réglages à rediscuter avant »).
Statut : **tranché DEC-144** (les 8 termes). Le recalage ARCHE-R est écrit dans `Config/EconomyRenown.luau` (`Enabled = false` inchangé : la courbe B ne s'allume qu'avec le branchement du Lead).

## Réponses du créateur (DEC-144) et suite donnée

| # | Réponse | Fait par l'économie | Reste à faire |
|---|---|---|---|
| 1 | **A : ARCHE-R** ; la règle « renommée seule ≥ ×1,4 » est levée au palier 7 (×1,34) | `economy_curve_b_sim.py --write` : renommée du palier 6 divisée par 1,12, des paliers 7 à 10 par 1,25 ; `EconomyRenown.Quarters` reçoit `archLevel` ; `EconomyNewStart.QuartersNeedRenownResplit = false` ; tous les simulateurs relancés | Lead : facteur des visiteurs par l'arche (voir NOUVEAU_DEBUT_ECONOMIE §11.5) |
| 2 | Montants en **K, puis M, puis Md, puis Bn** | — | ui-ux et Lead : format court (§2 ci-dessous) |
| 3 | Paliers longs gardés ; **cadeau visible** aux paliers 7 à 10 plus tard | — | narration et art, plus tard |
| 4 | **« Tout acheter »** sur chaque ligne : oui | — | Lead et ui-ux (règle au §4) |
| 5 | Saut du carnet gardé | — | à vérifier en Play |
| 6 | ~29 h gardées ; **1re saison ~2 semaines après la sortie** | — | plan des saisons |
| 7 | Plafonds des boosts gardés (≤ ×5 à la fois) | — | — |
| 8 | Conversion des sauvegardes des testeurs **sur le place de test d'abord** ; le place publié seulement avec l'accord écrit du créateur | — | Lead, le jour où `Enabled` passe à true |


Les montants sont ceux **affichés en jeu** : ils tiennent compte des prix ×100 (DEC-126). Les heures sont celles du joueur moyen, sauf mention contraire. Sources : `economy_curve_b_sim.py` et `economy_newstart_quarters_sim.py` (exécutés le 2026-12-11, tous les contrôles passent).

## En une page

| # | Terme | Ce qui peut gêner | Ma recommandation |
|---|---|---|---|
| 1 | **Quartiers ouverts par l'arche** | Avec la courbe B telle qu'elle est écrite, leurs % font gagner **trop d'argent** : le contenu finit 1 h 29 plus tôt, et 4 contrôles échouent. | **Recaler la renommée** (ARCHE-R) : les visiteurs des quartiers sont pris dans les sauts des paliers 6 et 7. Les paliers et la fin du contenu redeviennent ceux de la courbe B, à la minute près. |
| 2 | **Les très grands nombres** | 100 Md€ gagnés à 6 h, 4 200 milliards d'euros par minute à 29 h. Le « Bn » français (1 000 milliards) se confond avec le « billion » anglais. | Garder les montants. Afficher « Md » puis « Bn », avec le rappel « 1 Bn = 1 000 milliards » au survol. |
| 3 | **La durée des paliers** | Les 3 premiers paliers passent en 1 h, puis les paliers 8 et 10 durent 6 h et 8 h. | Garder la courbe. Donner aux paliers 7 à 10 un cadeau visible, à la place des quartiers partis vers l'arche (voir 1). |
| 4 | **Les niveaux sans fin** | 2 304 des 2 765 achats (83 %) sont des « +1 niveau » sur 6 lignes. Ils sont 81 à 92 % des dépenses après 7 h. | Garder. Ajouter un bouton « Tout acheter » sur chaque ligne, déjà prévu par la règle des achats. |
| 5 | **Le saut du carnet** | Au carnet (12:24), la renommée fait ×2,3 en même temps que la Fête ×2 : la recette fait ×4,6 pendant 5 min. | Garder : c'est la récompense de la station réparée. À vérifier en Play. |
| 6 | **La durée du lancement** | Le joueur moyen finit en 29 h, ou 26 h 37 avec la radio offerte au palier 2. Le rapide finit en 25 h. Avec ses boosts tous les jours, le rapide finit en 15 h 37 ; avec le pass ×2 en Robux, en 13 h 22. | Garder. La 1re saison doit être prête environ 2 semaines après la sortie. |
| 7 | **Boosts ×3, ×4, ×5 gagnés** | Ils reviennent avec la courbe B, 30 min par jour au plus. Ils côtoient les coffres à bonus et le pass ×2 en Robux (DEC-135). | Garder les plafonds de COFFRES_V7 §18 : un seul multiplicateur temporaire à la fois (≤ ×5), et en tout ≤ ×7,2 en temporaire et ≤ ×2,2 en permanent. |
| 8 | **Les sauvegardes des testeurs** | Leurs profils seront convertis : un profil de 6 h verra son argent multiplié par environ 4 500. | Convertir sur le place de test d'abord. Le place publié attend l'accord du créateur (règle déjà écrite, DEC-093 point 4). |

## 1. Quartiers ouverts par l'arche (lié à DEC-143)

**Constat** (`economy_newstart_quarters_sim.py`). Aux niveaux 48 à 60 de l'arche, les 5 quartiers sortent **pendant les paliers 5 et 6**, pour tous les joueurs : moyen de 4 h 23 à 6 h 49, rapide de 3 h 50 à 5 h 58, prudent de 5 h 09 à 8 h 02. Aujourd'hui, la courbe B prend leurs visiteurs dans les sauts des paliers 6 à 10 : elle suppose donc que le quartier 10 sort à 21 h. S'ils sortent par l'arche, le joueur a les +25 % de visiteurs dès 6 h 49, au lieu de 21 h.

| Variante | Argent par rapport à la courbe B | Paliers 7 à 10 | Fin du contenu (moyen / rapide / rapide + boosts) | Contrôles de la courbe B |
|---|---|---|---|---|
| Aujourd'hui (quartier au palier) | identique | — | 28 h 59 / 25 h 14 / 15 h 37 | tous passent |
| **Arche, courbe B telle quelle** | recette +13 % à 6 h, +27 à +47 % de 7 h à 16 h ; gagné ×1,77 à 16 h | jusqu'à 7,6 % plus tôt | 27 h 30 / 23 h 56 / **14 h 49** | **4 échecs** (recette, cumul, lancement < 15 h, plafond 2^53 atteint à 34 h 46) |
| **Arche + renommée recalée (ARCHE-R, conseillée)** | de −8 à +4 % pendant le palier 6, identique ensuite | à la minute près | 28 h 59 / 25 h 14 / 15 h 37 | tous passent |

**Recalage proposé.** On divise la renommée du palier 6 par 1,12 au lieu de 1,03, et celle des paliers 7 à 10 par 1,25 au lieu de 1,07 à 1,25. Le joueur voit toujours chaque quartier lui amener **+3, +4, +5, +6 puis +7 points** de visiteurs (contrôle N5). En échange, les sauts de palier visibles deviennent plus petits :
- palier 6 : ×1,49 au lieu de ×1,67 ;
- palier 7 : ×1,34 au lieu de ×1,50.

Le reste du saut est déjà arrivé avec les quartiers. La règle actuelle « la renommée seule saute d'au moins ×1,4 » n'est donc plus tenue au palier 7 (×1,34). **C'est la question à trancher.**

**Conséquence à accepter.** Les paliers 7 à 10 (de 7 h à 29 h) n'ont plus de quartier à annoncer. Ce sont pourtant les plus longs (terme 3).

**Si le créateur dit oui** : je modifie `economy_curve_b_sim.py`, qui réécrit `EconomyRenown` (renommée des paliers 6 à 10, Q par palier), puis je relance tous les simulateurs. Le garde-fou `EconomyNewStart.QuartersNeedRenownResplit` repasse ensuite à `false`, et le Lead peut brancher les quartiers.
**Si le créateur dit non** : on garde la courbe B telle quelle et on n'allume pas les % des quartiers. Ils sortent quand même par l'arche, mais seulement comme décor.

## 2. Les très grands nombres

Repères du joueur moyen en jeu (×100 de DEC-126) :

| Moment | Ce qu'il voit |
|---|---|
| 20 min | 100 000 €/min |
| 3 h 20 | 100 M€/min |
| 6 h | 1,9 Md€/min, 100 Md€ gagnés |
| 29 h | 4,2 Bn€/min (4 200 milliards) |

Pour comparer : à 6 h, l'économie d'aujourd'hui (courbe B éteinte) donne 487 k€/min. La courbe B en donne environ 4 000 fois plus. La carte des 6 heures est donc à refaire après cette conversation (NOUVEAU_DEBUT_ECONOMIE §11.3).

Le plus gros prix est de 8,3 Bn€. La limite technique est de 9 000 Bn€ : on y arrive vers 65 h de jeu, saisons comprises (contrôle 6).

Ce qui peut gêner :
- les milliards arrivent dès la 1re session ;
- le « Bn » (billion français, 1 000 milliards) se lit « milliard » en anglais.

Recommandation :
- garder les montants : c'est l'idée de DEC-093, « l'argent qui accélère » ;
- en français : Md, puis Bn, avec le rappel au survol ;
- en anglais : B, puis T ;
- garder la valeur complète dans le détail d'un achat (ARGENT_QUI_ACCELERE §6).

**Décidé (DEC-144)** : K, puis M, puis Md, puis Bn (puis Bd). Référence : `money_short_k` de `economy_curve_b_sim.py`, contrôle 11b (« 12,4 K € », « 1,25 Md € », « 4,20 Bn € » ; anglais « €12.4K », « €1.25B », « €4.20T »). Règles et « Tout acheter » : NOUVEAU_DEBUT_ECONOMIE §11.5.

## 3. La durée des paliers

| Palier | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Début (moyen) | 12 min | 27 min | 1 h 01 | 2 h 11 | 3 h 28 | 5 h 02 | 6 h 59 | 9 h 59 | 15 h 59 | 20 h 58 |
| Durée | 14 min | 34 min | 1 h 10 | 1 h 17 | 1 h 35 | 1 h 57 | 3 h | **6 h** | **5 h** | **8 h** |

Les longs paliers sont remplis par les 61 achats de l'après-chalet (refuge, chalet du lac, salon des 3 chalets) et par les niveaux sans fin. Le rythme tient : au moins 82 achats par heure, jamais plus de 2,2 min sans achat pour le joueur moyen.

En revanche, il y a peu de **grandes nouvelles** entre 10 h et 21 h.

Recommandation : garder la courbe, et donner aux paliers 7 à 10 un cadeau visible, à la place des quartiers. Par exemple un monument, ou un style de village. C'est à proposer plus tard, avec la narration et l'art.

## 4. Les niveaux sans fin

Ils portent 62 à 92 % des dépenses de chaque palier. C'est voulu (DEC-095 : 95 % au plus). Sans eux, la recette tombe à 1 % de celle du joueur normal à 6 h.

Risque : une impression de « cliquer +1 » pendant des heures.

Recommandation :
- bouton « Tout acheter » par ligne, qui parcourt les vrais prix jusqu'au solde ;
- « +x €/min » affiché sur chaque niveau (déjà demandé à ui-ux, ARGENT §24).

## 5. Le saut du carnet

Le palier 1 s'ouvre au carnet : la renommée passe à ×2,31. Depuis le nouveau début (DEC-143), la Fête ×2 part aussi au carnet. Le joueur voit donc sa recette faire **×4,6 pendant 5 min**, puis ×2,3.

Recommandation : garder les deux. C'est le moment « la station est réparée ». Le Play dira si la retombée, après la Fête, se sent comme une perte. Si oui, on peut décaler la Fête de quelques minutes, sans changer la courbe.

## 6. La durée du lancement

| Joueur | Fin du contenu du lancement |
|---|---|
| Moyen | 28 h 59 ; **26 h 37** avec la radio offerte au palier 2 (`economy_robux_shop_sim.py`, COFFRES_V7) |
| Rapide | 25 h 14 |
| Prudent | 34 h 08 |
| Rapide avec boosts tous les jours | 15 h 37 (environ 4 jours à 4 h par jour) |
| Avec le pass Argent ×2 (Robux) | 13 h 22 |

Ensuite viennent les saisons : une saison dure environ 6 h de jeu, et la recette y fait ×2,4.

Recommandation : garder. Prévoir la 1re saison environ 2 semaines après la sortie.

## 7. Boosts gagnés ×3, ×4, ×5

Ils durent 15, 12 et 9 min ; chacun vaut au plus 45 min de recette (contrôle 8). On en a au plus 30 min par jour, en plus de la Fête.

Avec la courbe B, ils côtoient :
- les coffres à bonus (DEC-135) ;
- le pass Argent ×2 en Robux.

Règles déjà écrites (ARGENT §21, COFFRES_V7 §18) :
- un seul multiplicateur temporaire à la fois (Fête, ×2 du pack ou boost gagné), le plus fort, jamais plus de ×5 (`Boosts.MaxMultiplier`) ;
- avec l'affiche et le soir, au plus ×7,2 en tout pour les temporaires ;
- au plus ×2,2 pour les permanents (pass ×2, radio, VIP).

Recommandation : garder ces plafonds. Toute nouvelle combinaison passe par le simulateur.

## 8. Les sauvegardes des testeurs

La conversion se fait par équivalent-temps (ARGENT §23). Un profil qui avait gagné l'équivalent de 6 h de jeu voit son solde multiplié par environ 4 500, et une copie de l'ancien profil est gardée.

Recommandation :
- d'abord sur le place de test (`_DEV`) ;
- le place publié seulement avec un « oui » écrit du créateur, déjà exigé par DEC-093 point 4 ;
- une remise à zéro avec un cadeau reste possible, mais elle est frustrante pour les testeurs.

## Ce qui a bougé après DEC-144

- `Config/EconomyRenown.luau` : renommée des paliers 6 à 10 recalée (ARCHE-R), `Tiers[p].quarterVisitorsPct` = Q de partage (12 au palier 6, 25 aux paliers 7 à 10), `Quarters` avec `archLevel` ; **`Enabled = false` inchangé**.
- `EconomyNewStart.QuartersNeedRenownResplit = false` : le Lead peut brancher les % des quartiers.
- Contrôles : `economy_curve_b_sim.py` (contrôle 13 réécrit pour ARCHE-R), `economy_renown_quarters_sim.py` (R10), `economy_newstart_quarters_sim.py` (N1 à N6), tous les autres `economy*` relancés le 2026-12-11.
