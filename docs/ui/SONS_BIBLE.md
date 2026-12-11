# Bible des sons de Mountain Empire Tycoon

Propriétaire : ui-ux · Relecteurs : lead-luau-developer (branchement, API audio), Studio Director · 2026-12-11 · v1.0
Cadre : DEC-157 (chantier « sons » lancé ; bâche et chocard à refaire), DEC-110 (« un petit son satisfaisant et une vibration pour chaque action du jeu, c'est indispensable »), DEC-149 (effets croissants par rareté), DEC-152 et DEC-153 (rien d'incomplet dans les coffres : le son fait partie de « fini »), DEC-156 (65 objets + 3 Limited, petits guides), `docs/ui/PLAN_AIDES_JOUEUR_BLOQUE.md`, `docs/design/COLLECTION_LANCEMENT.md`.
Statut : **document + 10 sons générés** (`assets/audio/`, exécuté localement). **Rien n'est envoyé sur Roblox, aucun code n'est modifié.** L'envoi attend le « oui » du créateur.

---

## 0. En bref (pour le créateur)

1. **Aujourd'hui, le jeu a 55 « sons » mais seulement 28 fichiers.** Le même petit « ding » sert à 8 choses, le même coup de bois à 6. C'est pour ça que la bâche et l'oiseau sonnaient faux : la bâche jouait des grelots magiques, l'oiseau un coup de poutre en bois très aigu.
2. **10 sons originaux sont prêts à écouter** dans `assets/audio/` (liste au §9). Ils sont fabriqués par notre propre script, à partir de rien : aucun son d'un autre jeu, aucun service payant.
3. **La règle des raretés** : chaque rareté ajoute une « matière » au son, comme les effets visuels de DEC-149. Commun = bois et grelots ; Rare = + clochettes ; Épique = + verre qui pulse ; Légendaire = + cuivres et étincelles d'or ; Mythique = + timbale et braises ; Divin = + chœur et couleur qui bouge ; Limited = cloche de cristal à l'envers.
4. **Chaque objet a 2 sons propres** : un à l'usage (on l'entend dans le monde) et une « signature » courte qui se pose sur la révélation de sa rareté quand on l'obtient.
5. **Vibrations** : une par action, plus riche quand la rareté monte. Avec « Réduire les mouvements », plus de secousses ni de battements : une seule impulsion douce.
6. **Planning** : environ 11 jours de travail pour ui-ux et 4 pour le Lead, en 3 vagues calées sur celles de la collection. Pour toi : environ 5 h d'écoute et 3 ou 4 envois groupés.
7. **Point à vérifier tout de suite** : il faut environ 120 envois de sons. Sans vérification d'identité, Roblox limite à **100 envois sur 30 jours** (§6.4).

---

## 1. Inventaire

### 1.1 Les sons qui existent (d'après `src/client/UI/FeedbackSounds.luau` et la Config)

Tous les sons d'action viennent de la **bibliothèque audio gratuite de Roblox** (Creator Store, prix 0). Ils sont publiés par **ProSoundEffects** (userId 7462895450) ou par **Roblox**, sous la licence de la bibliothèque Roblox : utilisables dans les expériences Roblox, sans envoi de notre part. **Aucun n'a été écouté en jeu par ui-ux** : ils ont été choisis d'après leur titre (FeedbackSounds le dit).

| Fichier (titre dans la bibliothèque) | Créateur | Clés qui l'utilisent | Problème |
|---|---|---|---|
| « Synth Sparkle Tone High Pitch Bell Tone Ding » `9126073001` | ProSoundEffects | PlaceBeauty100, PadAppear, PadReady, GuideHint, RevealLimited, RevealFrost, BannerChime, ChestClimb, + marche arrière de la dameuse | **8 usages** : il ne veut plus rien dire |
| « Wood Hit Giant Wood Beam » `9126267420` | ProSoundEffects | Tick, Refuse, BagUse, JoyTick, ChestTick, IceCrack, **envol du chocard** (hauteur 1,9) | **6 usages + l'oiseau** : une poutre n'est ni une aile ni de la glace |
| « Magic Twirling Spinning Chime » `9125644661` | ProSoundEffects | Star, RevealLegendary, RevealMythic, JoyFanfare | Légendaire et Mythique ont le même son |
| « Roblox_UI_Tonal_Stinger » `15675043410` | Roblox | GroomDone, LevelUp, RevealDivine, RevealDiamond | Le Divin sonne comme un passage de niveau |
| « Snowball Hits Lands » `9119310905` | ProSoundEffects | Place, ChestThud, ChestStop, **pouf de la bâche**, sabots du chamois, forfait enfant | correct pour la neige, mais partout |
| « Magical Exit Sparkling Clinking Chimes » `9125635297` | ProSoundEffects | Gift, RevealCommon, StoryFindSouvenir, **glissade de la bâche** | des grelots magiques pour une toile : faux |
| « Synth Sparkle Bell Tone Burst » `9126072453` | ProSoundEffects | Upgrade, RevealRare | — |
| « Synth Sparkle Ping » `9126076030` | ProSoundEffects | SkillUnlock, RevealEpic | — |
| « Rising Whoosh » `9125805579` | ProSoundEffects | BoostOn, RevealRise | — |
| « Snow Shovel » `9119317909` | ProSoundEffects | Remove, IceShatter, escalier déneigé | une pelle pour de la glace qui éclate : faux |
| « Horse Harness Bells » `9114826593` | ProSoundEffects | StationOpen, RevealBell, cloche du village | — |
| « Scrapbook Open And Turn Pages » `9118835414` / `…650` / `…420` | ProSoundEffects | DailyOpen, ChestCreak, UiOpen, UiClose, grincement du télésiège | un carnet pour un télésiège : provisoire |
| « Magic Glows Soft Clusters 1 » `9116394545` | ProSoundEffects | Purchase | — |
| « Magic Glows 2 » `9116394876`, « Magic Glows 3 » `9116394756` | ProSoundEffects | Reward, StoryFindMoney ; BoostGet | — |
| « Coins Drop Wood Table » `9113849011` | ProSoundEffects | Coin | — |
| « Cash Register » `9113728625` | ProSoundEffects | Serve | jugé satisfaisant au 2e test PS5 : à garder |
| « Synth Sparkle Ding » `9126073026` | ProSoundEffects | UiConfirm, StoryMission | — |
| « Switch » `9119713923` / `9119713951` | ProSoundEffects | UiBack, UiMove | — |
| « Magic Glow Pulsing » `9116393976` | ProSoundEffects | PadHold | — |
| « Snow Falls Breaks Into Powder » `9125964822` | ProSoundEffects | BuildRise | — |
| « Wood Knock On Wooden Door » `9120918360` | ProSoundEffects | Hire | — |
| « Whoosh Fast Short Dull » `9120709477` | ProSoundEffects | BoostOff | — |
| « Paper Movement » `9117230665` | ProSoundEffects | UiTab | — |
| « Roblox GUI - Spraypaint » `17208402198` | Roblox | Recolor | — |
| Bruitages de « L'héritage » : `9118046636` (cliquet), `9113286969` (vent), `9120829478` (banc), `9117881523` (levier), `9117028855`, `9117029050` (lampes), `9113910518` (moteur du téléski) | ProSoundEffects | `Config/HeritageCinematic` | titres non relevés dans le code |
| Musiques : « Peaceful Piano Chill Neoclassical Piano » `140509927635162`, « Quiet Night Sanctuary Dream Piano » `71143564740436` | DistrokidOfficial | MusicController (jour, nuit), écran de démarrage | — |
| Musiques : « My Mother B » `9043683845`, « Returning Hope (30a) » `9045879466` | APMOfficial | cinématique, navette | — |

**Silences voulus** (à garder) : revenu automatique des visiteurs et pièces automatiques (retour PS5 du 2026-12-08 : « abusif »), XP flottante, petits rebonds du HUD, marche de la dameuse (vibration seule).

### 1.2 Les sons qui manquent, par priorité pour le 16/01

