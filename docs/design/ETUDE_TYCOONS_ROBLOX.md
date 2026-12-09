# Étude — Le début des tycoons et simulateurs Roblox, et un nouveau début pour Mountain Empire

Propriétaire : game-economy-designer · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-07 (v3 : DEC-046 et DEC-047 reportés : patience au guichet, cadeau du jour, boutons à deux voies) · Statut : **étude (générée) ; ses propositions sont tranchées par DEC-043 à DEC-047**. Les valeurs retenues sont dans `docs/design/ARBRE_COMPETENCES_XP.md` (§3) et `src/shared/Config/EconomyProgression.luau` ; en cas d'écart, ces deux documents l'emportent sur cette étude.
Origine : test du créateur sur PS5 (2026-12-07) : « 5 minutes sans rien faire », consignes incomprises, interface et menu de construction peu engageants, cinématique trop lente, pas de PNJ modélisés ni de sons, « ça ne ressemble pas au gameplay de base des tycoons Roblox ». Complément du créateur (même jour) : 3 captures d'un tycoon de manoir à boutons qu'il aime (`assets/references/tycoons/`, README) et ses demandes (récompense quotidienne, faisceau de guidage, revenu par seconde visible, icônes et peu de texte, beaucoup de petits achats, modes « vitesse » et « ×2 argent ») : traitées au §4.10 et intégrées à la timeline du §4.3. Puis **DEC-041** et **DEC-042** (même jour : clients en croissance rapide, guichet tenu par le joueur puis employés, boosts gratuits, sous-améliorations, arbre de compétences ; synthèse `docs/reports/point-vision-progression-2026-12-07.md`) : §4.
Cadre : D1 à D14 (`docs/Decisions.md`), D11 (argent des clients seulement), GDD v1.4 §4, §10, §11, `docs/ui/HUD.md`, `docs/ui/PHASE3_UI.md`, `docs/narrative/CHAPITRE_01_HERITAGE.md`.

**Légende des sources.** **[Lu]** : page ouverte et lue le 2026-12-07. **[Extrait]** : vu seulement dans un résultat de recherche (la page refusait la lecture automatique). **[Calculé]** : déduit par moi de chiffres vérifiés. **[Supposé]** : connaissance générale ou hypothèse, non vérifiée en ligne. Aucune vidéo n'a été regardée : quand une vidéo est citée, c'est son résumé écrit.
**Règle respectée** : on étudie des mécaniques, jamais des assets, textes, interfaces ou noms d'autres jeux. La proposition du §4 réinvente l'exécution (plaques de Steve, empreintes bleues de la Lueur, Marcel).

---

## 0. En bref

1. Les tycoons Roblox qui marchent mettent le joueur **aux commandes en quelques secondes**, lui font **acheter quelque chose tout de suite** avec l'argent de départ, puis lui proposent **un achat abordable toutes les 20 à 40 s** au début, **toujours visible dans le monde**, montré par une **flèche au sol ou un personnage**, jamais par un menu.
2. Notre début actuel fait l'inverse : cinématique de 39 s (prologue prévu de 69 s), premier achat à 0:50 avec un **outil de tracé**, puis **3 min 06 s sans achat utile** (on attend 45 € pour la location à 10 €/min). Simulé : **3 achats en 5 min**, écart médian **113 s**. C'est exactement les « 5 minutes sans rien faire ».
3. Proposition « hybride » chiffrée et simulée, avec les demandes du créateur du 2026-12-07 (captures d'un tycoon de manoir), **DEC-041** (clients en croissance rapide) et **DEC-042** (le joueur encaisse lui-même, puis embauche) : **43 boutons au sol**, dont **9 dans la 1re minute** (1er achat à **0:10**, station ouverte à **0:14**) ; chaque skieur est visible et **servi d'une pression au guichet** ; **Léa, la caissière, est embauchée à 5:09** (1er grand achat, 30 €) ; un achat toutes les **22 à 24 s** jusqu'à 10 min ; **construction libre et arbre de compétences à 12:41**. Skieurs servis : **1/min** à la 1re minute, **11/min** à 10 min, **31/min** à 25 min, grâce à trois débits qui se répondent (arrivées +28 % par palier, téléski +25 %, guichet). Encore 2 à 3 achats par minute à 20-25 min. Détail au §4.3.
4. **D11 est tenue** : l'argent vient seulement des skieurs servis ; personne au guichet = 0 € ; le revenu affiché en bas à gauche est **le revenu réel des skieurs** (mesuré) ; primes et cadeaux **< 18 %** des revenus (38 % aujourd'hui). Les boosts sont **gratuits seulement** (« Fête de la station » ×2 sur les dépenses des skieurs, skis de fond) ; leur version Robux est suspendue (D11 en vigueur).
5. À faire trancher avant d'appliquer : cinématique de 8 s (**contredit D12**) ; ≈ 12 min 40 sans placement libre (D4) ; **plafond de skieurs** dépassé à **9:48** (40) et **14:51** (80) : au-delà, tous paient mais seuls les plus proches sont affichés ; **rythme** (le télésiège de l'alpha commence à 13:44 au lieu de ≈ 1 h 40, ≈ 4 500 € gagnés en 25 min).

---

## 1. Les jeux étudiés

### 1.1 Pourquoi ces jeux
Les classements publics de tycoons ne concordent pas **[Extrait]** (pocketgamer, thespike, creation.dev, adellion, primagames : listes 2024-2026, méthodes différentes). J'ai retenu les jeux qui reviennent le plus et dont le début est documenté, en deux familles.

