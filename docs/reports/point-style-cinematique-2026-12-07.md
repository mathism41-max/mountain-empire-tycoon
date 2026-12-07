# Style de caméra des cinématiques : analyse de la vidéo de référence (2026-12-07)

Demande du créateur : « Je veux juste que tu regardes les mouvements de caméra, comment est présenté en espèce de petit tutoriel animé en stop motion, rapide et attractif dès le début. Je voudrais pareil pour la cinématique du début du jeu, avec des mouvements de caméra du même style, alliant rapidité, ralenti […] la plus cohérente avec le style de cette intro. »

On ne garde que la **grammaire de caméra et de montage**, ni la musique ni le contenu du jeu montré (règle : rien n'est copié d'un autre jeu). Planches d'images : `assets/references/intro-style/` (40 images sur 20 s, plus 2 séquences image par image).

## 1. Ce que fait la vidéo (≈ 16 s d'intro, environ 9 plans)

| Temps | Plan | Mouvement de caméra | Rythme |
|---|---|---|---|
| 0 → 1 s | Noir, une phrase apparaît | — | ouverture sèche |
| 1 → 4 s | Vue d'ensemble de l'île « maquette » sur fond de ciel coloré | **orbite lente** en plongée, très haute | calme, on découvre |
| ≈ 4 s | Éclair de couleur unie | **coupe en flash** (une image) | choc |
| 4 → 6 s | Gros plan, contre-plongée sur un outil qui frappe | **mouvement très rapide + flou de bouger**, cadre penché | énergie |
| 6 → 7 s | Grande salle, rangées d'objets | **travelling avant** rapide | élan |
| 7 → 10 s | Très gros plan sur le bloc frappé, éclats | **ralenti** (le temps s'étire), légère poussée | moment fort |
| 10 → 11 s | Cartes qui entrent l'une après l'autre sur un fond rayonnant | **animation saccadée** des cartes, façon « stop motion » (images tenues) | ludique, tutoriel |
| 11,5 → 12,5 s | Vue du dessus sur le personnage, tout petit | **descente en spirale** très rapide (≈ 0,4 s) qui finit en douceur | « c'est toi » |
| 12,5 → 13,5 s | La caméra passe devant puis derrière le personnage, à hauteur d'homme | **glissement** autour du personnage, ralenti en fin de course | atterrissage |
| 13,5 → 16 s | Gros texte qui rebondit par-dessus le jeu (« +1 … chaque clic ») | caméra presque fixe, **le texte** bouge (zoom à rebond) | consigne lisible |
| 16 s | Le jeu commence, interface visible | fin de caméra = caméra de jeu | aucune coupure |

## 2. Les règles de style à reprendre (notre grammaire)

1. **Alterner vite et lent** : chaque plan rapide (≤ 0,5 s de mouvement) est suivi d'un temps de lecture ou d'un ralenti. Jamais deux plans lents de suite.
2. **Rampes de vitesse** : les mouvements partent très vite et finissent en douceur (accélération forte, freinage long), d'où l'impression de « coup de caméra ».
3. **Coupes sur le temps de la musique**, avec parfois **une image de flash coloré** (pas blanc : sécurité des yeux) ou une rafale de neige pour masquer la coupe.
4. **Ralenti sur l'action clé** : un geste du jeu (ici : la plaque qui s'enfonce, la cabane qui sort de la neige, la pièce encaissée) montré au ralenti en très gros plan.
5. **Effet « stop motion »** sur les éléments graphiques : titres, cartes et pièces animés **à 12 images par seconde** (images tenues), avec un petit rebond, pendant que la caméra reste fluide. C'est ce qui donne l'air « petit tutoriel animé ».
6. **Le texte est la consigne** : une phrase courte, grosse, qui rebondit, au moment où le geste est montré (un mot clé par plan).
7. **Atterrissage sur le joueur** : la fin est une descente en spirale vers l'avatar, puis un glissement jusqu'à la caméra de jeu, sans coupure : le joueur a la main dans la continuité.
8. **Cadres penchés** sur les plans d'action (5 à 10°), droits sur les plans calmes.

## 3. Ce que ça change pour nos deux cinématiques de 8 s

La structure validée reste (DEC-043 : 8 s, une seule version, « hier, aujourd'hui, demain, à toi ») ; seuls la caméra et le montage prennent ce style. À réécrire par le narrative-designer dans `docs/narrative/CINEMATIQUE_OUVERTURE_V2.md`, puis à coder par le Lead (tâche B4).

- **Plan 1 (hier)** : léger cadre penché sur Émile, **ralenti** sur le rideau qui tombe.
- **Plan 2 (la Lueur)** : orbite lente et haute sur le massif de nuit, puis **coupe en flash bleu** quand la Lueur s'allume.
- **Plan 3 (aujourd'hui)** : travelling avant **rapide** le long des vestiges, freinage long sur Marcel et la lettre.
- **Plan 4 (demain)** : trois « coups » de 0,5 s, chacun avec un **ralenti court** sur le geste (plaque qui s'enfonce, cabane qui sort, pièce qui saute) et un mot qui rebondit à 12 images par seconde (« Achète ! », « Construis ! », « Encaisse ! »).
- **Plan 5 (à toi)** : **descente en spirale** vers l'avatar, puis glissement jusqu'à la caméra de jeu, devant la 1re plaque.
- **Carnet d'Émile** : pages tournées en **stop motion** ; le plan K3 montre les **emplacements surlignés** (DEC-048 : construction encadrée, et non plus libre) ; titre « Nouveaux emplacements débloqués ! » qui rebondit.

## 4. Ce qu'il faudra au code (Lead, tâche B4)

- Coupes franches entre clés, **courbes d'accélération réglables** par plan (départ rapide, freinage long), **ralenti** d'une animation (vitesse des accessoires locaux), orbite et spirale autour d'une cible, inclinaison de la caméra (roulis).
- Titres et pictogrammes animés à 12 images par seconde (UI/UX) ; flash coloré à opacité limitée (≤ 70 %).
- Options d'accessibilité inchangées : « Réduire les mouvements » remplace orbites, spirales et roulis par des plans fixes et des fondus ; passable à tout moment.
