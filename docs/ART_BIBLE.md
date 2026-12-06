# Art Bible — Mountain Empire Tycoon

Propriétaire : art-blender-artist (D5) · Relecteur : Studio Director · Dernière mise à jour : 2026-12-06 · Statut : **v0.2 — charte du kit visuel de la phase 3** (v0.1 : exigences tirées des planches du propriétaire). Les sections 20 à 26 (palette du kit, matières, silhouettes, niveau de détail, lisibilité, kit produit, idées en plus) complètent les sections 1 à 19 sans les remplacer ; la **direction artistique globale reste à valider par le propriétaire**.

> Les planches de `assets/references/moodboard-2026-12-06/` sont une **référence de direction artistique**, pas une spécification technique. On n'en reproduit aucune image : on en tire des règles, puis on crée des assets 3D originaux (Blender + Roblox Studio) optimisés pour Roblox. Aucune planche n'est intégrée dans le jeu.

## 0. Planches de référence

| Fichier | Contenu principal |
|---|---|
| planche-01-vue-ensemble.png | Vue d'ensemble, village, ski, remontées, hôtel, HUD de gestion, mode construction, ambiance de nuit, expérience joueur |
| planche-02-catalogue-elements.png | Catalogue : bâtiments, remontées, pistes par couleur, éléments de piste, véhicules, personnages, événements, découvertes, effets météo |
| planche-03-direction-artistique.png | Styles architecturaux, paysages, snowpark, UI, économie, systèmes signature, choix de spécialisation |
| planche-04-13-sections.png | 13 sections numérotées : du bâtiment au multijoueur, avec poste de secours, parking, lodge, spa, musée, cabane secrète |
| planche-05-references-completes.png | 16 sections : intérieurs, équipements, carte, réputation, saisons/heures, objets de décor, concepts artistiques |

## 1. Identité visuelle globale
- **Réaliste stylisé premium** : formes réalistes et proportions crédibles, mais matières lisibles, contrastes francs et couleurs légèrement saturées. Pas de photoréalisme bruité, pas de style « low poly plat ».
- **Contraste signature** : neige froide et bleutée ↔ lumière chaude des fenêtres, des lampadaires et du bois. Chaque vue doit contenir ce duo chaud/froid.
- **Lisibilité de loin** : silhouettes nettes des bâtiments et des remontées sur fond de neige ; les pistes de couleur se lisent depuis le village.
- **Personnages Roblox** : les planches montrent des avatars Roblox à proportions classiques dans un décor détaillé. Règle : le décor est plus détaillé que les personnages, mais l'échelle des portes, des sièges et du mobilier est calée sur l'avatar Roblox (≈ 5 studs), jamais sur une échelle humaine réelle.

## 2. Palette (valeurs de départ, estimées à l'œil sur les planches, à affiner par l'Art Director)

| Rôle | Couleur | Usage |
|---|---|---|
| Neige au soleil | #F4F7FB | Sol, toits |
| Neige à l'ombre | #C9D6EA | Ombres, pentes nord |
| Ciel de jour | #6E9BDA → #CFE0F5 | Dégradé `Sky`/`Atmosphere` |
| Bleu nuit | #1B2A4E | Ciel nocturne, fond d'UI |
| Bois de chalet | #6B4528 / #8A5A34 | Façades, balcons |
| Pierre de soubassement | #8C8C88 | Rez-de-chaussée, cheminées |
| Lumière chaude | #FFB65C | Fenêtres, lampadaires, guirlandes |
| Sapins | #1F3B2D | Forêts |
| Rouge signalétique | #C8282E | Cabines, filets, secours |
| Couleurs de pistes | Vert #2FA84F · Bleu #2F6FD6 · Rouge #D63A3A · Noir #1A1A1A | Balisage, carte, UI |