| Jeu | Famille | Popularité (instantanés, à prendre comme ordres de grandeur) |
|---|---|---|
| Steal a Brainrot | Boutons (tapis roulant + base qui produit) | Record de **25,4 M** joueurs simultanés en octobre 2025 ; ≈ 30 Md de visites **[Extrait]** (pocketgamer.biz) |
| Grow a Garden | Simulateur (planter, vendre) | **21,3 M** simultanés en juin 2025 ; ≈ 32 Md de visites **[Extrait]** (gamesradar, pocketgamer.biz) |
| Car Dealership Tycoon | Boutons + activité (conduite) | Chiffres non trouvés |
| War Tycoon / Military Tycoon | Boutons (droppers, collecteur) | Chiffres non trouvés ; cités dans les listes « meilleurs tycoons » **[Extrait]** |
| Mega Mansion Tycoon | Boutons | **1,36 Md** de visites, pic 15 K (février 2025) **[Extrait]** (rowatcher) ; début non documenté |
| Theme Park Tycoon 2 | Construction libre (parc d'attractions) | **1,63 Md** de visites, pic 18 K (juillet 2025) **[Lu]** (rowatcher) |
| Restaurant Tycoon 3 | Construction libre + activité (cuisine) | Sorti en janvier 2025, pic **66 K** (août 2025) ; visites 233 M ou 401 M selon la même page **[Lu]** (rowatcher) |
| Retail Tycoon 2 | Construction libre (magasin) | Chiffres non trouvés ; souvent n° 1 des listes **[Extrait]** |
| My Restaurant! | Construction libre + service manuel | Chiffres non trouvés |

### 1.2 Famille « tycoon à boutons »

**Car Dealership Tycoon** **[Lu]** (allthings.how)
- *60 premières secondes* : terrain vide avec quelques **pads verts au sol** (nom + prix). Marcher dessus achète. **Des flèches vertes au sol montrent le prochain pad abordable.** Premier pad « Floor 1 » à 3 500 $.
- *10 premières minutes* : une série de 9 pads (1 000 à 6 000 $, total 27 200 $), puis un 2e lot (41 700 $). Chaque lot débloque une voiture (« CAR UNLOCKED ») ; un message annonce « dealership 50 % completed ». Le tutoriel se termine par une **activité** : conduire au-delà de 65 mph (« TUTORIAL DONE! EARN MONEY! » + badge).
- *Rythme* : prix des pads connus, revenu par seconde non trouvé : **écart entre achats inconnu**.
- *Récompenses* : le bâtiment se construit pad après pad, notification de déblocage, pourcentage d'avancement, badge.
- *Menu de construction* : aucun pendant le début (tout est pad) **[Supposé** pour la suite**]**.
- *Cinématique* : aucune mentionnée.

**War Tycoon (même famille que Military Tycoon)** **[Lu]** (allthings.how) ; Military Tycoon **[Extrait]**
- *60 premières secondes* : terrain vide, bouclier au point d'apparition, presque pas d'argent. **Le 1er producteur est manuel** : on appuie sur E pour produire, jusqu'à payer le 1er achat (**10 $**). Le 2e producteur (**30 $**) est automatique.
- *10 premières minutes* : producteurs 70 $, 300 $, 400 $, puis murs (20 $, 30 $). « Quelques minutes » pour toute la séquence.
- *Récompenses* : l'argent s'accumule dans un **distributeur à toucher** pour encaisser (piège connu : le tutoriel « semble bloqué » quand l'argent n'est pas encaissé).
- *Tutoriel* : un **PNJ (sergent) trace des flèches vertes au sol** et donne les consignes dans un ordre fixe, avec un **compteur de progression** à l'écran. Military Tycoon : « flèches au sol vers l'achat abordable » **[Extrait]**.
- *Cinématique* : aucune mentionnée.

**Steal a Brainrot** **[Lu]** (allthings.how, rblxguide)
- *60 premières secondes* : **100 $** au départ ; un tapis roulant fait défiler des personnages à acheter ; le 1er coûte **25 $** et rapporte **1 $/s** (rentabilisé en **25 s** **[Calculé]**). Le tutoriel enchaîne « va acheter… » puis « va encaisser ton argent ! ».
- *10 premières minutes* : acheter, poser dans sa base, revenir **encaisser sur une plaque « Collect »** qui affiche le montant accumulé ; les 3 premiers achats atteignent le palier suivant en **≈ 8 min**.
- *Récompenses* : étiquette de montant qui grossit, encaissement, rareté.
- *Menu* : aucun (achat par invite près de l'objet). *Cinématique* : aucune mentionnée.

**Grow a Garden (simulateur)** **[Lu]** (allthings.how)
- *60 premières secondes* : 2 parcelles vides et **20 ¢** ; une **bannière en haut** dit la seule chose à faire (« parle au vendeur ») ; 2 graines à **10 ¢**, achat en un clic sans confirmation ; la plante pousse en **≈ 7,6 s** ; la vente rapporte **62 ¢** (**× 3,1 en moins d'une minute** **[Calculé]**).
- *10 premières minutes* : boucle planter → récolter → vendre → racheter ; stock du vendeur renouvelé **toutes les 5 min** (raison de revenir).
- *Menu* : boutique simple, un bouton par graine. *Cinématique* : aucune mentionnée.

**Tycoon de manoir (référence du créateur, nom non noté)** **[Vu sur 3 captures]** (`assets/references/tycoons/`)
- *Boutons* : des dizaines de plaques colorées au sol, en grille ; une **traînée lumineuse part des pieds de l'avatar vers la plaque suivante**.
- *Argent* : en bas à gauche, le solde en gros (« 959 ») et, au-dessus, le **revenu par seconde** en petit (≈ 20 par seconde au départ) ; à chaque achat, une bannière en haut : « ton nouveau revenu est de 21 par seconde » (**+1 par seconde par achat**, soit +5 % : chaque bouton fait monter un chiffre).
- *Interface* : colonne d'**icônes à gauche** (boutique, missions, couronne VIP, paramètres), **offres payantes à droite** (vitesse supplémentaire, packs), petites icônes près du solde (×2, calendrier, cartes), un bouton « ? ». Presque pas de texte.
- *Récompenses quotidiennes* : fenêtre à l'arrivée, 5 jours : argent (1 000), « argent doublé 3 min », argent (15 000), « collecte automatique 5 min », voiture surprise ; compteur de série et de record ; un bouton « passer 1 jour » et un « + » à côté du solde (probablement payants **[Supposé]**).
- *Ce qu'on en retient* (mécaniques, sans rien copier) : guidage au sol, revenu par seconde visible et qui monte à chaque achat, calendrier de retour, icônes au bord. *Ce qu'on ne reprend pas* : achats d'argent, « passer un jour », multiplicateurs payants (D11, DEC-009, §4.10).

### 1.3 Famille « construction libre »

**Theme Park Tycoon 2** **[Lu]** (playpatch, rowatcher) ; **[Extrait]** (progameguides, sportskeeda, earnaldo)
- *60 premières secondes* : terrain plat avec une entrée ; **première action conseillée : poser un chemin depuis l'entrée** (sans chemin, aucun visiteur n'entre).
- *10 premières minutes* : « construis **un manège complet** avant de t'agrandir » ; un premier manège bon marché près de l'entrée (prix cités de 250 à 1 500 $ selon les guides : **non fiable**), puis stand de nourriture et toilettes.
- *Rythme* : on économise pour chaque manège (écart inconnu, plutôt long **[Supposé]**).
- *Récompenses* : visiteurs qui entrent et paient, note du parc, montagnes russes qu'on dessine soi-même.
- *Menu* : catalogue par **catégories** (manèges doux, intenses, montagnes russes, aquatiques, transports) **[Extrait]**.
- *Tutoriel, cinématique* : non trouvés.

**Restaurant Tycoon 3** **[Lu]** (DevForum, rowatcher) ; **[Extrait]** (sportskeeda, deltiasgaming)
- *60 premières secondes* : on choisit **une parcelle gratuite** sur la carte et on commence à bâtir.
- *10 premières minutes* : **on cuisine soi-même** (couper, frire) pour les clients PNJ ; les clients notent **l'apparence et le service** ; monter de niveau débloque des plats.
- *Ce que dit le studio* : il suit des **entonnoirs d'onboarding** (analytics) pour voir où les joueurs se perdent ; « commencer simple, construire progressivement » **[Lu]**.
- *Menu, tutoriel, cinématique* : non trouvés.

**Retail Tycoon 2** **[Extrait]** (deltiasgaming, gamingroute)
- *60 premières secondes* : **tutoriel facultatif**, puis on réclame un terrain. Un guide conseille de « vider le magasin de départ et le reconstruire au minimum » : il y aurait donc **un magasin de départ déjà fait** **[Supposé]**.
- *10 premières minutes* : rayons, caisse, achat du stock au quai de chargement, transport en camion, premiers clients qui paient à la caisse. Un blog juge le tutoriel « vraiment confus ».

**My Restaurant!** **[Extrait]** (progameguides, roonby **[Lu]** pour My Restaurant 2)
- *Début* : on **sert soi-même les premiers clients** (se placer à côté, appuyer sur E) ; un client toutes les **8 à 18 s** au 1er étage ; puis on **embauche** pour automatiser. Quêtes affichées sur le côté, qui donnent argent et expérience.

### 1.4 Concurrents « station de ski » sur Roblox
Il existe de petits jeux du thème **[Lu/Extrait]** : « My Ski Resort Tycoon » (alpha, pistes et remontées libres, déconseillé sur mobile, 16 Go de RAM demandés), « Ski Resort Tycoon », « Mountain Architect » (en pause pour une suite). Aucun chiffre de fréquentation trouvé ; aucun ne semble grand public **[Supposé]**. La place est libre pour un tycoon de ski **accessible sur console et mobile**.

### 1.5 Limites honnêtes de la recherche
- Les sites de guides (sportskeeda, deltiasgaming, progameguides, fandom) refusaient souvent la lecture automatique : plusieurs points ne viennent que des extraits.
- **Aucune source ne donne le temps réel entre deux achats** dans ces jeux. Les rythmes chiffrés du §2 viennent du DevForum (développeurs) et de mes calculs.
- Les durées de cinématique d'ouverture de ces jeux ne sont documentées nulle part : je n'en ai trouvé **aucune mention** ; je suppose qu'elles sont absentes ou très courtes **[Supposé]**.

---

## 2. Les règles qui reviennent

| # | Règle | Ce qu'on observe | Sources |
|---|---|---|---|
| R1 | **Aux commandes en quelques secondes** | « Les FTUE qui font entrer vite dans le plaisir réussissent mieux sur Roblox » ; « les tutoriels longs et détaillés ennuient ». Avis d'éditeur : la chute se fait « presque toujours dans les 90 premières secondes ». Un développeur perd 30 % des joueurs dès la 1re minute. | Roblox *Design for Roblox* **[Lu]** ; RoWatcher (opinion, non chiffrée) **[Lu]** ; DevForum « Day 1 retention 23 % » **[Lu]** |
| R2 | **Premier achat tout de suite, avec l'argent de départ** | 100 $ → achat à 25 $ ; 20 ¢ → graine à 10 ¢ ; 1er pad dès l'arrivée ; 10 $ gagnés à la main. Conseil DevForum : un premier achat ou un terrain offert. | allthings.how (SaB, GaG, CDT, War Tycoon) **[Lu]** ; DevForum **[Extrait]** |
| R3 | **Premier achat rentabilisé en moins d'une minute** | 25 $ rapportant 1 $/s (25 s) ; 20 ¢ → 62 ¢ en moins d'une minute. | **[Calculé]** sur sources **[Lu]** |
| R4 | **Guider dans le monde, pas par du texte** | Flèches au sol vers le prochain achat **abordable** ; PNJ qui trace la route ; bannière d'une seule ligne ; garder l'indice **jusqu'à ce que l'étape soit faite** ; indices temporisés (exemple Roblox : la plupart des joueurs agissent en 10 s, surbrillance à 11 s). DevForum : « flèche » et « bouton qui brille » contre la confusion. | Roblox *Onboarding techniques* **[Lu]** ; allthings.how (CDT, War Tycoon) **[Lu]** ; DevForum **[Extrait]** |
| R5 | **Chaque achat se voit dans le monde, avec une animation** | Le bâtiment « se construit tout seul » : pièces qui arrivent une à une (tween de 1 s, 0,03 s entre deux pièces) ; notification de déblocage ; pourcentage d'avancement. Roblox : « chaque action doit produire une réponse claire, sinon le joueur croit à un bug ». | DevForum « Tycoon animations » **[Lu]** ; CDT **[Lu]** ; Roblox *Onboarding techniques* **[Lu]** |
| R6 | **Beaucoup de petits achats au début, puis ralentir** | « 12 boutons en 10 min » jugé peut-être lent ; un autre : « 50 boutons sur les 10 à 20 premières minutes » ; « d'abord un bon crochet, ensuite le grind ». Blog : quelques achats rapides au début, puis ralentir. | DevForum « tycoon progress rate » **[Lu]** ; creation.dev **[Extrait]** |
| R7 | **Manuel d'abord, automatique ensuite** | Producteur à la main puis automatique ; servir soi-même puis embaucher. | War Tycoon **[Lu]** ; My Restaurant **[Extrait]** |
| R8 | **L'argent se voit arriver** | Plaque « Collect » avec montant qui monte ; distributeur à toucher. Risque connu : argent non encaissé = joueur bloqué. | SaB, War Tycoon **[Lu]** |
| R9 | **Finir la prise en main par un moment de joie**, et montrer des objectifs courts, moyens et longs | Recommandation officielle : terminer par « un moment de joie conçu exprès » (récompense, animation, effets). | Roblox *Onboarding* **[Lu]** |
| R10 | **Mesurer l'entonnoir** | `LogOnboardingFunnelStepEvent` côté serveur ; exemple d'un tycoon de ferme : **≈ 70 % d'abandon** entre « entrer » et « planter la 1re graine ». | Roblox *Funnel events* **[Lu]** |
| R11 | **En construction libre, une première chose complète avant d'agrandir** | Chemin d'entrée puis **un** manège complet ; parcelle gratuite ; tutoriel facultatif ; magasin de départ (supposé). | playpatch **[Lu]** ; Retail Tycoon 2 **[Extrait]** |
| R12 | **Les boutons seuls lassent** : les joueurs veulent construire eux-mêmes | « Plutôt qu'une base préconstruite où l'on marche sur des plaques, laisser construire ses propres structures » ; Theme Park et Retail Tycoon cités comme « plus intéressants ». C'est l'argument de la formule **hybride**. | DevForum « What do you want to see in a tycoon » **[Lu]** |

Synthèse de travail (mes cibles, déduites de R1 à R6) : **contrôle du joueur ≤ 10 s**, **1er achat ≤ 15 s**, **1er argent reçu ≤ 30 s après l'ouverture**, **jamais plus de 30 s sans achat abordable** dans les 10 premières minutes, **écart moyen entre achats de 20 à 40 s**, prise en main finie par un moment de joie.

---

## 3. Comparaison honnête avec notre début actuel

Sources internes : GDD v1.4 §4 et §10.5 (simulation `economy_phase3_sim.py`, parcours conseillé), `Config/Cinematics` (arrivée de 39 s, courte 10 s), chapitre 1 §3 (prologue prévu de 69 s), HUD v0.2, rapport du test PS5.

| Repère | Aujourd'hui (simulé) | Genre (§2) | Écart |
|---|---|---|---|
| Contrôle du joueur | après **39 s** de cinématique (69 s prévus avec le prologue) | quelques secondes | × 4 à × 7 |
| 1er achat | **0:50**, après un outil de tracé (ouvrir la construction, choisir Piste, poser départ et arrivée) | ≤ 15 s, en marchant sur un bouton | × 3, et bien plus difficile |
| Ouverture ; 1er client payant | 1:30 ; **2:06** | argent dans la 1re minute | — |
| Achats en 5 min ; en 10 min | **3 ; 7** | ≈ 10 ; 12 à 25 | ÷ 3 |
| Écart médian entre achats (0-5 min) ; plus long | **113 s ; 228 s** (location à 45 € puis café à 100 €) | 20-40 s ; ≤ 30 s sans achat abordable | × 3 à × 7 |
| Revenu de la 2e à la 5e minute | 0 puis 10 €/min | achat rentabilisé en < 1 min | location rentabilisée en 2,5 min |
| Guidage | ligne d'objectif en haut à gauche, ligne du guide en bas, dialogues de Marcel, nom de mission, journal | une flèche au sol + une ligne | 4 couches de texte, aucune flèche dans le monde |
| Retour d'un achat | prévu (`GAME_FEEL`), mais sons non importés, PNJ non modélisés (constat du créateur) | animation de construction + son + chiffre qui monte | le retour manque |
| Fin de prise en main | aucune (le menu complet est là dès 0:00) | moment de joie | — |

**Où l'on perd le joueur, dans l'ordre**
1. **0:00-0:39 : on regarde sans jouer.** Une belle cinématique, mais avant tout contrôle. Sur Roblox c'est la zone la plus dangereuse (R1).
2. **0:39-1:30 : le premier geste est un outil de construction**, pas un achat. À la manette, il faut ouvrir un menu, choisir, viser un couloir, poser deux points, valider. C'est notre pilier (D4), mais c'est un mauvais premier geste : rien ne récompense avant 50 s.
3. **1:30-4:36 : le désert.** Le seul objectif affiché coûte 45 € ; on gagne 10 €/min (un skieur sur deux repart). Les décorations à 3 € sont abordables mais rien ne dit qu'elles servent. **C'est les « 5 minutes sans rien faire ».**
4. **4:36-8:24 : deuxième désert** (100 € de café), moins vide car le revenu double.
5. **Toujours : les consignes sont du texte loin de l'action**, sur un écran de télévision à 2-3 m. Le joueur PS5 doit lire 4 zones de texte et retenir 13 touches (fiche du test) avant d'avoir vu sa station vivre.
6. **Le menu de construction arrive trop tôt et en entier** (piste, remontées, bâtiments, 14 décorations, repères, couleurs, panneau de la station) : c'est un menu de milieu de partie montré à la 1re minute.

Ce qui est bon et qu'on garde : la vallée et les vestiges de Steve (une histoire de station qui renaît se prête parfaitement aux boutons), l'économie D11 propre, les bulles des skieurs (problème lisible), les étoiles, l'anti-blocage (valeur nette jamais sous 180 €).

---

## 4. Proposition : un début « hybride » de 12 à 13 minutes, des clients en croissance rapide et un guichet tenu par le joueur (DEC-041, DEC-042)

Cette section suit **DEC-041** et **DEC-042** (2026-12-07, synthèse `docs/reports/point-vision-progression-2026-12-07.md`) : chaque achat amène le suivant ; le but est d'attirer le plus de clients possible ; 1 à 2 skieurs au tout début, **chacun visible** ; **le joueur encaisse lui-même au guichet**, puis embauche des employés et les améliore ; un achat toutes les 20 à 40 s au début ; encore des choses à acheter à 20 min et au-delà ; boosts **gratuits seulement** ; **D11 reste** (l'argent vient des skieurs, rien d'automatique).

### 4.1 Principes
- **Phase « Réveil de la station » (0 à ≈ 12 min 40) : uniquement des boutons au sol**, deux visibles à la fois : un **chantier** et un **petit plus** (décor ou vestige de Steve, 2 à 15 €). Aucun menu de construction. Identique au clavier, au toucher et à la manette PS5 (D6).
- **Trois débits qui se répondent** (le cœur de la courbe rapide) ; quand l'un bloque, le problème se voit dans le monde et le bouton qui le règle est déjà là :
  - **« Faire venir du monde »** (affiche, panneau, radio, navette, parking…) : **+28 % d'arrivées** par palier ;
  - **« Améliorer le téléski »** (perches rapprochées, moteur, câble, archets biplaces…) : **+25 % de capacité** par palier ; trop d'arrivées → file au téléski, bulle « Trop d'attente » ;
  - **« Le guichet »** : d'abord **le joueur** (une pression par client), puis **Léa, la caissière** (1er grand achat), puis caisse enregistreuse, 2e guichet, terminal de paiement, formation ; guichet débordé → file au guichet, bulle « Personne au guichet ! ».
- **Tous les boutons à moins de 15 m du guichet**, autour du front de neige : le joueur fait l'aller-retour en 3 s.
- **L'argent vient seulement des skieurs (D11)** : un bouton ne rapporte rien lui-même ; un skieur paie quand il est servi au guichet. Station fermée ou guichet vide = 0 €.
- **Chaque bouton construit un vrai objet** à une place fixe du gabarit de vallée (D2, DEC-011) ; après le déblocage ce sont des objets normaux (démolissables au prix payé, E4-03). Les paliers « Faire venir du monde » se voient à l'entrée de la vallée (affiche sur la route, navette qui arrive, parking) : **[Supposé]**, à confirmer avec l'Art.
- **Fin = moment de joie (R9)** : « le carnet de plans de Steve » ouvre la construction libre **et** l'arbre de compétences (§4.11).

### 4.2 À quoi ressemble un bouton, et le guichet (exécution originale, à confier à l'UI/UX et à l'Art)
- **Plaque de Steve** : une planche de bois gravée posée dans la neige, avec une lanterne ; une icône + un prix (« ⛷ +28 % · 8,60 € ») ; le nom complet en s'approchant. Pas de pad vert générique.
- **Anneau qui se remplit** autour de la lanterne quand le solde approche du prix, avec « encore 12 s ». Plein : la lanterne s'allume, carillon, vibration douce.
- **Faisceau de guidage = empreintes bleues lumineuses de la Lueur** (D13) jusqu'au prochain bouton **abordable**, ou **jusqu'au guichet quand un client attend et que personne n'y est** (priorité au guichet tant que Léa n'est pas embauchée).
- **Achat** : marcher dessus. Au-delà de 50 € : rester 0,5 s dessus.
- **Construction** (2 à 3 s) : l'objet sort de la neige pièce par pièce, « ding », vibration ; « -8,60 € » flotte ; puis « Nouveau : 3,2 skieurs/min ».
- **Le guichet de Steve** (forfaits et location au même comptoir ; la buvette a son propre comptoir) : le joueur se place derrière ; quand un skieur est au comptoir, l'invite « Croix : servir » apparaît ; **une pression = un client servi** : le skieur tend la main, une pièce saute, « +6,50 € », petit son de caisse, vibration courte ; il part vers le téléski avec ses skis. Les skieurs qui attendent font la queue devant le comptoir (visible). **Patience (DEC-046, remplace les 45 s de la v2)** : **sans limite tant qu'aucun employé n'est embauché** (au-delà de 12 dans la file, les nouveaux attendent au parking, aucun client perdu) ; **après la 1re embauche, 60 s** (+ Amabilité, + arbre), puis le skieur repart sans payer avec la bulle « Trop d'attente ! » (0 €). Détail : ARBRE §3.6.
- **Léa** (PNJ employée, à modéliser) prend la place derrière le comptoir quand on l'embauche ; on la voit servir (1 client toutes les 8 s au départ). Le joueur peut toujours servir à côté d'elle (ça va plus vite).
- **Marcel** (PNJ) montre le 1er bouton puis le guichet ; **indice temporisé** : si rien ne se passe pendant 10 s, il appelle le joueur et la caméra se tourne vers la plaque ou le comptoir (R4).
- **Une seule ligne de texte** à l'écran pendant cette phase ; le reste en icônes.

### 4.3 Timeline minute par minute (simulée, 0 à 25 min)
Modèle de travail « v4 » (§4.6, dernier paragraphe) : les skieurs arrivent **un par un** (1,5/min à l'ouverture) ; sans location, la moitié repart ; ceux qui restent font la queue au guichet ; **servi = paie** forfait 5 € + location (la moitié des skieurs, 3 € puis 3,50 € puis 4 €) + chocolat et petits endroits (part qui monte avec les améliorations) ; puis ils prennent le téléski (capacité limitée). Le joueur sert d'abord les clients qui attendent (3 s de marche, 1 s par client), sinon il prend le 1er des 2 boutons qu'il peut payer (4 s par bouton) ; après le déblocage, il prend l'achat qui rapporte le plus par euro. Cadeau du jour 1 (20 €) à 0:08. **Les boosts gratuits (Fête, vitesse) ne sont pas comptés** : chiffres prudents.

**a) Les boutons, dans l'ordre (43 jusqu'au carnet de Steve).** Liste définitive (identifiants, voies « chantier » et « petit plus », prix) : ARBRE §3.3 et `Config/EconomyProgression.Pads` (DEC-047) ; mêmes boutons et mêmes prix, la crêpe y restaure la buvette et le comptoir en est la 1re pastille.

