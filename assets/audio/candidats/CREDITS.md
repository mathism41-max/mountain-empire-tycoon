# Candidats sonores du 1er lot (DEC-159) : crédits et licences

Propriétaire : ui-ux · 2026-12-11 · statut : **généré et mesuré localement** (ffmpeg). Non écouté par un humain, non envoyé sur Roblox, branché nulle part.

Règles suivies : uniquement des banques libres (Kenney CC0, Freesound **CC0 seulement**). Licence vérifiée sur la page de chaque son le 2026-12-11 (lien « Creative Commons 0 » vers creativecommons.org/publicdomain/zero/1.0). Aucun générateur IA, aucun service payant, aucun son tiré d'un jeu. Pixabay et Sonniss n'ont pas servi. Le CC0 n'oblige à rien, mais on cite quand même les auteurs.

Fichiers source : les **aperçus hq de Freesound** (mp3 128 kb/s, sans compte) et le zip de Kenney. Ils ne sont pas dans le dépôt. Si un candidat est retenu, il faudra retélécharger le **fichier original** (wav ou flac, compte Freesound gratuit) et refaire le montage à l'identique, pour gagner en finesse dans les aigus.

## Traitement commun à tous les fichiers
- Montage des couches avec Python, numpy et ffmpeg : début, durée, position, gain, filtre, fondus. Recette complète au tableau « Montage » plus bas.
- Début net : silence de tête coupé (2 ms gardées avant l'attaque, fondu d'entrée de 2 ms). Fondu de fin en cosinus.
- Mono, 48 kHz, Ogg Vorbis q6, crête vraie normalisée à −3 dBTP (écart mesuré de −3,5 à −2,7).
- Notation : « +n dt » = hauteur montée de n demi-tons, par lecture plus rapide, comme une bande (le son raccourcit aussi). « inversé » = son lu à l'envers.

## Sources utilisées