## 3. Architecture et bâtiments
Référence : planches 01 « Infrastructures », 02/03/04 « Architecture & Bâtiments », 05 §2.
- Typologie à couvrir : chalet, hôtel (standard et luxe / lodge), restaurant, magasin de location, gare de remontée, école de ski, poste de secours, parking, spa, boutique.
- Style alpin cohérent : **soubassement en pierre**, étages en **bois sombre**, **toits à deux pans à forte pente** chargés de neige, **balcons en bois ouvragés**, grandes baies vitrées éclairées, cheminées en pierre.
- Plusieurs **styles architecturaux** (planche 03) : traditionnel, chalet de luxe, moderne bois/verre. Un même secteur garde un seul style dominant.
- Hôtel de luxe : volume plus haut (4–5 niveaux), terrasses, piscine extérieure chauffée avec vapeur (planche 01).
- Les bâtiments sont des **kits modulaires** (murs, toits, balcons, fenêtres) réutilisés, pour la variété et la performance.
- Enseignes : texte et logos **originaux** au jeu, aucune marque réelle.

## 4. Remontées mécaniques
Référence : planches 01, 02, 03, 04 §2, 05 §3.
- Quatre types : téléski, télésiège, télécabine, téléphérique. Silhouettes distinctes et reconnaissables de loin.
- Pylônes **gris acier**, cabines **rouges** à vitrages sombres (accent de couleur du domaine), gares avec charpente et toit enneigé.
- Câbles fins et continus, pylônes réguliers alignés sur la pente.
- Contraintes Roblox : cabines et sièges en un seul mesh chacun, réutilisés ; animation côté client ; pas de physique sur les câbles.

## 5. Pistes, éléments de piste et snowpark
Référence : planches 02 « Pistes & Environnement », « Éléments de piste », 03, 04 §3, 05 §4.
- Pistes damées plus claires et lisses que la neige vierge, **bordées de balises de la couleur de la piste**. Lecture claire vert/bleu/rouge/noir, cohérente avec la légende de la carte et de l'UI.
- Éléments : portiques de départ, filets de protection rouges, panneaux de signalisation, kickers, rails et modules du snowpark.
- Snowpark : modules blancs/gris aux arêtes nettes, lisibles en vue de dessus.

## 6. Environnement et paysages
Référence : planches 02/03 « Environnements & Paysages », 05 §1.
- Biomes : sommets rocheux enneigés, forêts de sapins denses, vallées, lacs gelés ou alpins, zones de pistes.
- Étagement réaliste : village en fond de vallée, forêt dense, limite des arbres, alpage, crêtes (voir skill `alpine-environment-design`).
- Profondeur : chaînes de montagnes en arrière-plan avec perspective atmosphérique bleutée.
- Arrière-plans lointains en meshes simples ou en skybox ; le terrain jouable en Roblox Terrain.

## 7. Village, commerces et services
Référence : planche 01 « Village & Ambiance », 02 « Activités & Services », 03 « Activités & Commerces », 04 §7, 05 §8.
- Rue piétonne pavée et enneigée, terrasses de restaurant avec tables en bois, sapin décoré, guirlandes lumineuses.
- Façades commerciales identifiables par leur **vitrine** et leur **enseigne** (location : skis exposés ; restaurant : terrasse ; boutique : vitrine éclairée).

## 8. Intérieurs
Référence : planche 03 « Activités & Commerces », 04 §7, 05 §5, musée 04 §11.
- Bois chaud, cheminée en pierre, fauteuils en cuir, éclairage tamisé ambre.
- Intérieurs simplifiés et chargés seulement à proximité (streaming) ; musée de la station : vitrines, trophées, cadres d'archives, cordons rouges.

## 9. Personnages et visiteurs
Référence : planches 02, 03, 04 §4, 05 §6.
- Avatars Roblox en tenue de ski : casque, masque, veste colorée, pantalon de ski.
- Archétypes lisibles par la silhouette et la couleur : skieurs, familles (avec enfants), touristes (valise), moniteurs, experts, personnel en **rouge avec croix blanche** pour le secours.
- Les tenues sont des créations originales (pas de reproduction de marques).

## 10. Véhicules et équipements
Référence : planches 02, 03, 04, 05 §7.
- Dameuse rouge (chenilles, lame avant, fraise arrière), motoneige, quad, engin de service.
- Équipements : skis, snowboard, bâtons, casque, masque, chaussures (pour location, boutique et récompenses).

