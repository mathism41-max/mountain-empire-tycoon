# Storyboard des coffres : brouillon de propositions (à discuter avec Mathis)

Auteur : Studio Director, nuit du 2026-12-15 (liste de nuit validée par Mathis, point 4).
Statut : **accepté par Mathis le 16/12 (DEC-188)**, avec : un seul coffre, durées de DEC-188, « l'escalier » renommé « la montée » (sans marches), monde du Divin = sommet au-dessus des nuages. Aucun code. Il sert à trancher vite demain, pas à être appliqué tel quel.
Base : DEC-176 (« l'effet waouh d'abord », 8 règles, storyboard à refaire après l'économie), DEC-175 (coffres nommés par leur rareté, chaque rareté doit se sentir), DEC-160 et le storyboard du 11/12 (`docs/design/STORYBOARD_OUVERTURE_COFFRE.md`), test des cousins (coffre trop court, « simples lumières »).

## 1. À trancher en premier : deux décisions se contredisent

| Sujet | Ce qui a été dit avant | Ce que dit DEC-176 (13/12) | Ma proposition |
|---|---|---|---|
| Durées | 11/12 : version courte ~3 s (Commun à Épique), longue 6 à 8 s | Une animation par rareté, de plus en plus longue ; ~18, 24, 37, 46 s pour le haut de gamme | DEC-176 pour Légendaire et plus ; **garder ~3 s pour Commun à Épique** (on en ouvre beaucoup) |
| Bouton Passer | DEC-160 : « Passer » sur Croix pour tout | Faux bug ultra-rare **qu'on ne peut pas passer** | Passer partout **sauf** le faux bug (très rare, donc pas pénible) |
| Flashs | DEC-122 : avertissement + réglage « Réduire les flashs » | Effets qui grossissent à chaque palier | Le réglage remplace les flashs par des fondus, la montée reste visible |

## 2. Le principe : 3 séquences modèles, réglées par rareté (règle 7)

Au lieu de 7 animations, 3 « moules » réutilisés avec d'autres couleurs, durées et sons :

- **A. Courte (Commun, Rare, Épique, ~3 s)** : le coffre tombe, tremble, s'ouvre, l'objet sort en gros avec sa couleur. Souvent, la montée démarre et **s'arrête à Rare ou Épique** (règle « waouh fréquent ») : le joueur a un petit frisson sans que les chances changent.
- **B. La montée (Légendaire, Mythique ; ~12 et ~20 s depuis DEC-188)** : **aucune marche visible** (16/12, Mathis) : les murs de la grotte changent de couleur par paliers (règle 1) ; à chaque palier, plus de lumière, plus de son, plus de vibration ; le **compteur de chance grimpe à l'écran** (« 1 sur 46 » → « 1 sur 2 000 », règle 2) ; une **fausse fin** : tout s'arrête une seconde, puis repart d'un cran (règle 4).
- **C. Changement de monde (Divin, Limited, ~37 à 46 s)** : comme B, puis la grotte se brise et on bascule dans un autre décor (ciel d'aurore, sommet au-dessus des nuages, règle 3) ; le joueur **choisit une porte** parmi deux ou trois (règle 6, le choix ne change pas l'objet, il change le chemin).
- **Secret ultra-rare : le faux bug** (règle 5) : l'écran « plante » (image figée, son coupé) puis révèle l'objet. Pas de Passer. Seulement sur les coffres gratuits gagnés en jeu (garde-fou DEC-176).

## 3. Plan par plan (version courte, celle qu'on voit le plus)

| Temps | Image | Son | Manette |
|---|---|---|---|
| 0 à 0,4 s | Fondu au noir, le coffre tombe sur son socle de glace | choc sourd | 0,4 · 0,1 s |
| 0,4 à 1,2 s | Le coffre tremble de plus en plus, des fissures lumineuses blanches | craquements qui montent | petites secousses |
| 1,2 à 1,8 s | Couvercle qui saute, éclair de la couleur de la rareté | explosion de la rareté | 0,7 · 0,2 s |
| 1,8 à 3 s | L'objet monte en gros, tourne, nom + rareté + « 1 sur N » | note finale | — |

Version longue : même début (personne ne devine la rareté avant le 1er palier de lumière), puis la montée.

## 4. Pour répondre aux cousins (« trop court », « simples lumières »)

1. **Des particules et pas seulement des lumières** : éclats de glace, neige soufflée, étincelles à la couleur de la rareté.
2. **La caméra bouge** : rapprochement pendant le tremblement, petit à-coup à l'ouverture, plongée sur l'objet.
3. **Les chances sont affichées** (règle 8), avant l'achat et pendant la montée : c'est ce qui rend le compteur excitant.
4. Le plus long seulement quand ça vaut le coup : ce qui était « trop court », c'était surtout une grosse rareté qui passait aussi vite qu'une petite.

## 5. Questions pour Mathis (3)

1. Les durées : courte ~3 s pour Commun à Épique, longues de DEC-176 au-dessus. D'accord ?
2. Le faux bug sans Passer, seulement sur les coffres gratuits : on le garde ?
3. Le changement de monde (Divin, Limited) : aurore, sommet au-dessus des nuages, ou autre idée ?

Ensuite seulement : nouvelle planche visuelle, sons calés sur ce rythme (DEC-177), puis code.
