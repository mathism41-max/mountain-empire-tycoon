# Plan : comment on aide un joueur bloqué

Propriétaire : ui-ux · 2026-12-11 · v1.0 · **Plan à discuter avec le créateur avant tout code** (DEC-156 point 2).
Base : `docs/ui/PARCOURS_5_PROFILS_15MIN.md` (§4 et §5). Rien n'est appliqué. Toutes les secondes sont des **valeurs de départ**, à régler au test sur PS5.

**L'idée en une phrase** : le jeu ne dit rien tant que le joueur avance. S'il reste bloqué, il reçoit un indice de plus en plus clair, puis plus rien dès qu'il a réussi.

Note : DEC-156 point 3 (le ×2 arrive au moment du besoin, pas au carnet) règle la 2e contradiction signalée au §7 du parcours.

---

## 1. Ce que veut dire « bloqué »

Un **compteur** démarre quand le jeu attend une action précise. Il repart à zéro dès que le joueur fait l'action, ou qu'il fait un vrai pas vers elle.

| Situation | Action attendue | Le compteur démarre quand… | Bloqué après | Signes qui raccourcissent l'attente (−30 %) | Ne compte pas (le compteur se met en pause) |
|---|---|---|---|---|---|
| **Plaque à atteindre** | marcher dessus | la plaque devient la cible des empreintes | **10 s** sans s'en rapprocher | il fait demi-tour 2 fois ; il tourne la caméra sans avancer | il inspecte un secret, il parle à un personnage, il est sur le téléski ou à ski, il s'éloigne **en ligne droite** de plus de 60 m (il explore) |
| **Client au guichet** (avant Léa) | appuyer pour faire payer | un client est au guichet et le joueur est à moins de 15 m | **6 s** sans appui | il appuie sur une **autre** touche (Croix, saut) près du guichet | le joueur est loin et marche vers une plaque |
| **Client qui attend, joueur loin** (avant Léa) | revenir au guichet | un client attend et personne ne le sert | **20 s** | il tourne en rond | il achète une plaque (il est occupé) |
| **Argent suffisant, rien n'est acheté** | aller à la plaque | l'argent dépasse le prix de la prochaine plaque | **15 s** sans s'en rapprocher | il reste immobile au guichet sans client | il fait payer des clients (c'est utile), il est dans un menu qu'il utilise |
| **Maintenir R2** (réparation) | garder R2 appuyé 3 s | l'invite « Garde R2 appuyé » est affichée | **2 lâchers trop tôt** ou 8 s sans appui | il appuie sur d'autres touches | — |
| **Coffre à ouvrir** | appuyer sur Croix | le coffre est devant lui | **8 s** | il appuie sur d'autres touches | — |
| **Menu ouvert sans rien faire** (Construire, choix du style) | choisir | le menu s'ouvre pour la 1re fois | **12 s** sans choix | il **ouvre et referme** le menu 2 fois en moins de 20 s ; il fait défiler sans s'arrêter | il lit une fiche (la sélection est restée plus de 3 s sur la même carte) |
| **Ne bouge pas du tout** (1re minute) | avancer | il a la main | **6 s** sans bouger les pieds | la caméra tourne sans arrêt | une cinématique ou une fenêtre est ouverte |

**Ce qui ne compte jamais** (pour toutes les situations) :
- le menu Roblox (Options), une cinématique, une fenêtre ouverte par le joueur et qu'il utilise ;
- le mode photo et la vue d'ensemble de la Carte ;
- la manette débranchée ou la fenêtre du jeu en arrière-plan.

**Admirer ou être perdu ?** Les deux se ressemblent : le joueur ne fait pas l'action attendue. On les distingue par la façon de bouger :
- **il explore ou il admire** s'il va droit quelque part, s'il s'arrête devant le paysage plus de 5 s sans toucher aux sticks, ou s'il utilise un élément du jeu (téléski, secret, personnage) : le compteur est en pause, pas remis à zéro. **Exception** : un client attend au guichet avant Léa. Là, seul le niveau 1 s'affiche (§2), et rien d'autre ;
- **il est perdu** s'il fait des demi-tours, s'il tourne la caméra sans avancer, s'il ouvre et referme un menu, ou s'il appuie sur la mauvaise touche.