## 11. Objets et décoration
Référence : planche 05 §14.
- Kit de décor : sapins (plusieurs tailles), bancs, lampadaires, bacs à fleurs enneigés, bannières, bonhomme de neige, mini-cabines décoratives.
- Tous ces objets sont plaçables en mode construction et servent à la personnalisation.

## 12. Ambiance, lumière, météo et heures
Référence : planche 02 « Ambiance & Effets », 04 §8, 05 §13.
- États à prévoir : ensoleillé, neige, tempête, nuit (avec aurore boréale rare), lever/coucher de soleil.
- Nuit : fenêtres et lampadaires allumés, ciel bleu nuit, étoiles.
- Effets : chute de neige en particules légères, poudreuse soulevée par les skis, vapeur de la piscine.
- **Hiver permanent** : les planches montrent des « saisons » ; on les interprète comme des **variations d'ambiance et d'heure dans l'hiver** (voir question ouverte 1).

## 13. Événements dynamiques
Référence : planches 01, 02, 04 §9, 05 §11.
- Festival d'hiver (arche, feux d'artifice, sapin géant), compétition de ski (podium, trophée), ski nocturne, tempête de neige.
- Les décors d'événement sont des kits temporaires ajoutés au monde, puis retirés.

## 14. Découvertes cachées et exploration
Référence : planches 02, 04 §12, 05 §10.
- Cabane secrète éclairée, panneaux de bois, tour d'observation, indices visuels subtils (lueur, trace, cairn).

## 15. Interface (direction visuelle)
Référence : planches 01 « Gestion & Tycoon », 02/03/04/05 « UI/UX ».
- Panneaux **bleu nuit translucides** à coins arrondis, icônes blanches, accents : vert (gains, validation), or (réputation, récompenses), rouge (annulation).
- HUD : argent, visiteurs, note (étoiles) avec variation en %, menu latéral (Construire, Gestion, Pistes, Personnel, Événements, Boutique, Carte, Paramètres).
- Mode construction : **empreinte au sol lumineuse** (verte = valide, à prévoir rouge = invalide), barre d'outils (rotation, annuler, valider).
- Fiches d'objet (ex. « Chalet de luxe », coût, bonus, bouton Acheter/Améliorer) ; écran de choix de spécialisation (Familiale, Sportive, Luxe, Naturelle, Festive).
- Le détail des écrans revient à l'ui-ux-designer (`docs/ui/`) ; l'Art Bible fixe seulement le style.

## 16. Systèmes signature (représentation visuelle)
Référence : planche 03 « Systèmes signatures ».
- Mountain Pulse : carte stylisée des flux de la station (lignes colorées).
- Musée, Reportages (vignette vidéo), Souvenirs (visiteurs avec mémoire), Découvertes (coffre), Mountain Creator (carte éditable).

## 17. Exigences techniques (pour tous les assets)
Les planches ajoutent : « Modèles optimisés Roblox, textures haute qualité, animations fluides, effets de neige réalistes, performances stables, support mobile & PC ».
- Budgets : voir skills `blender-asset-pipeline` et `roblox-performance-review` (≤ 20 000 triangles par MeshPart, textures 1024² par défaut, kits modulaires, `StreamingEnabled`).
- `Lighting.Technology` Future pour la qualité, avec un mode dégradé validé par le performance-engineer sur mobile.
- Matériaux : SurfaceAppearance PBR pour les assets héros, MaterialVariants partagés pour le reste.

## 18. Critères de validation d'un asset par l'Art Director
1. Respect de la palette et du contraste chaud/froid.
2. Style architectural cohérent avec son secteur.
3. Échelle calée sur l'avatar Roblox.
4. Silhouette lisible à distance.
5. Budget technique respecté (fiche asset remplie).
6. Aucune reprise directe d'une image de référence ni d'un élément protégé.

