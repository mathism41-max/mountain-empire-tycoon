# Cinématique d'ouverture v2, carnet d'Émile, Léa et chapitre 1 refondu

Propriétaire : narrative-designer · Relecteur : Studio Director · Dernière mise à jour : 2026-12-07 · Statut : **généré, à valider par le créateur** (tâche A3 de `docs/reports/point-plan-refonte-2026-12-07.md`).
Cadre : **DEC-043** (D12 modifiée : ouverture de **8 s**, une seule version ; rythme rapide et constant ; village de montagne après la refonte), DEC-040, DEC-041, DEC-042, D11, D13 (DEC-028), DEC-030, DEC-031, DEC-032 ; étude A1 `docs/design/ETUDE_TYCOONS_ROBLOX.md` (§4.1 à 4.4, 4.7, 4.11, §6) ; synthèse `docs/reports/point-vision-progression-2026-12-07.md` ; maquettes A2 `docs/ui/REFONTE_UI.md` (plaques, empreintes, guichet) ; `docs/NARRATIVE_BIBLE.md` ; `docs/narrative/CHAPITRE_01_HERITAGE.md` (v1.1, **non réécrit ici** : ce document liste ce qui doit y changer).
Légende : **[Audit]** fixé par le créateur · **[DEC-0xx]** tranché · **[Étude]** proposé par l'étude A1 · **[Ajout]** proposé ici, à valider.

Originalité : la structure « hier, aujourd'hui, demain, à toi » est une grammaire générale de bande-annonce ; personnages, lieux, plans, textes et sons sont propres à Mountain Empire. Rien n'est repris d'un autre jeu, film ou livre.

---

## 0. Pourquoi l'arrivée actuelle (39 s) ne marche pas, et ce qui change

| Arrivée actuelle (`ArrivalFirst`, 39 s) | Ouverture v2 (8 s) |
|---|---|
| Un seul long vol de caméra, lent, sans coupe | 5 plans coupés **sur le temps de la musique** (≈ 120 battements par minute : un temps = 0,5 s) |
| Aucun personnage, aucune action | Émile, Marcel, des skieurs, l'avatar du joueur |
| Une vallée vide : on ne voit pas le jeu | Les **3 gestes du début** montrés en vrai : marcher sur une plaque, un bâtiment sort de la neige, une pièce encaissée au guichet |
| Aucune histoire lisible | Une histoire en deux phrases : « Il y a trente ans, Émile a fermé sa station. » / « Aujourd'hui, elle est à toi. » + la Lueur bleue |
| Finit sur le personnage, puis il faut lire un guide | Finit **devant la 1re plaque d'Émile**, lanterne allumée, empreintes bleues tracées : le joueur sait quoi faire sans lire |

---

## 1. La cinématique d'ouverture (8 s, une seule version) [DEC-043]

**Quand** : au premier lancement seulement (profil neuf). Les retours gardent `ArrivalReturn` (5 à 8 s, inchangée).
**Musique** : un thème court en 4 mesures de 2 s (tempo ≈ 120), qui part de la tempête (cordes graves, vent) et finit en fanfare légère de montagne (cloches, pizzicati, percussions douces). Choisie dans la bibliothèque gratuite de Roblox (tâche A5 du Studio Director) ; rien commandé, rien importé par moi. **Aucune voix.** Les sons nommés ci-dessous sont des intentions.
**Bandes noires** : larges pendant la nuit (plans 1 et 2, on est « avant »), normales ensuite.

### 1.1 Planche plan par plan