---

## 2. Les 3 niveaux d'aide

On monte d'un niveau **seulement si le joueur reste bloqué**. Faire l'action efface tout, avec une petite coche verte, « Bravo ! » et un son doux (0,8 s).

| | **Niveau 1 · Indice dans le monde** | **Niveau 2 · Marcel montre** | **Niveau 3 · La manette dessinée** |
|---|---|---|---|
| À quoi il ressemble | Pas de texte. Les empreintes s'avivent, la Lueur pulse sur la cible, un chevron s'affiche au bord de l'écran si la cible est hors de vue. Sur le client : la grande icône de la touche pulse. Argent : des billets verts partent du chiffre de l'argent et volent vers la plaque. | La Lueur bleue (la lanterne de Marcel) **vole du joueur jusqu'à la cible**, puis y reste. Une réplique de Marcel de **6 mots au plus**, avec l'icône de la touche avant le verbe : « [Carré] Fais payer ton client ! » | Une petite **manette PS5 dessinée** (style carnet), avec **le bon bouton allumé** à sa vraie place et qui pulse. Une flèche courbe « longtemps » pour un maintien. Clavier : la touche dessinée. Tactile : une main qui touche la bulle. |
| Où à l'écran | Dans le monde, sur la cible. Chevron sur le bord de la zone sûre. | Bande des répliques, en bas au centre (`SubtitleBar`), onglet « Marcel ». | En bas au centre, **juste au-dessus** de la bande des répliques, à côté de l'invite de l'objet. Environ 260 × 150 en pixels de référence (390 × 225 à 1080p). |
| Combien de temps | Jusqu'à l'action, ou jusqu'au niveau 2. | La réplique reste 6 s au moins. Elle devient ensuite une **petite puce** sous l'argent (« [Carré] Fais payer »), jusqu'à l'action. | Jusqu'à l'action. Rond la ferme (elle ne revient pas pour cette situation). |
| Comment il disparaît | Fondu de 0,3 s à l'action. | Coche verte sur la puce, puis fondu. | La touche dessinée s'enfonce (comme pressée), coche, fondu. |
| Arrive après (exemple : client au guichet) | 6 s | 12 s | 18 s |

**Coup de pouce final** (seulement là où le joueur ne pourrait jamais avancer seul, DEC-018 « jamais bloqué ») :
- R2 : au 3e lâcher, **un simple appui suffit**, une seule fois ;
- coffre : il **s'ouvre tout seul** 20 s après le niveau 3 ;
- caméra : elle se **recentre doucement** derrière l'avatar, face à la cible.

Aucun coup de pouce pour faire payer ou acheter : c'est au joueur de jouer.

### Maquettes (télé 16:9, manette)

**Niveau 1 : le joueur est au guichet, un client attend, rien ne s'écrit**
```
+----------------------------------------------------------------------+
|  [=]                     [ 2 500 € ]                     ★ 61  Niv 2 |
|                          12 SKIEURS                                  |
|                                                                      |
|                              .-[□]-.      <- l'icône du Carré pulse  |
|                             (  ☺  )          au-dessus du client     |
|                              \___/   500 €                           |
|                         ___|GUICHET|___                              |
|                                                                      |
|                         (rien d'autre à l'écran)                     |
+----------------------------------------------------------------------+
```

**Niveau 2 : Marcel montre**
```
+----------------------------------------------------------------------+
|  [=]                     [ 2 500 € ]                     ★ 61  Niv 2 |
|                     · [□] Fais payer ·    <- la puce reste sous       |
|                                              l'argent jusqu'à l'action|
|                    *  ~ ~ ~ ~ ~ >  .-[□]-.   <- la Lueur vole du      |
|                  (toi)            (  ☺  )      joueur au client       |
|                                                                      |
|            +--------------------------------------------+            |
|            | MARCEL                                     |            |
|            |  [□] Fais payer ton client !               |            |
|            +--------------------------------------------+            |
+----------------------------------------------------------------------+
```

