# Import — Icônes « Carnet de Steve » des objets, bâtiments et branches — 2026-12-10

Statut : **généré, exécuté localement** (rendus Blender headless relus sur planche). **Rien n'est envoyé ni importé dans Studio**, rien n'est vérifié en jeu.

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
| Bench | MET_Icon_Bench.png | banc à lattes de bois, flancs et accoudoirs de fonte, neige sur l'assise | |
| Snowman | MET_Icon_Snowman.png | bonhomme de neige, chapeau, écharpe rouge, nez carotte, bras en brindilles | |
| Woodpile | MET_Icon_Woodpile.png | tas de bûches vues par le bout (cernes), neige dessus | |
| Hearth | MET_Icon_Hearth.png | poêle de fonte, vitre au feu allumé, tuyau | |
| Lamp | MET_Icon_Lamp.png | lampadaire de fonte, lanterne carrée allumée, toit enneigé | |
| Lantern | MET_Icon_Lantern.png | lanterne tempête : réservoir rouge, globe allumé, anse | |
| Bunting | MET_Icon_Bunting.png | guirlande de 5 fanions entre deux mâts | |
| EVE | MET_Icon_EVE.png | grande étoile dorée, guirlande de fanions dessous, étincelles | |
| OldSignGreen | MET_Icon_OldSignGreen.png | vieux panneau de bois en flèche vers la gauche, rond vert peint | |
| OldSignBlue | MET_Icon_OldSignBlue.png | même panneau en flèche vers la droite, rond bleu (forme différente, pas seulement la couleur) | |
| WelcomeSign | MET_Icon_WelcomeSign.png | panneau d'accueil sur deux poteaux, petit toit, montagne peinte, sans texte | |
| SmallSpots | MET_Icon_SmallSpots.png | petit coin : banc sous un sapin, sur une dalle de neige ronde | |
| WelcomeArch | MET_Icon_WelcomeArch.png | arche de rondins à toit, planche vierge suspendue, deux lanternes | |
| VillageGate | MET_Icon_VillageGate.png | portail du village : piliers de pierre, deux battants de planches | |
| SkiLockers | MET_Icon_SkiLockers.png | armoire à 6 casiers bleus, plaques et cadenas de laiton, skis appuyés | |
| Pack | MET_Icon_Pack.png | trousse de secours rouge, croix crème (pas l'emblème de la Croix-Rouge) | |
| Snack | MET_Icon_Snack.png | gaufre, crème et fruit rouge, sur serviette | |
| Hire | MET_Icon_Hire.png | silhouette (bonnet vert) et badge de laiton étoilé à rubans | |
| VillageIgloo | MET_Icon_VillageIgloo.png | igloo à rangs de blocs, entrée éclairée | |
| Groomer | MET_Icon_Groomer.png | dameuse à chenilles de 3/4 : lame, cabine, fraise | |
| GroomerMachine | MET_Icon_GroomerMachine.png | même dameuse de profil, chenille bien visible, neige soulevée | |
| PIS | MET_Icon_PIS.png | petite dameuse sur un velours de neige strié, piquet de piste | |
| Beacon | MET_Icon_Beacon.png | gyrophare de station ambre (pas de police), rayons dorés | |
| Marcel | MET_Icon_Marcel.png | portrait du vieux guide : feutre à ruban rouge et plume, moustache et sourcils blancs | |

### B. Clés qui partageaient un dessin (35)
| Clé | Fichier | Dessin | rbxassetid |
|---|---|---|---|
| Rental | MET_Icon_Rental.png | cabane de location, deux paires de skis appuyées | |
| OldStation | MET_Icon_OldStation.png | cabane grise en ruine, toit crevé, fenêtre condamnée, vieille roue de téléski | |
| Village | MET_Icon_Village.png | groupe de trois maisons | |
| VillageLodge | MET_Icon_VillageLodge.png | gîte : grand chalet à 2 niveaux, balcon, soubassement de pierre | |
| Chalet | MET_Icon_Chalet.png | petit chalet trapu, volets rouges, cheminée qui fume | |
| Summit | MET_Icon_Summit.png | pic rocheux enneigé (fanion) derrière un petit chalet | |
| VIL | MET_Icon_VIL.png | deux maisons et clocher pointu (cloche, horloge) | |
| Station | MET_Icon_Station.png | bosse de neige, sapin et petit téléski (pylônes, câble, perches) | |
| FirSmall | MET_Icon_FirSmall.png | jeune sapin trapu à 2 étages | |
| FirLarge | MET_Icon_FirLarge.png | grand sapin élancé à 5 étages | |
| Tree | MET_Icon_Tree.png | pin de montagne à tronc tordu et touffes rondes | |
| FirSnow | MET_Icon_FirSnow.png | sapin chargé de neige (presque blanc) | |
| VillageTree | MET_Icon_VillageTree.png | sapin décoré : boules, guirlande lumineuse, étoile | |
| Treehouse | MET_Icon_Treehouse.png | cabane sur plateforme dans un sapin, échelle | |
| Counter | MET_Icon_Counter.png | guichet en kiosque, auvent rayé rouge et crème, cloche | |
| Tickets | MET_Icon_Tickets.png | deux billets à souche perforée (bande rouge, bande bleue) | |
| Pass | MET_Icon_Pass.png | forfait bleu glacier au cordon rouge, pince de laiton | |
| ACC | MET_Icon_ACC.png | cloche de comptoir de laiton sur socle de bois (accueil) | |
| Slope | MET_Icon_Slope.png | pente damée striée, piquets rouge et crème, sapin en haut | |
| School | MET_Icon_School.png | moniteur en rouge et enfant en bleu, sur skis | |
| Skier | MET_Icon_Skier.png | skieur de profil, penché, bâtons en arrière | |
| TBar | MET_Icon_TBar.png | perche de téléski : câble, enrouleur rouge, barre en T | |
| SkiRack | MET_Icon_SkiRack.png | râtelier de bois, trois paires de skis colorées | |
| Chair | MET_Icon_Chair.png | télésiège 2 places bleu, garde-corps, suspente sur le câble | |
| REM | MET_Icon_REM.png | deux pylônes, câble en pente, cabine rouge | |
| Sled | MET_Icon_Sled.png | luge moderne : coque rouge à l'avant relevé, cordelette | |
| SledWood | MET_Icon_SledWood.png | luge de bois à patins de fer recourbés | |
| KidsSledRun | MET_Icon_KidsSledRun.png | couloir de luge à bords relevés, luge rouge, fanions | |
| MulledWineStand | MET_Icon_MulledWineStand.png | chaudron sur trépied au-dessus d'un feu, louche, vapeur | |
| AltBar | MET_Icon_AltBar.png | comptoir de bois devant un pic, tasse fumante (chocolat) | |
| Hotel | MET_Icon_Hotel.png | immeuble de 4 étages, marquise rouge | |
| VillageInn | MET_Icon_VillageInn.png | auberge à colombages, enseigne ronde à la tasse sur potence | |
| VillageStation | MET_Icon_VillageStation.png | gare : grande horloge au pignon, quai couvert, rails | |
| EQU | MET_Icon_EQU.png | équipe : deux silhouettes (rouge, bleue) | |
| TraitExtra | MET_Icon_TraitExtra.png | les deux mêmes silhouettes et un médaillon étoilé doré | |

Total : **59 images**, une par clé.

## Checklist d'import (Studio Director, après le « oui » du créateur pour ce lot)
1. Open Cloud `POST /assets/v1/assets`, `assetType "Image"`, un envoi par PNG (59 envois), jeton temporaire de Studio, aucune clé dans un fichier ; noter chaque id dans les tableaux.
2. Transmettre les ids à l'ui-ux : `image = "rbxassetid://…"` pour chaque clé dans `src/client/UI/Icons.luau` (le glyphe reste en repli).
3. Attention aux clés déjà dessinées du HUD : `Lantern`, `Skier` et `Station` ont aussi une icône dans `assets/textures/ui/icons/` (lanterne suspendue, tête de skieur casquée, sapin étoilé), pas encore envoyée selon `STYLE_CARNET_EMILE.md` §6. Le nouveau dessin de ce lot est demandé pour la clé ; à l'ui-ux de choisir lequel garder par clé (un seul envoi par image).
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