## 19. Décisions du propriétaire (DEC-006, 2026-12-06)
1. **Hiver permanent** : aucune saison. Les variations « Saisons & Ambiances » des planches deviennent des variations de météo et d'heure dans l'hiver.
2. **Logo** : la version **blanche** (planches 01 à 03) sert de base au logo officiel.
3. **Monnaie** : l'**euro (€)** est la monnaie affichée (icône et HUD), monnaie de jeu sans valeur réelle.
## 20. Palette du kit (source unique : `tools/blender/met_kit.py`, `PALETTE`)
Couleurs en sRGB. Chaque clé est le **suffixe** d'une MeshPart (`MET_<Catégorie>_<Nom>_<Variante>_<Clé>`) ; `tools/blender/apply_palette_studio.luau` (généré depuis la même table) pose matière et couleur dans Studio.

| Clé | Couleur | Matière Roblox | Usage |
|---|---|---|---|
| Snow / SnowShade | #F4F7FB / #C9D6EA | Snow | toits, chapeaux de neige / congères, neige à l'ombre |
| WoodDark / WoodLight / Timber / Bark | #6B4528 / #8A5A34 / #4A3020 / #4A3222 | WoodPlanks / Wood | bardage / balcons, cadres, mobilier / poutres, portes / troncs |
| Stone / Concrete / Roof | #8C8C88 / #9A9A96 / #3B3F46 | Cobblestone / Concrete / Slate | soubassements, cheminées / socles / rives de toit |
| Glass / GlassDark / Light | #FFB65C / #2B3A4F / #FFB65C | SmoothPlastic / Glass / Neon | fenêtres éclairées / vitrages éteints / ampoules |
| Steel / Iron / Rubber | #8E959C / #2A2D33 / #1C1C1E | Metal / Metal / Rubber | pylônes (gris acier) / fer forgé / galets, pneus |
| Red / Yellow / Orange / White | #C8282E / #F2C230 / #E8772E / #F2F2EE | SmoothPlastic | signalétique, secours / canon à neige / filets à neige / pictogrammes |
| PisteGreen / PisteBlue / PisteRed / PisteBlack | #2FA84F / #2F6FD6 / #D63A3A / #1A1A1A | SmoothPlastic | panneaux de piste (§23) |
| Accent | #2F6FD6 (par défaut) | SmoothPlastic | **couleur posée par le code** : jalons, fanions, portes de slalom prennent la couleur de la piste |
| Fabric / FabricCream | #C8282E / #EDE3CF | Fabric | parasols, drapeaux, transats, auvents |
| Fir | #1F3B2D | Grass | aiguilles de sapin |
| Rock / RockFar / SnowFar | #7A7D84 / #7F93B0 / #DCE6F3 | Rock / SmoothPlastic | rochers et falaises proches / roche et neige lointaines (perspective bleutée, sans texture) |

Règles : le rouge `Red` est réservé à la signalétique, au secours, aux enseignes et aux remontées (pas de façade entière rouge sauf la cabane des pisteurs) ; le jaune et l'orange sont réservés aux équipements techniques ; une seule couleur vive par objet en plus du bois et de la neige.

## 21. Matières et pipeline (leçons du banc, `docs/MCPTestReport.md`)
- Le 3D Importer ne garde pas les couleurs Blender : **un objet par matière** (une MeshPart par clé), matière et couleur posées dans Studio par `apply_palette_studio.luau`. Pas de texture au stade du kit : les matières Roblox (Wood, Snow, Cobblestone…) donnent le grain. SurfaceAppearance PBR plus tard, seulement pour quelques assets héros.
- Unités en mètres, import en « Mètre » (« Compteur ») : 1 stud = 0,28 m, échelle vérifiée sur le banc (écart < 0,1 %). Origine au sol, au centre de l'emprise ; **façade côté +Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels`.
- Géométrie construite en bmesh par des scripts reproductibles (`tools/blender/build_assets.py`) : rotation passée dans la matrice de chaque primitive, rien sous le sol (coupé automatiquement), UV en projection boîte (1 UV = 2 m), arêtes vives au-delà de 40° (28 à 30° pour la roche).
- Chaque export est **relu** dans une scène vide (triangles, dimensions, sol, limite de 2 048 studs par axe, budget) ; la fiche `_FICHE.md` est écrite à partir de cette relecture.

