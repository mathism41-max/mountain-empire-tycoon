# Import — Icônes « Carnet de Steve » des objets, bâtiments et branches — 2026-12-10

Statut : **envoyé sur Roblox** (59 images, type Image, toutes approuvées ; ids dans les tableaux et dans `docs/reports/icones-carnet-ids-2026-12-10.txt`) et **branché dans `src/client/UI/Icons.luau`** le 2026-12-10 (ui-ux : `stylua --check` et `rojo build` passés). **Pas encore vérifié en jeu.**

Commande : décision du créateur du 2026-12-10, « redessiner les logos du jeu tous dans le style du carnet » (DEC-076). Clés : `src/client/UI/Icons.luau` (non modifié : branchement par l'ui-ux).

## Procédé
- Script : `tools/blender/render_carnet_icons.py` ; il **relit le moteur** de `tools/blender/render_hud_icons.py` (celui du billet vert `MET_Icon_Banknote`, rbxassetid://108817597489004) sans le modifier : petits objets 3D construits en script, rendus en aplats à 3 tons, hachures à l'encre dans les ombres, traits intérieurs d'encre, contour brun foncé #3B2416 (Art Bible §15). Ajout : épaisseur du contour qui varie doucement (5 épaisseurs nettes, ± 2 px à 512) pour l'effet de trait à la main.
- Commande : `blender --background --factory-startup --python tools/blender/render_carnet_icons.py -- <racine> [Clé ...]` (sans clé : les 59 icônes et la planche). Durée mesurée : 3 min 54 s pour tout.
- Aucune image externe, aucun texte, aucune marque, aucun emoji redessiné ; personnages inventés (Marcel : feutre à ruban rouge, moustache blanche).
- Planche de contrôle : `docs/reports/icones-carnet-planche-2026-12-10.png` (2048 × 2248 ; chaque icône à 128 px et à 48 px, sur papier #F2E4C4 puis sur fond sombre #1E2633, clé écrite dessous).

## Fichiers à envoyer (59 images PNG 512 × 512, RGBA, fond transparent ; 7,1 Mo au total)
Dossier : `assets/icons/carnet/`. Envoi Open Cloud `assetType "Image"`, **un envoi par fichier**, après le « oui » du créateur pour ce lot. Noter l'id dans la dernière colonne.

### A. Clés qui n'avaient aucun dessin (24)
| Clé | Fichier | Dessin | rbxassetid |
|---|---|---|---|
| Bench | MET_Icon_Bench.png | banc à lattes de bois, flancs et accoudoirs de fonte, neige sur l'assise | `rbxassetid://123143528770270` |
| Snowman | MET_Icon_Snowman.png | bonhomme de neige, chapeau, écharpe rouge, nez carotte, bras en brindilles | `rbxassetid://102073542892964` |
| Woodpile | MET_Icon_Woodpile.png | tas de bûches vues par le bout (cernes), neige dessus | `rbxassetid://94080724491630` |
| Hearth | MET_Icon_Hearth.png | poêle de fonte, vitre au feu allumé, tuyau | `rbxassetid://119579644137159` |
| Lamp | MET_Icon_Lamp.png | lampadaire de fonte, lanterne carrée allumée, toit enneigé | `rbxassetid://134050949642547` |
| Lantern | MET_Icon_Lantern.png | lanterne tempête : réservoir rouge, globe allumé, anse | `rbxassetid://79448455788475` |
| Bunting | MET_Icon_Bunting.png | guirlande de 5 fanions entre deux mâts | `rbxassetid://137745208154480` |
| EVE | MET_Icon_EVE.png | grande étoile dorée, guirlande de fanions dessous, étincelles | `rbxassetid://101352688528581` |
| OldSignGreen | MET_Icon_OldSignGreen.png | vieux panneau de bois en flèche vers la gauche, rond vert peint | `rbxassetid://84265456133782` |
| OldSignBlue | MET_Icon_OldSignBlue.png | même panneau en flèche vers la droite, rond bleu (forme différente, pas seulement la couleur) | `rbxassetid://139517276185135` |
| WelcomeSign | MET_Icon_WelcomeSign.png | panneau d'accueil sur deux poteaux, petit toit, montagne peinte, sans texte | `rbxassetid://132460704184392` |
| SmallSpots | MET_Icon_SmallSpots.png | petit coin : banc sous un sapin, sur une dalle de neige ronde | `rbxassetid://115495699071170` |
| WelcomeArch | MET_Icon_WelcomeArch.png | arche de rondins à toit, planche vierge suspendue, deux lanternes | `rbxassetid://84841332860645` |
| VillageGate | MET_Icon_VillageGate.png | portail du village : piliers de pierre, deux battants de planches | `rbxassetid://76203296080708` |
| SkiLockers | MET_Icon_SkiLockers.png | armoire à 6 casiers bleus, plaques et cadenas de laiton, skis appuyés | `rbxassetid://80165862583244` |
| Pack | MET_Icon_Pack.png | trousse de secours rouge, croix crème (pas l'emblème de la Croix-Rouge) | `rbxassetid://138095559234859` |
| Snack | MET_Icon_Snack.png | gaufre, crème et fruit rouge, sur serviette | `rbxassetid://104077958875658` |
| Hire | MET_Icon_Hire.png | silhouette (bonnet vert) et badge de laiton étoilé à rubans | `rbxassetid://129058093593293` |
| VillageIgloo | MET_Icon_VillageIgloo.png | igloo à rangs de blocs, entrée éclairée | `rbxassetid://88046644494285` |
| Groomer | MET_Icon_Groomer.png | dameuse à chenilles de 3/4 : lame, cabine, fraise | `rbxassetid://102960943017207` |
| GroomerMachine | MET_Icon_GroomerMachine.png | même dameuse de profil, chenille bien visible, neige soulevée | `rbxassetid://107227562162576` |
| PIS | MET_Icon_PIS.png | petite dameuse sur un velours de neige strié, piquet de piste | `rbxassetid://122922345737102` |
| Beacon | MET_Icon_Beacon.png | gyrophare de station ambre (pas de police), rayons dorés | `rbxassetid://114525519088097` |
| Marcel | MET_Icon_Marcel.png | portrait du vieux guide : feutre à ruban rouge et plume, moustache et sourcils blancs | `rbxassetid://78708643905771` |

### B. Clés qui partageaient un dessin (35)
| Clé | Fichier | Dessin | rbxassetid |
|---|---|---|---|
| Rental | MET_Icon_Rental.png | cabane de location, deux paires de skis appuyées | `rbxassetid://125868297235128` |
| OldStation | MET_Icon_OldStation.png | cabane grise en ruine, toit crevé, fenêtre condamnée, vieille roue de téléski | `rbxassetid://102943894331923` |
| Village | MET_Icon_Village.png | groupe de trois maisons | `rbxassetid://77199606557756` |
| VillageLodge | MET_Icon_VillageLodge.png | gîte : grand chalet à 2 niveaux, balcon, soubassement de pierre | `rbxassetid://90491166058261` |
| Chalet | MET_Icon_Chalet.png | petit chalet trapu, volets rouges, cheminée qui fume | `rbxassetid://113486218886947` |
| Summit | MET_Icon_Summit.png | pic rocheux enneigé (fanion) derrière un petit chalet | `rbxassetid://121753181184081` |
| VIL | MET_Icon_VIL.png | deux maisons et clocher pointu (cloche, horloge) | `rbxassetid://100754972574182` |
| Station | MET_Icon_Station.png | bosse de neige, sapin et petit téléski (pylônes, câble, perches) | `rbxassetid://83905236357326` |
| FirSmall | MET_Icon_FirSmall.png | jeune sapin trapu à 2 étages | `rbxassetid://117371770884217` |
| FirLarge | MET_Icon_FirLarge.png | grand sapin élancé à 5 étages | `rbxassetid://111688091061717` |
| Tree | MET_Icon_Tree.png | pin de montagne à tronc tordu et touffes rondes | `rbxassetid://135984878689874` |
| FirSnow | MET_Icon_FirSnow.png | sapin chargé de neige (presque blanc) | `rbxassetid://75473116231310` |
| VillageTree | MET_Icon_VillageTree.png | sapin décoré : boules, guirlande lumineuse, étoile | `rbxassetid://91239741136288` |
| Treehouse | MET_Icon_Treehouse.png | cabane sur plateforme dans un sapin, échelle | `rbxassetid://80703503078566` |
| Counter | MET_Icon_Counter.png | guichet en kiosque, auvent rayé rouge et crème, cloche | `rbxassetid://136129148953376` |
| Tickets | MET_Icon_Tickets.png | deux billets à souche perforée (bande rouge, bande bleue) | `rbxassetid://132620996513520` |
| Pass | MET_Icon_Pass.png | forfait bleu glacier au cordon rouge, pince de laiton | `rbxassetid://89312359837436` |
| ACC | MET_Icon_ACC.png | cloche de comptoir de laiton sur socle de bois (accueil) | `rbxassetid://122967574437862` |
| Slope | MET_Icon_Slope.png | pente damée striée, piquets rouge et crème, sapin en haut | `rbxassetid://120481844562636` |
| School | MET_Icon_School.png | moniteur en rouge et enfant en bleu, sur skis | `rbxassetid://124970645273767` |
| Skier | MET_Icon_Skier.png | skieur de profil, penché, bâtons en arrière | `rbxassetid://74228449134967` |
| TBar | MET_Icon_TBar.png | perche de téléski : câble, enrouleur rouge, barre en T | `rbxassetid://114893546438658` |
| SkiRack | MET_Icon_SkiRack.png | râtelier de bois, trois paires de skis colorées | `rbxassetid://76820102922892` |
| Chair | MET_Icon_Chair.png | télésiège 2 places bleu, garde-corps, suspente sur le câble | `rbxassetid://83329941728605` |
| REM | MET_Icon_REM.png | deux pylônes, câble en pente, cabine rouge | `rbxassetid://105396472920327` |
| Sled | MET_Icon_Sled.png | luge moderne : coque rouge à l'avant relevé, cordelette | `rbxassetid://86067876591905` |
| SledWood | MET_Icon_SledWood.png | luge de bois à patins de fer recourbés | `rbxassetid://110927315935921` |
| KidsSledRun | MET_Icon_KidsSledRun.png | couloir de luge à bords relevés, luge rouge, fanions | `rbxassetid://70584186123633` |
| MulledWineStand | MET_Icon_MulledWineStand.png | chaudron sur trépied au-dessus d'un feu, louche, vapeur | `rbxassetid://81457155023461` |
| AltBar | MET_Icon_AltBar.png | comptoir de bois devant un pic, tasse fumante (chocolat) | `rbxassetid://126948243306863` |
| Hotel | MET_Icon_Hotel.png | immeuble de 4 étages, marquise rouge | `rbxassetid://88595810062807` |
| VillageInn | MET_Icon_VillageInn.png | auberge à colombages, enseigne ronde à la tasse sur potence | `rbxassetid://132754696765097` |
| VillageStation | MET_Icon_VillageStation.png | gare : grande horloge au pignon, quai couvert, rails | `rbxassetid://111721234231525` |
| EQU | MET_Icon_EQU.png | équipe : deux silhouettes (rouge, bleue) | `rbxassetid://121728856293359` |
| TraitExtra | MET_Icon_TraitExtra.png | les deux mêmes silhouettes et un médaillon étoilé doré | `rbxassetid://105157102482735` |

Total : **59 images**, une par clé.

## Checklist d'import (Studio Director, après le « oui » du créateur pour ce lot)
1. Open Cloud `POST /assets/v1/assets`, `assetType "Image"`, un envoi par PNG (59 envois), jeton temporaire de Studio, aucune clé dans un fichier ; noter chaque id dans les tableaux.
2. ~~Transmettre les ids à l'ui-ux~~ fait le 2026-12-10 : `carnet(<id>, <glyphe>)` pour chaque clé dans `src/client/UI/Icons.luau` (le glyphe reste noté pour la planche et un retour arrière en une ligne, mais n'est plus affiché).
3. Attention aux clés déjà dessinées du HUD : `Lantern`, `Skier` et `Station` ont aussi une icône dans `assets/textures/ui/icons/` (lanterne suspendue, tête de skieur casquée, sapin étoilé), pas encore envoyée selon `STYLE_CARNET_EMILE.md` §6. Le nouveau dessin de ce lot est demandé pour la clé ; à l'ui-ux de choisir lequel garder par clé (un seul envoi par image).
   **Choix ui-ux du 2026-12-10 : les trois clés prennent l'icône du carnet de ce lot.** Les anciennes n'ont jamais été envoyées (le jeu affichait des emoji 🏮 ⛷ 🌲), aucune n'est le billet (`MoneyCoin`, inchangé) ni une icône du HUD validée en jeu, et le créateur a demandé « tous dans le style du carnet ».
   **Taille** : dans `Icons.Set`, une image du carnet occupe 86 % de son cadre, centrée (`IMAGE_FILL`) : les dessins remplissent 93 % de leur carré (mesuré sur les 59 PNG), le dessin visible fait donc ~80 % du cadre, pas plus que l'ancien emoji (demande du créateur : « logos pas énormes »). Aucun écran n'a changé de taille de cadre. Test : `tests/unit/IconsCarnet.spec.luau`.
4. Contrôle en Play : HUD, plaques au sol, plateau Construire, arbre, onglets Village et Équipe ; PC et PS5 à 2-3 m, qualité haute et basse ; planche `UI/IconSheet`.

## Limites
- Lisibilité à 48 px vérifiée seulement sur la planche, pas en jeu ni sur télé.
- Les bâtiments (Village, VillageLodge, Chalet, VillageInn, VillageStation, Rental) se ressemblent à 48 px : ils se distinguent par un détail (balcon, cheminée, enseigne, horloge, skis), à juger sur la PS5.
- Sled (coque rouge vue de biais) est la moins lisible : peut passer pour une valise à 48 px.
- Contour #3B2416 (Art Bible §15, comme le billet vert) et non #2F2216 : les deux sont presque identiques ; à changer en une ligne si le créateur le préfère.

## Correctifs du 2026-12-10 (retour du créateur : « un objet traverse le corps de Marcel »)
Revue des 59 icônes à 512 px, une par une ; 18 corrigées et rendues à nouveau (statut inchangé : généré, non envoyé) :
- Marcel : sangle de cuir qui traversait le buste supprimée.
- Pack : croix d'une seule pièce (les deux barres superposées faisaient une tache sombre).
- Chair : suspente, cadre et montants passés derrière le dossier (la tige traversait le siège).
- MulledWineStand : trépied élargi, les pieds ne traversent plus le chaudron ; vapeur déplacée hors des pieds.
- AltBar : neige du pic d'une seule forme (artefact au sommet), bande de la tasse en anneau (plus une boîte qui dépassait).
- Summit : neige du pic d'une seule forme.
- GroomerMachine : bouffées de neige (boules alignées) supprimées.
- Hotel : hampes qui traversaient le toit supprimées.
- FirSnow : paquets de neige qui sortaient des étages supprimés.
- Woodpile : plaque de neige en biais qui traversait les bûches supprimée.
- Lantern : anse rattachée aux montants (elle flottait).
- ACC : brin de sapin posé entièrement sur le socle.
- OldStation : roue de téléski posée à côté, plus dans le mur.
- KidsSledRun : luge et piquets séparés (un piquet traversait la luge).
- Rental : skis debout à côté de la cabane (ils traversaient le débord du toit).
- SkiLockers : skis moins penchés (ils traversaient le dessus de l'armoire).
- School : main du moniteur posée sur l'épaule de l'enfant (le bras traversait sa tête) ; skis sortis de la neige.
- Skier : bâtons écartés des jambes.
Planche refaite : `docs/reports/icones-carnet-planche-2026-12-10.png`.