| N° | Temps | Durée | Caméra | Ce qu'on voit | Son, musique | Texte (une ligne au plus) |
|---|---|---|---|---|---|---|
| 1 | 0:00 → 0:01,5 | 1,5 s (3 temps) | Plan rapproché fixe, légère contre-plongée, face à la gare historique, **de nuit** | **Il y a trente ans.** Tempête de neige, image désaturée et froide. Émile, **de dos**, écharpe rouge (seule couleur vive de l'image), tire le rideau métallique du guichet : il tombe **sur le 3e temps**. | Vent de tempête, une cloche lointaine ; **CLANG** du rideau sur le temps | FR : « Il y a trente ans, Émile a fermé sa station. » · EN : "Thirty years ago, Émile closed his resort." *(la ligne reste affichée pendant les plans 1 et 2)* |
| 2 | 0:01,5 → 0:03 | 1,5 s (3 temps) | **Coupe franche** : depuis le haut de la vallée, regard vers le sommet (ancre Massif, comme la clé 5 actuelle, sans mouvement) | Les deux derniers lampadaires de l'ancienne piste s'éteignent (temps 4 et 5). Noir. **Temps 6 : la Lueur bleue s'allume au sommet** et pulse une fois, lentement. Dans le dernier quart de seconde, une rafale de neige blanche monte et remplit l'écran (transition). | « Clac », « clac », puis **une note cristalline** (le motif de la Lueur, réutilisé dans tout le jeu) ; souffle de la rafale | (ligne du plan 1) |
| 3 | 0:03 → 0:05 | 2 s (4 temps) | La rafale s'ouvre sur le **jour** : la caméra file à hauteur d'homme (≈ 25 à 45 studs) le long des vestiges, puis freine sur le quai (point de vue du joueur) | **Aujourd'hui.** Couleurs normales, brume qui se lève. Panneau « STATION FERMÉE », siège du vieux télésiège qui se balance au câble, buvette effondrée. Sur le quai, **Marcel** (lanterne, moustache blanche, gros carnet ficelé sous le bras) **tend une lettre ouverte** vers la caméra : on devine l'écriture d'Émile, « Suis la Lueur bleue » (lisible dans l'image, pas en sous-titre). | Le thème démarre (cloches, pizzicati) ; grincement du siège ; « Ho là ! » de Marcel (exclamation sonore, facultative) | FR : « Aujourd'hui, elle est à toi. » · EN : "Today, it's yours." |
| 4 | 0:05 → 0:06,5 | 1,5 s (3 éclairs de 0,5 s) | **Trois coupes sur les temps**, couleurs chaudes et vives (« ce que ta station va devenir »), aux vraies places du gabarit de la vallée | **4a** : de dos, l'avatar du joueur marche sur une plaque d'Émile ; elle s'enfonce, la **cabane de location sort de la neige** pièce par pièce. **4b** : à l'entrée de la vallée, **des skieurs arrivent**, skis sur l'épaule ; l'un lève le bras. **4c** : au guichet, par-dessus l'épaule de l'avatar derrière le comptoir, **un skieur tend une pièce** : elle saute, « +6,50 € ». | 4a : pouf de poudreuse + « ding » · 4b : rires, pas dans la neige · 4c : **« cling » de caisse** ; la musique est à son sommet | **Titre** (logo, tiers haut de l'écran, pendant les 3 éclairs) : « Mountain Empire Tycoon » + « L'héritage de la montagne » · EN : "Mountain Empire Tycoon" + "The Mountain's Legacy" |
| 5 | 0:06,5 → 0:08 | 1,5 s (3 temps) | Retour au présent par une rafale de neige ; la caméra est **déjà derrière l'avatar**, un peu haute, et glisse en 1 s jusqu'à la position de la caméra de jeu (fin commune `LAND_CAMERA`, sans saut) | La vallée redevient **le vrai état d'aujourd'hui** (ruines, aucun skieur). Devant l'avatar, à 4-5 m, **la 1re plaque d'Émile** : sa lanterne **s'allume** (temps 15), le chevron bleu monte au-dessus, une file d'**empreintes bleues** relie les pieds de l'avatar à la plaque. Au fond, Marcel lève la main. | « Fwoump » de la lanterne + petit carillon ; la musique se pose sur une note tenue qui se fond dans l'ambiance du jeu (vent léger) | Texte **dans le monde**, sur la plaque : « Rouvrir la piste d'Émile · 71,60 € » (taille de la plaque en jeu, pas de bandeau) |

**Fin (0:08)** : le joueur a la main. Au même instant, sans aucune pression demandée :
- la **cagnotte d'Émile** (cadeau du jour 1, 20 € **[Étude]**) : les pièces volent de l'enveloppe vers le solde, bannière « Cagnotte d'Émile +20 € » (2 s) ;
- la **lettre complète** (`CHAPITRE_01_HERITAGE.md` §4.1) va au journal, pastille « nouveau » ;
- Marcel dit sa 1re réplique en bulle (§5, M1).

### 1.2 Ce que raconte chaque plan (pour le créateur)
1. **Hier** : Émile ferme sa station (le mystère : pourquoi ?).
2. **Le mystère** : la Lueur bleue s'allume au sommet.
3. **Aujourd'hui** : la station est en ruine, Marcel te donne la lettre : elle est à toi.
4. **Demain** : ce que tu vas faire, en vrai : acheter, construire, accueillir, encaisser.
5. **À toi** : la 1re plaque t'attend, les empreintes bleues te montrent le chemin.

### 1.3 Règles de jeu de la cinématique
- **Passable à tout moment** : Croix ou Rond (manette PS5), Espace, Entrée, Échap ou clic (PC), bouton « Passer » (mobile). Indice discret « ◯ Passer » en bas à droite dès le début. Délai anti-appui resté enfoncé : `SkipGrace` actuel (0,6 s). Passer = fondu de 0,35 s vers **la même image finale** (plan 5) ; cagnotte, lettre et réplique de Marcel arrivent pareil.
- **Réglage « Cinématiques »** : *complètes* et *courtes* jouent la même version de 8 s (DEC-043 : une seule version) ; *désactivées* : fondu depuis le noir sur l'avatar devant la plaque, lanterne allumée, empreintes tracées ; bannière non bloquante 3 s « Une lettre d'Émile : “Suis la Lueur bleue.” » ; cagnotte et journal comme ci-dessus.
- **Réduire les mouvements** : plan 3 devient un plan fixe sur le quai (fondu court depuis la rafale) ; plan 5 sans glissement (fondu sur la position finale) ; la Lueur pulse une seule fois, lentement. Les coupes franches restent (ce ne sont pas des mouvements).
- **Sécurité des yeux** : aucun flash blanc plein écran ; les transitions sont des rafales de neige (opacité ≤ 70 %) ; au plus 2 changements d'image par seconde (les éclairs du plan 4).
- **Vue par le seul joueur concerné** (D12) ; la station (vide à ce moment) n'est pas arrêtée.
- **Contraintes de rendu** (`Config/Cinematics`) : caméra au plus 280 studs au-dessus du sol, cibles à moins de ~650 studs ; le plan 2 regarde le sommet depuis le haut de la vallée, comme la clé actuelle. La Lueur doit rester visible en qualité basse (demande déjà faite au Lead, bible §10.4).
- **Prologue complet** (« La nuit de la fermeture », cinématique d'histoire n° 1 de l'audit, scénario 69 s du chapitre 1 §6.1) : **plus joué au lancement**. Proposé : il apparaît dans le journal (« Voir : la nuit de la fermeture », pastille « nouveau ») **au moment du carnet d'Émile** (§2), jamais imposé (DEC-043 : « consultable plus tard »). À recouper en ≈ 30 à 40 s (minimum de l'audit : 30 s) quand il sera produit.

