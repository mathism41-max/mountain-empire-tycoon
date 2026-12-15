# Textes des 5 premières minutes : relevé et coupes proposées

Auteur : Studio Director, nuit du 2026-12-15 (2e liste de nuit validée par Mathis). **Document seulement, aucun code changé.**
Règles validées par Mathis :
- jamais 2 infos d'affilée ;
- 1 phrase de 8 mots au plus ;
- l'info suivante n'arrive qu'après l'action ;
- montrer plutôt qu'écrire.

## Comment ce relevé a été fait

- **Vu en Play.** J'ai lancé un profil d'essai neuf dans Studio et relevé toutes les 2 s les textes visibles (écran + panneaux dans le monde). C'est fiable de 0 à ~3 min : jusqu'au guichet, à l'affiche et aux crêpes.
- **Lu dans le code.** Mon pilotage automatique a bloqué à « Répare le téléski de Steve ». La suite vient de `Strings.luau`, les répliques N2 à N11 de Marcel, et n'a pas été vue en Play.
- Légende : ✅ garder · ✂️ couper · ✏️ raccourcir · ⏸ retarder (montrer plus tard, après l'action).

## 1. Chargement (avant de jouer)

| Texte | Mots | Verdict |
|---|---|---|
| « Mountain Empire Tycoon » / « Deviens le maître de la vallée » | 5 | ✅ (logo) |
| « ASTUCE » + « Embauche quelqu'un au guichet : il encaisse les clients pendant que tu construis. » | 13 | ✂️ Le joueur ne sait pas encore ce qu'est un guichet. |
| « Espace ou clic : astuce suivante » | 6 | ✂️ (part avec les astuces) |
| « Le cadeau du jour grandit à chaque jour d'affilée. Le 7e jour est le plus beau ! » | 17 | ✂️ C'est la 2e astuce, sans rapport avec la 1re minute. |
| « Ta vallée se dessine » / « Les remontées démarrent » / « Prêt ! » + pourcentage | 3-4 | ✅ C'est court et ça montre que ça avance. |
| « Ta station se prépare... » | 4 | ✂️ Doublon des étapes juste au-dessus. |
| « v1.0.0 » | — | ✅ (petit, utile pour les retours) |

**Proposition :** pas d'astuces pendant le chargement. Seulement le logo et la barre avec ses 3 étapes.

## 2. Fenêtre flashs (à l'écran dès 0 s)

| Texte | Mots | Verdict |
|---|---|---|
| « Attention : lumières qui clignotent » | 4 | ✅ Obligatoire. |
| « Ce jeu contient des lumières vives et des éclats (feux d'artifice, aurores, étincelles). Si tu es sensible aux flashs lumineux, réduis-les. » | 22 | ✏️ Proposé : « Lumières vives dans le jeu. Tu peux les réduire. » (9 mots) |
| « Tu pourras changer ce choix dans Paramètres > Confort. » | 9 | ✂️ C'est la 3e info de la même fenêtre. |
| Boutons « Réduire les flashs » / « Continuer » | — | ✅ |

## 3. HUD au départ (tout s'affiche en même temps à ~14 s)

| Texte | Verdict |
|---|---|
| Argent « 1 K € » + « 0 €/s » | ✅ |
| « Réveil 0 / 25 » | ⏸ À montrer après le 1er achat : avant, « 0 / 25 » ne veut rien dire. |
| « Vitesse ×2 » + 👟 + « ×2 » | ⏸ À montrer seulement quand le joueur marche loin, par exemple vers la 3e plaque. |
| « PARAMÈTRES » | ✅ (icône seule suffirait) |
| « STATION FERMÉE », « Billets », « Ce soir. » (panneaux dans le monde) | ✂️ « Ce soir. » seul ne veut rien dire. « STATION FERMÉE » se dit mieux en montrant (chaîne, lumière éteinte). |
| Prix des plaques suivantes déjà visibles (« 600 € », « 3 K € ») | ⏸ Montrer une seule plaque à la fois au début. |

## 4. Les premières minutes de jeu

| Moment | Texte | Mots | Verdict |
|---|---|---|---|
| ~14 s | « Une lettre de Steve : « Suis la Lueur bleue. » » | 8 | ✂️ Les empreintes bleues le montrent déjà, et Marcel parle en même temps. |
| ~14 s | Marcel : « Te voilà, {nom} ! Avance sur la plaque : la piste de Steve s'ouvre ! » | 12 | ✏️ Proposé : « Te voilà ! Avance sur la plaque. » (6 mots) |
| ~14 s | Bandeau « Rouvrir la piste · Offert » | 4 | ✅ |
| ~20 s | « Compris (Espace) » + « Marche sur la plaque » | — | ✂️ C'est un 3e message pour la même action. |
| ~40 s | Marcel : « Ho là ! La plaque, juste devant toi ! » (si on ne bouge pas) | 7 | ✅ (relance seulement si on attend) |
| 1er achat | « La piste se réveille ! » + « +500 € » + « +36 €/s » + « 1 / 25 » + « Affiche · 600 € » | — | ✏️ Il y a 5 infos d'un coup. Garder « +36 €/s » qui monte, la piste qui s'anime, puis la plaque suivante. Couper « La piste se réveille ! » : ça se voit. |
| 2e achat | « Encaisser », « Encaisse les clients », « 2,2 skieurs/min », « 32 / 80 XP », « NIV. 1 », « Crêpes à la buvette » | — | ✂️ 6 nouveaux textes en même temps, c'est le pire moment. Garder « Encaisse les clients » seul jusqu'au 1er encaissement. XP, niveau et skieurs/min viendront plus tard (zone floue n°4 : trop de niveaux). |
| ~3 min | « Répare le téléski de Steve » | 5 | ✅ Mais la boîte à outils et les empreintes ne suffisaient pas : mon pilote automatique ne l'a pas trouvée. **À vérifier à la manette.** |

## 5. Répliques de Marcel qui suivent (lues dans le code, pas vues en Play)

| Réplique | Mots | Verdict |
|---|---|---|
| N2 « Les lanternes s'allument, la navette arrive : voici tes premiers skieurs ! » | 11 | ✏️ « Voici tes premiers skieurs ! » |
| N3 « Le vieux café de Steve servait le meilleur chocolat de la vallée ! » | 11 | ✂️ (ambiance, aucune action) |
| N4 « Ho là ! Un skieur ! Vite au guichet, il veut son forfait ! » | 12 | ✏️ « Un skieur ! Vite, au guichet ! » |
| N5 « Viens avec moi, {nom}. Je vais te montrer la station de Steve. » | 12 | ✂️ ou ✏️ « Viens, je te montre ! » |
| N6 « La cloche du téléski… Trente ans que je ne l'avais pas entendue ! » | 12 | ✏️ « Trente ans sans cette cloche ! » |
| N7 « Une buvette, pour réchauffer les skieurs qui redescendent ! » | 9 | ✂️ (le bâtiment se voit) |
| N8 « La flèche verte, là-haut : elle fait venir encore plus de skieurs ! » | 13 | ✏️ « La flèche verte attire des skieurs ! » |
| N10 « Suis les empreintes bleues : elles mènent où ça compte. » | 9 | ✂️ (on voit les empreintes) |
| N11 « Sers-les au comptoir : ils paient 2,5 fois plus ! » | 9 | ✅ C'est un vrai conseil, au bon moment. |

## 6. Ce qui m'a frappé en jouant

- **Le gain baisse si on ne sert pas.** De +93 €/s à +52 €/s en 2 min, alors que la file montait à 11. Le jeu l'écrit (« Encaisse les clients »), mais rien ne le **montre**. Proposition : le chiffre €/s qui rougit et une file qui grossit à l'écran, sans texte en plus.
- **Trop de chiffres au HUD dès la 1re minute** : argent, €/s, ×2, Réveil, niveau, XP, skieurs/min. Mon avis : seulement l'argent et le €/s pendant les 5 premières minutes.

## 7. En résumé (à trancher)

1. Couper les astuces du chargement et la 2e phrase de la fenêtre flashs.
2. Une seule info à la fois au 1er et au 2e achat. XP, niveau et Réveil après la 5e minute.
3. Raccourcir 6 répliques de Marcel et en couper 4.
4. Vérifier à la manette que la boîte à outils du téléski se trouve facilement.