| Temps | Bouton (histoire) | Prix | Effet |
|---|---|---|---|
| 0:00-0:08 | **Cinématique courte (8 s, passable)** : la vallée, la gare de Steve au rideau baissé, Marcel lève la main | — | cadeau du jour 1 : 20 € (cagnotte de Steve) |
| 0:10 | 1. **Rouvrir la piste de Steve** (tracé conseillé déjà posé) | 71,60 € | piste bleue 316 m |
| 0:14 | 2. **Remettre le téléski en route** → **station ouverte** | 100,00 € | 1,5 arrivée/min ; téléski ≈ 3 places/min |
| 0:18 | 3. **Cabane de location de Steve** | **8,00 €** | plus personne ne repart faute de skis |
| 0:22-0:48 | 4-9. Venir 1 : affiche (3 €) ; sapin (3 €) ; Venir 2 : panneau sur la route du col (4,30 €) ; Téléski 1 : perches rapprochées (5 €) ; banc (5 €) ; Venir 3 : radio locale (6 €) | 26,30 € | arrivées × 2,1 ; **1er client vers 0:50 : Marcel montre le guichet, le joueur le sert (1re pression)** |
| 1:07-1:42 | 10-12. Fanions ; Téléski 2 : moteur révisé (7,20 €) ; Téléski 3 : câble neuf (10,50 €) | 19,70 € | entre deux boutons, le joueur sert les skieurs un par un |
| 2:14-2:41 | 13-15. Venir 4 : navette du village (8,60 €) ; lanterne ; Téléski 4 : perches doubles (15,20 €) | 25,80 € | ≈ 4 skieurs/min servis à la main |
| 3:21-4:23 | 16-19. Skis neufs (location 3,50 €, 15 €) ; Venir 5 : forfait famille (12,20 €) ; Téléski 5 : poulies graissées (22,10 €) ; luge en bois (décor) | 52,30 € | ≈ 5 skieurs/min ; aller-retour guichet-boutons de plus en plus serré |
| **5:09** | 20. **Embaucher Léa, caissière du guichet** (1er grand achat) | **30,00 €** | Léa sert 1 client / 8 s (7,5/min) ; **le joueur est libéré** ; 20 clients servis à la main avant elle |
| 5:38-6:40 | 21-25. **Crêpes à la vieille buvette** (25 €) ; Venir 6 : parking (17,30 €) ; **comptoir de la buvette réparé** (35 €, chocolat 2 €) ; **caisse enregistreuse** (Léa : 1 client / 6 s, 15 €) ; **mât et drapeau de Steve** (10 €) | 102,30 € | Marcel : une ligne d'émotion au drapeau |
| 6:55-7:57 | 26-28. Venir 7 : car des écoles (24,60 €) ; Téléski 6 : départ automatique (32 €) ; Téléski 7 : **archets biplaces** (46,50 €) | 103,10 € | **prime 40 €** à 30 skieurs servis |
| 8:33-9:37 | 29-32. **Poêle de la buvette** (= café niv. 2, 2,50 €, 45 €) ; transat ; **2e guichet et 2e caissier** (×2, 60 €) ; **agrandir la location** (= niv. 2, chalet en pierre, 4 €, 55 €) | 170,00 € | guichet : 20 skieurs/min |
| 10:00-11:59 | 33-40. Venir 8 : site de la station (34,90 €) ; **vieux panneau de Steve n° 1** ; **garage de Steve** (50 €) ; Venir 9 : navette de la gare (49,60 €) ; **terminal de paiement** (+33 %, 45 €) ; **façade de la gare de Steve** (15 €) ; **dameuse remise en route** (50 €) ; vieux panneau n° 2 | 254,50 € | **prime 40 €** à 60 skieurs ; « Damer la piste » possible |
| 12:33-12:37 | 41-42. Téléski 8 : deuxième voie (67,40 €) ; Venir 10 : partenariat avec les hôtels (70,40 €) | 137,80 € | — |
| **12:41** | 43. **Le carnet de plans de Steve** | gratuit | cinématique de palier (≤ 8 s) ; **construction libre + arbre de compétences** (2 points déjà gagnés) |

