# Cinématique d'ouverture v2, carnet de Steve, Léa et chapitre 1 refondu

Propriétaire : narrative-designer · Relecteur : Studio Director · Dernière mise à jour : 2026-12-09 (**v2.3** : carnet de Steve conforme à DEC-098, modèles de station, §2 ; v2.2 : conforme à DEC-051 et DEC-052, écarts de la version codée B4 intégrés, §8 ; v2.1 validée par le créateur, DEC-049) · Statut : **généré** (v2.1 validée, DEC-049 ; les changements de la v2.2 appliquent des décisions déjà prises et des écarts acceptés par le Studio Director, réversibles) ; tâche A3 de `docs/reports/point-plan-refonte-2026-12-07.md` ; style : `docs/reports/point-style-cinematique-2026-12-07.md`.
Changements de la v2.3 (DEC-098, `docs/design/MODELES_STATION.md`) : le carnet débloque le **choix du plan de la station** (3 plans de Steve, les 7 autres plus tard) et non plus des emplacements bâtiment par bâtiment ; K2 s'arrête sur une double page de **3 plans** ; K3 montre ces 3 plans **en fantômes** sur la vraie vallée, les bâtiments glissant d'un plan à l'autre ; K4 dit « Choisis ton plan ! » ; règle de K3 réécrite (§2.2) ; réplique de Marcel, réglages et suites mis à jour (§2.3) ; demandes au Lead, à l'UI/UX et à l'Art (§2.4). Pages des 7 plans suivants, répliques et noms : `docs/narrative/CARNET_PLANS_EMILE.md`. Le reste du document (ouverture, Léa, chapitre 1) ne change pas.
Changements de la v2.2 : plan K3 limité aux 8 emplacements achetables au carnet (DEC-051) ; plus de « café neuf », buvette non dégageable (DEC-051, DEC-052) ; chapitre 2 ouvert à la fin du carnet (DEC-052, §4.1) ; télésiège de Steve : sections 1 et 2 au chapitre 2, section 3 au chapitre 3 (DEC-049), vestige à x ≈ −125 (DEC-051) ; écarts de la version codée (§8) reportés dans les planches ; questions 1, 2 et 4 du §7 tranchées.
Cadre : **DEC-049 à DEC-052**, **DEC-043** (D12 modifiée : ouverture de **8 s**, une seule version ; rythme rapide et constant ; village de montagne après la refonte), **DEC-046** (Léa ; patience au guichet sans limite avant la 1re embauche, puis 60 s ; arbre ouvert au niveau 3), **DEC-047**, **DEC-048** (construction encadrée : emplacements au choix), DEC-040, DEC-041, DEC-042, D11, D13 (DEC-028), DEC-030, DEC-031, DEC-032 ; étude A1 `docs/design/ETUDE_TYCOONS_ROBLOX.md` ; arbre `docs/design/ARBRE_COMPETENCES_XP.md` (§3.3 : ordre des boutons) ; maquettes A2 `docs/ui/REFONTE_UI.md` ; `docs/NARRATIVE_BIBLE.md` ; `docs/narrative/CHAPITRE_01_HERITAGE.md` (v1.1, **non réécrit ici** : ce document liste ce qui doit y changer).
Légende : **[Audit]** fixé par le créateur · **[DEC-0xx]** tranché · **[Étude]** proposé par l'étude A1 · **[Style]** règle du rapport de style du 2026-12-07 · **[Ajout]** proposé ici, à valider.

Originalité : la structure « hier, aujourd'hui, demain, à toi » est une grammaire générale de bande-annonce ; la vidéo de référence du créateur ne sert qu'au **style de caméra et de montage** (vite et lent, ralentis, textes en stop motion, atterrissage en spirale). Personnages, lieux, plans, textes et sons sont propres à Mountain Empire. Rien n'est repris d'un autre jeu, film ou livre.

---

## 0. Pourquoi l'arrivée actuelle (39 s) ne marche pas, et ce qui change

| Arrivée actuelle (`ArrivalFirst`, 39 s) | Ouverture v2 (8 s) |
|---|---|
| Un seul long vol de caméra, lent, sans coupe | 5 plans coupés **sur le temps de la musique** (≈ 120 battements par minute : un temps = 0,5 s), qui alternent **vite et lent** |
| Aucun personnage, aucune action | Steve, Marcel, des skieurs, l'avatar du joueur |
| Une vallée vide : on ne voit pas le jeu | Les **3 gestes du début** montrés en vrai et **au ralenti** : la plaque qui s'enfonce, la cabane qui sort de la neige, la pièce encaissée au guichet |
| Aucune histoire lisible | Une histoire en deux phrases : « Il y a trente ans, Steve a fermé sa station. » / « Aujourd'hui, elle est à toi. » + la Lueur bleue |
| Finit sur le personnage, puis il faut lire un guide | **Descend en spirale sur l'avatar** et glisse jusqu'à la caméra de jeu, **devant la 1re plaque de Steve**, lanterne allumée, empreintes bleues tracées : le joueur sait quoi faire sans lire |

---

## 1. La cinématique d'ouverture (8 s, une seule version) [DEC-043, Style]

