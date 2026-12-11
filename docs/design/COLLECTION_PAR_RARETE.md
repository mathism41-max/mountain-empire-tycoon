# La collection des coffres, rareté par rareté (2026-12-11)

> **DEC-161 (2026-12-11) : la sortie garde environ 40 objets** (état des lieux ci-dessous = catalogue v7 complet, inchangé). Quels objets, lesquels passent en mise à jour : `docs/design/SORTIE_ALLEGEE.md` §1.

État des lieux pour le créateur. Source : `src/shared/Config/Catalog.luau` (catalogue v7, DEC-100/101/107) et `docs/reports/inventaire-objets-2026-12-11.md`. Rien n'est changé : c'est une base pour décider quoi rendre plus alléchant.

**Rappel de la règle actuelle (DEC-097, DEC-101)** : les objets donnent du **style** et des **capacités de confort ou de jeu entre amis**, presque jamais d'argent. Seuls la radio (progression), l'affiche (+20 % de clients 15 min) et le chocolat de chance touchent à l'argent ou au tirage. C'est voulu pour que la collection ne soit pas « payer pour gagner ».

**État en jeu aujourd'hui** : 33 objets sur 122 ont leur modèle 3D dans Studio, aucun n'est encore visible en jeu (drapeaux éteints), l'arène montre une icône au lieu du modèle, et aucun objet n'a son propre son.

## Commun (26 objets)
| Objet | À quoi il ressemble | En plus |
|---|---|---|
| Façades : store rayé du café, enseigne dorée de l'auberge, volets rouges de la location, restaurant chalet | habillage du bâtiment | — |
| Décors : lanterne d'arche, banc en fonte, transat à carreaux, sapin à ruban, drapeau doré, lampadaire couronne, guirlande dorée, parasol rayé, balises lanternes, râtelier peint | petits objets posés dans la station | — |
| Compagnons : lagopède, hermine | petit animal qui suit | suit le joueur |
| Émotes : se frotter les mains, pouce levé, saluer | geste | — |
| 4 autocollants, 3 titres | image ou texte | — |
| Impact « Pof » | petit nuage de neige | — |
| Chocolat chaud de chance | tasse à boire | +25 % de chance de variantes, 10 min |

**Avis** : c'est la rareté la plus faible. Les autocollants et les titres ne se voient presque pas. Les façades changent peu le bâtiment.
**Pistes** : (1) remplacer autocollants et titres par de petites choses visibles (bonnet du compagnon, lanterne qui pend au sac) ; (2) chaque Commun a un petit scintillement blanc à la révélation ; (3) donner aux façades un détail animé (fumée, store qui bouge).

## Rare (18)
| Objet | À quoi il ressemble | En plus |
|---|---|---|
| Marmotte, marmotte à bonnet | compagnon | rapporte des petits objets |
| Luge en bois, luge rouge | glisse | +5 % de vitesse hors course |
| Traînées flocons, brume bleue, étoiles | traînée derrière le joueur | — |
| Danses du chamois, valse, gigue | danse | — |
| Bonhomme skieur, famille de bonshommes, grand sapin en laine | décor | — |
| Panneaux de piste en bois gravé | habillage | — |
| Aura de givre | aura autour du joueur | — |
| Thermos, pelle | gadget | vapeur ; petit mur de neige 30 s |
| Thermos de vitesse | potion | +10 % de vitesse, 10 min |

**Avis** : correct, mais les 3 danses n'ont pas encore d'animation et le thermos « sans effet » déçoit.
**Pistes** : (1) les danses en priorité côté animation ; (2) la marmotte rapporte quelque chose de visible (flocon, pièce, petit cadeau) ; (3) le thermos donne une petite vapeur colorée qui se voit de loin.

## Épique (25)
| Objet | À quoi il ressemble | En plus |
|---|---|---|
| Chouette des neiges, chouette à lanterne | compagnon | éclaire la nuit autour du joueur |
| Planche en pin, planche sculptée | glisse | +10 % de vitesse |
| Gerbe de glace, gerbe d'étoiles | effet au virage | trace de glace ; traînée d'étoiles 60 s |
| Émote chocolat à deux, émote bonhomme | geste | à deux ; repère 5 min |
| Igloo lanterne, igloo forgé | décor | abri pour 4, 5 min |
| Grand sapin lanterne, longue-vue en laiton | décor | point de rendez-vous |
| Télésiège rouge, télésiège bois rétro, fresque du téléski | habillage de remontée | monter à deux ; priorité |
| Aura de bourrasque, aura du foyer | aura | +25 % à pied ; vue dégagée |
| Motoneige flammes, skis peints aurore | habillage | petit sprint ; traînée d'étoiles |
| Impact bonhomme | la cible devient bonhomme | — |
| Appareil photo, cloche, lance-boules en pin | gadget | mode photo ; appel ; boule de neige |
| Pogo, affiche | gadget, potion | grand saut ; +20 % de clients 15 min |