### 1.4 Ce que la cinématique demande à la production
- **Lead Luau** : des **coupes franches** entre clés (aujourd'hui l'outil n'enchaîne que des courbes ou des fondus) ; des **accessoires locaux** créés et retirés dans la même image : version « nuit d'il y a trente ans » (rideau levé puis baissé, lampadaires allumés, Émile de dos), et version « demain » aux places fixes du gabarit (cabane de location niveau 1, une plaque, 4 à 6 skieurs, comptoir du guichet, un skieur client) ; **une copie locale de l'avatar** du joueur pour les éclairs 4a et 4c (ne jamais déplacer le vrai personnage : les autres joueurs le verraient) ; **réutiliser les vrais effets du jeu** (animation de construction d'une plaque, pièce « +6,50 € » du guichet, lanterne, empreintes) pour que ce soit vraiment le gameplay ; l'identifiant « déjà vu » reste `Arrival`.
- **Art** : Émile de dos (silhouette, bonnet, écharpe rouge), Marcel (lanterne, carnet ficelé), lettre d'Émile (texture papier), lampadaires anciens, rideau métallique, et les modèles déjà prévus (skieurs, cabane de location niveau 1 refaite d'après la planche 31, plaque d'Émile).
- **UI/UX** : indice « Passer », titre-logo du plan 4, bannière de la cagnotte, texte sur la plaque.