## 22. Silhouettes des bâtiments alpins
- Corps simple et trapu, posé sur un **soubassement de pierre** (0,25 à 0,9 m) ; murs en **bois sombre** avec poteaux d'angle et lisses plus sombres ; **toit à deux pans de 32 à 38°**, débord de 0,15 à 0,35 m, **couche de neige de 16 cm** et faîtière de neige arrondie ; cheminée en pierre coiffée de neige.
- Le toit et le débord **restent dans l'emprise** de `Config/Buildings` (le jeu teste les chevauchements sur l'emprise).
- **La montée de niveau se lit à la silhouette**, pas seulement à la couleur : niveau 2 = pignon tourné vers l'avant, balcon ouvragé, baies plus grandes, enseigne en drapeau, terrasse, guirlande. Le niveau 2 est 15 à 25 % plus haut que le niveau 1.
- Chaque service a un **signe distinctif** visible de loin : location = skis colorés et pictogramme skis croisés ; café = auvent rouge ou terrasse, pictogramme tasse ; caisse = pictogramme ticket ; secours = façade rouge et pastille à croix blanche sur le toit. **Aucun texte en géométrie** : les mots viendront de SurfaceGui (traduisibles).
- Fenêtres chaudes (#FFB65C) sur au moins une façade visible : c'est le contraste chaud/froid de §1.

## 23. Niveau de détail et budgets
| Famille | Budget triangles | Plus petit détail | Segments des cylindres |
|---|---|---|---|
| Bâtiment | ≤ 10 000 (kit : 650 à 2 200) | 4 cm (encadrements), 2 cm pour les pictogrammes | 8 à 12 ; poulies 24 |
| Pylône | ≤ 1 500 (kit : 632) | 3 cm (échelle) | 10 à 12 |
| Accessoire, décor | ≤ 2 000, viser < 600 | 1,5 à 2 cm | 6 à 12 |
| Sapin | ≤ 1 500 (kit : 270 à 470) | couronnes dentelées 12 segments | — |
| Horizon, falaise | ≤ 4 000 par module (kit : 900 à 2 600) | — (vu à plus de 1 500 studs) | — |
- Mobile d'abord : moins de MeshParts vaut mieux que moins de triangles (un bâtiment = 12 à 16 MeshParts, un accessoire = 2 à 5). Limite de 2 000 instances par station (TechnicalArchitecture §6) : 40 sapins × 3 pièces = 120.
- Pas de « low poly plat » : les rochers sont subdivisés et bosselés, les sapins ont un bord dentelé, la neige est arrondie (biseaux, faîtières).

## 24. Lisibilité vue de loin (caméra de construction à 55°)
- **Valeur avant teinte** : chaque objet posé sur la neige contient une masse sombre (bois, fer, aiguilles) ; aucun objet entièrement blanc (le portique d'arrivée a un damier noir, le bonhomme de neige un chapeau et une écharpe).
- **Le toit est la façade vue d'en haut** : la neige couvre les toits, donc le repère d'un bâtiment doit aussi se lire depuis le dessus (cheminée, pastille du secours, auvent rouge, terrasse en bois).
- **Pistes : couleur + symbole** (accessibilité daltonisme) : verte = cercle, bleue = carré, rouge = triangle, noire = losange. Même code à reprendre dans l'interface et la carte (skill UI/UX, phase 2). Jalons et fanions en couleur de piste, posés par le code (`Accent`).
- Silhouettes distinctes par famille : bâtiments trapus à toit blanc, remontées en acier gris fin avec une touche rouge (carter), sapins sombres pointus, équipements jaune/orange.
- Horizon : couleurs désaturées et bleutées (`RockFar`, `SnowFar`), aucune texture, laissées à la brume de l'`Atmosphere`.

## 25. Kit produit (2026-12-06, phase 2 en préparation de la phase 3)
57 objets **générés, exportés et relus**, aucun importé dans Studio. Index complet : `assets/models/CATALOGUE.md` ; planches : `assets/references/kit-2026-12-06/kit_P1.png`, `kit_P2.png`, `kit_P3.png`.
- **P1 (21 objets du prototype)** : location niv. 1 et 2, café niv. 1 et 2, caisse à forfaits, gare aval et gare amont du téléski, pylône, perche déployée et repliée, sapins 3 / 5 / 8 m, banc, lampadaire, panneaux de piste vert / bleu / rouge / noir, jalon, fanion.
- **P2 (29 objets d'ambiance)** : 5 rochers, 2 souches, 3 sapins enneigés (dont limite des arbres), ganivelle, filet à neige, filet de sécurité, porte de slalom, piquets de balisage, poteau directionnel, poubelle, râtelier, transat, parasol, borne lumineuse, bonhomme de neige, tas de bois, 2 luges, mât et drapeau, portique d'arrivée, cabane des pisteurs, canon à neige.
- **P3 (7 modules)** : 3 sommets lointains (corne, dôme glaciaire, crête dentelée), 2 modules de rideau d'horizon raccordables, 2 modules de falaise raccordables.
- Point d'attention d'échelle : les modèles sont à l'échelle de l'avatar (1 stud = 0,28 m), alors que le jeu compte ses distances avec `Config/World.StudsPerMeter = 1` (1 « mètre de jeu » = 1 stud). Une piste de « 316 m » mesure donc ≈ 88 m à l'échelle des bâtiments, et les pylônes « tous les 40 m » sont espacés de ≈ 11 m visuels. Cohérent à l'œil autour de l'avatar ; à trancher en phase 3 (garder, ou agrandir la greybox).

## 26. Idées en plus (15 visuels non demandés, à choisir par le propriétaire)
Classées par intérêt pour le pilier construction + gestion (D4). Coût : S (moins d'une demi-journée de script), M (une journée), L (plusieurs).

| # | Visuel | Pourquoi | Coût |
|---|---|---|---|
| 1 | **Kit de file d'attente** : barrières à sangle, tapis, portillon de contrôle des forfaits | Rend la file du téléski (le « problème lisible » du GDD) encore plus visible | S |
| 2 | **Télésiège 4 places** : siège, pince, gare débrayable, pylône | Prochaine remontée après le téléski ; silhouette distincte de loin | L |
| 3 | **Dameuse rouge** (lame avant, fraise arrière) | Prévue en phase 2 (DEC-013), objet héros de la station | M |
| 4 | **Arche d'accueil de la station** avec le logo blanc (DEC-006) | Entrée de la vallée, photo souvenir, repère visuel | S |
| 5 | **Chapelle d'alpage** (petit oratoire à clocher) | Repère visuel de secteur (skill alpine-environment-design) | M |
| 6 | **Refuge d'altitude** et **cabane dans les arbres** | Base visuelle des chalets personnels (D9), à valider avec Game & Economy | M |
| 7 | **Snowpark** : kicker, box, rail, table | Ouvre la spécialisation « Sportive » ; modules à arêtes nettes | M |
| 8 | **Matelas de protection de pylône** rouges | Détail de sécurité crédible, très lisible | S |
| 9 | **Panneau de risque d'avalanche** avec drapeau (échelle 1 à 5) | Ambiance de haute montagne, lien avec la météo future | S |
| 10 | **Station météo et webcam** (mât, anémomètre, panneau solaire) | Habille le sommet, annonce la météo du jeu | S |
| 11 | **Motoneige des pisteurs** avec traîneau | Vie de la station sans PNJ supplémentaire | M |
| 12 | **Lac gelé** : patinoire, bancs, braseros | Activité de soutien, contraste chaud/froid | M |
| 13 | **Tour d'observation et cairns** | Découvertes cachées (§14), repères discrets | S |
| 14 | **Décor de fête d'hiver** : sapin géant décoré, guirlandes, arche lumineuse | Événements (§13) et ski nocturne | M |
| 15 | **Parking enneigé et navette** (abri-bus, chasse-neige) | Arrivée crédible des visiteurs (ils arrivent à pied aujourd'hui) | M |