**Avis** : riche, mais beaucoup d'effets se sentent peu (« vue dégagée », « priorité », « point de rendez-vous »).
**Pistes** : (1) chaque Épique a une signature violette visible (lueur, particules) ; (2) remplacer les effets invisibles par des effets qu'on voit ; (3) le pogo et le lance-boules mis en avant dans l'arène, ce sont les plus amusants.

## Légendaire (21)
| Objet | À quoi il ressemble | En plus |
|---|---|---|
| Renard doré | compagnon | flaire les secrets à 120 studs |
| Skis feuille d'or, skis ivoire et or ; train de luges | glisse | +15 % ; convoi de 3 joueurs |
| Statue de chamois, horloge à automates, sapin à étoile d'or, carrousel | monument | point d'apparition ; rassemblement ; veillée ; 6 places |
| Feux d'artifice dorés, comète dorée | effet | feu d'artifice à la main |
| Pluie d'or | émote de groupe | jusqu'à 6 joueurs |
| Titre du gardien | titre | balise pour les amis |
| Dameuse années 70, motoneige chromée | habillage | à deux ; appel de la montagne |
| Aura de l'étoile polaire | aura | grimper les rochers |
| Impact avalanche | enfouit la cible jusqu'au cou 2 s | — |
| Canon à neige doré | équipement | neige qui s'use 40 % moins vite |
| Lanterne céleste, cor doré, lance-boules doré, grappin | gadget | balise ; appel ; 3 boules ; grappin |

**Avis** : bonne rareté. Mais l'or revient partout, et les monuments ne sont pas encore animés (carrousel, horloge).
**Pistes** : (1) animer les monuments (carrousel qui tourne, automates) ; (2) moins d'or, plus de variété de matières ; (3) le grappin et l'avalanche montrés en vidéo dans l'arène.

## Mythique (15)
| Objet | À quoi il ressemble | En plus |
|---|---|---|
| Chamois de braise | compagnon | petit sprint |
| Traîneau à chiens | glisse | +20 %, un passager |
| Montgolfière, brasero du sommet, forge de braise, grande roue de neige | monument | vol à 4 ; téléportation de groupe ; affûtage ; 6 places |
| Atterrissage de braise | effet | double saut |
| Torche, boussole, lance-boules de braise, parapente | gadget | lumière ; trouver 3 secrets ; boules ; vol |
| Dameuse dorée | habillage | 3 passagers, phares dorés |
| Aura du blizzard | aura | saut +25 % |
| Cadre braise et glace | cadre | voir le sommet |
| Impact statue de glace | la cible gèle et se brise | — |

**Avis** : la plus forte en idées (montgolfière, parapente, double saut). À garder telle quelle et à bien montrer.
**Pistes** : (1) une révélation propre au Mythique (couleur rouge-braise, son grave) ; (2) les monuments Mythiques se voient de toute la vallée ; (3) un petit nom gravé du propriétaire sur le monument.

## Divin (8)
| Objet | À quoi il ressemble | En plus |
|---|---|---|
| Loup de l'aurore | compagnon | téléportation |
| Motoneige de l'aurore | glisse | +25 %, passager, grimpe |
| Flèche de l'aurore | monument | téléportation |
| Baguette de l'aurore | gadget | pont de lumière |
| Lance-boules de l'aurore | gadget | 3 boules à 110 studs |
| Aurore boréale | gadget | aurore pour tout le serveur 10 min |
| Cadre de l'aurore | cadre | balise de renommée |
| Planche de l'aurore | équipement | vol 3 min |

**Avis** : les effets sont spectaculaires, mais les 8 objets sont tous « aurore » : même couleur, même thème. On ne sent pas 8 trésors différents.
**Pistes** : (1) donner à chaque Divin son propre élément (glace, étoile, feu bleu, cristal…) tout en gardant la lueur divine ; (2) une annonce à tout le serveur quand quelqu'un en tire un ; (3) une animation de révélation plus longue, unique au Divin.

## Ce qui rendrait l'ouverture vraiment alléchante, pour toutes les raretés
1. **Voir l'objet en 3D dans l'arène** au lieu d'une icône.
2. **Un son par rareté**, et un son propre pour les objets les plus forts.
3. **Que les autres voient tes objets** (compagnons, glisses, traînées, monuments) : c'est ce qui donne envie aux autres d'ouvrir.
4. **Un aperçu « essayer »** : voir l'objet sur soi ou dans sa station avant de le gagner, dans la vitrine.
5. Option à trancher : donner un **petit bonus de collection** (par exemple un titre ou un décor quand on complète une rareté), sans toucher à l'argent.