---

## 2. Cinématique de palier « Le carnet d'Émile » (8 s) [Étude §4.1, §4.11 ; Ajout pour le contenu]

**Quand** : le joueur marche sur la plaque gratuite n° 43 « Le carnet de plans d'Émile » (≈ 12 min 40), posée sur le quai de la gare, à côté de Marcel. **Ce qu'elle débloque** : la construction libre (nouveau menu) et l'arbre de compétences.
**Le carnet** : un **grand cahier à dessin** ficelé d'un cordon rouge, que Marcel porte sous le bras depuis l'ouverture (plan 3). C'est un objet **distinct du journal d'Émile** (petit livre aux pages arrachées, dans l'enveloppe) : le carnet contient des plans de station, pas de secrets.
La station continue de tourner (Léa sert au guichet ; 8 s restent loin des 45 s de patience des skieurs).

| N° | Temps | Durée | Caméra | Ce qu'on voit | Son | Texte (FR / EN) |
|---|---|---|---|---|---|---|
| K1 | 0:00 → 0:01,5 | 1,5 s | Plan moyen, quai de la gare | Marcel dénoue le cordon rouge et tend le carnet vers la caméra. | « Ho là ! », cordon qui glisse | — |
| K2 | 0:01,5 → 0:04 | 2,5 s | Insert, vue de dessus sur le carnet ouvert | Les pages tournent vite : plans au crayon d'une piste, d'un **télésiège en trois morceaux**, d'une terrasse… Arrêt sur une page où Émile a dessiné **un grand sapin à branches** (l'arbre de compétences) : les branches s'allument en or, une à une, sur le temps. | Pages qui défilent, crayon qui gratte, 3 notes qui montent | Écrit de la main d'Émile sur la page : « La suite, c'est toi qui la dessines. » / "What comes next, you draw it." |
| K3 | 0:04 → 0:06,5 | 2,5 s | La caméra monte derrière l'avatar, au-dessus du front de neige (≤ 120 studs) | Sur les emplacements libres de la vallée apparaissent des **silhouettes bleu glacier** (le « fantôme » de pose du nouveau menu) : une 2e piste en pointillés, un chalet, une gare de télésiège. | Souffle montant, chœur léger | — |
| K4 | 0:06,5 → 0:08 | 1,5 s | Retour derrière l'avatar (caméra de jeu) | Titre ; l'icône « [Triangle] Construire » apparaît en bas à droite avec sa pastille. | Courte fanfare, vibration de palier | « Construction libre débloquée ! » / "Free building unlocked!" |

- **Courte** (réglage) : K2 (2 s) + K4 (1,5 s) = 3,5 s. **Désactivée** : pas de caméra ; bannière « Le carnet d'Émile : construction libre débloquée ! » + pastille sur l'icône. **Mouvements réduits** : K3 en plan fixe large, les silhouettes apparaissent en fondu.
- **Après** (boîte de dialogue au prochain moment calme, 2 lignes, passable) :
  > **Marcel** : Émile dessinait toute sa station là-dedans. Maintenant, c'est ton carnet.
  > Ouvre-le quand tu veux, et dessine la suite !
- Dans le journal : la pastille « Voir : la nuit de la fermeture » apparaît (§1.3).
- **Secrets** : le carnet ne montre ni le sommet, ni la carte, ni le flocon, ni rien du chapitre 8 et plus.
- **À signaler au Studio Director** : l'étude A1 (§4.11) prévoit **4 branches**, les maquettes A2 en dessinent **3** (Accueil, Remontées, Services). Le dessin de K2 suivra la version retenue.

---

## 3. Léa, la caissière [Étude : rôle et prénom de travail ; Ajout : personnage]