| Prio | Bloc | Nombre de sons propres | Où c'est décrit |
|---|---|---|---|
| **a** | Bâche du poteau en haut des pistes | 2 (+ 1 aperçu) | §3.1 · **fait, à écouter** |
| **b** | Chocard guide (après le carnet) | 4 (envol, pose, 2 cris) | §3.2 · **fait, à écouter** |
| **c** | Révélations de coffre, Commun à Limited, et phases du coffre | 7 raretés + 1 montée + 2 givres + 7 phases = 17 | §3.3 · 3 raretés faites, 4 prêtes dans le générateur |
| **d** | Un son propre par objet (65 + lagopède offert + 3 Limited) | 69 signatures + ~45 sons d'usage (les familles partagent une base) | §3.4 |
| **e** | Petits guides, aides, cartes | 11 | §3.5 |
| **f** | Actions du début encore sans son propre | 22 | §3.6 |
| | **Total** | **≈ 170 sons**, dont ≈ 120 fichiers à envoyer (le reste : bibliothèque ou variantes d'un même fichier) | |

---

## 2. Familles sonores et échelle de rareté

### 2.1 Les familles (la « voix » du jeu)

Le jeu sonne comme le **carnet de Steve** (DEC-076) dans une **vallée de montagne** : des matières vraies, chaudes et douces. Jamais d'alarme, jamais de bruit agressif, jamais de son « électronique » froid.

| Famille | Matières | Sert à |
|---|---|---|
| **Carnet** | papier, crayon, tampon, cuir, laiton | interface, guides, cartes, quêtes |
| **Neige** | pouf, crissement, poudre, glissade | poses, impacts, glisses, pas |
| **Bois et chalet** | tchac, grincement, porte, cliquet | construction, réparation, coffres |
| **Grelots et cloches** | grelots de traîneau, clochettes, cloche de remontée | récompenses, argent, ouverture |
| **Nature** | ailes, cris d'oiseaux, sabots, vent | animaux, compagnons, monde vivant |
| **Raretés** | verre, cuivres, timbale, braises, chœur, cristal | révélations et objets (échelle §2.2) |

**Tonalité commune** : les sons accordés (cloches, carillons, verre, chœur) sont en **ré majeur** (pentatonique ré-mi-fa#-la-si pour les cascades), pour que deux sons qui se croisent ne jurent jamais. Les musiques ne sont pas toutes en ré : on n'accorde pas la musique, seulement nos sons.

### 2.2 L'échelle des raretés (même logique que les effets de DEC-149)

Chaque rareté **garde** les matières de la précédente et **en ajoute une**. Plus haut = plus long, plus large (grave + aigu), plus d'espace (réverbération), plus fort d'environ 1 LU par cran.

| Rareté | Effet visuel (DEC-149) | Matière ajoutée | Durée | Hauteur | Attaque | Espace | Émotion visée | Vibration |
|---|---|---|---|---|---|---|---|---|
| Commun | aucun | bois sec + grelots | 0,6-0,7 s | médium-aigu (la5) | sèche | 0,4 s | « Sympa ! » petit plaisir | S 0,25 · 50 ms |
| Rare | léger éclat | + clochettes qui montent | 0,8-1,1 s | aigu (ré6-la6) | sèche | 0,7 s | « Oh, joli. » | 2 × S 0,3 · 50 ms |
| Épique | lueur qui pulse | + verre, **montée** de 0,35 s avant, petit vibrato | 1,2-1,8 s | médium (accord ré5-ré6) | douce après la montée | 1 s | « Waouh ! » surprise | L 0,4 · 80 + L 0,5 · 100 |
| Légendaire | étincelles dorées | + cuivres doux (ré-la-ré) + étincelles d'or | 1,5-2 s | large (ré5-la6) | franche, fanfare | 1,3 s | fierté, triomphe | 3 qui montent : 0,4 / 0,55 / 0,7 |
| Mythique | braises + traînée | + timbale grave + cuivres graves + braises qui crépitent | 2-2,5 s | grave (ré3-ré5) | coup de timbale | 1,6 s | puissance, « c'est rare » | 4 qui montent, la dernière L 0,85 · 160 |
| Divin | couleur qui change et bouge | + chœur doux + carillon qui monte + couleur qui bouge (léger flottement de hauteur) | 2,5-3 s | très large (ré4-ré7) | lente, qui s'ouvre | 2 s | émerveillement, « magique » | battement de cœur (5 impulsions) |
| Limited | noir caméléon | cloche de cristal **à l'envers** (elle gonfle), frappe, accord qui change de couleur (ré → si bémol → ré) + tampon du numéro | 1,8-2,6 s | aigu et grave mêlés | gonfle puis frappe | 1,5 s | « unique au monde » | 3 mêlées, longue, comme le cristal |

**Montée (anticipation)** : dès Épique, un souffle qui monte joue **pendant** que le coffre tremble (1,3 à 2,8 s, étirable, existe déjà comme clé `RevealRise`). Il passe sous la révélation sans couper.

**Givre et diamant givré** (DEC-097) : une couche par-dessus la rareté, jamais à la place. Givre : craquement de glace qui monte (0,5 s, aigu). Diamant givré : la glace éclate en morceaux (1 s) + carillon qui monte.

### 2.3 Fiche d'un son (forme de toutes les fiches)

**Texture** (de quoi c'est fait) · **durée** · **hauteur** (grave, médium, aigu, ou note) · **attaque** (sèche = moins de 5 ms ; douce = 20 à 80 ms ; lente = plus de 150 ms) · **émotion** · **famille** · **vibration**. Notation des vibrations : `S` = petit moteur, `L` = gros moteur, puis intensité (0 à 1) et durée ; `→` = pause de 50 ms entre deux impulsions. Même forme que les impulsions de `UI/Feedback` (`{ motor, intensity, ms, gapMs }`).

---

## 3. Fiches des sons

### 3.1 (a) La bâche du poteau en haut des pistes — **fait, à écouter**

Moment : achat de l'ouverture de la piste. La bâche tient 0,9 s (`TarpHoldSeconds`), glisse 0,6 s (`TarpSlideSeconds`), puis tombe dans la neige. Aujourd'hui : grelots magiques (`Gift`) puis « Snowball Hits Lands » plus aigu.

| Fichier | Texture | Durée | Hauteur | Attaque | Émotion | Vibration |
|---|---|---|---|---|---|---|
| `sfx_bache_glisse.ogg` | toile épaisse qui frotte le bois : bruit filtré dont la bande monte un peu quand la toile prend de la vitesse, fibres qui crissent, masse grave, petit battement d'air quand elle quitte le poteau | 0,79 s (glissade 0,62 s + air) | médium (0,95 à 1,75 kHz), corps grave | douce (70 ms) : la toile se met en mouvement | « Ça se dévoile… » attente | S 0,2 · 400 ms, intensité qui monte (repli : S 0,25 · 60) |
| `sfx_bache_pouf.ogg` | « pouf » moelleux : coup sourd entre 190 et 80 Hz (audible sur une télé et un téléphone), bouffée « pf », poudre qui retombe, quelques cristaux | 0,57 s | grave-médium | sèche mais ronde (3 à 6 ms) | « Tadaa ! » satisfaction | L 0,35 · 70 |
| `sfx_bache_complet.ogg` | aperçu : glissade puis pouf à 0,6 s, glissade baissée de moitié (le pouf est la récompense) | 1,09 s | — | — | — | — |

Branchement proposé au Lead : `sfx_bache_glisse` au début de la glissade, `sfx_bache_pouf` à la fin (2 fichiers, pour suivre `TarpSlideSeconds` s'il change). Son **3D** sur le panneau (AudioEmitter), entendu des autres joueurs à moins de 60 studs ; pour le joueur qui achète, la caméra fait déjà le coup d'œil : pas besoin de son à plat.

### 3.2 (b) Le chocard guide — **fait, à écouter**

Moment : après le carnet, guide facultatif vers les trouvailles de Steve (DEC-157 point 4). Aujourd'hui : coup de poutre en bois très aigu (`Tick`, hauteur 1,9).

| Fichier | Texture | Durée | Hauteur | Attaque | Émotion | Vibration |
|---|---|---|---|---|---|---|
| `sfx_chocard_envol.ogg` | 5 battements d'ailes qui ralentissent et s'éloignent (« whup » d'air vers 900 Hz, plumes, poussée grave), plus sombres à mesure qu'il s'éloigne | 0,77 s | médium | 9 ms par battement | « Suis-moi ! » invitation | aucune (le joueur ne touche à rien) |
| `sfx_chocard_pose.ogg` | 2 battements de freinage, petit toc de pattes, poudre | 0,35 s | médium-aigu | sèche | « Ici ! » | aucune |
| `sfx_chocard_cri_1.ogg` | petit cri roulé « tchiirr » : sifflet qui monte de 2,05 à 2,65 kHz puis retombe, roulement à 36 Hz, filtré au-dessus de 5 kHz pour ne jamais être strident | 0,61 s (cri 0,3 s + écho) | aigu doux | douce (15 ms) | joie, compagnon malin | aucune |
| `sfx_chocard_cri_2.ogg` | variante : deux syllabes « tchip-tchiip », la 2e plus haute | 0,64 s | aigu doux | douce | curiosité | aucune |

Règles : un cri **seulement** quand il se pose près d'une trouvaille (jamais en vol continu), au plus un cri toutes les 8 s ; tirage entre les 2 cris sans répéter le précédent ; ± 1 demi-ton. Son **3D** sur l'oiseau, jusqu'à 60 studs. Il ne joue rien pendant une cinématique, une aide de niveau 2 ou 3, un projecteur.

### 3.3 (c) Révélations de coffre, de Commun à Limited

**Faits, à écouter** : `sfx_revelation_commun.ogg`, `sfx_revelation_epique.ogg`, `sfx_revelation_divin.ogg`. **Prêts dans le générateur** (`--all`) : Rare, Légendaire, Mythique, Limited.

| Clé (FeedbackSounds) | Fichier | Description précise | Durée | Émotion | Vibration (existe dans RARITY_REVEAL) |
|---|---|---|---|---|---|
| RevealCommon | `sfx_revelation_commun` | « tchac » de bois (520 Hz), 3 grelots, une note de glockenspiel la5 | 0,72 s | petit plaisir | S 0,25 · 50 |
| RevealRare | `sfx_revelation_rare` | petit bois + 3 cloches à main qui montent (ré6, fa#6, la6, tous les 90 ms) + grelots sur la dernière | 1,1 s | « joli » | S 0,3 · 50 → S 0,3 · 50 |
| RevealRise | (existe : « Rising Whoosh ») | souffle filtré qui monte, étirable | 1,3-2,8 s | suspense | S 0,15 qui monte avec le tremblement |
| RevealEpic | `sfx_revelation_epique` | souffle qui monte 0,35 s, puis accord de verre ré-fa#-la-ré (léger battement), tchac doux, quelques étincelles | 1,8 s | surprise | L 0,4 · 80 → L 0,5 · 100 |
| RevealLegendary | `sfx_revelation_legendaire` | cuivres doux ré-la puis accord tenu ré-la-ré, cloches ré6 et la6, étincelles d'or | 2 s | triomphe | 0,4 · 80 → 0,55 · 80 → L 0,7 · 140 |
| RevealMythic | `sfx_revelation_mythique` | deux coups de timbale (ré3), cuivres graves, cloche grave, braises qui crépitent | 2,5 s | puissance | 4 qui montent, dernière L 0,85 · 160 |
| RevealDivine | `sfx_revelation_divin` | chœur « ah » qui s'ouvre (ré4-ré5), carillon pentatonique qui monte (6 notes, 75 ms), cloche de verre, pluie d'étincelles, voix qui flottent (la couleur qui bouge) | 3 s | émerveillement | battement de cœur : L 0,5 · 90 → L 0,8 · 140, deux fois, puis S 0,3 · 200 |
| RevealLimited | `sfx_revelation_limited` | cloche de cristal à l'envers qui gonfle 0,7 s, frappe, accord ré → si bémol → ré, cloche grave sombre | 2,6 s | « unique » | L 0,3 · 300 (gonfle) → L 0,9 · 120 → S 0,5 · 200 |
| RevealBell | (existe) | cloche grave, couche finale Mythique et plus | 1,5 s | solennité | — |
| RevealFrost | à faire | craquement de glace qui monte (bruit aigu en grains de plus en plus serrés) + glint la6 | 0,5 s | « encore mieux ! » | S 0,35 · 40 ×3 serrées |
| RevealDiamond | à faire | glace qui éclate (éclats de verre aigus, 1 s) + carillon ré6-ré7 | 1,2 s | rareté extrême | L 0,6 · 80 → S 0,6 · 200 |

**Phases du coffre** (`OUVERTURE_COFFRE.md` §10, aujourd'hui provisoires) :

| Clé | Description | Durée | Vibration |
|---|---|---|---|
| ChestThud | coffre de bois ferré qui se pose dans la neige : pouf grave + ferrures qui tintent | 0,4 s | L 0,4 · 70 |
| ChestClimb | la lumière monte d'un cran : une note de cloche, ré6 puis fa#6 puis la6 (3 fichiers ou hauteur réglée) | 0,3 s | S 0,2 · 30 par cran |
| ChestCreak | couvercle de bois et charnières de fer qui s'ouvrent (grincement court, pas inquiétant) | 0,6 s | S 0,3 · 120 |
| ChestTick | tic de bois très court (bande qui défile), 3 prises, hauteur qui baisse quand la bande ralentit | 0,05 s | aucune (trop rapide) |
| ChestStop | tampon sur papier (arrêt d'une bande) | 0,2 s | S 0,3 · 40 |
| IceCrack | craquement de glace | 0,5 s | S 0,35 · 40 ×2 |
| IceShatter | glace qui éclate en morceaux | 1 s | L 0,6 · 100 |

**Ordre et durée** : montée (si Épique et plus) → éclatement (son de rareté + vibration) → carte (signature de l'objet, §3.4, 0,25 s après l'éclatement, 6 dB sous la rareté). « Ouverture rapide » : pas de montée ; à 5 coffres ou plus, seule la meilleure rareté du lot joue son son complet, les autres jouent ChestStop. « Cinématiques courtes » (D12) : la montée est raccourcie, jamais la rareté.

### 3.4 (d) Un son propre pour chacun des 65 objets et des 3 Limited

**Principe** (pour tenir le délai sans faire 138 sons à la main) :
- **Usage** : le son que l'objet fait dans le monde (on l'entend en jouant, les autres aussi en 3D). Les objets d'une même famille partagent une **base d'usage** (même luge, mêmes skis) et gardent une **couche de rareté** propre (§2.2).
- **Signature à l'obtention** : 0,3 à 0,6 s, le « cri » de l'objet (le sifflet de la marmotte, le déclic de l'appareil photo…). Elle se pose sur la révélation de sa rareté au moment où la carte apparaît, et rejoue à l'équipement.
- Source : `B` = bibliothèque Roblox (§6.1) ; `G` = générateur (§6.2) ; `B+G` = base de la bibliothèque + couche générée.

**Émotions par famille** : compagnons = tendresse et compagnie ; glisses = vitesse et liberté ; lance-boules et impacts = jeu, rire, « je t'ai eu » sans violence ; objets posés = fierté d'embellir ; potions = petite magie ; émotes = humour ; Limited = prestige.

#### Commun (11 tirables + lagopède offert)

| id | Usage : texture · durée · hauteur · attaque | Signature (obtention, équipement) | Vibration à l'usage | Source |
|---|---|---|---|---|
| `PalPtarmigan` lagopède | arrive et suit : petit froufrou d'ailes + « krrr » sec et roulé, 0,3 s, 700-1 200 Hz, douce ; pas légers dans la neige | « krrr » + un grelot | S 0,2 · 40 à l'arrivée | G |
| `PalStoat` hermine | petits « tchk-tchk » rapides, 0,25 s, 2-3 kHz, sèche ; trottinement très léger | « tchk-tchk » | aucune (compagnon) | G |
| `PalTit` mésange | sur l'épaule : « tsi-tsi-tuu », 3 notes, 0,4 s, 4-6 kHz, douce ; froufrou à la pose | « tsi-tsi-tuu » | S 0,15 · 30 à la pose | G |
| `EmoteSnowAngel` ange de neige | 2 balayages de neige (bras, jambes), 0,5 s chacun, médium, douce ; à la fin, note de glockenspiel la5 | balayage + la5 | S 0,2 · 400 pendant le balayage | G |
| `EmoteBellySlide` glissade à plat ventre | « hop » de veste qui tombe, glissade sur la neige (souffle filtré qui suit la vitesse), « pof » à l'arrêt | « hop » + pof | L 0,3 · 80 au plongeon | B+G |
| `SnowFort` fort de neige | 3 tapes de neige tassée (« pat », 80 ms, médium), tassement « pouf » ; boule reçue : coup mat | 3 « pat » | S 0,25 · 40 par tape | G |
| `SnowTarget` cible | touchée : « DING » métallique clair, 0,6 s, la5 ; mouche : double ding ré6 ; score : tic de compteur | « DING » | S 0,3 · 50 (mouche : ×2) | G |
| `PotionLuckCocoa` chocolat de chance | tasse en faïence qui tinte, gorgée, 3 notes de trèfle (ré6-mi6-fa#6), 0,8 s, douce | tintement + 3 notes | S 0,25 · 60 | B+G |
| `ImpactPof` impact « Pof » | boule qui touche : « pof » de poudre, 0,25 s, médium, ronde | « pof » | S 0,3 · 40 (lanceur) | G |
| `ArchLantern` lanterne d'arche | on passe dessous : carillon de laiton, 2 notes la5-ré6, 0,6 s ; allumage : « fwip » doux | 2 notes | aucune | G |
| `BenchCastIron` banc en fonte | assis : grincement de fonte, la neige glisse du dossier (souffle) et tombe (« plop ») | grincement court | S 0,2 · 60 en s'asseyant | B+G |
| `DeckchairPlaid` transat | allongé : toile qui se tend + bois qui craque doucement, 0,5 s, grave-médium | toile tendue | S 0,2 · 60 | B+G |

#### Rare (11)

| id | Usage | Signature | Vibration | Source |
|---|---|---|---|---|
| `PalMarmot` marmotte | sifflet court « fiit » (2,5 kHz, 0,2 s, doux, jamais l'alarme stridente) ; elle rapporte : grattage, « pop », tintement de l'objet (flocon doré : carillon) | « fiit » | S 0,25 · 50 quand elle rapporte | G |
| `PalMarmotBeanie` marmotte à bonnet | même sifflet, +2 demi-tons ; elle remet son bonnet : laine « fwp » | « fiit » aigu + fwp | idem | G |
| `RideSledWood` luge en bois | départ : poussée (bois qui craque + neige), glissade : patins sur neige (souffle grave dont la hauteur suit la vitesse, en boucle), arrêt : gerbe « shhh » ; couche Rare : bois clair qui craque aux virages | craquement + gerbe | L 0,3 · 100 au départ ; S 0,15 en continu selon la vitesse | B+G |
| `SkisWoodRare` skis Rare | fixations « clac » (bois + métal) ; virage : « shhk » de carre + petite clochette (au plus toutes les 2 s) | clac + clochette | S 0,15 · 40 à chaque virage | B+G |
| `TrailFlakes` traînée de flocons | au départ d'une course : bruissement de flocons qui scintillent, 0,6 s ; rien en continu | scintillement | aucune | G |
| `TrailBlueMist` brume bleue | au départ : souffle aérien « hhh » qui gonfle, 0,8 s, grave-médium | souffle | aucune | G |
| `AuraFrost` aura de givre | à l'équipement : anneau de givre qui se forme (crépitement de glace qui monte), 0,6 s | crépitement | S 0,25 · 60 | G |
| `GadgetShovel` pelle | pelle qui racle + mur de neige qui monte (« whoumpf » qui grossit), 0,6 s ; boule arrêtée : coup mat | raclement + whoumpf | L 0,4 · 90 | B+G |
| `PotionSpeed` thermos de vitesse | bouchon qui couine, gorgée, « wouip » qui monte, 0,7 s ; fin de l'effet : note qui descend | « wouip » | S 0,3 · 80 | B+G |
| `SnowmanSkier` bonhomme skieur | son écharpe tourne vers toi : battement de laine + grelot du bonnet, 0,4 s | grelot | aucune | G |
| `DanceChamois` danse du chamois | rythme de sabots et de bois (claves), 120 battements par minute, boucle de 4 s pendant la danse | 2 temps de claves | aucune (émote) | G |

#### Épique (13)

| id | Usage | Signature | Vibration | Source |
|---|---|---|---|---|
| `PalOwlSnowy` chouette des neiges | « hou-hou » doux (400 Hz, 0,6 s) ; elle éclaire : nappe de verre qui pulse (couche Épique) | hou-hou | aucune | G |
| `PalOwlLantern` chouette à lanterne | hou-hou + lanterne qui se balance (petit grincement de métal) + flamme qui vacille | grincement + hou | aucune | B+G |
| `RideBoardPine` planche en pin | sangles « clic », carre « shhhk » selon la vitesse, saut : « tok » de bois, réception : pouf ; couche Épique : verre qui pulse aux virages | « clic » + shhhk | S 0,3 · 50 au saut, L 0,4 · 70 à la réception | B+G |
| `SkisWoodEpic` skis Épiques | base des skis + verre qui pulse à chaque virage | verre qui pulse | S 0,15 · 40 | B+G |
| `TrailFlakesEpic` traînée Épique | départ : souffle violet + verre qui pulse, 0,8 s | idem | aucune | G |
| `AuraFrostEpic` aura Épique | équipement : anneau de givre + verre qui pulse (vibrato 5 Hz), 1 s | idem | S 0,3 · 80 | G |
| `RideSledEpic` luge Épique | base de la luge + verre qui pulse dans les virages | idem | comme la luge | B+G |
| `SprayIce` gerbe de glace | carre sur la glace « tsss » + cristaux qui tintent (grains de verre aigus) pendant 1,5 s | « tsss » + tintement | S 0,2 · 60 | G |
| `IglooLantern` igloo lanterne | on entre : souffle étouffé, dedans tout s'assourdit (filtre), lanterne qui crépite ; fenêtres qui s'allument « fwip-fwip-fwip » | 3 « fwip » | aucune | G |
| `SnowmobFlames` motoneige flammes | moteur de la motoneige (base commune) + « fwoosh » de flammes à l'accélération | « fwoosh » | moteur : S 0,1 en continu ; fwoosh L 0,4 · 120 | B+G |
| `GadgetCamera` appareil photo | déclic « clic-clac », film qui avance, la photo tombe en voletant (papier) | clic-clac | S 0,3 · 30 au déclic | B+G |
| `LauncherPine` lance-boules en pin | tir : ressort « thunk » + bois de pin + boule qui siffle doucement ; à la 1re personne : plus proche, plus de grave | thunk | L 0,35 · 60 par tir | B+G |
| `GearPogo` bâton sauteur | ressort « boïng » (sinus qui glisse, rond, pas caricatural) + onde de neige « whoumpf » ; la hauteur monte quand on enchaîne | boïng | L 0,35 · 70 par rebond | G |

#### Légendaire (12)

| id | Usage | Signature | Vibration | Source |
|---|---|---|---|---|
| `PalFoxGold` renard doré | petit jappement (1,2 kHz, 0,2 s) + étincelles d'or ; il flaire : reniflements, puis « ding » quand il trouve | jappement + or | S 0,3 · 60 quand il trouve | G |
| `SkisGoldLeaf` skis feuille d'or | base des skis + carillon d'or au virage | carillon d'or | S 0,15 · 40 | B+G |
| `BoardLegend` planche Légendaire | base de la planche + étincelles d'or | idem | comme la planche | B+G |
| `TrailFlakesLeg` traînée Légendaire | départ : cascade d'étincelles d'or, 1 s | cascade | aucune | G |
| `AuraFrostLeg` aura Légendaire | équipement : accord d'or (cuivre doux + cloche) + étoiles qui tintent | accord | S 0,35 · 80 | G |
| `RideSledGold` luge dorée | base de la luge + étincelles d'or | idem | comme la luge | B+G |
| `LauncherGold` lance-boules doré | 3 « thunk » très rapides + étincelle d'or sur chaque boule | 3 thunk | L 0,35 · 50 ×3 | B+G |
| `SnowmobChrome` motoneige chromée | moteur plus lisse + « shing » de métal brillant à l'équipement ; appel : petit klaxon de 2 notes (ré-la), mignon | shing | S 0,3 · 60 | B+G |
| `Carousel` carrousel | boîte à musique originale (8 mesures en ré majeur, timbre de glockenspiel) + mécanisme qui grince doucement + cloche au départ ; 3D, entendu à 25 studs | cloche + 2 mesures | aucune | G |
| `StatueChamois` statue de chamois | la tête tourne : pierre qui frotte, puis scintillement | scintillement | aucune | B+G |
| `FireGolden` feux d'artifice dorés | sifflet qui monte, « pop » doux (pas une détonation), crépitement d'or ; jamais plus de 3 en même temps | sifflet + pop | L 0,4 · 80 au départ | G |
| `ImpactAvalanche` impact avalanche | grondement « whoumpf » de neige + « pof » étouffé (la cible enfouie) + petit « ding » comique | whoumpf + ding | L 0,5 · 120 | G |

#### Mythique (9)

| id | Usage | Signature | Vibration | Source |
|---|---|---|---|---|
| `PalChamoisEmber` chamois de braise | sabots + braises qui crépitent + souffle de naseaux ; élan : souffle avec traînée de braises | souffle + braises | S 0,3 · 80 à l'élan | B+G |
| `LauncherEmber` lance-boules de braise | thunk + braise qui grésille en vol ; impact : « tsss » de vapeur dans la neige | thunk + tsss | L 0,4 · 60 | B+G |
| `RideSledEmber` luge de braise | base de la luge + crépitement grave en boucle (très bas) | braises | comme la luge | B+G |
| `SkisWoodMyth` skis Mythiques | base des skis + sifflement de lave aux virages | lave | S 0,2 · 40 | B+G |
| `BoardMyth` planche Mythique | base de la planche + lave | idem | comme la planche | B+G |
| `TrailFlakesMyth` traînée Mythique | départ : braises qui s'envolent, 1,2 s | braises | aucune | G |
| `AuraFrostMyth` aura Mythique | équipement : allumage « fwoomp » d'un anneau de flammes + crépitement | fwoomp | L 0,45 · 100 | G |
| `SnowmobEmber` motoneige de braise | moteur + grondement de lave sous le moteur | grondement | comme la motoneige | B+G |
| `ImpactIceStatue` impact statue de glace | la cible gèle : craquement qui monte (0,6 s), puis se brise : éclats de verre (1 s) | craquement + éclats | L 0,5 · 100 au bris | G |

#### Divin (9)

Signature commune : **la couleur qui bouge** = chœur doux dont la hauteur flotte lentement (± 10 centièmes de demi-ton), comme l'aurore qui coule sur l'objet.

| id | Usage | Signature | Vibration | Source |
|---|---|---|---|---|
| `SkyAurora` aurore boréale | tout le serveur : le chœur s'ouvre (6 s, une fois), puis une nappe très basse qui flotte dans le bus Ambiance | chœur | L 0,3 · 400 qui monte puis descend | G |
| `PalAuroraSpirit` loup de glace | hurlement doux et lointain (sinus avec formants, 1,5 s, réverbération) à la téléportation + éclats de cristal + souffle | hurlement | L 0,4 · 200 à la téléportation | G |
| `SnowmobileAurora` motoneige « Feu bleu » | moteur + flammes bleues (fwoosh avec voix qui flottent) | fwoosh bleu | comme la motoneige | B+G |
| `LauncherAurora` lance-comètes | chaque boule : souffle avec traînée d'étincelles qui descend ; impact : gerbe d'étoiles (carillon) | carillon d'étoiles | L 0,45 · 70 par tir | G |
| `RideSledAurora` luge d'aurore | base de la luge + chœur qui flotte | chœur | comme la luge | B+G |
| `SkisWoodDiv` skis Divins | base des skis + chœur au virage | chœur | S 0,2 · 40 | B+G |
| `BoardDiv` planche Divine | base de la planche + chœur | chœur | comme la planche | B+G |
| `TrailFlakesDiv` traînée Divine | départ : rubans d'aurore (chœur + scintillement), 1,5 s | chœur | aucune | G |
| `AuraFrostDiv` aura Divine | équipement : rubans d'aurore qui s'enroulent (carillon qui monte + chœur) | chœur + carillon | battement de cœur doux | G |

#### Limited (3)

| id | Usage | Signature | Vibration | Source |
|---|---|---|---|---|
| `LtdCometIce` comète de glace | autour du joueur : cloche de cristal à l'envers qui gonfle, puis la comète passe (souffle qui tourne) | cristal à l'envers | L 0,3 · 300 qui monte | G |
| `LtdBoardShootingStar` planche étoile filante | décollage : « fwiiing » ; vol plané de 8 s : vent qui monte + scintillement ; atterrissage : pouf + carillon | fwiiing | L 0,4 · 100 au décollage, L 0,5 · 120 à l'atterrissage | G |
| `LtdSkyStars` ciel étoilé | nappe céleste très basse (bus Ambiance) + étoiles filantes qui sifflent ; attraper une étoile : « pling » clair + carillon du coffre | pling | S 0,4 · 60 | G |

**Commun à toutes les signatures** : « Divin » et « Limited » sont aussi joués aux autres joueurs à moins de 40 studs, 10 dB plus bas, seulement l'éclatement (cohérent avec le rayon de `RarityBeam`). En dessous de Légendaire : jamais entendus par les autres à l'obtention.

### 3.5 (e) Petits guides, aides et cartes (`PLAN_AIDES_JOUEUR_BLOQUE.md`)

Règle : ces sons **aident**, ils ne grondent jamais. Doux, courts, bus Interface. Jamais de son qui se répète tant que le joueur ne fait rien (sinon il devient une alarme).

| Moment | Clé proposée | Description | Durée | Émotion | Vibration |
|---|---|---|---|---|---|
| Projecteur forme « monde » qui s'ouvre | GuideSpotOpen | souffle doré qui gonfle + une note grave de glockenspiel (ré5), attaque lente (80 ms) | 0,5 s | « regarde ici » calme | S 0,15 · 60 |
| Projecteur forme « interface » (écran grisé) | GuideSpotUi | papier qui glisse + la même note ré5 | 0,4 s | calme | S 0,15 · 60 |
| Bulle qui apparaît | GuideBubble | petit froissement de page | 0,15 s | — | aucune |
| Croix « Compris » | GuideOk | tic de bois + petite clochette la5 | 0,2 s | « c'est noté » | S 0,2 · 30 |
| Coche « Bravo ! » (action faite) | GuideBravo | crayon qui coche « scritch » + 2 notes qui montent (la5 → ré6) | 0,8 s | fierté douce | S 0,25 · 40 → S 0,3 · 60 |
| Aide niveau 1, plaque ou « ne bouge pas » | HelpGlint | lanterne qui s'allume, un seul tintement doux | 0,4 s | invitation | aucune |
| Aide niveau 1, client au guichet | — | **aucun son** (l'icône pulse ; le client a déjà le sien) | — | — | — |
| Aide niveau 1, argent suffisant | HelpBills | billets qui volettent (papier) | 0,4 s | « tu peux acheter » | aucune |
| Aide niveau 1, coffre | HelpLidPeek | le couvercle se soulève : petit grincement + glint | 0,5 s | curiosité | S 0,2 · 50 |
| Aide niveau 2, la Lueur de Marcel vole | HelpLueurFly | souffle doux + traînée d'étincelles (pentatonique), qui suit le vol | 0,6 s | « je te montre » | aucune |
| Aide niveau 3, manette dessinée | HelpPadIn | papier qui glisse ; la touche dessinée **pressée** : « tok » + coche | 0,25 s | clarté | S 0,2 · 40 à l'apparition |
| Carte conseil qui arrive | TipStamp | tampon « CONSEIL » sur papier + papier qui glisse | 0,3 s | « bon à savoir » | S 0,2 · 40 |
| Carte conseil fermée | TipOut | papier qui glisse (sortie) | 0,15 s | — | aucune |

« Aides : Jamais » coupe aussi ces sons, sauf GuideBravo des coups de pouce. Le chevron hors de l'écran et la caméra qui se recentre n'ont pas de son.

### 3.6 (f) Actions du début encore sans son propre

| Action | Aujourd'hui | Son propre proposé | Durée | Vibration | Source |
|---|---|---|---|---|---|
| Pas dans la neige (le joueur, « monde vivant ») | son de course par défaut de Roblox | crissement de neige, 4 prises tirées au hasard, ± 1 demi-ton | 0,15 s | aucune | B |
| Marcher sur une plaque | PadHold, Place | neige pressée + gros bouton de bois « clonk » + ding ré6 | 0,4 s | L 0,3 · 60 | B+G |
| Achat d'une plaque | Purchase (« Magic Glows ») | tchac de bois + billets froissés + ding la5 | 0,6 s | L 0,45 · 90 → S 0,3 · 50 (existe) | B+G |
| L'objet sort de la neige | BuildRise | à garder, mais à écouter (3 coups de marteau + poudre) | ≤ 2,5 s | existe | B |
| Faire payer un client | Serve (« Cash Register ») | **garder** ; ajouter 2 prises voisines pour la variation | 0,3 s | S 0,22 · 40 | B |
| Lettres de l'enseigne, une par une | Tick, hauteur qui monte | lettre de bois qui claque en place, pentatonique qui monte (ré-mi-fa#-la-si-ré) | 0,12 s chacune | S 0,25 · 35 | G |
| Ampoules qui s'allument | PadReady | filament qui s'allume : « tink » + bourdonnement chaud 0,2 s | 0,3 s | S 0,3 · 40 | G |
| Marches de l'escalier déneigées | Remove (pelle) | raclement de pelle court, une prise par marche, hauteur qui monte | 0,25 s | S 0,35 · 60 (existe) | B |
| Clé de Steve trouvée | — | trousseau qui tinte + carillon 2 notes | 0,6 s | S 0,3 · 60 | B+G |
| Secret inspecté | StoryFindSouvenir (grelots) | page de carnet + clochette « souvenir » | 0,5 s | S 0,3 · 60 | G |
| Réparation : tenir R2 sur le boulon | — | cliquet de clé dont les clics accélèrent + ton qui monte | 3 s, étirable | **vibration qui monte** (DEC-110) : S 0,15 → L 0,6 sur 3 s | B+G |
| Réparation : lâché trop tôt | — | cliquet qui « glisse » (rrrt qui descend), jamais un buzzer | 0,3 s | S 0,2 · 60 | B+G |
| Réparation : boulon serré | — | « clonk » métallique + ding ré6 | 0,5 s | L 0,6 · 100 | B+G |
| Lanterne allumée | LampClick (cinématique) | allumette + flamme « fwoump » + chaleur | 0,6 s | S 0,25 · 60 | B |
| Téléski qui repart | MotorStart (cinématique) | garder + câble qui claque sur les poulies | 3,6 s | L 0,3 · 200 | B |
| Coffre de Marcel qui sort de la neige | ChestThud provisoire | voir §3.3 ChestThud | 0,4 s | L 0,4 · 70 | G |
| 1er cadeau : Fête ×2 | Gift (grelots) | grelots de traîneau en rythme + cuivres en fête (ré-fa#-la), 1,2 s ; plus une petite boucle « ×2 » discrète si le créateur la veut | 1,2 s | 3 qui montent | G |
| Lagopède offert qui arrive | — | voir §3.4 `PalPtarmigan` | 0,3 s | S 0,2 · 40 | G |
| Ouverture du carnet | DailyOpen (« Scrapbook ») | à garder (cuir + pages) | 0,8 s | aucune | B |
| Quête accomplie | — | tampon « VALIDÉ » + carillon 2 notes | 0,6 s | L 0,35 · 70 | G |
| Flèche verte d'amélioration (nouveau début) | — | petit « fwip » qui monte | 0,2 s | aucune | G |
| Client qui part, il a trop attendu | — | 2 notes de bois qui descendent, douces (jamais punitif) | 0,4 s | aucune | G |
| Boule de neige lancée et reçue (si Snowballs allumé) | — | lancer : souffle court ; reçue : « pof » + petit rire de neige (poudre) | 0,3 s | S 0,25 · 40 | G |

---

## 4. Vibrations de la manette

- **Quand** : seulement si la manette est l'entrée active (`UI/Feedback`, existe), jamais sur téléphone au lancement, jamais pendant une cinématique, au plus une vibration toutes les 80 ms (existe), jamais sous 0,12 d'intensité (sinon certains clients ne vibrent pas, existe).
- **Échelle** : une action courante = 1 impulsion `S` de 30 à 60 ms. Une action qui compte (achat, construction) = `L` ou 2 impulsions. Une récompense = des impulsions qui montent. Rareté : voir §2.2. Une vibration ne dure jamais plus de 400 ms, sauf la réparation (3 s qui montent, DEC-110).
- **Pas de vibration** : déplacement de la sélection dans un menu, tics de bandes, compagnons qui font leur vie, sons des autres joueurs, aides de niveau 1.
- **Réglages du joueur** : « Vibrations » oui ou non et intensité 25 à 100 % (existent).
- **« Réduire les mouvements »** (réglage Roblox `GuiService.ReducedMotionEnabled`, et notre option de confort) : les vibrations restent (ce ne sont pas des mouvements à l'écran), mais **tout ce qui imite une secousse disparaît** : pas de battement de cœur, pas de série qui monte de plus de 2 impulsions, pas de vibration continue (motoneige, luge, glisse). Chaque événement devient **une seule impulsion douce** : intensité au plus 0,35, au plus 80 ms. La réparation garde sa montée, mais lente et plafonnée à 0,35 (c'est elle qui explique le geste). **À coder par le Lead dans `UI/Feedback`** (une fonction qui aplatit les impulsions).

---

## 5. Règles de mixage

### 5.1 Catégories (bus) et curseurs

| Bus | Curseur des Paramètres (défaut) | Contient |
|---|---|---|
| Musique | Musique (80 %) | musiques de jour et de nuit, navette, cinématiques ; **étage « canard »** séparé |
| Ambiance | Ambiance (80 %) | vent, nappe de l'aurore, ciel étoilé, igloo, rumeur de la station |
| Effets | Effets (100 %) | actions du joueur, révélations, objets, monde 3D, animaux |
| Interface | Interface (100 %) | menus, guides, aides, cartes |
| Voix | (à venir) | réservé, aucune voix au lancement |

- Le curseur 0..1 est **mis au carré** avant d'être appliqué (0 = silence vrai). Personne ne corrige le mix en touchant au volume d'un son à la main : on corrige la Config du son.
- **« Sons d'action : Désactivés »** coupe les sons d'action et d'interface, **mais garde** les révélations, les signatures d'objets et les sons de l'histoire (proposition, à confirmer par le créateur : ce sont des récompenses, pas du bruit).

### 5.2 Niveaux (mesurés au volume du jeu, bus à 100 %)

| Classe | Niveau visé | Exemples |
|---|---|---|
| Révélation | de −19 (Commun) à −15 LUFS (Divin, Limited), 1 LU par cran | §3.3 |
| Action du joueur | −20 LUFS | achat, pose, faire payer, bâche |
| Monde 3D (autres joueurs, animaux, objets posés) | −23 LUFS à 10 studs | chocard, carrousel, compagnons |
| Interface et guides | −26 LUFS | clics, cartes, projecteur |
| Ambiance | −30 LUFS | vent, nappes |
| Musique | ≈ −28 LUFS | piano |

Crête vraie ≤ −1 dBTP pour le jeu entier ; nos fichiers sortent à −3 dBTP. Le **Volume conseillé** de chaque fichier (`AudioPlayer.Volume`, toujours ≤ 1) est calculé par le générateur : `Volume = 10^((niveau visé − niveau du fichier) / 20)`. Un fichier de moins de 0,4 s n'a pas de niveau intégré mesurable : on le règle par sa crête et à l'oreille.

### 5.3 Priorité et nombre de sons simultanés

Budget du projet : **24 sons en même temps au plus** (`roblox-performance-review`).

| Priorité | Contenu | Voix réservées | Si c'est plein |
|---|---|---|---|
| P0 | révélation, Limited, palier, cinématique | 2 | jamais coupé |
| P1 | actions du joueur | 6 | le plus ancien s'arrête (fondu 30 ms) |
| P2 | interface et guides | 3 | le plus ancien s'arrête |
| P3 | monde 3D (autres joueurs, animaux, objets posés) | 8, les plus proches à moins de 40 studs | le plus loin se tait |
| P4 | ambiance et boucles | 4 | la plus faible se tait |
| Musique | 1 piste (2 pendant un fondu enchaîné) | 1-2 | — |

- **Même son** : 2 voix au plus (3 pour faire payer et les pièces), avec le délai minimum déjà réglé par événement dans `UI/Feedback`.
- **Boucles des glisses** (luge, motoneige, planche) : une seule boucle par joueur ; les autres joueurs à plus de 30 studs n'ont plus de boucle.
- **Variation** : tout son répété (pas, faire payer, tics, pièces, tirs) tire une prise dans une réserve de 3 sans répéter la précédente, ± 1 demi-ton et ± 2 dB. Le générateur fabrique ces prises (même recette, autre graine).

### 5.4 Canard (la musique s'efface sous un grand moment)

- Révélation Épique et plus, Limited, palier, ouverture de la station : Musique −9 dB, Ambiance −6 dB, monde 3D −6 dB, sur l'**étage canard** (jamais sur le curseur du joueur) ; retour en 0,4 s après la fin.
- Rien ne baisse pour un son d'action ou d'interface.
- Cinématique : son propre réglage (existe).

### 5.5 2D ou 3D

- **À plat (2D)** : tout ce qui n'a pas de place dans le monde : interface, révélations, signatures, argent, aides, actions du joueur sur lui-même (`AudioPlayer → AudioDeviceOutput`). Un son à plat n'est **jamais** posé sur une voix 3D accrochée à la caméra (il bougerait quand la caméra tourne).
- **3D** : bâche, chocard, compagnons, objets posés, glisses et tirs des autres joueurs, aurore (`AudioPlayer → AudioEmitter` sur la pièce).

### 5.6 Proposition d'architecture pour le Lead (nouvelle API audio)

- Les nouveaux sons passent par l'API audio : `AudioPlayer` → `Wire` → un objet de volume par bus → étage canard → `AudioDeviceOutput` (2D), ou `AudioPlayer` → `Wire` → `AudioEmitter` (3D). L'objet de volume (`AudioFader`) et le canard sont **à vérifier dans la documentation Roblox** avant le premier usage (jamais utilisés dans `src/`). `Cinematic/Heritage/Foley` utilise déjà `AudioPlayer` avec repli sur `Sound` : bon modèle.
- Les sons 3D ont besoin d'un auditeur : `SoundService.DefaultListenerLocation = Camera`. C'est un **réglage de la place dans Studio** : accord du créateur avant de le changer.
- L'existant (`Sound` + `SoundGroup` dans `UI/Feedback`) reste, et migre au fil des modifications, sans réécriture massive.
- `UI/FeedbackSounds` reste l'annuaire (clé → identifiant + réglage). ui-ux y ajoute les nouvelles clés **après** l'envoi par le créateur.

---

## 6. Stratégie de source (dans cet ordre)

### 6.1 (i) Bibliothèque audio de Roblox

**Règle** : seulement des sons publiés par **Roblox** ou par une banque sous licence de la bibliothèque (**ProSoundEffects**, et pour la musique **APMOfficial**, **DistrokidOfficial**), prix 0. Jamais un son envoyé par un autre joueur (souvent copié d'un jeu), jamais un son « célèbre ». Les titres de ProSoundEffects sont courts et descriptifs : chercher **avec ce genre de titre**, en anglais, puis filtrer par créateur. Cliquer un son de la boutique insère un ancien `Sound` : **copier l'identifiant** dans la Config, rien de plus.

| Besoin | Mots-clés à essayer dans Studio (Toolbox › Audio) | Ce qu'on écoute |
|---|---|---|
| Bâche (si le synthétique ne plaît pas) | `Tarp Slide`, `Canvas Drag`, `Cloth Movement Heavy`, `Cloth Whoosh` ; pour le pouf : `Snow Impact Soft`, `Snow Clump Drop`, `Snowball Hits Lands` (déjà là) | toile épaisse, pas de plastique qui crisse |
| Ailes du chocard | `Bird Wings Flap`, `Bird Takeoff`, `Pigeon Wings`, `Wings Flutter Small` | petit oiseau, pas de pigeon en ville (bruit de fond) |
| Pas dans la neige | `Footsteps Snow`, `Snow Crunch Step`, `Walking Snow` | 4 pas séparés, sans vent |
| Luge, planche, skis | `Sled Snow`, `Sledding`, `Ski Turn`, `Ski Carve`, `Snowboard Carve`, `Snow Slide Loop` | une boucle propre, sans moteur ni voix |
| Motoneige | `Snowmobile Idle`, `Snowmobile Pass By`, `Snowmobile Rev` | ralenti en boucle + montée |
| Réparation | `Ratchet Wrench`, `Bolt Tighten`, `Metal Clank Small` | clics nets, séparables |
| Lanterne, allumette | `Match Strike`, `Lantern Flame`, `Fire Ignite Small` | court, chaud |
| Clés | `Keys Jingle`, `Key Ring` | un seul trousseau |
| Appareil photo | `Camera Shutter`, `Film Camera Click` | mécanique, pas numérique |
| Pelle et neige | `Snow Shovel` (déjà là), `Snow Scrape`, `Snow Pack` | sans voix |
| Tasse, gorgée | `Ceramic Cup Set Down`, `Drink Sip` | discret, rien de « dégoûtant » |
| Cliquet du télésiège (à remplacer) | `Chairlift`, `Pulley Creak`, `Metal Creak Small` | grincement court, pas inquiétant |

Chaque identifiant retenu va dans le tableau des crédits (§6.5), avec son titre et son créateur.

### 6.2 (ii) Sons synthétisés par nos propres scripts

`tools/audio/synth_sfx.py` (Python + numpy, ffmpeg pour l'encodage et la mesure ; aucun outil payant, aucun échantillon, aucun service en ligne).
- **Ce qu'il fait bien** : cloches, carillons, verre, grelots, cuivres doux, chœur doux, timbale, souffles, neige, pouf, bois, braises, sifflets d'oiseaux, ressorts. Donc : toutes les révélations, les signatures, les guides, les couches de rareté.
- **Ce qu'il fait mal** (→ bibliothèque) : moteurs réalistes, pas, voix, foule, animaux réalistes de près.
- **Mélange conseillé** (réponse à la question Q8 de `COLLECTION_LANCEMENT.md`) : une base de la bibliothèque pour l'usage dans le monde + une couche courte générée pour la rareté et la signature. C'est la variante « ≈ 4 jours » de la collection, mais avec une vraie identité par objet.
- **Règles** : mono, 48 kHz, attaque au temps 0 (pas de silence au début), crête vraie −3 dBTP, graines fixes (même commande = même fichier, vérifié), fichiers `.ogg` dans `assets/audio/`, nommés `sfx_<famille>_<nom>.ogg`.

### 6.3 (iii) Rien de payant, rien en ligne sans accord

Aucun générateur de sons en ligne, aucune banque payante, aucun abonnement. S'il le faut un jour : demande au créateur, avec le prix et la licence.

### 6.4 Envoi sur Roblox (action du créateur)

- Envoi par le créateur (Asset Manager, ou Open Cloud avec sa clé), **de préférence au nom du groupe** qui possède le jeu ; sinon, donner l'accès à l'expérience sur la page de l'asset (sinon le son ne joue que pour lui).
- **Quota** : 100 envois sur 30 jours sans vérification d'identité, 2 000 avec. Il faut **≈ 120 envois** d'ici le 16/01 : **à vérifier tout de suite** (question 2 du §8). Repli si le compte n'est pas vérifié : plus de sons de la bibliothèque pour l'usage, et des variantes regroupées dans un seul fichier lu par morceau (à tester d'abord : un ancien rapport signale des lectures par morceau non comptées).
- Les sons sont modérés avant que les autres joueurs les entendent : envoyer **une vague à la fois**, au moins 2 jours avant le Play de la vague.

### 6.5 Crédits

| Fichier | Source | Licence | Date |
|---|---|---|---|
| `assets/audio/sfx_*.ogg` (10 fichiers du §9) | générés par `tools/audio/synth_sfx.py` (projet) | propriété du projet, aucun tiers | 2026-12-11 |
| Sons d'action actuels (§1.1) | bibliothèque Roblox : ProSoundEffects, Roblox | licence de la bibliothèque Roblox, dans Roblox seulement | relevés 2026-12-06 à 2026-12-09 |
| Musiques (§1.1) | bibliothèque Roblox : DistrokidOfficial, APMOfficial | idem | — |

Note pour la future vitrine (vidéos, bandes-annonces hors de Roblox) : vérifier si la licence de la bibliothèque couvre une vidéo publiée ailleurs ; nos sons générés, eux, n'ont aucune restriction.

---

## 7. Planning jusqu'au 16/01 et charge de travail

Calé sur les vagues de `COLLECTION_LANCEMENT.md` §5. Charge en jours d'agent (estimation, non mesurée).

| Période | ui-ux (sons, Config des clés) | Lead (branchement) | Créateur | Fin de période |
|---|---|---|---|---|
| **11-13/12** | écoute des 10 fichiers, retouches du générateur (0,5 j) | — | **écoute (20 min)**, « oui » pour l'envoi bâche + chocard ; vérification d'identité (quota) | envoi 0 : 5 à 7 fichiers |
| **Vague 1 : 14-23/12** | 7 révélations + givres + 7 phases du coffre (1,5 j) ; 11 sons des guides et aides (0,5 j) ; 22 sons du début (1 j, dont la recherche de mots-clés) ; signatures et usages des objets de la vague 1 (compagnons, potions, traînées, auras, pelle, aurore, comète : ≈ 25 objets, 2 j) ; clés dans `FeedbackSounds` (0,25 j) | bus de l'API audio, canard, priorités, aplatissement des vibrations (2 j) ; branchements (0,5 j) | recherche dans Studio avec les mots-clés (1 h) ; **envoi 1** (≈ 55 fichiers) le 20/12 au plus tard | **Play 1** (23/12) : on entend la vague 1 |
| **Vague 2 : 24/12-3/01** | glisses (luges, planches, skis, motoneiges : ≈ 18 objets, bases de la bibliothèque + couches), lance-boules (4), impacts (3), fort, cible (2,5 j) | boucles des glisses, sons 3D des autres joueurs (1 j) | **envoi 2** (≈ 35 fichiers) le 31/12 au plus tard | **Play 2** (3/01), test PS5 du créateur (8/01) : écoute à la télé et au casque |
| **Vague 3 : 4-12/01** | objets posés (7), émotes (3), feux, appareil photo, pogo, gerbe, 2 Limited (≈ 16 objets, 2 j) ; passe de mixage : 5 min de jeu enregistrées, mesure du niveau et de la crête, corrections (0,5 j) | branchements (0,5 j) | **envoi 3** (≈ 25 fichiers) le 9/01 au plus tard | **Play 3** (12/01), gel de la liste |
| **13-15/01** | corrections seulement | corrections | — | sortie le 16/01 |
| **Total** | **≈ 11 j** | **≈ 4,5 j** | **≈ 5 h** + 4 envois | |

- Un objet **sans son** le 12/01 sort des tirages (`LaunchPool`, DEC-152), comme un objet sans modèle.
- QA (0,5 j) : aucun son hors bus, 24 voix au plus en ville avec 6 joueurs équipés, « Réduire les mouvements » et Vibrations désactivées respectés.
- Plafond d'agents (DEC-071) : ce chantier occupe ui-ux en continu ; le Lead n'en a besoin que 4,5 jours.

---

## 8. Questions pour le créateur (classées)

1. **Écoute** des 10 fichiers du §9 : la bâche (le pouf est-il assez moelleux ?), l'oiseau (quel cri : 1 ou 2, ou les deux en alternance ?), les 3 révélations (l'échelle Commun → Épique → Divin monte-t-elle assez ?).
2. **Ton compte est-il vérifié** (pièce d'identité) ? Sinon, 100 envois sur 30 jours au plus : on bascule plus de sons vers la bibliothèque.
3. **« Sons d'action : Désactivés »** : on garde les révélations et les signatures d'objets (ce sont des récompenses) ?
4. **Fête ×2** : une petite boucle musicale « ×2 » pendant les 5 minutes, ou seulement le son d'arrivée ?
5. **Pas dans la neige** pour le joueur (« monde vivant ») : à faire au lancement (vague 1), ou après ?

## 9. Fichiers à écouter (générés, `assets/audio/`)

Mesures du 2026-12-11 (`py -3 -I tools/audio/synth_sfx.py`, ffmpeg ebur128) :

| Fichier | Durée | Niveau | Crête vraie | Volume conseillé |
|---|---|---|---|---|
| `sfx_bache_glisse.ogg` | 0,79 s | −15,2 LUFS | −3,1 dBTP | 0,51 |
| `sfx_bache_pouf.ogg` | 0,57 s | −22,1 LUFS | −3,4 dBTP | 1,00 |
| `sfx_bache_complet.ogg` (aperçu) | 1,09 s | −20,0 LUFS | −3,2 dBTP | — |
| `sfx_chocard_envol.ogg` | 0,77 s | −18,9 LUFS | −3,4 dBTP | 0,62 |
| `sfx_chocard_pose.ogg` | 0,35 s | trop court | −3,6 dBTP | à l'oreille (≈ 0,5) |
| `sfx_chocard_cri_1.ogg` | 0,61 s | −13,4 LUFS | −3,2 dBTP | 0,33 |
| `sfx_chocard_cri_2.ogg` | 0,64 s | −13,5 LUFS | −3,4 dBTP | 0,33 |
| `sfx_revelation_commun.ogg` | 0,72 s | −18,1 LUFS | −3,2 dBTP | 0,90 |
| `sfx_revelation_epique.ogg` | 1,80 s | −13,9 LUFS | −3,2 dBTP | 0,70 |
| `sfx_revelation_divin.ogg` | 3,00 s | −12,6 LUFS | −3,2 dBTP | 0,76 |

`py -3 -I tools/audio/synth_sfx.py --all --out <dossier>` produit en plus Rare, Légendaire, Mythique et Limited (vérifiés localement, non ajoutés au dépôt). **Statut : généré et mesuré localement ; non écouté par un humain, non envoyé, non importé dans Studio.**