**Niveau 3 : la manette dessinée**
```
+----------------------------------------------------------------------+
|  [=]                     [ 2 500 € ]                     ★ 61  Niv 2 |
|                     · [□] Fais payer ·                               |
|                                              .-[□]-.                 |
|                                             (  ☺  )                  |
|                    .------------------------.                        |
|                   /  L1             R1       \                       |
|                  |   ( )          △          |  <- le Carré est      |
|                  |  ( + )      [■]   ○       |     allumé et pulse   |
|                   \     (o)    ×    (o)     /       à sa vraie place  |
|                    '-----------------------'                  (O) X  |
|            +--------------------------------------------+            |
|            | MARCEL  [□] Fais payer ton client !        |            |
|            +--------------------------------------------+            |
+----------------------------------------------------------------------+
```

### Délais par situation (N1 / N2 / N3)

| Situation | N1 | N2 (réplique de Marcel, 6 mots au plus) | N3 |
|---|---|---|---|
| Plaque à atteindre | 10 s | 18 s · « Suis la Lueur jusqu'au rond ! » | 26 s : manette avec le stick gauche allumé |
| Client au guichet | 6 s | 12 s · « [Carré] Fais payer ton client ! » | 18 s |
| Joueur loin, client qui attend | 20 s | 35 s · « Un client t'attend au guichet ! » | — (pas de manette : ce n'est pas une touche) |
| Argent suffisant | 15 s · billets qui volent | 25 s · carte 2 « Ton argent travaille » (§3) | — |
| Maintenir R2 | 1er lâcher : l'anneau se vide doucement | 2e lâcher · « Garde [R2] appuyé longtemps ! » | 2e lâcher, en même temps : manette avec R2 et la flèche « longtemps » ; au 3e lâcher : coup de pouce |
| Coffre | 8 s · le couvercle se soulève un peu, avec un son | 14 s · carte 8 « Un trésor ! » (§3) | 20 s ; ouverture seule 20 s plus tard |
| Menu sans choix | 12 s · le choix conseillé pulse | 20 s · « [Croix] Prends celui-là ! » | — |
| Ne bouge pas | 6 s · la Lueur pulse sur la cible | — | 10 s : manette avec le stick gauche ; caméra recentrée |

---

## 3. Le carrousel au bon moment : 8 cartes

### En quoi une carte diffère d'une aide

| | Aide | Carte de conseil |
|---|---|---|
| Pourquoi | Le joueur est **bloqué** sur une action | Le joueur découvre une **notion** qu'il ne peut pas deviner (courir, les pastilles, l'arbre, la patience) |
| Forme | Indice dans le monde, puis Marcel, puis manette | Tampon CONSEIL + **une image animée + une phrase** |
| Place | Sur la cible, puis bande des répliques, puis au-dessus | **Toujours en bas à gauche**, au-dessus de la barre d'objets |
| Revient ? | Non, après une réussite | Jamais. On peut la revoir dans Paramètres › Interface › Conseils |

```
  +-----------------------------------------------+
  | [CONSEIL]                              (O) X  |
  |  +-----------+                                |
  |  |  image    |  Cours plus vite               |
  |  |  animée   |  [L1] Deux fois plus vite !    |
  |  +-----------+                                |
  +-----------------------------------------------+
```
Elle ne prend pas la sélection de la manette, et le jeu continue. Elle se ferme quand le joueur fait l'action (coche « Bravo ! »), avec Rond (à confirmer par le Lead : libre pendant le début, puisque la motoneige vient plus tard), ou toute seule après 10 s au moins.

### Les 8 cartes, avec DEC-156 (« seulement si le joueur reste bloqué »)