### 3.1 Qui elle est
- **Une jeune femme du village** d'en bas (une vingtaine d'années), skieuse, rieuse, rapide ; un crayon toujours coincé dans son bonnet pour noter les forfaits.
- **Son lien avec l'histoire** : sa grand-mère, **Mamie Jo**, tenait le guichet des forfaits au temps d'Émile. Léa a grandi avec ses histoires de la station et a toujours rêvé de « rouvrir le guichet de Mamie ». Marcel la connaît depuis qu'elle est toute petite (un peu le grand-oncle bourru).
- **Ce qu'elle ne sait pas** : rien des secrets (Lueur, fermeture, grotte). Elle **n'est pas un suspect** et ne porte aucun indice : elle est la joie et la vie du guichet. Mamie Jo n'apparaît pas (évoquée seulement).
- **Lien avec le village (DEC-043)**, naturel et facultatif : quand le village se débloquera (≈ 20 à 30 min), Léa peut être celle qui l'annonce (« Au village, tout le monde veut venir ! ») et, plus tard, donner des missions secondaires d'**habituée** (audit : « missions confiées par les habitués »). Mamie Jo pourrait devenir une habituée du village, témoin des rumeurs du chapitre 2. Rien de cela n'est fixé ici.
- **Arrivée en jeu** : pas de cinématique (rythme constant). Quand le joueur achète la plaque « Embaucher Léa » (≈ 5:09), Léa arrive en courant par le chemin du village pendant l'animation de la plaque (2 à 3 s) et passe derrière le comptoir.
- **Exclamations sonores** (texte seulement tant qu'aucun son n'est choisi) : « Et hop ! », « Suivant ! ».
- **Prénom** : « Léa » et « Lina » (alliée du chapitre 7, fixée par l'audit) se ressemblent beaucoup pour un jeune joueur. Je recommande de **changer le prénom de la caissière** (proposition : **Zoé**, facile en français et en anglais), ou de garder Léa si le créateur y tient (question 2).

### 3.2 Répliques (2 lignes au plus, passables)
| Moment | Réplique |
|---|---|
| Embauche (plaque achetée) | **Léa** : Bonjour, {joueur} ! Moi, c'est Léa, du village. / Ma grand-mère vendait les forfaits ici, du temps d'Émile ! |
| Premier client qu'elle sert | **Léa** : Un forfait, et bonne glisse ! / File construire, {joueur} : le guichet, je m'en occupe. |
| Caisse enregistreuse | **Léa** : Une vraie caisse ! Fini de compter les pièces sur mes doigts. |
| 2e guichet et 2e caissier | **Léa** : Un collègue ! À deux, la file va fondre comme neige au soleil. |
| Terminal de paiement | **Léa** : Bip, et c'est payé ! Les skieurs adorent. |

Bonus facultatif (si le joueur sert à côté d'elle, une fois par session) : « Toi aussi au comptoir ? On fait la course ! »
Réplique de Marcel à l'embauche (bulle, facultative) : « Léa ! Ta grand-mère serait fière. Hum. »
Règle : une réplique de Léa est une **bulle au-dessus d'elle** (comme Marcel au §5), sauf l'embauche, qui est une boîte de dialogue au prochain moment calme. Jamais plus d'une bulle par minute.

---

## 4. Ce qui change dans le chapitre 1 (propositions ; `CHAPITRE_01_HERITAGE.md` sera réécrit en v2 après validation)

### 4.1 Nouveau découpage des missions
| Mission | Temps (étude, parcours conseillé) | Étapes (boutons de l'étude §4.3) | Fin, et trouvaille d'Émile |
|---|---|---|---|
| **1.1 « Rouvrir la station d'Émile »** (≈ 5 min) | 0:00 → ≈ 5:09 | Rouvrir la piste d'Émile ; remettre le téléski en route (station ouverte, 0:14) ; cabane de location ; **servir ton 1er client** (≈ 0:50) ; embaucher Léa | Embauche de Léa. Enveloppe : « Léa l'a trouvée dans le vieux tiroir du guichet. » |
| **1.2 « Une étoile au-dessus de la vallée »** (≈ 7 min 30) | ≈ 5:09 → 12:41 | Crêpes et comptoir de la vieille buvette ; mât et drapeau d'Émile ; 30 skieurs servis ; poêle ; garage et dameuse ; façade de la gare ; 60 skieurs servis ; **le carnet d'Émile** | Carnet d'Émile (§2). Enveloppe : « Elle était glissée entre deux pages du carnet. » |
| **1.3 « La première Lueur »** (≈ 2 min) | ≈ 14 à 15 min | Cinématique « La première Lueur », réplique de Marcel, carte, question | Enveloppe sur le quai (inchangé, indice loyal) |
| **1.S « Les vieux panneaux d'Émile »** (facultative) | dès ≈ 10 min | Restaurer 3 vieux panneaux (§4.2, point 6) | Enveloppe sous le 3e panneau |

Le chapitre 1 garde **≈ 15 min** (DEC-031 : 13 à 15 min). Chaque mission reste réussie par l'état du jeu lu par le serveur (boutons achetés, skieurs servis), jamais par le client.

### 4.2 Liste des changements
1. **Primes** : les étapes ne reprennent plus les objectifs 1 à 6 (5, 10, 15, 30, 40, 40 €) mais **les primes aux paliers de skieurs servis** de l'étude (30 → 40 €, 60 → 40 €, 100 → 90 €…). **Aucune prime nouvelle** ; les trouvailles restent plafonnées à 5 € avant 25 min (DEC-032). La cagnotte d'Émile (20 €) est le cadeau du jour 1 de l'étude, habillé par l'histoire ; elle n'est pas une prime de mission.
2. **Le guide de pose disparaît** (§2 point 1 du chapitre) : les plaques et les empreintes guident. Pendant la phase des boutons, **une seule ligne de texte** à l'écran (étude §4.2) : le nom de la mission n'est plus affiché, seulement dans le journal.
3. **Accueil de Marcel** (étape a) : la boîte de 2 lignes devient une **bulle d'une ligne** (§5, M1), non bloquante. Aucune pression avant le 1er achat.
4. **Location** : achetée à 0:18, avant le 1er skieur ; le « skieur qui repart sans skis » n'arrive plus. Réplique de remplacement (bulle, à l'achat) : « La cabane d'Émile ! Personne ne repartira sans skis. »
5. **Buvette** : le choix « réparer ou café neuf » (DEC-031 point 4) n'existe plus pendant les boutons : la buvette est **restaurée** en 3 plaques (crêpes, comptoir, poêle). La page « Le flocon » est donnée au **comptoir réparé** (« Attends… il y a quelque chose sous le comptoir. »). Le choix revient après le carnet (point déjà signalé par l'étude §4.7, à trancher par le créateur).
6. **Mission 1.S : restaurer au lieu de dégager.** Deux panneaux (vert, bleu) sont des plaques du parcours (5 € chacun, étude). **Le 3e (rouge, « le Rouge-Gorge ») est caché** hors du parcours : sa plaque n'apparaît que quand le joueur passe à moins de ≈ 6 m (vraie exploration). Prix du 3e à fixer par l'économie (proposition : 5 €, comme les deux autres). Les empreintes bleues ne mènent **jamais** au panneau caché. Page « Les noms des pistes » inchangée.
7. **Mât et drapeau d'Émile** (≈ 6:40, l'étude demande « une ligne d'émotion ») : **Marcel** : « Le drapeau d'Émile flotte de nouveau… Hum. Un flocon dans l'œil. »
8. **Garage et dameuse d'Émile** (≈ 11 min) : **Marcel** : « La vieille dameuse d'Émile ronronne encore ! Elle va lisser ta piste. » (Aucune mention de Lina ni de la carte : secret du chapitre 7.)
9. **File au téléski** : la réplique de l'étape g (« Regarde cette file… ») reste, à la 1re bulle « Trop d'attente » ; la page « La file » est donnée au palier « Téléski 4 : perches doubles ».
10. **1re étoile** : la réplique « Une étoile ! La première depuis trente ans. » reste, au moment où l'étoile arrive (étape libre, plus une étape obligatoire). Quand arrive-t-elle avec la nouvelle courbe ? À demander à l'économie.
11. **La première Lueur, replacée** : plus après « Améliore le téléski », mais **après le carnet** : au 1er moment calme qui suit la 1re fermeture du nouveau menu de construction, **au moins 60 s après le carnet** ; repli : 3 min après le carnet. Deux cinématiques ne se suivent jamais à moins de 60 s. La réplique de Marcel « Ce soir, regarde un peu la montagne… » passe juste après le carnet (2e boîte, ou bulle). La cinématique (41 s aujourd'hui) devrait être **resserrée** dans le même esprit que l'ouverture (≈ 30 s, minimum de l'audit pour une cinématique d'histoire) ; je peux en écrire la planche.
12. **« La station rouvre »** (palier de 8 s à 0:14) : jouée 6 s après l'ouverture, elle casserait le rythme constant (DEC-043). Proposition : **plus de prise de caméra** ; moment dans le monde : le panneau se retourne en « STATION OUVERTE », la cloche sonne, bannière « La station rouvre ! » 2 s (question 4, car D12 liste « première piste » et « première remontée » comme paliers).
13. **Empreintes bleues de la Lueur (guidage)** : aucun personnage ne les explique (le jeu ne ment pas) ; aide du journal : « Les empreintes bleues te montrent le chemin. » Marcel dit « Suis les empreintes bleues ! », qui fait écho à la lettre « Suis la Lueur bleue » : **indice loyal** (c'est bien Marcel qui guide l'héritier, secret du chapitre 8), jamais dit. Après le carnet, elles ne reviennent que pour les missions de l'histoire (réglage « début seulement » de l'UI). Pour ne pas les confondre avec les **empreintes géantes** du chapitre 2 : les nôtres sont petites, lumineuses, et s'effacent ; les géantes ne brillent jamais. Noms de clés neutres (`Guide.Footprints`), jamais « Marcel ».
14. **Prologue de 69 s** : retiré du lancement, rangé au journal à partir du carnet (§1.3).
15. **Télésiège d'Émile** : l'étude fait réparer sa 1re section vers 13:44, et DEC-043 garde ce rythme. Or DEC-031 point 1 le laisse en ruine **jusqu'au chapitre 3**, et le chapitre 2 (« Les premiers clients », empreintes géantes) se place avant. Il faut décider où tombent les chapitres 2 et 3 (question 3). Proposition : chapitre 2 de ≈ 15 à ≈ 25 min (rumeurs, empreintes, ouverture du village) ; les **sections 1 et 2** du télésiège sont des réparations « techniques » sans siège qui repart ; la **section 3** ouvre le chapitre 3 avec la cinématique « Le réveil du vieux télésiège » (premier siège qui repart, photo, 2e morceau de carte).
16. **Anciennes sauvegardes** (étude, question 6) : passées en construction libre avec Léa déjà là ; missions cochées en silence, aucune trouvaille ni prime rétroactive (DEC-030) ; la réplique d'embauche de Léa n'est pas jouée ; l'ouverture n'est pas imposée.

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
| M9 | 1er client reparti sans payer (une seule fois) | Oh, il est reparti… La prochaine fois, on court ! |
| M10 | La plaque « Embaucher Léa » apparaît | Tu cours partout ! Embauche donc quelqu'un au guichet. |

**Règles** [Ajout, à confier à l'UI/UX et au Lead]
- Bulle au-dessus de Marcel + la ligne unique en bas de l'écran, 3 s, son « Hum ! » ou « Ho là ! » ; jamais pendant une cinématique, une fenêtre ou un dialogue.
- **Au plus une bulle toutes les 20 s** ; priorité au guichet (M6 à M9) tant que Léa n'est pas embauchée ; M2 à M4 tournent dans l'ordre puis se taisent jusqu'au prochain achat (on ne harcèle pas).
- La caméra se tourne doucement vers la plaque ou le comptoir **seulement** si le joueur n'a pas touché la caméra depuis 10 s, et jamais avec « réduire les mouvements » (l'étude prévoit ce mouvement).
- Textes **sans nom de touche** (l'invite « Croix : servir » du comptoir s'en charge, selon l'appareil).
- Après l'embauche de Léa : M6 à M9 désactivées. Après le carnet : toutes les bulles d'indice désactivées.
- **Ton** : Marcel encourage, ne gronde jamais (M9 est la seule réplique d'échec, une seule fois, et finit sur « on »).

---

## 6. Demandes aux autres agents (via le Studio Director)
- **Lead Luau** : §1.4 (coupes franches, accessoires locaux, copie locale de l'avatar, vrais effets du jeu) ; plan `ArrivalFirst` remplacé (8 s, identifiant « vu » `Arrival` gardé) ; plan `Notebook` (palier, 8 s, courte 3,5 s) ; déclencheurs serveur : plaques achetées, 1er client servi, client reparti, Léa embauchée, paliers de skieurs servis, carnet ; règles des bulles (§5) ; Première Lueur replacée (§4.2 point 11) ; panneau caché de 1.S révélé par proximité.
- **UI/UX** : clés proposées pour `Strings.luau` : `Cinematic.Opening.Line1`, `Cinematic.Opening.Line2`, `Cinematic.Opening.Title`, `Cinematic.Opening.Subtitle`, `Cinematic.Opening.DisabledBanner`, `Cinematic.Notebook.Page`, `Cinematic.Notebook.Title`, `Cinematic.Notebook.Banner`, `Story.Gift.EmileJar`, `Story.Ch01.Notebook.Marcel`, `Story.Lea.Hire`, `Story.Lea.FirstServe`, `Story.Lea.Register`, `Story.Lea.SecondDesk`, `Story.Lea.Terminal`, `Story.Lea.Race`, `Story.Marcel.Hint[1..10]`, `Story.Marcel.Rental`, `Story.Marcel.Flag`, `Story.Marcel.Groomer`, `Story.Marcel.LeaHired`, `Story.Find.Place.Ch01.M1/M2` (nouveaux lieux), `Story.Help.Footprints`, `Story.Journal.PrologueUnlock`. Pas de bandeau d'objectif ni de nom de mission pendant les boutons ; pas d'écran de calendrier au 1er lancement (la cagnotte du jour 1 est donnée par l'ouverture ; le calendrier peut s'ouvrir la 1re fois après l'embauche de Léa).
- **Game & Economy** : décalage nul (ouverture de 8 s, comme l'étude) ; prix du 3e vieux panneau (5 € proposé) ; moment de la 1re étoile avec la nouvelle courbe ; place des chapitres 2 et 3 face aux sections du télésiège (§4.2 point 15).
- **Art** : Émile de dos (nuit), Marcel avec lanterne et **carnet ficelé** (cordon rouge), **Léa** (tenue de guichet, crayon dans le bonnet), lettre et carnet ouverts (pages de plans, page du sapin), rideau métallique, lampadaires anciens ; budget de triangles avec les PNJ de la tâche A4.

---

## 7. Questions pour le créateur (classées)
1. **Chapitres 2 et 3 et le télésiège d'Émile** : avec le rythme gardé (DEC-043), le télésiège peut être réparé dès ≈ 14 min, alors que DEC-031 le laisse en ruine jusqu'au chapitre 3. D'accord pour ma proposition (§4.2 point 15 : sections 1 et 2 au chapitre 2, section 3 = chapitre 3 et sa cinématique) ?
2. **Prénom de la caissière** : « Léa » ressemble beaucoup à « Lina » (chapitre 7). Garder Léa, ou la renommer (proposition : Zoé) ? Et d'accord pour son lien (petite-fille de Mamie Jo, qui tenait le guichet d'Émile ; liée plus tard au village) ?
3. **Buvette** : pendant les boutons, elle est forcément restaurée (le choix « café neuf » revient après le carnet). D'accord ?
4. **« La station rouvre »** : remplacer la cinématique de 8 s à 0:14 par un moment dans le monde, sans prise de caméra (panneau, cloche, bannière de 2 s) ?
5. **La première Lueur** : la placer juste après le carnet (≈ 14-15 min) et la resserrer à ≈ 30 s ?
6. **Prologue complet** : consultable dans le journal à partir du carnet, jamais joué tout seul. D'accord ?