**b) Après le déblocage (simulé, joueur qui suit le conseil).** 13:44 **télésiège de Steve, section 1 sur 3** (200 €, +5 skieurs/min) · 14:01-14:49 point photo, casiers à skis, piste de luge des enfants, buvette niv. 1 · 15:54 stand de vin chaud (300 €) · 16:11-16:26 petits endroits et location niv. 1 · 17:34 télésiège section 2 (400 €) · 18:11 **formation des employés** niv. 1 · 18:27 **2e piste** (80 €) · 18:52-23:55 douze sous-améliorations (petits endroits, location, buvette). À 25 min, le joueur épargne pour la **section 3 du télésiège** (600 €, solde 430 €). Arbre : 6 nœuds pris entre 12:42 et 20:28.

**c) Minute par minute, 0 à 25 min.** « Présents » = skieurs servis dans les 4,5 dernières minutes + file au guichet (chiffre utile pour l'affichage, §4.10 g).

| Min | Arrivées/min | Servis dans la minute | Capacité du téléski /min | Débit du guichet /min | Présents | Achats dans la minute | € des skieurs dans la minute | Primes et cadeaux | Solde en fin de minute | Servis (cumul) |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1,9 | 1 | 3,8 | le joueur | 1 | 9 | 6,50 € | 20,00 € | 0,60 € | 1 |
| 2 | 3,4 | 4 | 5,9 | le joueur | 5 | 3 | 26,00 € | — | 6,90 € | 5 |
| 3 | 4,3 | 4 | 7,3 | le joueur | 9 | 3 | 26,00 € | — | 7,10 € | 9 |
| 4 | 4,8 | 5 | 7,3 | le joueur | 14 | 2 | 33,25 € | — | 13,15 € | 14 |
| 5 | 5,9 | 6 | 9,2 | le joueur | 20 | 2 | 40,50 € | — | 28,55 € | 20 |
| 6 | 6,0 | 6 | 9,2 | 7,5 | 23 | 2 | 41,10 € | — | 14,65 € | 26 |
| 7 | 7,7 | 7 | 9,2 | 10,0 | 27 | 5 | 50,85 € | 40,00 € | 3,60 € | 33 |
| 8 | 10,1 | 10 | 14,3 | 10,0 | 32 | 2 | 75,50 € | — | 0,60 € | 43 |
| 9 | 10,2 | 10 | 14,3 | 10,0 | 37 | 2 | 76,82 € | — | 22,42 € | 53 |
| 10 | 10,4 | 11 | 14,3 | 20,0 | 41 | 3 | 87,64 € | 40,00 € | 0,16 € | 64 |
| 11 | 14,1 | 14 | 14,3 | 20,0 | 49 | 3 | 113,68 € | — | 9,24 € | 78 |
| 12 | 18,4 | 14 | 14,3 | 26,7 | 54 | 4 | 113,68 € | — | 7,92 € | 92 |
| 13 | 22,7 | 16 | 18,8 | 26,7 | 60 | 3 | 129,92 € | 90,00 € | 90,04 € | 108 |
| 14 | 27,0 | 20 | 24,0 | 26,7 | 70 | 1 | 163,44 € | — | 53,48 € | 128 |
| 15 | 27,0 | 24 | 24,0 | 26,7 | 82 | 4 | 214,80 € | 60,00 € | 98,28 € | 152 |
| 16 | 27,0 | 24 | 24,0 | 26,7 | 92 | 1 | 225,20 € | — | 23,48 € | 176 |
| 17 | 27,0 | 24 | 24,0 | 26,7 | 101 | 2 | 253,13 € | 110,00 € | 256,61 € | 200 |
| 18 | 27,0 | 25 | 29,3 | 26,7 | 109 | 2 | 266,69 € | — | 25,30 € | 225 |
| 19 | 30,0 | 30 | 30,7 | 30,7 | 115 | 3 | 327,02 € | — | 55,12 € | 255 |
| 20 | 32,4 | 30 | 30,7 | 30,7 | 121 | 3 | 339,26 € | — | 48,30 € | 285 |
| 21 | 33,3 | 31 | 30,7 | 30,7 | 128 | 3 | 362,77 € | 80,00 € | 6,56 € | 316 |
| 22 | 34,1 | 31 | 30,7 | 30,7 | 135 | 2 | 374,64 € | — | 79,36 € | 347 |
| 23 | 34,1 | 31 | 30,7 | 30,7 | 139 | 1 | 380,20 € | — | 83,08 € | 378 |
| 24 | 34,1 | 30 | 30,7 | 30,7 | 139 | 2 | 376,04 € | — | 36,54 € | 408 |
| 25 | 34,1 | 31 | 30,7 | 30,7 | 139 | 0 | 393,08 € | — | 429,62 € | 439 |

Rythme des achats (écart entre deux achats) : **0-1 min : 4 s** en moyenne (9 achats : « avancer très très vite ») · **1-5 min : 22 s** (max 40 s) · **5-10 min : 24 s** (max 46 s) · 10-15 min : 20 s (max 63 s) · 15-20 min : 27 s (max 68 s) · 20-25 min : 30 s (max 61 s). Achats cumulés : **9 à 1 min, 19 à 5 min, 33 à 10 min, 67 à 25 min**, plus 6 nœuds de l'arbre. Plus longue attente **sans aucun achat abordable** : **32 s**. Les écarts de plus de 60 s après 12 min sont des moments d'épargne pour une section du télésiège (jauge d'épargne visible) ; si les tests les trouvent longs, couper le télésiège en 4 sections.

**Guichet : manuel ou automatique, combien ça vaut ?**
- **Un encaissement = le prix payé par le skieur**, à la main comme par Léa : 6,50 € au début (forfait 5 € + location 3 € pour un skieur sur deux), ≈ 8 € à 10 min, ≈ 12,50 € à 25 min (buvette, petits endroits). L'employé ne prend aucune commission (pas de salaire dans le prototype : à décider plus tard, question 10).
- **À la main : 1 pression = 1 client** (≈ 1 s, jusqu'à 60 clients/min si le joueur ne fait que ça). **Léa : 1 client / 8 s (7,5/min)**, puis 10/min (caisse enregistreuse), 20/min (2e guichet), 26,7/min (terminal), 30,7/min (formation niv. 1) ; après le déblocage : formation (+15 % par niveau, 8 niveaux, 80 € × 1,4ⁿ) et caissiers supplémentaires (+10/min, 4 niveaux, 150 € × 1,6ⁿ).
- **Pourquoi Léa à 5:09 ?** Avant, ≈ 1 à 5 clients/min : servir à la main est un plaisir et apprend d'où vient l'argent (20 clients servis). À 5-6 clients/min, l'aller-retour guichet-boutons devient serré : Léa est le 1er grand achat (30 €, ≈ 1 min de recettes). Joueur lent : 6:02 ; sans cadeau : 6:43.
- **Si le joueur n'encaisse pas** : les skieurs attendent dans la file visible ; avant la 1re embauche ils ne repartent pas (DEC-046), les arrivées se mettent en pause au-delà de 12 dans la file. Simulé : un joueur qui ouvre puis ne sert jamais gagne **0 €** en 10 min (D11 respecté ; aucun skieur perdu avec la règle de DEC-046, 6 avec l'ancienne patience de 45 s) ; un joueur qui reste au guichet sans rien acheter gagne 35 € en 10 min. Garde-fou : empreintes bleues + Marcel vers le guichet dès qu'un skieur attend plus de 10 s.
- **Option à trancher (question 10)** : un petit **pourboire** (+0,50 €) quand le joueur sert lui-même, pour garder l'envie de passer au guichet après l'embauche. Non compté ici.

**d) Paliers de skieurs (ce que rapporte chaque bouton).**

| Palier | Arrivées (skieurs/min, hors décors et arbre) | Capacité du téléski (skieurs/min) | Débit du guichet (skieurs/min) |
|---|---|---|---|
| Ouverture | 1,5 | 3,0 | le joueur (≤ 60) |
| 1 | 1,9 | 3,8 | Léa 7,5 |
| 2 | 2,5 | 4,7 | caisse enregistreuse 10 |
| 3 | 3,1 | 5,9 | 2e guichet 20 |
| 4 | 4,0 | 7,3 | terminal 26,7 |
| 5 | 5,2 | 9,2 | formation +15 % par niveau |
| 6 | 6,6 | 11,4 | caissier supplémentaire +10 |
| 7 | 8,4 | 14,3 | — |
| 8 | 10,8 | 17,9 | — |
| 9 | 13,8 | 22,4 (dernier palier du téléski) | — |
| 10 | 17,7 | — | — |
| 11 à 15 (après le déblocage, +15 % chacun) | 20,4 · 23,4 · 26,9 · 31,0 · 35,6 | **Télésiège** : 3 sections de +5 (200, 400, 600 €), puis 8 niveaux de +2 (120 € × 1,3ⁿ) | — |

Les 13 décors et vestiges ajoutent chacun +3 % d'arrivées (beauté) et la dameuse +5 %. Prix : « Faire venir du monde » = 3 € × 1,42 par palier (3 → 70,40 €), puis × 1,55 après le déblocage (109 → 630 €) ; « Téléski » = 5 € × 1,45 par palier (5 → 97,70 €).

### 4.4 Après le déblocage (≈ 13 min et plus)
Le menu Triangle s'ouvre avec une première mission de construction libre (« Dame ta piste », GDD §10.2), puis « Trace ta 2e piste ». Les plaques disparaissent ; les chantiers deviennent des **sous-améliorations** visibles sur chaque objet (icône flottante au-dessus du bâtiment quand une amélioration est abordable ; Croix haut en construction) :

| Objet | Sous-améliorations | Prix | Effet par niveau |
|---|---|---|---|
| Faire venir du monde | 5 niveaux (reportage télé, salon du ski, navette de la vallée voisine, guide touristique, festival d'hiver) | 109 → 630 € | +15 % d'arrivées |
| Téléski | 1 niveau (commande électronique) | 97,70 € | +25 % de capacité |
| Télésiège de Steve | 3 sections (réparation), puis 8 niveaux « sièges et vitesse » | 200 / 400 / 600 € ; 120 € × 1,3ⁿ | +5 puis +2 skieurs/min |
| Employés du guichet | formation (8 niveaux) ; caissiers supplémentaires (4) | 80 € × 1,4ⁿ ; 150 € × 1,6ⁿ | +15 % ; +10 skieurs/min |
| Buvette | 8 niveaux « service et terrasse » | 50 € × 1,4ⁿ | +4 points de part des skieurs qui s'arrêtent |
| Location | 6 niveaux « guichets et matériel » | 60 € × 1,4ⁿ | +0,25 € par location |
| Petits endroits (nouveaux) | luge des enfants 80 € (1 €, 30 % des skieurs) · point photo 60 € (2 €, 20 %) · casiers 40 € (0,50 €, 50 %) · vin chaud 300 € (4 €, 25 %) ; puis 10 niveaux communs | 70 € × 1,4ⁿ | +3 points de part |
| 2e piste | tracé libre | ≈ 80 € | +20 % d'arrivées |

Total : **≈ 76 sous-améliorations + 24 nœuds d'arbre** ; à 25 min il en reste **≈ 30 sous-améliorations et 17 nœuds**, plus le domaine agrandi (lots de l'alpha). Plus tard (synthèse du créateur, §3) : **moniteurs, pisteurs, conducteurs de dameuse**, chacun améliorable, sur le même modèle que Léa ; à chiffrer avec l'alpha.

### 4.5 Chiffres de contrôle, avant / après
Trois modèles : **« v5 »** = le miroir du serveur (`economy_phase3_sim.py`) avec les règles actuelles d'arrivée, boutons au sol et prix baissés ; **« v3 »** = modèle de flux DEC-041 sans guichet ; **« v4 »** = v3 + clients un par un + guichet tenu par le joueur puis employés (**la proposition**). Ce sont des ordres de grandeur, pas des valeurs au centime.

| Mesure | Aujourd'hui | v5 | v3 | **v4 (proposée)** | Cible |
|---|---|---|---|---|---|
| Contrôle du joueur | 0:39 | 0:08-0:10 | 0:08-0:10 | **0:08-0:10** | ≤ 10 s |
| 1er achat ; ouverture | 0:50 ; 1:30 | 0:14 ; 0:18 | 0:10 ; 0:14 | **0:10 ; 0:14** | ≤ 15 s ; ≤ 30 s |
| Achats en 1 / 5 / 10 min | 0 / 3 / 7 | 12 / 22 / 34 | 10 / 20 / 36 | **9 / 19 / 33** | beaucoup, puis 1 toutes les 20-40 s |
| Écart moyen entre achats (1-10 min) | ≈ 70 s (médian 113 s) | 19 s | 19-24 s | **22-24 s** | 20-40 s |
| Plus longue attente sans achat abordable | 228 s | 14 s | 33 s | **32 s** (sur 25 min) | ≤ 30-40 s |
| Skieurs servis/min à 1 / 5 / 10 / 15 / 25 min | ≈ 0 / ≈ 2 / ≈ 3 / — / — | ≈ 2 / ≈ 3 / ≈ 3,3 / — / — | 1,9 / 6 / 15 / 24 / 45 | **1 / 6 / 11 / 24 / 31** | 1-2 au début, puis forte hausse |
| Embauche du 1er employé | — | — | — | **5:09** | « un des premiers grands achats » |
| Argent des skieurs (cumul) à 10 / 25 min | 165 € / — | 327 € / — | 573 € / 6 002 € | **464 € / 4 498 €** | — |
| Primes et cadeaux à 5 / 10 / 15 / 25 min | 44 / 38 / 35 % / — | 14 / 33 / 34 % / — | 12,5 / 14,8 / 13,6 / 8,5 % | **13,1 / 17,7 / 17,2 / 8,9 %** | < 40 % (D11) |
| Construction libre | dès 0:00 | 11:50 | 10:45 | **12:41** | 10-15 min |
| Plus de 40 / 80 skieurs présents | — | — | ≈ 7 / ≈ 11 min | **9:48 / 14:51** (max 139) | voir §4.10 g |
| Solde minimum | 0,40 € | 0,40 € | 0,71 € | **0,16 €** | ≥ 0 |

Variantes v4 simulées :
- **Joueur lent** (14 s par bouton) : Léa à **6:02**, déblocage **14:00**, attente max sans achat abordable 22 s, plus de 40 présents à 10:59, plus de 80 à 15:51.
- **Sans le cadeau du jour 1** : Léa à **6:43**, déblocage **13:55**, attente max 34 s, 0 % de primes à 5 min.
- **Joueur qui ouvre puis ne sert jamais** : **0 €** en 10 min, 6 skieurs repartis du guichet. **Joueur qui reste au guichet sans rien acheter** : 35 € en 10 min (la moitié des skieurs repart faute de location).
- Écartés pendant les essais : paliers sans plafond (v2 : 160 skieurs/min et 720 présents à 25 min, 6 600 € qui ne servent à rien) ; télésiège d'un bloc à 1 200 € (5 min sans achat de 13 à 18 min) ; groupe de réouverture de 6 skieurs (contraire à « 1 puis 2 clients » de DEC-041 et DEC-042) ; Léa placée à côté du comptoir de la buvette (deux gros boutons visibles ensemble : 85 s sans achat) ; Léa à 3 min (seulement 9 clients servis à la main : la mécanique n'a pas le temps d'exister).

### 4.6 Ce qui doit changer (propositions, rien n'est appliqué)
**Remboursement** : toujours le prix payé (E4-03) ; baisser un prix ne crée aucun gain (`RefundCeilings` ne bougent pas). Les objets de la phase à boutons sont **uniques par vallée** : pas de choix concurrent, donc pas de « réparation dominante » (GDD §11.2).

| Élément | Actuel | Proposé | Pourquoi |
|---|---|---|---|
| Cinématique d'arrivée (1er lancement) | 39 s (prologue prévu 69 s) | **8 s**, passable ; prologue complet au journal ou en fin de chapitre 1 | R1 ; verdict du créateur. **Contredit D12** |
| 1er geste | tracer la piste (outil) | **acheter la piste de Steve déjà tracée** (DEC-018), 71,60 € | R2 |
| **Encaissement** (nouveau, DEC-042) | automatique, dès qu'un skieur passe | **le joueur sert au guichet (1 pression = 1 client)** ; patience sans limite avant la 1re embauche, puis 60 s (DEC-046) ; puis employés | DEC-042, DEC-046 : **validé** |
| **Employés du guichet** (nouveau) | — | Léa 30 € (7,5/min) ; caisse enregistreuse 15 € (10/min) ; 2e guichet 60 € (×2) ; terminal 45 € (+33 %) ; puis formation et caissiers supplémentaires | DEC-042 |
| **Arrivées de skieurs** | 2 + 0,04 × réputation /min | **1,5 /min à l'ouverture × 1,28 par palier « Faire venir du monde »** (10 paliers de 3 à 70,40 €, puis 5 à +15 %) × 1,03 par décor ; la réputation garde son rôle (étoiles, satisfaction) | DEC-041 ; nouvelle mécanique, **à valider** |
| Téléski niv. 2 | 150 € d'un bloc (9 s → 5 s) | **9 paliers de +25 %** (5 → 97,70 €) | un achat de capacité toutes les 1 à 2 min |
| Location (cabane de Steve) | 45 € | **8 €**, puis « skis neufs » 15 € (3,50 €) | rentabilisée en ≈ 30 s |
| Location niv. 2 | 120 € | **55 €** (location 4 €) | rythme |
| Buvette | café 100 € | **crêpes 25 €, comptoir 35 €** | fin du 2e désert |
| Café niv. 2 (poêle) | 100 € | **45 €** | rythme |
| Garage + dameuse | 120 € (1 achat, 2 étoiles) | **50 € + 50 €** | 2 moments |
| Décors et vestiges | prix GDD §10.6 ; panneaux « dégagés » gratuitement | 2 à 15 € à places fixes ; panneaux 5 € × 2, façade 15 € | l'histoire de Steve en petits achats |
| Cadeau du jour 1 (nouveau) | — | **20 €** à 0:08 (cagnotte de Steve) | enchaînement de la 1re minute ; compté comme prime (D11) |
| Primes | objectifs 1 à 13 (5 à 110 €) | **aux paliers de skieurs servis** : 30 → 40 €, 60 → 40 €, 100 → 90 €, 150 → 60 €, 200 → 110 €, 300 → 80 €, 500 → 120 €, 800 → 150 € | même ordre de grandeur, primes < 18 % |
| Télésiège (alpha) | 1 200 € d'un bloc, après « 100 skieurs » | **3 sections : 200 + 400 + 600 € = 1 200 €** (+5 skieurs/min chacune), puis 8 niveaux | prix total inchangé, pas de long désert |
| Sous-améliorations et petits endroits (nouveaux) | — | §4.4 | DEC-041 et DEC-042 |
| Arbre de compétences (nouveau) | — | §4.11 | DEC-041 |
| Menu de construction | dès 0:00 | **débloqué par le carnet de Steve (≈ 12 min 40)** | R6, R9, R12 |

**Conséquence majeure à mesurer avant de valider** : avec cette courbe, le télésiège de l'alpha (prévu vers **1 h 40** dans `EconomyAlpha`) est réparé **entre 13 et 26 min**, et les skieurs rapportent **≈ 4 500 € en 25 min** (≈ 390 €/min à la fin). Tout le contenu actuel de l'alpha arrive dans la 1re session. Voir §4.10 h.

Simulations : fichiers de travail **hors du dépôt**, dans `C:\Users\Mathis\AppData\Local\Temp\claude\s\964828138160\scratchpad\` : `flow_sim.py`, `flow3.py`, `flow4.py` (modèles v3 et v4, **exécutés localement le 2026-12-07**, commande `py -X utf8 flow4.py -v`) ; `pads_v5.py`, `pads_check2.py` et voisins (variante v5, qui réutilise **sans les modifier** `tools/validation/economy_phase3_sim.py` et `economy_d3_sim.py`). Limites : v3 et v4 **ne sont pas le miroir du serveur** (flux moyens, pas de neige ni de satisfaction, comportement du joueur simplifié, buvette servie par son propre comptoir sans pression du joueur) ; aucun test en jeu. Après validation, je propose de les ajouter au dépôt sous `tools/validation/economy_onboarding_sim.py` et de refaire la simulation de l'alpha.

### 4.7 Points qui touchent des décisions existantes (à trancher par le créateur, je ne corrige rien)
1. **D12** fixe la cinématique d'arrivée du 1er lancement à **20-40 s**. La proposition est de **8 s**.
2. **D4 (construction + gestion)** : pendant ≈ 12 min 40, on construit par boutons, sans placement libre.
3. **DEC-018** (tracer sa piste) : le tracé n'est plus le 1er geste ; il revient au déblocage (2e piste).
4. **DEC-030 / DEC-031 point 4** (« réparer ou dégager la buvette au choix ») : pendant les boutons, la buvette est réparée ; « dégager » revient après le déblocage. **DEC-014** (prix validés) : plusieurs prix baissent.
5. **GDD §5 et chapitre 1** : primes déplacées vers les paliers de skieurs, mission 1.S changée (restaurer au lieu de dégager), Léa à présenter, 1re Lueur à replacer : à reprendre par le narrative-designer.
6. **GDD §4 et modèle d'encaissement** : aujourd'hui le skieur paie seul en passant ; DEC-042 fait du guichet une action du joueur. Le Lead doit vérifier que c'est compatible avec la simulation des skieurs (file au guichet, patience).
7. **Boosts en Robux** : suspendus (D11 reste, synthèse §7.1) ; les boosts sont conçus gratuits seulement (§4.10 e).
8. **Budget D3 (visiteurs)** et **ordre de grandeur de l'audit** (« quelques centaines d'euros par session ») : voir §4.10 g et h.

### 4.8 Critères d'acceptation (testables)
- [ ] Profil neuf : le joueur contrôle son avatar **≤ 10 s** après le chargement ; une touche passe la cinématique (PC, tactile, manette).
- [ ] Des empreintes bleues relient l'avatar au prochain bouton abordable, ou au guichet quand un client attend sans personne pour le servir ; sans action pendant 10 s, Marcel signale la plaque ou le comptoir.
- [ ] Le 1er achat est possible **≤ 15 s** après le chargement, en marchant, sans ouvrir aucun menu, à la manette PS5 comme au clavier et au toucher.
- [ ] À l'ouverture, **1 à 2 skieurs/min** arrivent et **chacun est visible** ; après chaque palier « Faire venir du monde », les arrivées montent de **28 %** (±1 %) ; après chaque palier « Téléski », la capacité monte de **25 %** (relevé serveur).
- [ ] Au guichet, **une pression sert exactement un client** : le solde monte du prix payé par ce client, avec pièce, son et vibration ; sans pression, aucun argent n'arrive ; **avant la 1re embauche, aucun client ne quitte la file** ; après, un client qui attend plus de **60 s** (+ Amabilité, + arbre) repart sans payer avec la bulle « Trop d'attente ! » (DEC-046).
- [ ] Après l'embauche de Léa, le guichet sert **7,5 clients/min** sans le joueur (±0,5), puis le débit annoncé par chaque amélioration d'employé ; le joueur peut toujours servir à côté d'elle.
- [ ] Après chaque achat qui change un débit, le message « Nouveau : X skieurs/min » s'affiche avec la valeur calculée par le serveur.
- [ ] Au parcours conseillé : **≥ 8 achats dans la 1re minute**, **≥ 30 achats en 10 min**, Léa embauchée **entre 4 et 7 min**, et jamais plus de **40 s sans achat abordable** pendant les 25 premières minutes (relevé chronométré).
- [ ] Skieurs servis : **≥ 10 /min à 10 min** et **≥ 30 /min à 25 min** au parcours conseillé (relevé serveur).
- [ ] Chaque bouton débite exactement son prix et construit son objet à sa place fixe en 2 à 3 s ; acheter sans fonds suffisants est refusé par le serveur sans changer le solde ; marcher sur le bouton ou servir au guichet d'un autre joueur ne fait rien (D1).
- [ ] Le carnet de Steve débloque le menu de construction et l'arbre **entre 10 et 15 min** au parcours conseillé ; à ce moment, au moins 1 point de compétence est disponible.
- [ ] À 25 min, au moins **10 sous-améliorations** restent achetables ou visibles (verrouillées avec leur prix).
- [ ] Les primes et cadeaux représentent **< 40 %** de l'argent gagné à 5, 10, 15 et 25 min ; station fermée : le solde ne monte jamais (relevé serveur).
- [ ] La Fête de la station double **seulement les dépenses des skieurs** pendant sa durée, ne se cumule pas avec une 2e Fête et ne rapporte rien si la station est fermée ou si personne ne sert au guichet.
- [ ] Les points de compétence ne s'obtiennent **jamais** contre des euros ni des Robux ; réattribuer les points est gratuit.
- [ ] Tous les skieurs sont visibles tant qu'ils sont moins nombreux que le plafond ; au-delà, **tous paient**, seuls les plus proches de la caméra sont affichés, et le nombre de skieurs simulés reste ≤ au plafond de `Config` (relevé du QA).
- [ ] Après une déconnexion pendant la phase à boutons, le joueur retrouve les mêmes objets, le même solde, les mêmes boutons visibles, les mêmes paliers et ses employés.

### 4.9 Mesurer (R10)
Proposer au Lead une étape d'entonnoir serveur (`LogOnboardingFunnelStepEvent`) par bouton (43 étapes), pour « cinématique passée », « 1er client servi », « Léa embauchée », « 1er nœud de l'arbre » et « 1re section du télésiège ». La porte G2 (5 testeurs, 10 min sans aide) dira où le joueur décroche ; en ligne, l'entonnoir le dira sur des centaines de joueurs.

### 4.10 Demandes du créateur (captures du tycoon de manoir, DEC-041, DEC-042)
**a) Argent et revenu toujours visibles en bas à gauche.** Le solde en gros ; dessous, **le revenu réel des skieurs** : ce qu'ils ont payé pendant les 60 dernières secondes, affiché « ≈ 1,5 €/s » (ou « 88 €/min »), avec l'icône skieur et « 11 skieurs/min ». **Ce n'est pas un revenu automatique** (D11, DEC-041) : c'est une mesure ; il tombe à 0 si la station ferme ou si personne ne sert au guichet. Après chaque achat : « Nouveau : 11 skieurs/min » (chez nous l'achat change le **nombre de skieurs** ; l'argent suit). Question 7 : €/s ou €/min ?
**b) Faisceau fléché** : les empreintes bleues de la Lueur (§4.2), aussi vers le guichet.
**c) Icônes au bord, peu de texte** : à gauche, une colonne d'icônes (Journal, Calendrier, Boosts, Carnet de Steve = arbre, Paramètres), avec une pastille quand il y a du nouveau ; à droite, rien à vendre (pas de boutique avant le feu vert écrit du créateur après G4). À confier à l'UI/UX (`docs/ui/`).
**d) Calendrier de 5 jours (récompense quotidienne).** *(Remplacé le 2026-12-07 par le cadeau du jour sur 7 jours de `docs/design/ARBRE_COMPETENCES_XP.md` §3.1.)* Ne punit jamais une absence (on reprend au jour suivant, pas de remise à zéro) ; le cadeau du jour **remplace** la récompense de retour de DEC-029 point 6 (DEC-047).

| Jour | Récompense | Effet sur D11 |
|---|---|---|
| 1 | Cagnotte de Steve : 20 € (donnée dès l'arrivée) | prime |
| 2 | Une Fête de la station (×2 sur les dépenses des skieurs pendant 3 min) | multiplicateur temporaire sur les clients, autorisé |
| 3 | 5 minutes de revenu moyen des skieurs (dernière journée jouée, plafonné à 300 €) | prime |
| 4 | Navette spéciale : un groupe de 10 skieurs (à servir !) | argent des skieurs |
| 5 | Décoration surprise (cosmétique) | aucun |

La « collecte automatique » du manoir n'a pas d'équivalent chez nous : elle est remplacée par la navette du jour 4.
**e) Boosts : gratuits seulement (DEC-041, version Robux suspendue, D11 en vigueur).**
- **×2 argent = « Fête de la station »** : musique, fanions, feux de Bengale ; les skieurs dépensent **le double** pendant 3 min (forfait, location, café, petits endroits). Plafond : une seule Fête active ; au plus 3 par journée de jeu de 20 min. Sources gratuites : calendrier (jour 2), 1re et 3e étoile, objectifs du journal, arbre (+30 s par nœud, durée max 4 min). Conforme à D11 (« multiplicateurs temporaires sur les clients, avec plafond »). Pendant la Fête, les skieurs arrivent au même rythme : c'est le bon moment pour servir soi-même au guichet.
- **Vitesse = skis de fond (puis motoneige à 3 étoiles)** : le joueur se déplace 1,5 fois plus vite pendant 5 min ; **aucun effet sur l'économie** (mais l'aller-retour guichet-boutons devient plus court avant l'embauche de Léa).
- Effet chiffré d'une Fête à 10 min : ≈ +260 € de skieurs (3 × 88 €) ; à 25 min : ≈ +1 180 €. **Non compté** dans les tableaux.
- **Non repris du manoir** : achat d'argent (« + »), « passer 1 jour » (contredisent D11), offres payantes en bord d'écran. Si le créateur rouvre plus tard la question des Robux avant le lancement, je recommande des **versions cosmétiques** (Fête avec feux d'artifice spéciaux, motoneige dorée) au même effet que la version gratuite.
**f) Clients visibles et plafond (demande du coordinateur).** Proposition de la synthèse du créateur (§7.2), chiffrée : **tous les skieurs sont visibles tant qu'ils sont moins nombreux que le plafond** ; au-delà, **ils paient tous**, mais seuls les plus proches de la caméra sont affichés. Simulé (v4, parcours conseillé) : **plus de 40 skieurs présents à 9:48** (plafond actuel du prototype), **plus de 80 à 14:51** (plafond de l'alpha), **139 au maximum** (à 23 min). Joueur lent : 10:59 et 15:51. Le plafond exact sera mesuré sur PS5 par le QA.
**g) Ce que ça demande au code (au Lead et au QA performance).** Au-delà du plafond, les skieurs « en plus » doivent être **comptés et servis sans être simulés un par un** (flux agrégé : coût fixe) ; relever le plafond demande un test de performance sur PS5 et mobile. Le prototype vise ≈ 15 PNJ affichés (D3) : les 40 à 80 du plafond sont des skieurs **simulés** ; le nombre d'**affichés** reste à fixer par le QA.
**h) Ordre de grandeur et contenu après 25 min : à faire trancher.** La courbe donne ≈ 4 500 € de skieurs en 25 min ; l'audit parlait de « quelques centaines d'euros par session » et `EconomyAlpha` place le télésiège vers 1 h 40. Il faut **plus de contenu** pour la 2e session et au-delà (lots du domaine, 3e piste, restaurant d'altitude, moniteurs, pisteurs, conducteurs de dameuse, grand chalet final), ou **ralentir la courbe après 15 min** (paliers à +10 %, prix × 1,7). Je propose de garder la courbe des 15 premières minutes (c'est elle qui corrige le test PS5) et de refaire la simulation de l'alpha avec ces règles avant de chiffrer la suite.

### 4.11 Arbre de compétences : « le carnet de Steve »
> **Remplacé le 2026-12-07 (DEC-045)** par `docs/design/ARBRE_COMPETENCES_XP.md` : 128 compétences payées en points gagnés par l'XP (et non plus aux paliers de skieurs servis). Le texte ci-dessous est gardé pour l'historique.

- **Débloqué avec le carnet de Steve** (≈ 12 min 40). **4 branches × 6 nœuds = 24 nœuds**, coûts **1, 1, 2, 2, 3, 3 points** par branche (12 points par branche, **48 en tout**). Une 5e branche « Équipe » (employés) pourra s'ajouter avec les moniteurs et pisteurs.
- **Points gagnés en jouant, jamais avec des euros ni des Robux** : 1 point à 50, 80, 120, 170, 230, 300, 380, 470, 570, 680, 800, 950 et 1 100 skieurs servis, puis tous les 200 ; +1 point par chapitre de l'histoire terminé. Simulé (v4) : **2 points au déblocage, 7 points à 25 min** (≈ 1 toutes les 2 min), soit 1/6 de l'arbre ; l'arbre complet demande **plusieurs sessions** (objectif long, R11).
- **Effets petits et bornés** (au total, par branche : ≤ +15 % sur un même chiffre ; aucun nœud ne donne d'argent). Réattribuer ses points est gratuit.

| Branche | 1 pt | 1 pt | 2 pts | 2 pts | 3 pts | 3 pts |
|---|---|---|---|---|---|---|
| **Remontées** | +5 % de capacité | Patience en file +15 s avant « Trop d'attente » | Sous-améliorations des remontées −10 % | +5 % de capacité | +5 % de capacité | Gare chauffée : patience +15 s |
| **Accueil et guichet** | +5 % d'arrivées | Patience au guichet +15 s | Employés du guichet +10 % de vitesse | +5 % d'arrivées | Bouche-à-oreille : une navette de 6 skieurs à chaque étoile | +5 % d'arrivées |
| **Restauration et petits endroits** | +5 points de part à la buvette | +0,25 € la tasse | +5 points de part aux petits endroits | +0,25 € la location | Sous-améliorations buvette, location, petits endroits −10 % | +5 points de part à la buvette |
| **Pistes et événements** | Fête de la station +30 s | La neige s'use 10 % moins vite | Pistes damées : +5 % d'arrivées | +1 Fête gagnée par journée de jeu (plafond inchangé : 3) | La neige s'use encore 10 % moins vite | Fête de la station +30 s (durée max 4 min) |

Le modèle simulé prend les nœuds dans un ordre fixe et simplifié (effets de capacité, d'arrivées et de buvette seulement) : c'est un ordre de grandeur, à refaire au miroir du serveur.

---

## 5. Recommandations clés
1. **Passer au début hybride** : ≈ 12 min 40 de boutons au sol (plaques de Steve, deux visibles, empreintes bleues), puis le carnet de Steve qui ouvre la construction libre et l'arbre.
2. **Construire la courbe rapide sur trois débits qui se répondent** : « Faire venir du monde » (+28 % d'arrivées par palier), « Améliorer le téléski » (+25 % de capacité) et **le guichet** (le joueur sert chaque client d'une pression, puis Léa à ≈ 5 min, puis ses améliorations). Résultat simulé : 9 achats la 1re minute, un achat toutes les 22 à 24 s jusqu'à 10 min, 11 skieurs servis/min à 10 min, 31 à 25 min, sans argent automatique (primes < 18 %).
3. **Raccourcir l'arrivée à 8 s** (D12 à reprendre) et **montrer l'argent** : chaque client visible, pièce et son à chaque pression au guichet, solde + revenu réel des skieurs en bas à gauche, « Nouveau : X skieurs/min » après chaque achat.
4. **Remplir les 25 premières minutes et au-delà** : ≈ 76 sous-améliorations (dont les employés), petits endroits, télésiège réparé en 3 sections, arbre de 24 nœuds payé en points de skieurs ; boosts **gratuits** (Fête ×2 sur les dépenses des skieurs, skis de fond) et calendrier de 5 jours qui ne punit pas.
5. **Avant d'appliquer** : faire trancher D12, D4, l'ordre de grandeur (télésiège dans la 1re session) ; faire mesurer le plafond de skieurs sur PS5 (dépassé à ≈ 10 min pour 40, ≈ 15 min pour 80) ; refaire la simulation de l'alpha au miroir du serveur. Pré-requis de production : Marcel, Léa et les skieurs modélisés (Art), sons importés (créateur), guichet et animation de construction (Lead, UI/UX), flux agrégé des skieurs au-delà du plafond (Lead, QA).

## 6. Questions pour le créateur
1. **D12** : acceptez-vous une cinématique d'arrivée de **8 s** au 1er lancement (au lieu de 20-40 s) ?
2. **D4** : acceptez-vous **≈ 12 à 13 minutes sans placement libre** (on construit par boutons) ?
3. **Guichet** : d'accord pour que le joueur serve **chaque client d'une pression** pendant ≈ 5 min, puis embauche Léa (30 €) ? Et qu'un client qui attend plus de 45 s reparte sans payer ? *(Tranché : DEC-042 et DEC-046 : patience sans limite avant la 1re embauche, puis 60 s.)*
4. **Vitesse de la progression** : avec cette courbe, le télésiège arrive dans la 1re session (≈ 13 à 26 min au lieu de ≈ 1 h 40). D'accord pour garder ce rythme et ajouter du contenu ensuite, ou faut-il ralentir après 15 min ?
5. **Foule** : au-delà de 40 skieurs (≈ 10 min) puis 80 (≈ 15 min), d'accord pour n'afficher que les plus proches, tous continuant de payer ?
6. **Joueurs existants** : les sauvegardes déjà commencées passent-elles directement en construction libre, avec Léa déjà embauchée (recommandé) ?
7. **Revenu affiché** : en **€ par seconde** (comme le tycoon de manoir) ou en **€ par minute** (plus lisible avec nos montants) ?
8. **Prix** : acceptez-vous les baisses (location 45 → 8 €, buvette 100 → 25 + 35 €, poêle 100 → 45 €, location niv. 2 120 → 55 €, téléski niv. 2 en 9 paliers, garage et dameuse 50 + 50 €) et les primes déplacées vers des paliers de skieurs ? (DEC-014 et chapitre 1 à mettre à jour.)
9. **Prénom et rôle** : la caissière s'appelle-t-elle Léa (proposition de travail), et est-elle liée à l'histoire de Steve (à voir avec le narrative-designer) ?
10. **Après l'embauche** : faut-il un petit **pourboire** (+0,50 €) quand le joueur sert lui-même, et, plus tard, un **salaire** pour les employés ? (Je recommande le pourboire, pas de salaire au prototype.)

---

## 7. Sources (consultées le 2026-12-07)

Documentation Roblox **[Lu]**
- [Onboarding](https://create.roblox.com/docs/production/game-design/onboarding) — FTUE, entonnoir, moment de joie.
- [Onboarding techniques](https://create.roblox.com/docs/production/game-design/onboarding-techniques) — indices dans le monde, indices persistants, indices temporisés (10-11 s).
- [Design for Roblox](https://create.roblox.com/docs/production/game-design/design-for-roblox) — entrer vite dans le plaisir, tutoriels longs à éviter.
- [Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events) — exemple de tycoon de ferme, ≈ 70 % d'abandon à la 1re graine.

DevForum Roblox **[Lu]**
- [Is this a good tycoon progress rate?](https://devforum.roblox.com/t/is-this-a-good-tycoon-progress-rate/2225354) — 12 boutons en 10 min ; 50 en 10-20 min.
- [What do you want to see in a tycoon?](https://devforum.roblox.com/t/what-do-you-want-to-see-in-a-tycoon/1048161) — lassitude des tycoons à plaques, envie de construire soi-même.
- [Tycoon animations?](https://devforum.roblox.com/t/tycoon-animations/833635) — animation de construction pièce par pièce.
- [My Day 1 retention is awful (23 %)…](https://devforum.roblox.com/t/my-day-1-retention-is-awful-23-losing-half-my-players-in-under-2-minutes-what-am-i-doing-wrong-with-onboarding/4186434) — 30 % perdus la 1re minute, texte de tutoriel peu lisible.
- [Creator Spotlight : Ultraw (Restaurant Tycoon 3)](https://devforum.roblox.com/t/creator-spotlight-how-ultraw%E2%80%99s-love-for-food-became-a-trending-tycoon/3840933) — entonnoirs d'onboarding, « commencer simple ».

Guides et statistiques
- [Car Dealership Tycoon, guide de départ](https://allthings.how/?p=376198) **[Lu]**
- [War Tycoon, guide complet](https://allthings.how/roblox-war-tycoon-how-to-play-full-guide/) **[Lu]** ; [Military Tycoon, rebirth](https://allthings.how/military-tycoon-how-to-rebirth-fast-and-progress-in-roblox/) **[Extrait]**
- [Steal a Brainrot, boucle d'argent](https://allthings.how/how-the-money-loop-works-in-steal-a-brainrot-belt-base-and-tool-shop/) **[Lu]** ; [rblxguide](https://rblxguide.com/games/steal-a-brainrot/beginner-guide) **[Lu]**
- [Grow a Garden, débuter](https://allthings.how/how-to-play-grow-a-garden-beginners/) **[Lu]**
- [Theme Park Tycoon 2, guide](https://playpatch.org/roblox/theme-park-tycoon-2/guide/) **[Lu]** ; [progameguides](https://progameguides.com/roblox/roblox-theme-park-tycoon-2-beginners-guide-theme-park-tycoon-2-tips-and-tricks/) **[Extrait]** ; [earnaldo](https://earnaldo.com/blog/theme-park-tycoon-2-beginner-guide) **[Extrait, site promotionnel]**
- [Restaurant Tycoon 3, guide](https://www.sportskeeda.com/roblox-news/restaurant-tycoon-3-a-beginner-s-guide) **[Extrait]**
- [Retail Tycoon 2, guide](https://deltiasgaming.com/roblox-retail-tycoon-2-a-beginners-guide/) **[Extrait]** ; [Gaming Route](https://gamingroute.com/a-comprehensive-guide-to-mastering-roblox-retail-tycoon-2-from-beginner-to-business-mogul) **[Extrait]**
- [My Restaurant, plus de clients](https://progameguides.com/roblox/how-to-get-more-customers-in-my-restaurant-roblox/) **[Extrait]** ; [My Restaurant 2, débuter](https://roonby.com/2026/05/13/9-my-restaurant-2-in-roblox-beginner-guide-how-to-play-the-game/) **[Lu]**
- [RoWatcher : Theme Park Tycoon 2](https://rowatcher.com/games/31970568/theme-park-tycoon-2) **[Lu]** ; [Restaurant Tycoon 3](https://rowatcher.com/games/7094518649) **[Lu]** ; [Mega Mansion Tycoon](https://rowatcher.com/games/3191268194/mega-mansion-tycoon) **[Extrait]**
- [RoWatcher : « Your first 90 seconds… »](https://rowatcher.com/news/your-first-90-seconds-are-destroying-roblox-retention) **[Lu, opinion non chiffrée]**
- [Steal a Brainrot : 25 M simultanés](https://www.pocketgamer.biz/robloxs-steal-a-brainrot-becomes-first-game-to-surpass-25m-concurrent-players) **[Extrait]** ; [Record Roblox 47,4 M](https://www.pocketgamer.biz/robloxs-peak-concurrent-user-count-hits-record-474m-as-steal-a-brainrot-and-grow-a-garden-compete) **[Extrait]** ; [Grow a Garden 21 M](https://www.gamesradar.com/games/mmo/with-21-million-concurrent-players-roblox-hit-grow-a-garden-is-bigger-than-half-of-steam-combined-but-players-are-already-flooding-another-far-weirder-competitor) **[Extrait]**
- Concurrents ski : [My Ski Resort Tycoon](https://www.roblox.com/games/123814310326024) **[Lu]** ; [Ski Resort Tycoon](https://www.roblox.com/games/97776215474123) **[Extrait]** ; [Mountain Architect](https://www.roblox.com/games/112432334473369) **[Extrait]**