| # | Carte | Déclencheur | Type |
|---|---|---|---|
| 1 | Cours plus vite · « [L1] Deux fois plus vite ! » | 1re longue marche (plus de 8 s vers une cible à plus de 40 m) sans L1 | besoin |
| 2 | Ton argent travaille · « Dépense ton argent : plus de skieurs ! » | argent suffisant + 25 s bloqué | **= niveau 2** de « argent suffisant » |
| 3 | Les pas bleus · « Suis les pas bleus : la suite ! » | s'éloigne de la cible en zigzag pendant 18 s | **= niveau 2** de « plaque à atteindre » (remplace la réplique) |
| 4 | Plus beau, plus de monde · « [Carré] Améliore : plus de skieurs. » | 1re invite « Améliorer » ignorée 12 s alors que le joueur est devant | blocage léger |
| 5 | Remplis les pastilles · « Chaque pastille : plus de skieurs. » | 1re fiche d'amélioration fermée sans achat | besoin |
| 6 | Ne fais pas attendre · « Fais payer vite, ou embauche ! » | 1er client à mi-patience pendant que le joueur est loin | besoin |
| 7 | L'arbre de Steve · « Tes ❄ : [croix haut] Ma station › Arbre. » | 1er moment calme après le niveau 3, arbre jamais ouvert | besoin |
| 8 | Un trésor ! · « [Croix] Ouvre : une surprise ! » | coffre pas ouvert depuis 14 s | **= niveau 2** de « coffre » |

**Question au créateur** : les cartes 1, 5, 6 et 7 arrivent au **besoin** (une notion nouvelle), pas parce que le joueur est bloqué. Faut-il les garder ainsi ? Ma proposition : oui, ce sont les 4 cartes de l'ancien carrousel, et elles ne se montrent pas si le joueur sait déjà faire la chose.

### Si une aide et une carte tombent en même temps

1. **Même sujet** (cartes 2, 3 et 8) : la carte **est** le niveau 2 de l'aide. On n'affiche jamais les deux.
2. **Sujets différents** : **l'aide passe d'abord** (le joueur est bloqué maintenant). La carte attend que l'aide soit réglée, puis 10 s de plus.
3. Une **réplique d'histoire** de Marcel en cours : l'aide de niveau 1 peut s'afficher (elle est dans le monde, sans texte). Les niveaux 2 et 3 et les cartes attendent la fin de la réplique (file `Notices` existante).
4. Au plus **une chose avec du texte à l'écran** : soit une aide de niveau 2 ou 3, soit une carte, soit une réplique.

---

## 4. Règles d'or

1. **Seulement si le joueur reste bloqué** (DEC-156). Un joueur qui avance ne voit rien.
2. **Jamais pendant la réparation** (pylône, câble, gare, lanternes), **la cinématique et les 60 s de calme qui suivent**. Seule exception : l'aide R2, parce qu'elle sert le geste de la réparation.
3. **Jamais deux aides à la fois** : une seule situation suivie à la fois, la plus urgente d'abord (client au guichet > R2 > coffre > plaque > argent > menu).
4. **Une aide ne revient pas** dans cette situation une fois que le joueur a réussi. Seule exception : s'il reste bloqué plus de 30 s des sessions plus tard. Il ne reçoit alors que le niveau 1.
5. **Pas plus d'une carte par minute.** Rien de nouveau (plaque, menu, carte, cadeau) ne s'ouvre pendant une aide de niveau 2 ou 3.
6. **6 mots au plus** dans une réplique d'aide, l'icône de la touche **avant** le verbe, jamais de %. La touche s'affiche selon l'appareil (manette, clavier ou tactile ; sur tactile, un mot).
7. **« Réduire les mouvements »** : pas de vol de la Lueur (elle apparaît sur place), pas de pulsation (contour fixe), pas de billets qui volent (flèche fixe).
8. **L'aide ne prend jamais la manette** : aucune sélection volée, le joueur peut toujours bouger.

### Réglage proposé : utile, oui

Dans **Paramètres › Interface**, à côté de « Aides de touches » :

| Aides du début | Effet |
|---|---|
| **Auto** (par défaut) | Ce plan : seulement si le joueur est bloqué, une fois par situation. |
| **Toujours** | Délais divisés par 2, et les aides reviennent même après une réussite (enfant, grand-parent, 1re fois avec une manette). |
| **Jamais** | Aucune aide ni carte. Restent les empreintes et la Lueur (le guidage de base du jeu) et les coups de pouce qui empêchent d'être bloqué pour toujours (DEC-018). |

Aucun avantage en jeu. Le réglage est sauvegardé avec les autres (champ `ui.helps` à ajouter par le Lead dans `Settings`).

---

