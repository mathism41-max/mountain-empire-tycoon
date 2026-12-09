# Plan Ultra : de la V1 au jeu à 100 %

Version 0.1, 8 décembre 2026, Studio Director. Statut : **proposition**, rien n'est lancé. Aucun chantier de code ne démarre avant l'accord de Mathis.

Sources relues : « Décisions du créateur » de `docs/Audit_2026-12-06.md` (aucune modification depuis la dernière lecture), `docs/Decisions.md` (jusqu'à DEC-070), passation `docs/reports/point-passation-contenu-v1-2026-12-08.md`, `docs/design/ARBRE_COMPETENCES_XP.md`, `RELECTURE_GEMINI.md` et `GEMINI_V2/RELECTURE_V2.md` (fichiers du projet), retours des amis de Mathis et ses précisions (8 décembre, 22 h 39 à 22 h 46 UTC), retours de son test du soir (18 h 07 UTC).

## En bref

- **Lancement** = V1 + MàJ 1 (boutique, coffres, raretés) + MàJ 2 (quêtes, VIP, classements, courses) + beaucoup d'animations, **plus** les retours des amis : carrousel de prise en main, vitesse dès la 1re minute, arbre qui se ressent, pannes avec cinématique de réparation, histoire plus présente.
- **Ultra** change la façon de travailler : **4 couloirs en parallèle** au lieu de 2, **Opus effort haut partout**, **un test Play à la fin de chaque lot**, **une relecture par un 2e agent** avant chaque feu vert de publication.
- **Estimation honnête** : environ **220 heures de travail des agents**, soit **≈ 16 à 18 jours** avec 4 couloirs. **Lancement visé vers le 26 décembre** (fourchette 22 au 30 décembre). C'est plus long que les « 1 à 2 semaines » annoncées ce soir, parce que les retours des amis ajoutent 4 grands chantiers (refonte des emplacements, système de pistes, PNJ en avatars, pannes avec cinématiques).
- **Jeu à 100 %** (MàJ 3 à 7 + compagnons) : environ **4 à 5 semaines de plus**, soit **fin janvier ou début février 2027**.
- **Par quoi commencer** (§5) : les correctifs bloquants du test du soir, et en même temps l'atelier « arbre » avec Mathis et la spec du carrousel et de la vitesse.

---

## 0. À décider avec Mathis (avant de lancer)

**Mise à jour 22 h 54 UTC : points 1 à 4 tranchés (DEC-071).** Point 3 modifié par Mathis : pas de bouton pour courir, il suffit de pousser le joystick au maximum ; et une vitesse ×2 activable à volonté dès le début, jusqu'au premier outil de déplacement. Points 5 et 6 et détails tranchés à 23 h 15 UTC (DEC-073) : voir les tâches marquées « DEC-073 ».

Chaque point a ma recommandation. Les points 1 à 4 bloquent le début ; les autres peuvent attendre leur phase.

| # | Question | Ma recommandation | Bloque |
|---|---|---|---|
| 1 | **Mode Ultra** : combien d'agents en même temps, quel modèle ? | 4 agents au plus en même temps (3 qui produisent + le QA qui relit et teste). Opus effort haut pour tous ; la règle « Sonnet pour les petites tâches » est levée. Fable inchangé (D14 : jamais sans ton accord ni budget). À noter en **DEC-071**. | Tout |
| 2 | **Refonte des effets de l'arbre** : tu dis qu'on achète sans sentir la différence. | On garde la forme (8 branches, petits achats, 1 ❄ par niveau) et on change **ce que fait chaque achat**. Chaque compétence doit se **voir** dans le monde (un employé de plus à l'écran, une file plus courte, des sièges plus rapides, une guirlande qui s'allume…), afficher **avant → après** en gros chiffres, avec un son et une petite animation. Tous les 3 achats d'une branche, un **palier visible** (« La file avance 2× plus vite ! »). Les 16 signatures arrivent plus tôt. On fait un **atelier de 20 min ensemble** sur une maquette, branche par branche, avant tout code. | Phase U2 |
| 3 | **Vitesse dès la 1re minute** : quelle mécanique ? | Trois étages : (a) **courir** en maintenant L3 / Maj, dès la 1re seconde, toujours disponible (+60 % de vitesse) ; (b) le bouton **« Y aller »** du guide devient un **trajet rapide** (glissade animée vers l'endroit, 3 à 5 s) ; (c) les **skis du joueur** au chapitre 2, puis motoneige et autres engins dans les MàJ. | Phase U1 |
| 4 | **Pannes avec cinématique de réparation** : fréquence et conséquence ? | Une panne toutes les **20 à 30 min de jeu**, jamais pendant les 15 premières minutes ni pendant une mission. La remontée **ralentit** (−50 %) au lieu de s'arrêter, et ne fait jamais perdre d'argent déjà gagné. Le joueur va sur place, appuie, une **mini-cinématique RP de 10 à 15 s** (passable) montre la réparation, puis petite prime et XP. 5 types au lancement : télésiège, téléski, dameuse, canon à neige, coupure de courant au village. | Phase U4 |
| 5 | **Système de pistes** : qu'est-ce qui ne va pas pour toi ? (le tracé, les couleurs, la démolition, le rendu, les skieurs ?) | J'ai besoin de ta réponse en 2 ou 3 phrases. Ma proposition par défaut : pistes **pré-tracées** à débloquer (le joueur choisit la couleur et l'ordre) au lieu du tracé libre, plus belles (bords damés, balises, sapins, panneaux), et skieurs qui suivent vraiment la piste. | Phase U3 |
| 6 | **Grande refonte des emplacements de construction** : que veux-tu changer ? | Proposition par défaut : des **zones nettes et nommées** (front de neige, village, altitude), plaques espacées d'au moins 45 studs (règle Gemini PRINCIPES_MAP), aucun chevauchement, trajets courts entre les plaques d'une même étape. Plan dessiné vu de dessus, montré avant tout code. | Phase U3 |
| 7 | **Récompenses de l'histoire** liées à la boutique | Chaque chapitre donne un **objet exclusif** de la boutique (tenue, skis, décor, enseigne) qu'on ne peut pas acheter, plus un coffre gratuit. Conforme à D11 : jamais d'argent continu, jamais de multiplicateur. | Phase U5 |
| 8 | **PNJ en vrais personnages Roblox** | Oui : avatars R15 (HumanoidDescription) avec animations gratuites de Roblox, 40 à 60 PNJ visibles au plus, PNJ lointains simplifiés pour tenir la PS5. Les personnages de l'histoire (Émile, Marcel, Léa, Lina, Darmont) gardent un look unique fait par l'Art. | Phase U4 |
| 9 | **Robux et moins de 16 ans** (déjà connu) | À trancher au lancement : cosmétiques et coffres avec chances affichées seulement ; ouvrir aux moins de 16 ans demande 1 000 Robux remboursables, que tu as choisi de ne pas payer pour l'instant. | Phase U6 |
| 10 | **Formulaire des amis** | Dès qu'il est rempli, je l'intègre : les priorités de U1 à U4 peuvent bouger. | — |

**Contradictions signalées (non corrigées de moi-même)** :
- `CLAUDE.md` et la règle d'économie du 7 décembre fixent **2 agents au plus** ; le mode Ultra en demande 4. Il faut ta décision (point 1) puis la mise à jour de `CLAUDE.md`.
- D13 prévoit des **cinématiques doublées en anglais** alors que la règle interdit toute dépense : sous-titres seuls au lancement, voix plus tard (outil gratuit ou décision de ta part).
- Le **jour/nuit existe déjà** (vraie nuit, admin R3, musique en fondu) : la demande « transition jour/nuit » est comprise comme une **transition plus belle et visible** (coucher de soleil, lumières qui s'allument une à une), pas un nouveau système.
- Les **dates** annoncées ce soir (lancement en 1 à 2 semaines) sont trop courtes avec les nouveaux retours : voir l'estimation plus haut.

---

## 1. Ce que change le mode Ultra

| Avant | Ultra |
|---|---|
| 2 agents au plus, Sonnet pour les petites tâches | **4 couloirs** en parallèle, Opus effort haut partout |
| Test Play seulement aux jalons | **Play à la fin de chaque lot** + `RunAll` |
| Relecture QA parfois | **Relecture par un 2e agent pour les systèmes sensibles seulement** (sauvegarde, argent, missions, boutique) ; rien pour les textes, couleurs, sons (DEC-071 point 5) |
| Un chantier à la fois | Chaque lot dans **son worktree**, fusion dans `prototype-d3` après Play vert : le jeu reste **publiable à tout moment** |

**Les 4 couloirs**

| Couloir | Agent(s) | Fichiers dont il est propriétaire |
|---|---|---|
| A. Code du jeu | lead-luau-developer | `src/` (hors `src/client/UI/`), tests unitaires |
| B. Interface et prise en main | ui-ux | `src/client/UI/`, `docs/ui/` |
| C. Art, PNJ, animations | art-blender-artist | `assets/`, `tools/blender/`, fiches d'import |
| D. Contenu | game-economy-designer **ou** narrative-designer (un à la fois) | `docs/design/`, valeurs `Economy*` ; `docs/narrative/` |
| Barrière | qa-engineer | relectures, tests Play, `tests/manual/`, rapports |

Le QA ne compte pas comme un couloir de production : il passe d'un lot à l'autre. Deux agents ne touchent jamais les mêmes fichiers (`.claude/rules/file-ownership.md`). Le Studio Director (moi) enchaîne, arbitre, fait les imports Studio et les Play de jalon.

---

## 2. Les phases jusqu'au lancement

Légende : **h** = heures de travail des agents (toutes personnes confondues). Les jours supposent 4 couloirs et ton rythme de tests actuel.

### Phase U0 : correctifs du test du soir et fondations (≈ 12 h, jour 1)

| Tâche | Agent | Parallèle |
|---|---|---|
| Skieurs de la Fête qui ne passent pas devant le guichet | Lead | A |
| Compteurs « gagner N skieurs » qui repartent de zéro à la reconnexion (toutes les missions, pas seulement la 7.3) : compteur sauvegardé | Lead | A |
| Vérifier en Play les correctifs dameuse de ce soir (toutes les pistes damées, compteur d'état, saccades) et la démolition de piste à la manette | QA | Barrière |
| Intégrer **RateLimiter** et **FeatureFlags** (Gemini V2, versions texte) sur les Remotes existants, flags éteints | Lead | A (après les 2 bugs) |
| Import Studio des modèles Embellir, poste de secours niv. 2-3 et patineurs (déjà générés) | Studio Director | — |
| Atelier « arbre » avec toi (point 2) et réponses aux points 3 à 6 | Studio Director + toi | — |

**Jalon PS5 n° 1** : correctifs vérifiés, publication, ton test rapide.

### Phase U1 : les 10 premières minutes (≈ 26 h, jours 2 à 4)

| Tâche | Agent | Parallèle |
|---|---|---|
| Spec du **carrousel de prise en main** après la cinématique : 4 cartes très courtes (1. améliorer un bâtiment augmente sa beauté ; 2. la ligne bleue : améliorer = plus de visites et plus d'argent, et il faut monter la capacité ; 3. l'arbre de compétences en 10 s ; 4. « c'est parti »), animées, passables, revoyables dans Paramètres | ui-ux | B |
| Code du carrousel (cartes animées, illustrations prises en jeu) | ui-ux | B |
| **Courir** en poussant le joystick à fond (DEC-071) + **vitesse ×2** du début + **« Y aller » en trajet rapide** | Lead | A |
| **Tuto guidé « point par point » refait** pour stimuler le joueur ; les petits objets améliorables (transat, banc…) n'y sont plus montrés (DEC-073) | ui-ux + Economy | B, D |
| **Textes à l'écran plus agréables** : nouveau style des messages (cartes arrondies, icône, apparition douce), file unique, hauteur automatique, plus jamais de chevauchement ni de texte coupé | ui-ux | B |
| **Refonte du style « Carnet d'Émile » (DEC-076)** : toutes les interfaces en papier crème, cuir brun, coins en laiton, écriture manuscrite ; emplacements de la planche 101, tout plus petit ; barres de réputation et de niveau ; argent en billet vert (DEC-081) | ui-ux + Art (textures, icônes) | B, C |
| Courbe des distances du début : rapprocher les premières plaques (avec la refonte U3) | game-economy-designer | D |
| Relecture + Play du parcours « nouveau joueur » | QA | Barrière |

**Jalon PS5 n° 2** : test avec tes amis + leur formulaire (porte G2 : 10 minutes sans aide).

### Phase U2 : une progression qui donne envie (≈ 34 h, jours 3 à 7)

| Tâche | Agent | Parallèle |
|---|---|---|
| **Nouveaux effets de l'arbre** (après l'atelier) : effets visibles, paliers tous les 3 achats, signatures plus tôt, simulation | game-economy-designer | D |
| Écran de l'arbre : avant → après, son, animation, aperçu de l'effet | ui-ux | B |
| Branchement des effets visibles dans le monde | Lead | A |
| **Niveaux des bâtiments principaux du village** (boutique, café avec terrasse, restaurant…) : 3 niveaux chacun, même logique que l'école et l'hôtel | Economy (prix) puis Art (modèles) puis Lead | D, C, A |
| **Plusieurs hôtels** dans le village, même schéma d'amélioration | Economy, Art, Lead | D, C, A |
| **Dameuse améliorable** (vitesse, largeur damée, confort) | Economy puis Lead | D, A |
| **La beauté qui rapporte vraiment** : effet clair et visible de la beauté (« +4 beauté » = quoi ?), affiché dans le jeu (DEC-073) | Economy puis ui-ux + Lead | D, B, A |
| Fin de l'étape Embellir, poste de secours niv. 1-3, montée en beauté du téléski d'Émile (déjà validés) | Lead, Art | A, C |

### Phase U3 : le monde et la construction (≈ 40 h, jours 5 à 10)

| Tâche | Agent | Parallèle |
|---|---|---|
| **Plan de la refonte des emplacements** (vu de dessus, zones, distances), montré avant code | Economy + Studio Director | D |
| Refonte de la carte et des emplacements dans `BuildMountain` et la Config | Lead | A |
| **Pistes en 2 systèmes** (DEC-073) : tracé libre gardé en bas ; **pistes rouges et noires déjà dessinées** plus haut, avec un vrai level design, à débloquer et à améliorer | Economy (spec) puis Lead + Art | D, A, C |
| **Pistes plus belles** : fin des bords moyens et de l'aspect cubique, bords damés, balises, panneaux, sapins, filets, lumières de nuit, traces, **portique de départ** ; **effets de neige autour des skieurs** | Art + Lead | C, A | Référence de largeur : la piste de la planche 101 (DEC-076). Planches 133 et 133_v2 : pistes larges, filets rouges, panneaux Bleue/Rouge/Noire, arche de départ, banderoles sans marque, éclairage de piste de nuit.
| **Portique de départ au bout d'une file d'attente réaliste** (poteaux rouges et cordons), **2e paiement au portique, en plus du forfait au guichet, débloqué tard (proposé : avec les pistes rouges et noires du haut, vers le chapitre 5)** (DEC-078, planche 115) ; montant et moment simulés par l économie : file et passage des skieurs, encaissement, portique en 3 paliers, retour visuel du paiement | Lead + Art + ui-ux | A, C, B |
| **Plaque d'achat unique** façon palier 3 de la planche 116 (sculptée, laiton, lanternes, prix en €) pour toutes les plaques, dès le début ; **pas au sol de guidage inchangés** (DEC-079) | Art + Lead | C, A |
| **Télésièges animés** (sièges qui tournent, pinces, poulies, skieurs assis) et téléski animé | Art (modèles) + Lead (mouvement) | C, A |
| Niveaux et beauté du télésiège (planche 67) | Art + Lead | C, A |
| **Éclairage de nuit** et **transition jour/nuit** soignée (coucher de soleil, lumières qui s'allument une à une, ciel) ; DEC-082 : jour doré, soir orangé, nuit bleutée avec lanternes et fenêtres ambre (planches 132 v1 à v3) | Lead | A |
| Relecture perfs PS5 du nouveau monde | QA | Barrière |

**Jalon PS5 n° 3** : nouvelle carte, pistes, progression, nuit.

### Phase U4 : la vie et l'immersion (≈ 44 h, jours 8 à 13)

| Tâche | Agent | Parallèle |
|---|---|---|
| **PNJ en avatars Roblox** (R15, tenues de ski variées), **moins nombreux mais avec des routines d'animation**, monde qui reste vivant (DEC-073). Tenues d après les planches 117 à 130b (122-123 : guides des animations des clients et de Léa ; 124b : mécanicien des pannes). **Moniteur de ski** habillé d après la planche 117 avec des vêtements du catalogue Roblox (DEC-079) | Lead + Art | A, C |
| **Animations** : les 30 animations satisfaisantes (liste validée le 8/12 + ajouts Gemini), animations des PNJ (faire la queue, s'asseoir, applaudir, tomber dans la neige, se réchauffer…), via les outils gratuits de Roblox (Animation Editor, `generate_animation` de Studio si disponible) | Art + ui-ux (animations d'interface) | C, B |
| **RP du guichet** (storyboard Gemini tâche 6, passable) | Lead + ui-ux | A, B |
| **Pannes + cinématiques RP de réparation** (5 types, point 4) | Narrative (scénarios) puis Lead | D, A |
| **Histoire plus présente** : une petite cinématique (8 à 15 s) aux moments clés de chaque chapitre, Lina, cinématique « L'alliance », les 7 cinématiques des chapitres 2 à 7 pas encore codées | Narrative puis Lead | D, A |
| **Nouvelle cinématique d'ouverture** : présentation cinématographique et animée en 3D de l'histoire, ambiance calme (DEC-073) | Narrative + Lead | D, A |
| **Plus de musique** : 8 à 12 pistes gratuites de Roblox par style, **mode Auto** (par défaut) et **mode playlists** au choix dans Paramètres (DEC-073) et les sons manquants (liste SONS de Gemini) | Studio Director + Lead | — |

**Jalon PS5 n° 4** : immersion (PNJ, animations, pannes, cinématiques).

### Phase U5 : MàJ 1 et MàJ 2 dans le lancement (≈ 40 h, jours 11 à 15)

Ordre fixé par la relecture Gemini : **rien n'est collé tel quel**, tout passe par la sauvegarde existante (centimes entiers, verrou de session).

| Tâche | Agent | Parallèle |
|---|---|---|
| Recaler les prix de la boutique, des coffres, de l'album et des 8 raretés sur la vraie courbe de revenu ; retirer les objets sans mécanique | game-economy-designer | D |
| **MàJ 1** : CoffreService, BoutiqueJourService (versions texte Gemini corrigées : remboursement en cas d'erreur, album crédité) + **récompenses exclusives de l'histoire** (point 7) | Lead | A |
| Écrans boutique, coffres, ouverture animée, album ; **icônes manquantes** (étoile à la place du vrai logo, DEC-073) | ui-ux | B |
| Modèles des coffres et des objets cosmétiques | Art | C |
| **MàJ 2** : quêtes (réclamation automatique avant le reset), VIP (renommer l'inspecteur, gains bornés), classements (noms en cache), courses (gain à la 1re médaille seulement, abandon après 3 min, portes détectées par le serveur sur les vraies pistes) | Lead | A |
| Codes promo (montants recalés) | Economy + Lead | D, A |
| Relecture sécurité de toutes les nouvelles Remotes, achats et sauvegarde | QA | Barrière |

**Jalon PS5 n° 5** : boutique, coffres, quêtes, courses.

### Phase U6 : préparer et faire le lancement (≈ 24 h + Fable, jours 15 à 18)

| Tâche | Agent | Parallèle |
|---|---|---|
| Robux (cosmétiques, coffres avec chances affichées) : **ta validation** | Economy + toi | D |
| Miniature, icône, trailer (storyboard Gemini corrigé), descriptions FR/EN | Art + Narrative | C, D |
| Sécurité, sauvegardes, perfs PS5 (checklist TESTS_QA de Gemini) | QA | Barrière |
| Chantiers Fable 1 à 5 de D14 (revue complète, simulateur d'économie, histoire, testeur automatique, dernière revue) : **seulement avec ton accord et un budget** | Fable | — |
| Porte G2 externe (5 testeurs, 10 min sans aide), maturité du contenu, chat console désactivé | QA + toi | — |
| Publication : **toi** (Alt+P) | toi | — |

**Jalon PS5 n° 6** : version candidate au lancement.

---

## 3. Après le lancement : vers 100 % (≈ 4 à 5 semaines)

| MàJ | Contenu | Durée estimée |
|---|---|---|
| MàJ 3 | Grande montagne (2e vallée, « La vallée de Lina », télécabine), base bâtiments Gemini tâche 29 sans son chapitre 8 | 5 à 6 jours |
| MàJ 4 | Sommet immense (budget PS5 Gemini tâche 30), chapitres 8 à 10 (Lueur, Grotte de Cristal) | 6 à 7 jours |
| MàJ 5 | Vie de station : événements surprises, météo (sans Poudreuse ×3), bulles d'envie, **compagnons (pets)** | 5 jours |
| MàJ 6 | Prestige et social : visites, cadeaux, classements avancés | 4 à 5 jours |
| MàJ 7 | Vallées solo, neige physique (effets de damage), événements saisonniers, pass de saison | 5 à 6 jours |
| En continu | Engins de déplacement (skis, motoneige, motoneige (DEC-073)), vue première personne dans les bâtiments, mini-jeux | — |

Chaque MàJ suit le même cycle : spec, 4 couloirs, Play, relecture, ton test PS5, publication.

### Objectif « 100 % fidèle aux planches » (consigne de Mathis, 2026-12-09)
Pour la version à 100 %, presque tous les petits objets et petits détails des planches de `assets/references/objets/` sont modélisés en jeu (lampadaires, guirlandes, panneaux, filets, souches, rochers, tasses, plateaux, outils, décorations d'événements, etc.).

**Estimation honnête**
- Volume : environ 130 planches. En retirant ce qui existe déjà (kit phase 3, village, grand chalet, lot 1 de l'arbre), il reste **≈ 350 à 450 petits objets** à faire.
- Rythme mesuré : un lot de 14 objets de l'Art prend ≈ 20 min de modélisation, mais ≈ 1 h 30 en tout avec l'import, la pose en jeu, les captures et la relecture.
- Total : **≈ 30 lots, soit 45 à 60 h d'Art** + **≈ 20 h de Lead** (poses, lumières jour/nuit, effets) + **≈ 10 h de QA** (mesures PS5 et mobile) → **≈ 75 à 90 h d'agents, ≈ 2 à 3 semaines** en parallèle des MàJ.
- Calendrier : **avant le lancement**, seulement les objets des 10 premières minutes, du front de neige et des pistes (≈ 100 à 120 objets, dans U3 et U4). **Le reste après le lancement**, en lots réguliers avec les MàJ 3 à 7.

**Limites de performance PS5 (et mobile)**
- Roblox ne publie aucun budget officiel pour la PS5 : il faut mesurer (mémoire, images par seconde) à chaque gros lot.
- Budget actuel : ≤ 2 000 instances par station et ≤ 24 lumières par vallée (TechnicalArchitecture §6). Des centaines de petits objets par vallée feraient exploser ce budget si chacun était une pièce à part.
- Règles qui rendent l'objectif possible :
  1. **Réutiliser les mêmes maillages** : un même objet posé 50 fois coûte presque comme un seul.
  2. **Petits objets légers** : 100 à 800 triangles, sans collision, sans requête, sans ombre portée.
  3. **Grouper les détails** d'un même coin en un seul maillage, par exemple une table, sa nappe et ses tasses.
  4. **Masquer côté client les détails lointains** (au-delà de ≈ 150 à 300 studs) et garder le streaming.
  5. **Lumières** : la plupart en matière Neon, sans vraie lumière ; les vraies lumières restent sous le quota.
- Risque assumé : si la mesure PS5 est mauvaise, certains détails n'apparaissent qu'en qualité graphique haute, et les plus petits restent dans les cinématiques seulement.

**Ressources gratuites d'abord (DEC-083, Mathis, 2026-12-09)** : pour le kit de petits objets, on part de ressources gratuites et on ne modélise nous-mêmes que ce qu'on ne trouve pas, ou ce qui doit être unique (personnages de l'histoire, objets d'Émile, bâtiments, objets de l'arbre).
- Sources : Creator Store de Roblox (modèles gratuits), packs CC0 (Kenney, Poly Haven, Quaternius).
- Règles :
  1. **Supprimer tous les scripts** cachés dans les modèles (Script, LocalScript, ModuleScript, à toute profondeur) avant de les garder.
  2. **Vérifier la licence** : usage commercial autorisé (CC0 ou équivalent), noté pour chaque objet dans `assets/THIRD_PARTY.md` (source, auteur, licence, lien).
  3. **Recolorer au style du jeu** : palier 1 en couleurs bois (DEC-077), lumière dorée (DEC-082), palette de l'ART_BIBLE ; aucun logo ni nom de marque (DEC-050).
  4. **Surveiller les polygones** pour la PS5 : mêmes budgets que nos modèles (100 à 800 triangles pour un petit objet), sinon simplifier dans Blender.
  5. Jamais de modèle copié d'un autre jeu, ni de ressource dont l'origine est douteuse.
- Accords : chaque série de téléchargements est listée (fichier, source, taille) et validée par Mathis. L'insertion dans le place passe par MET_Sandbox avec son accord, comme pour nos imports.
- Effet sur l'estimation : si ≈ la moitié des objets vient de packs gratuits, l'Art passe de 45-60 h à ≈ 30-40 h (recoloration, nettoyage et allègement restent à faire).

**Méthode des kits pour tout le jeu (DEC-084, Mathis, 2026-12-09)** : on crée beaucoup de **kits d'assets réutilisables** (murs, toits, balcons, fenêtres, portes, cheminées, escaliers, clôtures, enseignes vierges, lampadaires, mobilier de terrasse, décor de forêt, éléments de piste), puis on les réutilise et on les remodèle (proportions, couleurs, combinaisons) pour créer encore et encore.
- **Priorité : agrandir et améliorer le village** (nouvelles maisons, rues, places, boutiques) à partir des kits plutôt que de modèles uniques.
- Chaque kit : pièces sur une grille commune (même échelle, même pivot au sol, mêmes points d'accroche), palette de l'ART_BIBLE, variantes par palier (palier 1 bois, DEC-077), une planche de présentation et une fiche d'import.
- Réutiliser les mêmes maillages est aussi la meilleure économie pour la PS5 (voir les limites ci-dessus).
- Les ressources gratuites (DEC-083) peuvent entrer dans un kit, après nettoyage et recoloration.

---

## 4. Estimation globale

| Phase | Heures agents | Jours (calendrier) |
|---|---|---|
| U0 correctifs + fondations | 12 | 1 |
| U1 10 premières minutes | 26 | 3 |
| U2 progression | 34 | 5 (chevauche U1 et U3) |
| U3 monde et construction | 40 | 6 |
| U4 vie et immersion | 44 | 6 (chevauche U3 et U5) |
| U5 MàJ 1 et 2 | 40 | 5 |
| U6 lancement | 24 + Fable | 3 |
| **Total jusqu'au lancement** | **≈ 220 h** | **≈ 16 à 18 jours** → **vers le 26 décembre** |
| MàJ 3 à 7 | ≈ 180 h | ≈ 25 à 30 jours → **fin janvier, début février** |

Ce qui peut faire glisser les dates : ton rythme de tests PS5 (chaque jalon attend ton retour), la limite hebdomadaire de ton abonnement (Ultra la repousse, sans la supprimer), et les réponses aux points 5 et 6, qui fixent la taille des refontes de la carte et des pistes.

---

## 5. Par quoi commencer (ma proposition)

**Jour 1, en parallèle :**
1. Couloir A (Lead) : skieurs hors guichet + compteurs de missions sauvegardés, puis RateLimiter et FeatureFlags.
2. Couloir B (ui-ux) : spec du carrousel de prise en main et du nouveau style des messages (document seulement, montré avant code).
3. Couloir D (game-economy-designer) : maquette de l'atelier « arbre » (les 7 branches avec, pour chaque compétence, l'effet visible proposé), à voir avec toi.
4. QA : vérification en Play des correctifs dameuse de ce soir.
5. Moi : import des modèles Embellir déjà prêts.

Dès que tu valides ce plan et réponds aux points 1 à 4, je lance le jour 1.