| Réf. | Son (titre d'origine) | Auteur | Page (licence vérifiée) | Licence | Nature |
|---|---|---|---|---|---|
| CRISTAL | 2022-01-14-crystal-bell-08.flac | arseniiv | https://freesound.org/people/arseniiv/sounds/614832/ | CC0 | cloche de cristal, enregistrement réel |
| ARBRE | Mark Tree Fast Down Scale | mbthetd | https://freesound.org/people/mbthetd/sounds/796546/ | CC0 | arbre à cloches (mark tree), réel (réverbération ajoutée par l'auteur) |
| FLÛTE | ANI - Champagne flute - Reversed, Ramped | ani_music | https://freesound.org/people/ani_music/sounds/198386/ | CC0 | flûte à champagne frappée, inversée, réel |
| LAMES | Low Ice shimmer FX.wav | B3_Sound | https://freesound.org/people/B3_Sound/sounds/274542/ | CC0 | lames de couteau frottées puis inversées, réel |
| LAC | Iron Lake Ice Echoes - Short Clip | RedHatCreator | https://freesound.org/people/RedHatCreator/sounds/716136/ | CC0 | lac gelé qui « chante » (Michigan), réel |
| SOUFFLE | Whoosh stereo light (transition) | xkeril | https://freesound.org/people/xkeril/sounds/701104/ | CC0 | souffle d'air fait avec une pompe, réel |
| GIVRE | Ice Spell Freeze | Qvantor | https://freesound.org/people/Qvantor/sounds/880760/ | CC0 | synthétiseur (Chisper), fait par l'auteur |
| ÉCLAT | Shine Chime | Qvantor | https://freesound.org/people/Qvantor/sounds/879797/ | CC0 | synthétiseur (Chisper) |
| GERBE | Sparkle Burst | Qvantor | https://freesound.org/people/Qvantor/sounds/880771/ | CC0 | synthétiseur (Chisper) |
| POUSSIÈRE | Fairy Dust Sparkles | Qvantor | https://freesound.org/people/Qvantor/sounds/880767/ | CC0 | synthétiseur (Chisper) |
| PIÈCE | coin-010 | ilyaShevelev | https://freesound.org/people/ilyaShevelev/sounds/847340/ | CC0 | une pièce tombe sur un petit tas, réel |
| POIGNÉE | coins 05.wav | Anthousai | https://freesound.org/people/Anthousai/sounds/336571/ | CC0 | pièces versées d'une main à l'autre, réel |
| KENNEY | handleCoins2.ogg (pack « RPG Audio ») | Kenney Vleugels | https://kenney.nl/assets/rpg-audio | CC0 (License.txt du pack) | pièces manipulées |
| DIESEL | Diesel car approaching and stopping briefly before continuing.mp3 | evsecrets | https://freesound.org/people/evsecrets/sounds/332642/ | CC0 | petit diesel qui ralentit, réel |
| BUS | bus_to_idle.wav | Mihacappy | https://freesound.org/people/Mihacappy/sounds/803764/ | CC0 | bus qui ralentit jusqu'au ralenti, pris de l'intérieur, réel |
| AIR | air_brakes_loud_fade_out.wav | rabbydaw | https://freesound.org/people/rabbydaw/sounds/504865/ | CC0 | freins à air relâchés, réel |
| CLOCHETTE | Thin bell ding 2 | Khrinx | https://freesound.org/people/Khrinx/sounds/333695/ | CC0 | petite cloche fine, réel |

Note sur Qvantor : ses sons sont des préréglages du synthétiseur gratuit Chisper, joués et mis en ligne par l'auteur sous CC0. Ce n'est pas de l'IA. Ils ne servent qu'en couche, sous des enregistrements réels, sauf pour Épique B.

## Montage (recette de chaque fichier)

Format d'une couche : source [début → fin dans la source] @ position dans le montage, gain, filtre.

| Fichier | Durée | Niveau | Crête vraie | Couches |
|---|---|---|---|---|
| `revelation_commun_A_arbre_cloches.ogg` | 1,16 s | −16,1 LUFS | −2,9 dBTP | ARBRE [0 → 1,25 s] @0, passe-haut 1,5 kHz, fondu de fin 0,45 s |
| `revelation_commun_B_cristal_givre.ogg` | 0,83 s | −19,4 LUFS | −3,2 dBTP | CRISTAL [0 → 1 s] @0, passe-haut 900 Hz · GIVRE [0,10 → 1,10 s] @0,03, −9 dB, passe-haut 2 kHz · compresseur doux (seuil −24 dB, 3:1), qui remonte la résonance face à l'attaque |
| `revelation_epique_A_montee_verre.ogg` | 2,01 s | −18,4 LUFS | −3,2 dBTP | FLÛTE inversée [0 → 0,915 s] @0, −2 dB, passe-haut 600 Hz (la montée) · à 0,905 s, l'éclat : CRISTAL, ARBRE −5 dB, GERBE −12 dB (passe-haut 2,5 kHz) |
| `revelation_epique_B_lames_givre.ogg` | 1,95 s | −15,6 LUFS | −2,9 dBTP | LAMES [0,15 → 0,95 s] @0, +4 dB (montée) · ÉCLAT @0,72, −2 dB · GIVRE @0,75, −7 dB |
| `revelation_divin_A_souffle_cristal.ogg` | 3,42 s | −19,1 LUFS | −3,5 dBTP | montée de 1,1 s : GIVRE inversé −7 dB, SOUFFLE inversé −5 dB (passe-bas 6 kHz), LAMES +2 dB, FLÛTE inversée −1 dB · éclat à 1,385 s : accord de CRISTAL (note d'origine, −5 dt à −5 dB, −12 dt à −6 dB, à 90 ms d'écart), ARBRE −4 dB, GERBE −9 dB · traîne : POUSSIÈRE −5 dB, fondu de 1,2 s |
| `revelation_divin_B_glace_carillon.ogg` | 3,67 s | −18,8 LUFS | −3,1 dBTP | montée : GIVRE inversé −2 dB [jusqu'à son attaque], LAMES (2e vague) +3 dB · arpège de CRISTAL qui monte (−12, −8, −5 dt, puis note d'origine, 110 ms d'écart) · éclat à 1,58 s : ÉCLAT −6 dB, ARBRE −6 dB, LAC +12 dt −11 dB (passe-bande 200 Hz à 4 kHz) · traîne : POUSSIÈRE −6 dB |
| `encaissement_A_pieces_kenney.ogg` | 0,25 s | trop court | −3,2 dBTP | KENNEY [0,055 → 0,34 s], aigus −4 dB au-dessus de 7 kHz |
| `encaissement_B_piece_cristal.ogg` | 0,34 s | trop court | −2,8 dBTP | PIÈCE [0 → 0,18 s], aigus −5 dB au-dessus de 8 kHz · CRISTAL −5 dt @0,015, −11 dB, fondu 0,25 s |
| `encaissement_C_poignee_pieces.ogg` | 0,25 s | trop court | −2,7 dBTP | POIGNÉE [0,17 → 0,47 s], aigus −5 dB au-dessus de 8 kHz |
| `navette_A_diesel_pschit.ogg` | 4,32 s | −21,0 LUFS | −2,8 dBTP | DIESEL [2,6 → 7,2 s], fondu d'entrée 1,2 s, de sortie 1,4 s, bande 40 Hz à 9 kHz · AIR [0 → 1,3 s] @3,0, −9 dB, bande 1,5 à 9 kHz |
| `navette_B_minibus_carillon.ogg` | 3,67 s | −21,7 LUFS | −3,1 dBTP | BUS [0 → 2,45 s], −3 dB, passe-haut 45 Hz · AIR @1,25, −12 dB · CLOCHETTE @2,20, −8 dB, puis CLOCHETTE −4 dt @2,55 (carillon à deux notes) |

« Trop court » : sous 0,4 s, le niveau intégré ne se mesure pas. Ces fichiers se règlent par leur crête et à l'oreille.

## Vérification technique (« écoute » par mesure, 2026-12-11)
- Outils : `ffmpeg ebur128=peak=true` pour le niveau et la crête vraie ; analyse maison du spectre, de l'enveloppe par tranches de 10 à 50 ms, du plancher de bruit et des bords ; spectrogrammes (`showspectrumpic`) regardés un par un.
- Bords : de −64 à −84 dB à la fin de tous les fichiers, donc pas de clic de coupure. Au début, l'attaque arrive après le fondu de 2 ms.
- Plancher (5e centile du niveau sur 10 ms) : de −44 à −60 dB. Aucun souffle continu dans les révélations.
- Les deux navettes gardent un peu d'ambiance de rue réelle (−45 à −52 dB), sous le moteur.
- Défauts corrigés pendant le montage :
  - creux de 50 ms avant l'éclat d'Épique A et de Divin A (le coup de la flûte inversée tombait à 0,91 s et non à 0,965 s) ;
  - givre inversé de Divin B, qui prenait la traîne au lieu de la montée ;
  - trou de 0,25 s entre le souffle et la montée de Divin A (souffle inversé et placé dans la montée).
- Écartés car sales ou hors sujet :
  - « Ice 10 - Reverse » : bourdonnement continu ;
  - cloche de plafonnier en verre : souffle à −49 dB ;
  - « slow_pull_up_and_stop » : sifflement de frein à 10 kHz et ronflement à 1,1 kHz ;
  - les deux bus aux freins qui crissent ;
  - les jingles musicaux de Kenney (steel drum, pizzicato) : « générique de jeu » ;
  - « Healing Spell » : un chœur, refusé par le créateur ;
  - « Nintendo Coin Pickup » : imitation d'un jeu ;
  - « Celesta Glissando » : rendu d'une banque de sons commerciale.
- Une compression a été essayée pour monter le niveau d'Épique A et des Divins, puis retirée : elle ne gagnait que 1 dB et faisait remonter de 15 dB le souffle des aperçus mp3.

## Volume conseillé (`AudioPlayer.Volume`, toujours ≤ 1)
La bible (§5.2) vise −19 LUFS (Commun) → −15 LUFS (Divin). Les Divins sortent à −19 LUFS avec la crête à −3 dBTP : les cloches ont des attaques très vives. On garde donc l'écart entre raretés en baissant les petites raretés, une échelle 3 dB plus bas :

| Fichier | Volume |
|---|---|
| Commun A | 0,51 |
| Commun B | 0,74 |
| Épique A | 0,87 |
| Épique B | 0,60 |
| Divin A | 1,0 |
| Divin B | 1,0 |
| Encaissement A, B, C | ≈ 0,5, à l'oreille |
| Navette A | 0,79 (son 3D, à régler en jeu) |
| Navette B | 0,86 (son 3D, à régler en jeu) |

Encaissement répété 80 fois : jouer à chaque fois avec un léger écart de hauteur (± 1 demi-ton) et de volume (± 2 dB), sans répéter la même prise si on en garde deux.