**Quand** : au premier lancement seulement (profil neuf). Les retours gardent `ArrivalReturn` (5 à 8 s, inchangée).
**Musique** : un thème court en 4 mesures de 2 s (tempo ≈ 120), qui part de la tempête (cordes graves, vent) et finit en fanfare légère de montagne (cloches, pizzicati, percussions douces). Choisie dans la bibliothèque gratuite de Roblox (tâche A5 du Studio Director) ; rien commandé, rien importé par moi. **Aucune voix.** Les sons nommés ci-dessous sont des intentions. Si le morceau retenu n'est pas à 120, tous les temps de la planche se recalent sur ses temps (ils sont tous des multiples de 0,25 s).
**Bandes noires** : larges (12 % de l'écran en haut et en bas) pendant la nuit (plans 1 et 2), fines (6 %) aux plans 3 et 4, puis elles se retirent pendant le plan 5 pour finir à 0 sur l'image de jeu.

### 1.1 La grammaire du style (vocabulaire de la planche) [Style]

| Nom | Ce que c'est | Réglage proposé (à ajuster en Studio par le Lead) |
|---|---|---|
| **Coup** | La caméra part très vite et freine longtemps : le « coup de caméra » | 80 % du trajet dans le premier quart de la durée, puis freinage long (courbe exponentielle sortante) |
| **Glisse** | Départ doux, freinage très long : l'atterrissage | La vitesse retombe surtout dans le dernier tiers (courbe quartique sortante) |
| **Dérive** | Mouvement lent et régulier, pour lire l'image | Vitesse constante |
| **Fixe** | Caméra immobile | — |
| **Ralenti** | Les **accessoires locaux** du plan (personnages copiés, objets, neige) jouent à 25 ou 30 % de leur vitesse ; la caméra, elle, n'est pas ralentie | Fin du ralenti = **retour de temps** : de 25 % à 100 % en 0,1 s, avec le son du geste |
| **Roulis** | Cadre penché | 5 à 10° sur l'action, 0° sur les plans calmes ; revient à 0° avec la même courbe que le mouvement |
| **Rebond 12** | Animation d'un texte ou d'un pictogramme **à 12 images par seconde** (chaque image tenue 0,083 s) : l'effet stop motion | Entrée en 4 images : taille 0 → 120 % → 92 % → 100 %, rotation +4°, −2°, +1°, 0°. Sortie en 2 images (100 % → 70 % → rien). Ensuite le texte reste **immobile** pour être lu |
| **Mots 12** | La phrase arrive **mot par mot**, un mot par image à 12 i/s, chaque mot en Rebond 12 | Une phrase de 5 mots est posée en 0,4 s |
| **Flash bleu** | Une seule image de couleur pour marquer un coup | Une image tenue (0,083 s) **bleu Lueur**, opacité 60 %, puis fondu en 0,15 s. **Jamais blanc**, jamais au-dessus de 70 % |
| **Rafale** | Voile de neige qui traverse l'écran pour cacher une coupe | 0,25 s, opacité au plus 70 % |

Repères de distance : en studs, comptés depuis le sujet (un avatar mesure ≈ 5 studs). Les points exacts sont à caler par le Lead sur les ancres du gabarit de vallée.

### 1.2 Planche plan par plan : caméra et montage

Une ligne = un mouvement. Les coupes tombent **toujours sur un temps** (0,5 s).

| Plan | Temps | Caméra : départ → arrivée | Courbe | Roulis | Ralenti |
|---|---|---|---|---|---|
| **1 Hier** | 0:00 → 0:00,4 | Ouverture sèche sur l'image (pas de fondu). De **20 studs derrière Steve**, 3 studs de haut → **9 studs derrière lui**, 2 studs de haut, en légère contre-plongée vers le haut du rideau du guichet | Coup | 0° → 6° | — |
| | 0:00,4 → 0:01,0 | Avance encore de 1 stud | Dérive | 6° | **Oui, 25 %** de 0:00,5 à 0:00,9 : le rideau se décroche et descend lentement, les flocons presque suspendus ; retour de temps de 0:00,9 à 0:01,0 |
| | 0:01,0 → 0:01,5 | Le rideau frappe le sol **sur le temps 3** (0:01,0) ; secousse de 0,15 s (0,3 stud), puis caméra immobile | Fixe | 6° | — |
| **2 La Lueur** | 0:01,5 → 0:02,5 | **Coupe franche.** Haut de la vallée, ≈ 200 studs au-dessus du sol, ≈ 480 studs du sommet ; **orbite lente** de 6° autour du sommet (sens des aiguilles d'une montre), regard fixé sur le sommet | Dérive | 0° (plan calme) | — |
| | 0:02,5 | **Flash bleu** sur le temps 6 : la Lueur s'allume | — | — | — |
| | 0:02,5 → 0:02,8 | Poussée vers la Lueur : angle de vue 50° → 40° (la caméra ne bouge pas, l'image se resserre) | Coup | 0° | **Oui, 50 %** sur la pulsation de la Lueur (elle « respire » lentement) |
| | 0:02,75 → 0:03,0 | **Rafale** de neige qui monte et remplit l'écran | — | — | — |
| **3 Aujourd'hui** | 0:03,0 → 0:03,9 | La rafale s'ouvre sur le **jour**. Entrée de la vallée, 40 studs de haut → **travelling avant rapide** qui rase le panneau « STATION FERMÉE » (0:03,1), passe tout près du **vieux siège suspendu** qui se balance (0:03,4), puis **vire** vers le quai en descendant à 6 studs (0:03,5 à 0:03,9) ; la buvette n'est plus sur le trajet [v2.2, §8] | Coup (trajet long) | 0° → 8° dans le virage → 3° | — |
| | 0:03,9 → 0:04,5 | Fin du freinage sur le quai : **7 studs face à Marcel**, à hauteur d'yeux de l'avatar (5 studs) | Fin du Coup (freinage long) | 3° → 0° | — |
| | 0:04,5 → 0:05,0 | Caméra immobile sur Marcel | Fixe | 0° | **Oui, 30 %** de 0:04,5 à 0:04,9 : Marcel tend la lettre, elle se déplie (« Suis la Lueur bleue » lisible) ; retour de temps à 0:04,9 |
| **4a Demain : Achète !** | 0:05,0 → 0:05,12 | **Coupe franche.** Au ras du sol (1 stud), 4 studs de la plaque, contre-plongée sur la botte de l'avatar (copie) ; glissement latéral de 2 studs | Coup | 10° | — |
| | 0:05,12 → 0:05,5 | Presque immobile | Dérive | 10° | **Oui, 25 %** jusqu'à 0:05,4 : la plaque s'enfonce, gerbe de poudreuse ; retour de temps à 0:05,4 (« ding ») |
| **4b Demain : Construis !** | 0:05,5 → 0:05,65 | **Coupe franche.** Au ras de la neige, 10 studs de la cabane ; **la caméra monte** de 2 à 9 studs en suivant le toit qui sort | Coup | −8° (penché de l'autre côté) | — |
| | 0:05,65 → 0:06,0 | Presque immobile | Dérive | −8° | **Oui, 30 %** jusqu'à 0:05,9 : les planches s'emboîtent, la neige retombe ; au fond, 3 skieurs passent, skis sur l'épaule ; retour de temps à 0:05,9 (« pouf ») |
| **4c Demain : Encaisse !** | 0:06,0 → 0:06,12 | **Coupe franche.** Par-dessus l'épaule de l'avatar (copie) derrière le comptoir ; avance de 3 studs vers la main du skieur | Coup | 6° | — |
| | 0:06,12 → 0:06,5 | Presque immobile | Dérive | 6° | **Oui, 25 %** jusqu'à 0:06,4 : la pièce saute et tourne en l'air (effet pièce du jeu) ; retour de temps à 0:06,4 (« cling ») |
| **5 À toi** | 0:06,5 → 0:06,6 | **Rafale** : retour au présent | — | — | — |
| | 0:06,5 → 0:06,95 | **Descente en spirale** : départ **60 studs au-dessus du vrai avatar**, vue de dessus (avatar tout petit) → arrivée de trois quarts face à l'avatar, 10 studs de lui, 6 studs de haut ; trois quarts de tour (270°) | Coup (80 % de la descente en 0,12 s, fin douce) | 12° → 0° | — |
| | 0:06,95 → 0:07,7 | **Glissement autour de l'avatar** : la caméra passe devant lui (on voit son visage : « c'est toi »), puis derrière ; arc de 160° ; arrivée exacte sur la **caméra de jeu** (`LAND_CAMERA` : derrière et au-dessus de l'avatar, regard vers la plaque) | Glisse | 0° | — |
| | 0:07,7 → 0:08,0 | Caméra de jeu, immobile ; à 0:08,0 le joueur a la main **sans aucun saut d'image** | Fixe | 0° | — |

Rythme vérifié [Style, règle 1] : chaque plan part vite et finit lent, et le plan suivant repart vite (1 finit sur le choc du rideau, 2 sur le flash et la poussée, 3 repart en travelling rapide). Jamais deux moments lents de suite.

### 1.3 Planche plan par plan : ce qu'on voit, son, texte

**Une seule ligne de texte à l'écran par plan.** Le logo du titre est une image unique (titre et sous-titre dessinés ensemble) : il compte comme la ligne du plan 5.

| Plan | Ce qu'on voit | Son, musique | Texte à l'écran (FR / EN) et son animation |
|---|---|---|---|
| **1 Hier** (temps 1 à 3) | **Il y a trente ans.** Nuit, tempête de neige, image désaturée et froide. Steve, **de dos**, écharpe rouge (seule couleur vive de l'image), tire le rideau métallique du guichet de la gare historique. Le rideau tombe au ralenti, puis claque. Steve baisse la tête. | Vent de tempête, une cloche lointaine ; le son du vent se creuse pendant le ralenti ; **CLANG** du rideau sur le temps 3 | FR : « Il y a trente ans, Steve a fermé sa station. » · EN : "Thirty years ago, Steve closed his resort." · **Mots 12** de 0:00,1 à 0:00,8 ; reste affichée pendant le plan 2 ; sortie en 2 images au flash bleu (0:02,5) |
| **2 La Lueur** (temps 4 à 6) | Le massif de nuit, vu d'en bas. Les deux derniers lampadaires de l'ancienne piste s'éteignent (0:02,0 et 0:02,25). Noir. **Flash bleu : la Lueur bleue s'allume au sommet** et respire une fois, lentement. Une rafale de neige blanche monte et remplit l'écran. | « Clac », « clac », puis **une note cristalline** (le motif de la Lueur, réutilisé dans tout le jeu) ; souffle de la rafale | (ligne du plan 1, jusqu'au flash) |
| **3 Aujourd'hui** (temps 7 à 10) | **Aujourd'hui.** Couleurs normales, brume qui se lève. Panneau « STATION FERMÉE », vieux siège du télésiège de Steve qui se balance à son câble. Sur le quai, **Marcel** (lanterne, moustache blanche, gros carnet ficelé d'un cordon rouge sous le bras) **tend la lettre ouverte** : on lit l'écriture de Steve, « Suis la Lueur bleue » (dans l'image, pas en sous-titre). | Le thème démarre (cloches, pizzicati) ; grincement du siège ; souffle du passage de la caméra ; « Ho là ! » de Marcel (exclamation sonore, facultative) | FR : « Aujourd'hui, elle est à toi. » · EN : "Today, it's yours." · **Mots 12** à 0:03,5 (posée à 0:03,9, pendant le travelling) ; sortie en 2 images à 0:04,85 |
| **4a** (temps 11) | Couleurs chaudes et vives (« ce que ta station va devenir »), aux vraies places du gabarit de la vallée. La botte de l'avatar se pose sur une plaque de Steve ; la plaque s'enfonce au ralenti. | Pouf de poudreuse, « ding » au retour de temps | FR : « Achète ! » · EN : "Buy!" · **Rebond 12** à 0:05,05, centré, tiers haut ; disparaît avec la coupe |
| **4b** (temps 12) | La **cabane de location sort de la neige** pièce par pièce, au ralenti ; au fond, des skieurs arrivent, skis sur l'épaule. | Bois qui s'emboîte, « pouf » ; rires lointains | FR : « Construis ! » · EN : "Build!" · **Rebond 12** à 0:05,55 ; disparaît avec la coupe |
| **4c** (temps 13) | Au guichet, **un skieur tend une pièce** à l'avatar : elle saute et tourne au ralenti. On réutilise l'effet pièce du jeu **sans son chiffre** (le vrai chiffre s'affichera au 1er vrai client). | **« Cling » de caisse** au retour de temps ; la musique est à son sommet | FR : « Encaisse ! » · EN : "Cash in!" · **Rebond 12** à 0:06,05 ; disparaît avec la coupe |
| **5 À toi** (temps 14 à 16) | La vallée redevient **le vrai état d'aujourd'hui** (ruines, aucun skieur). La caméra tombe en spirale sur l'avatar, passe devant son visage, se pose derrière lui. Devant lui, **la 1re plaque de Steve**, là où le serveur la pose (≈ 36 m de l'avatar dans la version codée, §8) : sa lanterne **s'allume** (0:07,0) ; les **empreintes bleues** se tracent des pieds de l'avatar à la plaque **en stop motion** (de 0:07,0 à 0:07,5, toujours jusqu'à la plaque, quelle que soit la distance) ; le chevron bleu monte au-dessus de la plaque (0:07,5). Marcel n'est pas dans ce plan (§8). | Souffle de la spirale ; « fwoump » de la lanterne + petit carillon ; la musique se pose sur une note tenue qui se fond dans l'ambiance du jeu (vent léger) | **Logo** (image unique) : « Mountain Empire Tycoon » + « L'héritage de la montagne » · EN : "Mountain Empire Tycoon" + "The Mountain's Legacy" · **Rebond 12** à 0:06,55, tiers haut, reste 1 s, sortie en 2 images à 0:07,55. Puis, **dans le monde** (pas à l'écran) : le texte de la plaque « Rouvrir la piste de Steve · 71,60 € » s'allume en Rebond 12 à 0:07,6, à la taille de la plaque en jeu |

**Fin (0:08)** : le joueur a la main. Au même instant, sans aucune pression demandée :
- la **cagnotte de Steve** (cadeau du jour 1, 20 € **[Étude]**) : les pièces volent de l'enveloppe vers le solde, bannière « Cagnotte de Steve +20 € » (2 s) ;
- la **lettre complète** (`CHAPITRE_01_HERITAGE.md` §4.1) va au journal, pastille « nouveau » ;
- Marcel dit sa 1re réplique (§5, M1) : en bulle au-dessus de lui quand il existera dans le monde ; d'ici là, sur la ligne unique en bas de l'écran, précédée de son nom (§8).

**Changement par rapport à la v2.0** [Ajout] : le logo passe du plan 4 au plan 5 (le plan 4 porte maintenant les trois mots « Achète ! », « Construis ! », « Encaisse ! », et la règle est d'une ligne par plan) ; l'éclair « des skieurs arrivent » est fondu dans le fond du plan 4b ; le « +6,50 € » de la pièce n'est plus affiché dans la cinématique.

### 1.4 Ce que raconte chaque plan (pour le créateur)
1. **Hier** : Steve ferme sa station (le mystère : pourquoi ?).
2. **Le mystère** : la Lueur bleue s'allume au sommet.
3. **Aujourd'hui** : la station est en ruine, Marcel te donne la lettre : elle est à toi.
4. **Demain** : ce que tu vas faire, en vrai : acheter, construire, encaisser.
5. **À toi** : la caméra se pose sur toi ; la 1re plaque t'attend, les empreintes bleues te montrent le chemin.

### 1.5 Règles de jeu de la cinématique
- **Passable à tout moment** : Croix ou Rond (manette PS5), Espace, Entrée, Échap ou clic (PC), bouton « Passer » (mobile). Indice discret « ◯ Passer » en bas à droite dès le début. Délai anti-appui resté enfoncé : `SkipGrace` actuel (0,6 s). Passer = fondu de 0,35 s vers **la même image finale** (plan 5) ; cagnotte, lettre et réplique de Marcel arrivent pareil.
- **Réglage « Cinématiques »** : *complètes* et *courtes* jouent la même version de 8 s (DEC-043 : une seule version) ; *désactivées* : fondu depuis le noir sur l'avatar devant la plaque, lanterne allumée, empreintes tracées ; bannière non bloquante 3 s « Une lettre de Steve : “Suis la Lueur bleue.” » ; cagnotte et journal comme ci-dessus.
- **Réduire les mouvements** (les coupes franches et les ralentis restent : ce ne sont pas des mouvements de caméra) :

| Plan | Version normale | Avec « Réduire les mouvements » |
|---|---|---|
| 1 | Coup, roulis 6°, secousse | Plan fixe à l'arrivée du Coup, cadre droit, pas de secousse |
| 2 | Orbite, flash bleu, poussée d'angle | Plan fixe ; le flash devient un **fondu bleu** de 0,3 s (opacité 40 %) ; pas de poussée |
| 3 | Travelling rapide avec virage | Plan fixe sur le quai, fondu court depuis la rafale |
| 4a à 4c | Coups, roulis ±10° | Plans fixes et droits aux positions d'arrivée |
| 5 | Spirale puis glissement | Fondu de 0,4 s directement sur la caméra de jeu ; empreintes, lanterne et logo comme d'habitude |
| Textes | Rebond 12 (taille et rotation) | Apparition en 2 images (fondu), sans rebond ni rotation |

- **Sécurité des yeux** : aucun flash blanc ; **un seul flash coloré** dans toute l'ouverture (bleu Lueur, 60 %) ; rafales au plus à 70 % ; au plus **2 coupes par seconde** (celles du plan 4, toutes les 0,5 s).
- **Vue par le seul joueur concerné** (D12) ; la station (vide à ce moment) n'est pas arrêtée.
- **Contraintes de rendu** (`Config/Cinematics`) : caméra au plus 280 studs au-dessus du sol, cibles à moins de ~650 studs ; le plan 2 regarde le sommet depuis le haut de la vallée. La Lueur doit rester visible en qualité basse (demande déjà faite au Lead, bible §10.4).
- **Prologue complet** (« La nuit de la fermeture », cinématique d'histoire n° 1 de l'audit, scénario 69 s du chapitre 1 §6.1) : **plus joué au lancement**. Proposé : il apparaît dans le journal (« Voir : la nuit de la fermeture », pastille « nouveau ») **au moment du carnet de Steve** (§2), jamais imposé (DEC-043 : « consultable plus tard »). À recouper en ≈ 30 à 40 s (minimum de l'audit : 30 s) quand il sera produit, dans le même style.

### 1.6 Ce que la cinématique demande à la production
**Lead Luau** (tâche B4 ; besoins du rapport de style §4) :
- **Coupes franches** entre clés (aujourd'hui l'outil n'enchaîne que des courbes ou des fondus), calées sur une grille de temps (0,25 s).
- **Courbes de vitesse réglables par plan** : Coup, Glisse, Dérive, Fixe (§1.1), avec la part du trajet et la durée en paramètres.
- **Ralenti des accessoires locaux** : vitesse des animations et des effets (personnages copiés, rideau, plaque, planches, pièce, neige) réglable de 25 % à 100 %, avec un **retour de temps** de 0,1 s. Les vrais clients et Léa (simulés par le serveur) ne sont jamais ralentis.
- **Orbite et spirale autour d'une cible** (rayon, hauteur, angle parcouru, sens) ; **roulis** de la caméra ; **angle de vue** animable (poussée du plan 2) ; petite **secousse** (plan 1).
- **Accessoires locaux** créés et retirés dans la même image : version « nuit d'il y a trente ans » (rideau levé puis baissé, lampadaires allumés, Steve de dos) et version « demain » aux places fixes du gabarit (plaque, cabane de location niveau 1, 3 à 6 skieurs, comptoir du guichet, un skieur client) ; **une copie locale de l'avatar** pour 4a et 4c (ne jamais déplacer le vrai personnage : les autres joueurs le verraient).
- **Réutiliser les vrais effets du jeu** (enfoncement de la plaque, construction, pièce du guichet sans chiffre, lanterne, empreintes tracées une par image à 12 i/s).
- **Fin exacte sur `LAND_CAMERA`** sans saut ; l'identifiant « déjà vu » reste `Arrival`.
- Option « Réduire les mouvements » appliquée selon le tableau du §1.5 ; passable à tout moment.

**UI/UX** :
- Textes et pictogrammes animés **à 12 images par seconde** (Rebond 12, Mots 12) ; logo en image unique ; flash bleu et rafales en calques plein écran à **opacité limitée (≤ 70 %)** ; bandes noires animées ; indice « Passer » ; bannière de la cagnotte ; texte de la plaque en Rebond 12.

**Art** : Steve de dos (silhouette, bonnet, écharpe rouge), Marcel (lanterne, carnet ficelé d'un cordon rouge), lettre de Steve (texture papier), lampadaires anciens, rideau métallique, calque de rafale de neige, et les modèles déjà prévus (skieurs, cabane de location niveau 1 refaite d'après la planche 31, plaque de Steve). En attendant ces modèles, la version codée utilise des **mannequins simples** (§8).

---

## 2. Cinématique de palier « Le carnet de Steve » (8 s) [DEC-043, DEC-098, Style ; Ajout pour le contenu]

**Quand** : le joueur marche sur la plaque gratuite **« Le carnet de plans de Steve »** (dernière plaque de la voie Chantier, n° 33, `Notebook`, ≈ 12 min 40 ; ARBRE §3.3), posée sur le quai de la vieille gare, à côté de Marcel. (Version codée : Marcel, en mannequin, apparaît à côté de l'avatar au début de K1, §8.)
**Ce qu'elle débloque** [DEC-098, `MODELES_STATION.md` §1 et §2] : le **choix du plan de la station**. L'onglet **Modèles** du menu Construire s'ouvre avec **3 plans de Steve** disponibles (n° 1, où la station est déjà, n° 2 et n° 3) et 7 verrouillés ; avec lui, l'onglet **Décor** (emplacements de décor du plan). Changer de plan est **gratuit, à tout moment**, et rien ne se perd. Les points fixes ne bougent jamais (vestiges de Steve, guichet, buvette, vieille gare, téléski et télésiège de Steve, Grand-Rue : `MODELES_STATION.md` §2.3).
**Ce qu'elle ouvre dans l'histoire** [DEC-052] : la fin de cette cinématique (≈ 12:41) **ouvre le chapitre 2** (§4.1). Avec le carnet arrivent aussi le menu de construction et le panneau des sous-améliorations (ARBRE §3.3). L'**arbre de compétences n'en fait plus partie** : il s'ouvre au niveau 3, vers 4 min (DEC-046).
**Le carnet** : un **grand cahier à dessin** ficelé d'un cordon rouge, que Marcel porte sous le bras depuis l'ouverture (plan 3). C'est un objet **distinct du journal de Steve** (petit livre aux pages arrachées, dans l'enveloppe) : le carnet contient des plans de station, pas de secrets. **Raison dans l'histoire** [Ajout, v2.3] : Steve avait dessiné **sa station de dix façons** ; il n'a jamais choisi. Les trois premières pages sont prêtes ; sur les sept autres, il a écrit « Plus tard », et Marcel ne les ouvre que le jour venu (détail : `CARNET_PLANS_EMILE.md` §1). Le joueur choisit à la place de Steve, et peut changer d'avis quand il veut.
**La station continue de tourner** : Léa sert au guichet (embauchée vers 5 min) ; la patience des skieurs est alors de **60 s** (DEC-046 : sans limite avant la 1re embauche, puis 60 s), loin des 8 s de la cinématique. Les vrais skieurs et Léa ne sont jamais ralentis.

### 2.1 Caméra et montage

| Plan | Temps | Caméra : départ → arrivée | Courbe | Roulis | Ralenti |
|---|---|---|---|---|---|
| **K1 Le cordon** | 0:00 → 0:00,35 | Départ **de la caméra de jeu** (derrière l'avatar) → plan moyen sur Marcel, 8 studs de lui, 4 studs de haut | Coup | 0° → 6° | — |
| | 0:00,35 → 0:01,0 | Avance de 1 stud | Dérive | 6° | **Oui, 30 %** de 0:00,4 à 0:00,9 : le cordon rouge glisse et tombe ; retour de temps à 0:00,9 |
| | 0:01,0 → 0:01,5 | Marcel ouvre le carnet vers la caméra ; le cadre se redresse | Glisse | 6° → 0° | — |
| **K2 Les pages** | 0:01,5 → 0:02,5 | **Coupe franche** sur le temps. Vue de dessus sur le carnet ouvert, caméra immobile | Fixe | 0° | — |
| | 0:02,5 → 0:04,0 | Arrêt sur la double page des **trois plans** ; poussée très lente (l'image se resserre de 5 %) | Dérive | 0° | — |
| **K3 Les trois plans** | 0:04,0 | **Flash bleu** (bleu glacier, 60 %) sur la coupe : le petit plan n° 1 de la page devient la vraie vallée vue d'en haut | — | — | — |
| | 0:04,0 → 0:04,45 | De 10 studs derrière l'avatar → **200 studs de haut et 200 studs en retrait** du centre du front de neige, plongée à 45° (inchangé, §8 E1) | Coup (vers le haut) | 8° → 2° | — |
| | 0:04,45 → 0:06,5 | **Orbite lente** de 12° autour du centre du front de neige | Dérive | 2° → 0° | — (la vraie station tourne à vitesse normale) |
| **K4 Le titre** | 0:06,5 → 0:07,6 | De 200 studs → **retour exact sur la caméra de jeu** derrière l'avatar | Glisse | 0° | — |
| | 0:07,6 → 0:08,0 | Caméra de jeu, immobile ; le joueur a la main sans saut | Fixe | 0° | — |

La caméra ne change pas par rapport à la v2.2 : seul ce qu'on voit en K2 et K3 change. Total : **8,0 s** (DEC-043).

### 2.2 Ce qu'on voit, son, texte

| Plan | Ce qu'on voit | Son | Texte à l'écran (FR / EN) |
|---|---|---|---|
| **K1** | Marcel dénoue le cordon rouge (au ralenti) et tend le carnet vers la caméra. | « Ho là ! », cordon qui glisse | — |
| **K2** | Les pages tournent **en stop motion** (une page toutes les 2 images à 12 i/s, 6 pages en 1 s) : croquis au crayon, sans texte, d'une piste, d'un **télésiège en trois morceaux**, d'une terrasse, d'un chalet, d'un téléski et d'un restaurant (les **idées** de Steve, §8.2, inchangé). Arrêt sur une **double page** : **trois petits plans de la vallée vus de dessus**, côte à côte, numérotés **1, 2, 3** au crayon ; dans chacun, les mêmes petits bâtiments (cabane de location, garage, trois petits commerces, luge) sont dessinés à des places différentes, avec des flèches. Sur les temps (0:02,5, 0:03,0, 0:03,5), chaque plan est **entouré en bleu glacier**, un par un, chaque trait **tracé en 4 images**, comme au crayon. | Pages qui défilent, crayon qui gratte, 3 notes qui montent (une par plan) | Écrit de la main de Steve, **sur la page** (texte du monde, traduit) : « Trois plans pour ma station. Lequel sera le tien ? » / "Three plans for my resort. Which one will be yours?" · **Mots 12** à 0:02,6 |
| **K3** | Dans la vraie vallée, les bâtiments du plan apparaissent **en fantômes** (silhouette translucide bleu glacier, contour épais tracé au sol en 4 images) sur leurs places. **Plan 1 à 0:04,5** : les fantômes se posent sur la station telle qu'elle est (la location et le garage déjà construits s'entourent de bleu ; les places des petits commerces et de la luge s'allument). **Plan 2 à 0:05,0** puis **plan 3 à 0:05,5** : sur le temps, chaque fantôme **glisse** de sa place à sa place du plan suivant, **en stop motion** (3 images, 0,25 s), avec un petit chiffre « 2 » puis « 3 » au crayon, dans le coin haut gauche (Rebond 12, ce n'est pas une ligne de texte). Un fantôme qui garde sa place dans le plan suivant fait un petit rebond sur place. **À 0:06,0**, les fantômes reviennent en 3 images sur le plan 1 (là où la station est vraiment) et pulsent une fois ensemble. Les vrais bâtiments ne bougent jamais. En bas, Léa sert, les skieurs glissent : la station vit. | Souffle montant, chœur léger, un « fwip » de crayon par glissement et un « ting » cristallin par plan | — |
| **K4** | Retour derrière l'avatar ; les fantômes s'effacent en 2 images au début du Glisse. L'icône « [Triangle] Construire » apparaît en bas à droite avec sa pastille (Rebond 12 à 0:07,5). | Courte fanfare, vibration de palier | FR : « Choisis ton plan ! » · EN : "Choose your plan!" · **Mots 12** à 0:06,6, tiers haut ; sortie en 2 images à 0:07,85 |

**Règle de K3 [DEC-098, remplace la règle DEC-051 de la v2.2]** :
1. K3 montre **les 3 plans disponibles au carnet** (n° 1, 2, 3 de `MODELES_STATION.md` §2.1), **jamais** un plan verrouillé (n° 4 à 10), même en silhouette.
2. Les fantômes ne montrent que **ce qui est déjà construit ou achetable juste après le carnet** : cabane de location, garage, les 3 petits commerces (photo, casiers, vin chaud) et la piste de luge, à leurs places de chaque plan (§2.2 du document des modèles). **Jamais** l'école, l'hôtel, le bar d'altitude, la cabane dans les arbres, le village et ses grands bâtiments, les quartiers, les chalets, une 2e remontée, un « café neuf » : ils sont dans les plans, mais pas encore achetables.
3. **Aucun fantôme sur un point fixe** (vestiges de Steve, guichet, buvette, vieille gare, téléski et télésiège de Steve, Grand-Rue, `MODELES_STATION.md` §2.3) : ils ne bougent dans aucun plan.
4. **Pas de tracé de piste ni d'emplacement de décor** dans K3 : à 200 studs, ils seraient illisibles en 2,5 s ; les tracés et le décor se voient dans l'**Aperçu** du menu Modèles.
5. Les fantômes de K3 ont **le même aspect que ceux de l'Aperçu** du menu (même rendu) : ce que le joueur voit dans la cinématique est ce qu'il retrouvera dans le menu.
6. Si le catalogue des plans change, K3 suit `Config/StationModels` (fournisseur du Lead), jamais l'inverse. Si un plan a plus ou moins de bâtiments achetables au carnet, K3 montre ceux de la règle 2, rien d'autre.

### 2.3 Réglages, suite et secrets
- **Courte** (réglage, 3,5 s) : K3 raccourci à 2 s (montée 0,4 s, plan 1 à 0,5 s, plans 2 et 3 à 0,5 s chacun, retour au plan 1 en 0,1 s) puis K4 (1,5 s). C'est K3 qu'on garde, car il montre la nouveauté.
- **Désactivée** : pas de prise de caméra ; bannière « Le carnet de Steve : choisis ton plan ! » / "Steve's notebook: choose your plan!" + pastille sur l'icône Construire et sur l'onglet Modèles.
- **Réduire les mouvements** : K1 et K3 en plans fixes et droits (aux positions d'arrivée), K4 en fondu de 0,4 s sur la caméra de jeu ; pages, entourages et fantômes apparaissent en fondu, **sans glissement** (chaque plan remplace le précédent en fondu de 0,15 s), sans rebond ; le flash devient un fondu bleu de 0,3 s (40 %).
- **Sécurité des yeux** : un seul flash coloré (bleu glacier, 60 %), aucun flash blanc ; au plus 2 changements par seconde en K3 (un par temps).
- **Après la cinématique** [v2.3] : **rien ne reste au sol** (le choix se fait dans le menu, pas dans le monde). Pastille « nouveau » sur l'icône Construire et sur l'onglet **Modèles** jusqu'à sa 1re ouverture. Le menu s'ouvre sur Modèles la 1re fois, la carte du plan où l'on est (n° 1) mise en avant.
- **Après** (boîte de dialogue au prochain moment calme, 2 lignes, passable) :
  > **Marcel** : Steve n'arrivait jamais à choisir. Alors il a dessiné sa station de plusieurs façons.
  > Choisis ton plan, {joueur}. Et change quand tu veux : rien ne se perd !

  EN : "Steve could never make up his mind. So he drew his resort in several ways." / "Choose your plan, {player}. Change whenever you like: nothing gets lost!"
- Dans le journal : la pastille « Voir : la nuit de la fermeture » apparaît (§1.5).
- **Chapitre 2** [DEC-052] : à la fin de la cinématique (jouée, passée, courte ou désactivée, dans les quatre cas), le chapitre 2 « Les premiers clients » s'ouvre dans le journal (pastille « nouveau », aucune pression demandée, aucune cinématique de plus). Détail au §4.1.
- **Plans suivants** : chaque plan débloqué ensuite (n° 4 à 10) a sa page et une réplique de Marcel, **sans cinématique** (rythme constant, DEC-043) : `CARNET_PLANS_EMILE.md` §2.
- **Secrets** : le carnet ne montre ni le sommet, ni la carte, ni le flocon, ni rien du chapitre 8 et plus. La page du télésiège en trois morceaux n'est qu'une image de 0,17 s (plan de Steve, pas une promesse de date). Les trois petits plans de la double page ne montrent que le front de neige (pas le village, pas la montagne au-dessus des remontées).

### 2.4 Ce que la v2.3 demande aux autres agents (via le Studio Director)
- **Lead** : plan `Notebook` : K2 et K3 réécrits (§2.2) ; fantômes des 6 bâtiments de la règle 2, **lus dans `Config/StationModels`** pour les plans 1 à 3, avec un glissement en stop motion (3 images) d'une place à l'autre et le rebond sur place ; même rendu que l'Aperçu du menu (un seul module de fantômes pour les deux) ; contours au sol après la cinématique **supprimés** ; version courte et « Réduire les mouvements » selon §2.3. Les emplacements `Shop_*`, `Sled_*`, `Rental_B/C` de la v2.2 ne sont plus allumés.
- **UI/UX** : `Cinematic.Notebook.Page` = « Trois plans pour ma station. Lequel sera le tien ? » ; `Cinematic.Notebook.Title` = « Choisis ton plan ! » ; `Cinematic.Notebook.Banner` = « Le carnet de Steve : choisis ton plan ! » ; `Story.Ch01.Notebook.Marcel` = les 2 lignes du §2.3 ; chiffres « 2 » et « 3 » au crayon (Rebond 12) ; pastille sur l'onglet Modèles ; 1re ouverture du menu sur Modèles. Les textes anglais sont à côté de chaque réplique.
- **Art** : double page du carnet avec **3 petits plans du front de neige** vus de dessus (au crayon, numérotés 1, 2, 3, mêmes 6 bâtiments à des places différentes, flèches, sans autre mot) ; elle remplace la double page « plan de la vallée » aux petits cercles. Les 10 vignettes « plan de Steve » du menu (`MODELES_STATION.md` §8) reprennent ce style de page (`CARNET_PLANS_EMILE.md` §2).

---

## 3. Léa, la caissière [Étude : rôle et prénom de travail ; Ajout : personnage]

### 3.1 Qui elle est
- **Une jeune femme du village** d'en bas (une vingtaine d'années), skieuse, rieuse, rapide ; un crayon toujours coincé dans son bonnet pour noter les forfaits.
- **Son lien avec l'histoire** : sa grand-mère, **Mamie Jo**, tenait le guichet des forfaits au temps de Steve. Léa a grandi avec ses histoires de la station et a toujours rêvé de « rouvrir le guichet de Mamie ». Marcel la connaît depuis qu'elle est toute petite (un peu le grand-oncle bourru).
- **Ce qu'elle ne sait pas** : rien des secrets (Lueur, fermeture, grotte). Elle **n'est pas un suspect** et ne porte aucun indice : elle est la joie et la vie du guichet. Mamie Jo n'apparaît pas (évoquée seulement).
- **Lien avec le village (DEC-043)**, naturel et facultatif : quand le village se débloquera (≈ 20 à 30 min), Léa peut être celle qui l'annonce (« Au village, tout le monde veut venir ! ») et, plus tard, donner des missions secondaires d'**habituée** (audit : « missions confiées par les habitués »). Mamie Jo pourrait devenir une habituée du village, témoin des rumeurs du chapitre 2. Rien de cela n'est fixé ici.
- **Arrivée en jeu** : pas de cinématique (rythme constant). Quand le joueur achète la plaque « Embaucher Léa » (≈ 5:09), Léa arrive en courant par le chemin du village pendant l'animation de la plaque (2 à 3 s) et passe derrière le comptoir.
- **Exclamations sonores** (texte seulement tant qu'aucun son n'est choisi) : « Et hop ! », « Suivant ! ».
- **Prénom** : **Léa**, choisi par le créateur (DEC-046 ; « Lucie » et « Zoé » abandonnés). Pour ne pas la confondre avec **Lina** (alliée du chapitre 7) : Léa n'apparaît jamais dans la même scène que Lina sans que l'une soit présentée par l'autre, et leurs silhouettes restent très différentes (Léa : tenue de guichet, crayon dans le bonnet) [Ajout].

### 3.2 Répliques (2 lignes au plus, passables)
| Moment | Réplique |
|---|---|
| Embauche (plaque achetée) | **Léa** : Bonjour, {joueur} ! Moi, c'est Léa, du village. / Ma grand-mère vendait les forfaits ici, du temps de Steve ! |
| Premier client qu'elle sert | **Léa** : Un forfait, et bonne glisse ! / File construire, {joueur} : le guichet, je m'en occupe. |
| Caisse enregistreuse | **Léa** : Une vraie caisse ! Fini de compter les pièces sur mes doigts. |
| 2e guichet et 2e caissier | **Léa** : Un collègue ! À deux, la file va fondre comme neige au soleil. |
| Terminal de paiement | **Léa** : Bip, et c'est payé ! Les skieurs adorent. |

Bonus facultatif (si le joueur sert à côté d'elle, une fois par session) : « Toi aussi au comptoir ? On fait la course ! »
Réplique de Marcel à l'embauche (bulle, facultative) : « Léa ! Ta grand-mère serait fière. Hum. »
Règle : une réplique de Léa est une **bulle au-dessus d'elle** (comme Marcel au §5), sauf l'embauche, qui est une boîte de dialogue au prochain moment calme. Jamais plus d'une bulle par minute.

---

## 4. Ce qui change dans le chapitre 1 (propositions)

> **2026-12-09** : ces changements sont intégrés dans `CHAPITRE_01_HERITAGE.md` **v2.0** (avec DEC-098). Pour le chapitre 1, c'est ce document-là qui fait foi désormais ; ce §4 reste pour l'historique des choix.

### 4.1 Nouveau découpage des missions
| Mission | Temps (étude, parcours conseillé) | Étapes (boutons de l'étude §4.3) | Fin, et trouvaille de Steve |
|---|---|---|---|
| **1.1 « Rouvrir la station de Steve »** (≈ 5 min) | 0:00 → ≈ 5:09 | Rouvrir la piste de Steve ; remettre le téléski en route (station ouverte, 0:14) ; cabane de location ; **servir ton 1er client** (≈ 0:50) ; embaucher Léa | Embauche de Léa. Enveloppe : « Léa l'a trouvée dans le vieux tiroir du guichet. » |
| **1.2 « Une étoile au-dessus de la vallée »** (≈ 7 min 30) | ≈ 5:09 → 12:41 | Crêpes et comptoir de la vieille buvette ; mât et drapeau de Steve ; 30 skieurs servis ; poêle ; garage et dameuse ; façade de la gare ; 60 skieurs servis ; **le carnet de Steve** | Carnet de Steve (§2). Enveloppe : « Elle était glissée entre deux pages du carnet. » |
| **1.3 « La première Lueur »** (≈ 2 min, épilogue du chapitre 1) | ≈ 13:45 à 15 min (au moins 60 s après le carnet, §4.2 point 11) | Cinématique « La première Lueur », réplique de Marcel, carte, question. **Aucune action de jeu demandée** | Enveloppe sur le quai (inchangé, indice loyal) |
| **1.S « Les vieux panneaux de Steve »** (facultative) | dès ≈ 10 min | Restaurer 3 vieux panneaux (§4.2, point 6) | Enveloppe sous le 3e panneau |
| **Chapitre 2 « Les premiers clients »** [DEC-052] | s'ouvre à **≈ 12:41** (fin de la cinématique du carnet) | Palier d'ouverture de l'audit (« Première piste ») déjà atteint ; le carnet sert de moment d'ouverture. Contenu : rumeurs de la bête des neiges, empreintes géantes, **sections 1 (≈ 13:44) et 2 du télésiège de Steve** (DEC-049, réparations « techniques », aucun siège ne repart) | Missions du chapitre 2 à écrire (après le test des proches, porte G2) |

**Découpage [DEC-052]** : le chapitre 1 couvre le Réveil (0:00 → ≈ 12:41) et se **referme** avec la mission 1.3, la cinématique « La première Lueur » (audit : « fin du chapitre 1 »). Le chapitre 2 s'ouvre **dès la fin du carnet** : les deux se chevauchent donc ≈ 1 à 2 min, le temps que la nuit tombe. Règles [Ajout] :
- Pendant ce chevauchement, le journal affiche le **chapitre 2 comme chapitre en cours** ; la mission 1.3 reste listée sous le chapitre 1 avec la mention « Ce soir… » (rien à faire, elle arrive toute seule).
- La carte de fin de « La première Lueur » garde « Fin du chapitre 1 — L'héritage », mais la phrase « La suite de l'histoire arrive bientôt » devient : « Le chapitre 2 a déjà commencé : Les premiers clients. » / "Chapter 2 has already begun: The First Guests."
- La section 1 du télésiège (≈ 13:44) est un **achat du chapitre 2** ; la Première Lueur attend un moment calme (jamais pendant le menu de construction), donc les deux ne se gênent pas. Section 3 : ouvre le chapitre 3 avec sa cinématique « Le réveil du vieux télésiège » (DEC-049).

Le chapitre 1 dure donc **≈ 12 min 40 de Réveil + l'épilogue 1.3**, soit ≈ 14 à 15 min (DEC-031 : 13 à 15 min). Chaque mission reste réussie par l'état du jeu lu par le serveur (boutons achetés, skieurs servis), jamais par le client.

### 4.2 Liste des changements
1. **Primes** : les étapes ne reprennent plus les objectifs 1 à 6 (5, 10, 15, 30, 40, 40 €) mais **les primes aux paliers de skieurs servis** de l'étude (30 → 40 €, 60 → 40 €, 100 → 90 €…). **Aucune prime nouvelle** ; les trouvailles restent plafonnées à 5 € avant 25 min (DEC-032). La cagnotte de Steve (20 €) est le cadeau du jour 1 de l'étude, habillé par l'histoire ; elle n'est pas une prime de mission.
2. **Le guide de pose disparaît** (§2 point 1 du chapitre) : les plaques et les empreintes guident. Pendant la phase des boutons, **une seule ligne de texte** à l'écran (étude §4.2) : le nom de la mission n'est plus affiché, seulement dans le journal.
3. **Accueil de Marcel** (étape a) : la boîte de 2 lignes devient une **bulle d'une ligne** (§5, M1), non bloquante. Aucune pression avant le 1er achat.
4. **Location** : achetée à 0:18, avant le 1er skieur ; le « skieur qui repart sans skis » n'arrive plus. Réplique de remplacement (bulle, à l'achat) : « La cabane de Steve ! Personne ne repartira sans skis. »
5. **Buvette** [DEC-051, DEC-052] : le choix « réparer ou café neuf » (DEC-031 point 4) **n'existe plus** : la buvette est **restaurée** en 3 plaques (crêpes, comptoir, poêle), c'est **le seul café** jusqu'à l'alpha et elle **ne peut pas être dégagée**. La page « Le flocon » est donnée au **comptoir réparé** (« Attends… il y a quelque chose sous le comptoir. »). Les répliques « Joli café ! » et « dans les planches de la vieille buvette » (chapitre 1 v1.1, étape e) sont retirées.
6. **Mission 1.S : restaurer au lieu de dégager.** Deux panneaux (vert, bleu) sont des plaques du parcours (5 € chacun, étude). **Le 3e (rouge, « le Rouge-Gorge ») est caché** hors du parcours : sa plaque n'apparaît que quand le joueur passe à moins de ≈ 6 m (vraie exploration). Prix du 3e à fixer par l'économie (proposition : 5 €, comme les deux autres). Les empreintes bleues ne mènent **jamais** au panneau caché. Page « Les noms des pistes » inchangée.
7. **Mât et drapeau de Steve** (≈ 6:40, l'étude demande « une ligne d'émotion ») : **Marcel** : « Le drapeau de Steve flotte de nouveau… Hum. Un flocon dans l'œil. »
8. **Garage et dameuse de Steve** (≈ 11 min) : **Marcel** : « La vieille dameuse de Steve ronronne encore ! Elle va lisser ta piste. » (Aucune mention de Lina ni de la carte : secret du chapitre 7.)
9. **File au téléski** : la réplique de l'étape g (« Regarde cette file… ») reste, à la 1re bulle « Trop d'attente » ; la page « La file » est donnée au palier « Téléski 4 : perches doubles ».
10. **1re étoile** : la réplique « Une étoile ! La première depuis trente ans. » reste, au moment où l'étoile arrive (étape libre, plus une étape obligatoire). Quand arrive-t-elle avec la nouvelle courbe ? À demander à l'économie.
11. **La première Lueur, replacée** : plus après « Améliore le téléski », mais **après le carnet** : au 1er moment calme qui suit la 1re fermeture du nouveau menu de construction, **au moins 60 s après le carnet** ; repli : 3 min après le carnet. Deux cinématiques ne se suivent jamais à moins de 60 s. Elle tombe donc **après l'ouverture du chapitre 2** (DEC-052) : c'est l'épilogue du chapitre 1 (§4.1, règles du chevauchement). La réplique de Marcel « Ce soir, regarde un peu la montagne… » passe juste après le carnet (2e boîte, ou bulle). La cinématique (41 s aujourd'hui) devrait être **resserrée** dans le même esprit que l'ouverture (≈ 30 s, minimum de l'audit pour une cinématique d'histoire) ; je peux en écrire la planche.
12. **« La station rouvre »** (palier de 8 s à 0:14) : jouée 6 s après l'ouverture, elle casserait le rythme constant (DEC-043). Proposition : **plus de prise de caméra** ; moment dans le monde : le panneau se retourne en « STATION OUVERTE », la cloche sonne, bannière « La station rouvre ! » 2 s (question 3, car D12 liste « première piste » et « première remontée » comme paliers).
13. **Empreintes bleues de la Lueur (guidage)** : aucun personnage ne les explique (le jeu ne ment pas) ; aide du journal : « Les empreintes bleues te montrent le chemin. » Marcel dit « Suis les empreintes bleues ! », qui fait écho à la lettre « Suis la Lueur bleue » : **indice loyal** (c'est bien Marcel qui guide l'héritier, secret du chapitre 8), jamais dit. Après le carnet, elles ne reviennent que pour les missions de l'histoire (réglage « début seulement » de l'UI). Pour ne pas les confondre avec les **empreintes géantes** du chapitre 2 : les nôtres sont petites, lumineuses, et s'effacent ; les géantes ne brillent jamais. Noms de clés neutres (`Guide.Footprints`), jamais « Marcel ».
14. **Prologue de 69 s** : retiré du lancement, rangé au journal à partir du carnet (§1.5).
15. **Télésiège de Steve** (**tranché** : DEC-049, DEC-051, DEC-052) : son vestige est **à x ≈ −125**, dans le 2e couloir de remontée (DEC-051), sur sa ligne unique `EmileChair` jusqu'à l'alpha. Le **chapitre 2 s'ouvre à la fin du carnet (≈ 12:41)** ; les **sections 1 (≈ 13:44) et 2** sont des réparations « techniques » du chapitre 2, sans siège qui repart ; la **section 3** ouvre le chapitre 3 avec la cinématique « Le réveil du vieux télésiège » (premier siège qui repart, photo, 2e morceau de carte). Prix des sections : étude §4.4 (200 / 400 / 600 €), inchangés.
16. **Anciennes sauvegardes** (étude, question 6 ; DEC-047, DEC-048) : passées au **choix des emplacements** (objets déjà posés rattachés à l'emplacement le plus proche) avec Léa déjà là ; missions cochées en silence, aucune trouvaille ni prime rétroactive (DEC-030) ; la réplique d'embauche de Léa n'est pas jouée ; l'ouverture n'est pas imposée. **[v2.3, DEC-098]** Avec les modèles de station, la migration choisit le plan le plus proche (`MODELES_STATION.md` §7) : aucune page du carnet ni réplique de Marcel n'est jouée pour les plans déjà débloqués à la migration (ils sont marqués « annoncés »).
17. **Le carnet de Steve (DEC-046, DEC-048)** : il débloque le **choix des emplacements** (et non plus la construction libre) ; il n'ouvre plus l'arbre de compétences (ouvert au niveau 3, ≈ 4 min) ; c'est la plaque n° 33 de la voie Chantier (≈ 12 min 40). Nouvelle réplique de Marcel (§2.3). **[v2.3, DEC-098]** Le carnet débloque désormais le **choix du plan de la station** (3 plans de Steve, les 7 autres plus tard) : le texte d'histoire du chapitre doit dire que Steve avait dessiné **sa station de plusieurs façons** et n'a jamais choisi, jamais qu'on construit « où on veut ». Pas de « café neuf » (DEC-051) : la buvette restaurée reste le seul café (point 5). La fin du carnet ouvre le chapitre 2 (DEC-052, §4.1).
18. **Patience des skieurs** : toute mention de « 45 s » disparaît ; règle de DEC-046 : sans limite au guichet tant qu'aucun employé n'est embauché, puis 60 s. Les répliques M7 et M8 (§5) restent valables : elles parlent d'attente, pas d'une durée. **M9 est retirée** : avant Léa, un client ne repart plus sans payer, et après Léa les bulles du guichet sont coupées.

---

## 5. Répliques de Marcel pendant les boutons (bulles d'une ligne)

| N° | Déclencheur | Réplique |
|---|---|---|
| M1 | Fin de l'ouverture | Te voilà, {joueur} ! Marche sur la plaque, la piste se réveille ! |
| M2 | 10 s sans action, une plaque abordable | Ho là ! La plaque, juste là ! |
| M3 | 10 s sans action (2e fois) | Suis les empreintes bleues ! |
| M4 | 10 s sans action (3e fois) | La lanterne est allumée : vas-y ! |
| M5 | Rien d'abordable depuis 10 s | Sers tes skieurs : leurs pièces paieront la suite. |
| M6 | 1er client au comptoir (≈ 0:50) | Ton premier client ! Vite, au guichet ! |
| M7 | Un client attend depuis plus de 10 s, personne au guichet | Quelqu'un attend au guichet ! |
| M8 | File de 3 skieurs ou plus au guichet | Ça fait la queue ! Au comptoir, {joueur} ! |
| ~~M9~~ | ~~1er client reparti sans payer~~ : **retirée** (DEC-046 : patience sans limite avant la 1re embauche, §4.2 point 18) | — |
| M10 | La plaque « Embaucher Léa » apparaît | Tu cours partout ! Embauche donc quelqu'un au guichet. |

**Règles** [Ajout, à confier à l'UI/UX et au Lead]
- Bulle au-dessus de Marcel + la ligne unique en bas de l'écran, 3 s, son « Hum ! » ou « Ho là ! » ; jamais pendant une cinématique, une fenêtre ou un dialogue. **Tant que Marcel n'existe pas dans le monde** (version codée, §8) : la ligne en bas de l'écran seule, précédée de « Marcel : », et la caméra ne se tourne pas vers lui.
- **Au plus une bulle toutes les 20 s** ; priorité au guichet (M6 à M8) tant que Léa n'est pas embauchée ; M2 à M4 tournent dans l'ordre puis se taisent jusqu'au prochain achat (on ne harcèle pas).
- La caméra se tourne doucement vers la plaque ou le comptoir **seulement** si le joueur n'a pas touché la caméra depuis 10 s, et jamais avec « réduire les mouvements » (l'étude prévoit ce mouvement).
- Textes **sans nom de touche** (l'invite « Croix : servir » du comptoir s'en charge, selon l'appareil).
- Après l'embauche de Léa : M6 à M8 désactivées. Après le carnet : toutes les bulles d'indice désactivées.
- **Ton** : Marcel encourage, ne gronde jamais (aucune réplique d'échec depuis le retrait de M9).

---

## 6. Demandes aux autres agents (via le Studio Director)
- **Lead Luau** (tâche B4) : §1.6 (coupes franches sur une grille de temps, courbes Coup / Glisse / Dérive réglables par plan, ralenti des accessoires locaux avec retour de temps, orbite, spirale, roulis, angle de vue, accessoires locaux, copie locale de l'avatar, vrais effets du jeu, fin exacte sur la caméra de jeu, tableau « Réduire les mouvements ») ; plan `ArrivalFirst` remplacé (8 s, identifiant « vu » `Arrival` gardé) ; plan `Notebook` (palier, 8 s, courte 3,5 s ; **v2.3** : 3 plans de Steve en fantômes lus dans `Config/StationModels`, rien gardé au sol après, §2.4) ; déclencheurs serveur : plaques achetées, 1er client servi, Léa embauchée, paliers de skieurs servis, carnet, **ouverture du chapitre 2 à la fin du carnet** (DEC-052 ; `Config/Story` ne connaît encore que le chapitre 1) ; suites des écarts de la version codée (§8.2) ; règles des bulles (§5) ; Première Lueur replacée (§4.2 point 11) ; panneau caché de 1.S révélé par proximité.
- **UI/UX** : animations Rebond 12 et Mots 12 (12 images par seconde), flash coloré et rafales à opacité ≤ 70 %, bandes noires (§1.6) ; clés proposées pour `Strings.luau` : `Cinematic.Opening.Line1`, `Cinematic.Opening.Line2`, `Cinematic.Opening.WordBuy`, `Cinematic.Opening.WordBuild`, `Cinematic.Opening.WordCash`, `Cinematic.Opening.Title`, `Cinematic.Opening.Subtitle` (dessinés ensemble dans le logo), `Cinematic.Opening.DisabledBanner`, `Cinematic.Notebook.Page`, `Cinematic.Notebook.Title`, `Cinematic.Notebook.Banner`, `Story.Gift.EmileJar`, `Story.Ch01.Notebook.Marcel`, `Story.Lea.Hire`, `Story.Lea.FirstServe`, `Story.Lea.Register`, `Story.Lea.SecondDesk`, `Story.Lea.Terminal`, `Story.Lea.Race`, `Story.Marcel.Hint[1..10]` (sans 9, retirée), `Story.Marcel.Rental`, `Story.Marcel.Flag`, `Story.Marcel.Groomer`, `Story.Marcel.LeaHired`, `Story.Find.Place.Ch01.M1/M2` (nouveaux lieux), `Story.Help.Footprints`, `Story.Journal.PrologueUnlock`. Pas de bandeau d'objectif ni de nom de mission pendant les boutons ; pas d'écran de calendrier au 1er lancement (la cagnotte du jour 1 est donnée par l'ouverture ; le calendrier peut s'ouvrir la 1re fois après l'embauche de Léa).
- **Game & Economy** : décalage nul (ouverture de 8 s, comme l'étude) ; prix du 3e vieux panneau (5 € proposé, à simuler, DEC-052) ; moment de la 1re étoile avec la nouvelle courbe ; palier et fin du chapitre 2 dans la courbe de la refonte (ouverture ≈ 12:41, DEC-052 ; fin proposée par le GDD §11.4 E5 : 2e piste ouverte, à recaler). Place des chapitres face au télésiège : tranchée (DEC-049, DEC-052).
- **UI/UX** (suite) : clés `Story.Ch02.Opened` (bannière « Chapitre 2 : Les premiers clients ») et `Story.Ch01.EndCh2Started` (« Le chapitre 2 a déjà commencé : Les premiers clients. » / "Chapter 2 has already begun: The First Guests.") ; affichage du chevauchement dans le journal (§4.1).
- **Art** : Steve de dos (nuit), Marcel avec lanterne et **carnet ficelé** (cordon rouge), **Léa** (tenue de guichet, crayon dans le bonnet), lettre et carnet ouverts (6 pages de plans au crayon et la double page « plan de la vallée » avec ses petits cercles), contours d'emplacement bleu glacier et silhouettes « fantômes », calque de rafale de neige, rideau métallique, lampadaires anciens ; budget de triangles avec les PNJ de la tâche A4.

---

## 7. Questions pour le créateur (classées)
1. ~~Chapitres 2 et 3 et le télésiège de Steve~~ : **tranché** (DEC-049 : sections 1 et 2 au chapitre 2, section 3 au chapitre 3 ; DEC-052 : chapitre 2 ouvert à la fin du carnet).
2. ~~Ouverture, plans 4 et 5~~ : **tranché** (DEC-049 : « Achète ! », « Construis ! », « Encaisse ! » ; logo au plan 5).
3. **« La station rouvre »** : remplacer la cinématique de 8 s à 0:14 par un moment dans le monde, sans prise de caméra (panneau, cloche, bannière de 2 s) ?
4. ~~Buvette et café neuf~~ : **tranché** (DEC-051, DEC-052 : pas de café neuf ; la buvette restaurée est le seul café et n'est pas dégageable).
5. **La première Lueur** : la placer juste après le carnet (≈ 14-15 min) et la resserrer à ≈ 30 s, dans le même style que l'ouverture ?
6. **Prologue complet** : consultable dans le journal à partir du carnet, jamais joué tout seul. D'accord ?
7. **Léa** : d'accord pour son lien (petite-fille de Mamie Jo, qui tenait le guichet de Steve ; liée plus tard au village) ? (Le prénom est réglé : DEC-046.)

Questions tranchées et retirées : prénom de la caissière (Léa, DEC-046) ; nombre de branches de l'arbre (8 branches, ouvert au niveau 3, DEC-046 : il ne dépend plus du carnet) ; questions 1, 2 et 4 ci-dessus (DEC-049, DEC-051, DEC-052).

---

## 8. Écarts de la version codée (B4, commit 1cff56e) [acceptés par le Studio Director, réversibles]

La tâche B4 a codé l'ouverture et le carnet (statut : vérifié en Play par le Lead, d'après son rapport). Les écarts ci-dessous sont **reportés dans les planches** de ce document (§1.2, §1.3, §2) et restent **réversibles** : quand les vrais modèles et le vrai vestige existeront, on pourra revenir à la v2.1 sur chaque point.

### 8.1 Liste des écarts
| N° | Planche v2.1 | Version codée (v2.2) | Avis de la narration |
|---|---|---|---|
| E1 | K3 : caméra à 110 studs (≤ 120) | **200 studs** de haut, 200 en retrait (plongée 45°) : les 8 emplacements couvrent ≈ 245 m de large | **Accepté** (gardé en v2.3 : les places des 6 bâtiments des 3 plans couvrent la même largeur). Reste sous la limite de 280 studs (bible §10.4). Les contours tracés en 4 images doivent rester lisibles à cette hauteur : contour épais, silhouettes fantômes visibles (à vérifier à qualité basse). |
| E2 | Plan 3 : le travelling longe la buvette effondrée | Un **vieux siège suspendu** (accessoire local, près de la gare) remplace la buvette ; la vraie buvette est loin du trajet | **Accepté.** Le siège du télésiège de Steve qui se balance est l'image la plus forte du plan (il rime avec le chapitre 3, où ce siège repart le premier). **À reprendre** quand le vestige sera à x ≈ −125 (DEC-051) : le siège montré doit être **celui du vrai vestige**, sur son câble, pas un accessoire près de la gare (sinon le joueur le cherche au mauvais endroit). |
| E3 | Plan 5 : « au fond, Marcel lève la main » | **Marcel absent du plan 5** ; il n'existe pas encore dans le monde. Au carnet, un mannequin de Marcel **apparaît à côté de l'avatar au début de K1** | **Accepté.** Conséquence : la réplique M1 et les bulles M2 à M10 passent sur la ligne en bas de l'écran (« Marcel : … ») tant que Marcel n'est pas dans le monde (§1.3, §5). Quand le modèle de Marcel sera posé sur le quai, rétablir le geste du plan 5 et la plaque du carnet « à côté de Marcel ». |
| E4 | Personnages (Steve, Marcel, skieurs, copies de l'avatar) en modèles finis | **Mannequins simples** en attendant les modèles de l'Art | **Accepté.** Règles à garder même en mannequin : Steve **de dos** avec une touche **rouge** (écharpe) ; Marcel reconnaissable à sa **lanterne** et au **cordon rouge** du carnet ; jamais de visage pour Steve. |
| E5 | Plan 5 : 1re plaque à 4-5 m de l'avatar | Plaque là où le serveur la pose, **≈ 36 m** du point d'apparition | **Accepté.** Les empreintes bleues doivent **toujours atteindre la plaque** (plus d'empreintes ou un pas plus long, toujours en stop motion entre 0:07,0 et 0:07,5) et la caméra de jeu doit garder la plaque et sa lanterne visibles. Recommandé à terme : rapprocher le point d'apparition (≈ 10 à 15 m), sujet du Lead et de l'économie. |
| E6 | K2 : piste, télésiège en trois morceaux, terrasse, chalet… | **6 croquis** sans texte : piste, télésiège en trois morceaux, terrasse, chalet, téléski, **restaurant** | **Confirmé** (voir 8.2). |

### 8.2 K2 : les croquis de Steve restent (confirmation)
Les 6 croquis sont les **idées** de Steve, feuilletées en 1 s (0,17 s par page) ; ils ne sont **pas** des emplacements et ne s'allument jamais en bleu. DEC-051 interdit de **montrer comme achetable** ce qui ne l'est pas (K3) ; il n'interdit pas que Steve ait rêvé d'un restaurant. Le croquis du restaurant annonce même, sans rien promettre, le bar d'altitude de l'alpha (`CONSTRUCTION_ENCADREE.md` §2, 3 emplacements). **Je confirme**, avec trois conditions :
1. Aucun croquis ne porte de mot, de prix, de cercle ni de numéro d'emplacement (seule la double page « plan de la vallée » a des cercles, et ce sont **exactement** les emplacements de K3).
2. Aucun croquis ne montre le sommet, la Lueur, une grotte, le flocon ni le refuge de Steve en ruine (secrets, bible §12) : le « chalet » est un chalet de vallée, pas le refuge.
3. Le télésiège en trois morceaux reste **un seul croquis** (DEC-049 : 3 sections) ; aucune date ni ordre n'y est écrit.

### 8.3 Ce qui reste à faire par les autres agents (via le Studio Director)
- **Lead** : siège du plan 3 rattaché au vrai vestige quand il sera à x ≈ −125 (E2) ; empreintes qui atteignent toujours la plaque (E5) ; repli « ligne en bas de l'écran » pour Marcel tant qu'il n'est pas dans le monde (E3) ; ouverture du chapitre 2 à la fin du carnet (DEC-052).
- **Art** : modèles de Steve (de dos), de Marcel (lanterne, carnet à cordon rouge) et des skieurs pour remplacer les mannequins (E4) ; vrai siège suspendu du vestige.
- **Économie / Lead** : distance du point d'apparition à la 1re plaque (E5), si l'on veut revenir vers 4-5 m.