## 5. Deux exemples, minute par minute (début actuel)

### La grand-mère au guichet (profil E)

| Temps | Elle | Le jeu |
|---|---|---|
| 0:00 | Ne bouge pas, puis touche le stick droit : la caméra tourne | — |
| 0:06 | Toujours immobile | **N1** : la Lueur pulse sur la plaque |
| 0:10 | Pas encore | **N3** : la manette s'affiche avec le stick gauche allumé ; la caméra se recentre |
| 0:16 | Avance, marche sur la plaque | Coche « Bravo ! » ; la piste se réveille |
| 0:25 | Le téléski repart, elle regarde | (rien : elle admire, tout va bien) |
| 0:30 | 1er client au guichet ; elle est à 8 m | Invite « [Carré] Faire payer » au-dessus du client (l'invite normale, pas une aide) |
| 0:32 | Elle appuie sur Croix (saut) : mauvaise touche, les délais baissent de 30 % (4 / 8 / 13 s) | — |
| 0:34 | Elle cherche | **N1** : le Carré pulse sur le client |
| 0:38 | Toujours rien | **N2** : la Lueur vole jusqu'au client ; Marcel : « [Carré] Fais payer ton client ! » |
| 0:43 | Elle ne trouve pas le Carré | **N3** : manette dessinée, Carré allumé à droite |
| 0:47 | Elle appuie sur Carré | « +500 € », pièce qui vole, « dring », vibration, coche. L'aide « client » est finie : elle ne reviendra plus |
| 0:50-1:35 | Elle sert 3 autres clients toute seule | (rien) |
| 1:20 | Elle a assez pour la location, mais elle reste au guichet | compteur « argent suffisant » en pause : elle fait payer des clients, c'est utile |
| 1:35 | Plus de client, elle reste immobile | le compteur repart |
| 1:50 | Toujours immobile | **N1** : des billets volent de l'argent vers la plaque de la location |
| 2:00 | Elle regarde, ne bouge pas | **N2 = carte 2** « Ton argent travaille » (image : billet → plaque → skieurs) |
| 2:08 | Elle va à la plaque, achète | Coche « Bravo ! », la carte se ferme, la cabane sort de la neige |

Elle a vu 3 aides et 1 carte en 2 minutes, jamais deux à la fois, et elle n'a jamais été arrêtée.

### Le joueur rapide (profil A), même moment

| Temps | Lui | Le jeu |
|---|---|---|
| 0:00-0:04 | Court sur la plaque | (rien) |
| 0:18 | 1er client : appuie sur Carré tout de suite, 3 fois de suite | (rien : 6 s jamais atteintes) |
| 0:21 | Achète la location dès qu'il a l'argent | (rien) |
| 0:40 | Marche vers le panneau d'accueil (50 m) en appuyant déjà sur L1 | carte 1 sautée (il sait déjà) |
| … 15:00 | | **0 aide, 0 à 2 cartes** (pastilles, arbre, s'il ne les a pas trouvés seul) |

---

## 6. Questions pour le créateur (avant tout code)

1. Les **3 niveaux** (monde → Marcel → manette), dans cet ordre : OK ?
2. La **manette dessinée** : style carnet de Steve (dessin de l'Art), ou une image simple de manette PS5 ?
3. Les **délais** de départ (client 6 / 12 / 18 s ; plaque 10 / 18 / 26 s) : on les garde pour le 1er test, puis on les règle avec les analytics ?
4. Les cartes **au besoin** (1, 5, 6, 7) : OK, même si le joueur n'est pas bloqué ?
5. Le réglage **« Aides du début : Auto / Toujours / Jamais »** : OK ?
6. Ce plan est écrit sur le **début actuel**. Le nouveau début (DEC-137) garde les mêmes situations : guichet, plaque, R2 vers 1:20, flèche verte d'amélioration à la place de la carte 4. Il s'applique donc aux deux.

Après son accord : ui-ux (écran, textes, cartes), Lead (compteurs, signes de blocage, réglage `ui.helps`, Rond), Art (manette dessinée et 8 images), Narration (répliques de 6 mots), QA (test observé avec des enfants et un grand-parent).
