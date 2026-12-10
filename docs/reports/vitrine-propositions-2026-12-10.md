# Vitrine du lancement : propositions (icônes et miniatures), 2026-12-10

Agent : art-blender-artist. Cadre : DEC-118 (vitrine au lancement du 26/12), DEC-050 (aucune marque ni logo), DEC-112 (Steve), DEC-081 et DEC-112 (argent en billet vert, gains en vert), DEC-103 (monde vivant).
**Statut : généré (rendus Blender 5.3 exécutés localement). Rien n'est envoyé sur Roblox** : à faire valider par le créateur (direction artistique), puis envoi par le créateur lui-même.

- Planche de comparaison : `docs/reports/img/vitrine-propositions-2026-12-10.jpg` (ligne 1 : icônes A, B, C à 512 px ; ligne 2 : les mêmes à 150 px ; ligne 3 : miniatures 1, 2, 3 réduites).
- Images : `assets/vitrine/icone_A.png`, `icone_B.png`, `icone_C.png` (512 × 512), `icone_C_variante_sans_aurore.png` (512 × 512, en plus), `miniature_1.png`, `miniature_2.png`, `miniature_3.png` (1920 × 1080).
- Script reproductible : `tools/blender/render_vitrine.py` (un plan par processus ; `planche` recompose la planche ; `--quick` pour les essais).
- Sources : uniquement nos FBX du dépôt (`heritage_cine`, `heritage`, `kit_chair`, `kit_village`, `village`, `v1`, `vegetation`, `kit_vegetation`, `horizon`, `lift`), l'atlas de Steve `MET_Cine_Characters_Color.png`, le rig R15 de `tools/blender/r15_rig.py` pour les visiteurs. Police : celle fournie avec Blender. Aucun générateur payant, aucune image externe, aucun nom ni logo.

## Icônes (un seul sujet, gros contraste, pas de texte)

| | Idée | Ce qui la rend lisible à 150 px | Ce qui manque ou gêne |
|---|---|---|---|
| **A** | Le téléski de Steve restauré, à l'heure bleue, sous la neige : la grande poulie rouge au premier plan, la lanterne allumée, la ligne qui monte vers les sommets. | Le cercle rouge sur la neige bleue (forme simple, couleur unique) et le point chaud de la lanterne. | La poulie seule ne dit pas « station de ski » à un inconnu ; les perches de la ligne sont trop petites pour être vues. |
| **B** | Steve (modèle R15 v2 de la cinématique, bonnet, écharpe rouge, manteau) salue le joueur devant la cabane du levier, fin d'après-midi dorée, fond flou. | Un personnage qui salue, l'écharpe rouge sous le visage, le fond flou qui détache la silhouette. | À 150 px le visage est petit et assez neutre (pas de sourire dans le modèle) ; le manteau sombre se perd un peu. Une version plus serrée sur le buste, ou avec la lanterne à la main, serait plus forte. |
| **C** | La station de nuit : chalets aux fenêtres ambre, lampadaires, neige, aurore boréale derrière les sommets. | Le contraste chaud / froid de l'Art Bible (§1) : fenêtres ambre sur bleu nuit, et le vert de l'aurore en haut. La plus lisible des trois à 150 px. | **L'aurore en ruban n'existe pas encore en jeu** (aujourd'hui une teinte légère, `EveningSkyController`) : variante sans aurore fournie. Les chalets sont ceux du kit village, pas forcément ceux que le joueur construit en premier. |

Titre « Mountain Empire » : **non posé**. À 150 px, il ferait moins de 20 px de haut et serait illisible ; Roblox affiche déjà le nom sous l'icône. Si le créateur le veut, le mettre seulement sur une icône, en une ligne, en haut, et refaire le test à 150 px.

**Recommandation de l'Art** : C (ou sa variante sans aurore si l'aurore ne sort pas avant le lancement), puis A.

## Miniatures (montrer le jeu, rien de faux)

| | Idée | Ce qui la rend lisible | Ce qui manque ou gêne |
|---|---|---|---|
| **1** | La station qui grandit : à gauche les vestiges de la station de Steve (cabane au toit crevé, poulie rouillée, lampadaire penché, lumière grise) ; à droite, le même endroit devenu station vivante (chalet, cabane du levier restaurée, télésiège avec passagers, foule, lumière dorée). Coupure en biais et flèche verte, sans texte. | Gris contre doré, vide contre foule : l'histoire « avant / après » se comprend sans lire. | Le grand chalet de droite n'est pas la cabane restaurée (nous n'avons pas de modèle « vieille gare restaurée ») : on lit « la station a grandi », pas « on a réparé ce bâtiment-là ». |
| **2** | La foule de skieurs sur une piste bleue balisée, le télésiège plein à droite, traces de ski et gerbes de neige, après-midi doré. | Beaucoup de petites taches de couleur vive (une veste vive par visiteur, Art Bible §31.2) en mouvement vers le spectateur. | Les skieurs sont des corps R15 en blocs refaits dans Blender, proches mais pas identiques aux visiteurs du jeu (Roblox, tenues, écharpes) ; la foule est plus dense qu'au début du jeu (DEC-117 : elle grandit avec la station). |
| **3** | L'argent qui rentre, honnêtement : la rue du village, la file au télésiège, la location et le café ; au-dessus, des gains en vert avec le billet vert, **aux vrais prix de `Config/Economy.luau`** (forfait +5 €, location +3 €, café niveau 2 +2,50 €). | Les montants verts en gros, chacun au-dessus du commerce qui l'encaisse. | Pas de compteur total ni de « gros chiffre » (volontaire : pas de promesse) ; c'est moins accrocheur qu'un compteur qui explose. À faire relire par game-economy-designer si les prix changent avant le 26/12. |

## Points d'honnêteté à trancher avant l'envoi
1. Ce sont des **rendus Blender** (éclairage EEVEE, halo, brume), plus beaux que le jeu en qualité basse. Les règles de Roblox demandent des miniatures représentatives du jeu : je recommande qu'**au moins une miniature soit une vraie capture du jeu** (Studio, éclairage Realistic, foule et gains visibles), faite par le Studio Director, à côté de ces rendus.
2. Icône C : aurore en ruban (pas encore en jeu) ; variante sans aurore prête.
3. Les gains en euros sont ceux du jeu ; aucun montant inventé.

## Actions pour le créateur
- Choisir une icône et 1 à 3 miniatures (ou demander des retouches).
- L'envoi se fait par le créateur dans le Creator Dashboard (icône 512 × 512 ; miniatures 1920 × 1080, PNG de 2,2 à 2,7 Mo). Rien n'a été envoyé.
