# Bruitages des gestes du début, ElevenLabs (17/12/2026, DEC-177)

Générés par `tools/audio/elevenlabs_gestes_sfx.py` (modèle eleven_text_to_sound_v2, même méthode que les coffres).
**Candidats, pas encore écoutés : Mathis choisit.** Rien n'est envoyé sur Roblox, rien n'est branché dans le jeu.

`ECOUTE_TOUS.mp3` (66 s) : les 9 sons dans l'ordre ci-dessous ; pour chacun, les variantes 1, 2, 3 séparées par
1 s de silence, puis 2 s avant le son suivant. Chaque son a aussi son fichier `<son>_ECOUTE.mp3`.

| # | Son | Quand | Durée | Consigne envoyée (anglais) |
|---|---|---|---|---|
| 1 | stamp | coup de tampon sur un forfait | 0,5 s | Single rubber stamp thumping firmly on a paper ticket on a wooden counter, warm satisfying thunk, dry, close |
| 2 | coins | pièces du paiement | 0,8 s | Small handful of coins dropped gently into a wooden tray, warm soft jingle, short, satisfying, not harsh |
| 3 | skis_take | prise d'une paire au râtelier | 0,7 s | Pair of skis lifted off a wooden ski rack, soft wooden clack and light slide, warm, close, short |
| 4 | skis_give | remise des skis au client | 1,2 s | Pair of skis handed over, light metallic tink of ski bindings followed by a tiny cheerful two note chime, warm, short |
| 5 | pc_on | le PC s'allume | 0,8 s | Old computer monitor powering on, soft gentle electric bzzt and tiny warm hum, cozy, short, not harsh |
| 6 | map_pick | choix sur la Carte | 0,5 s | Very short soft muffled felt click, selecting a marker on a paper map, warm, gentle, ui |
| 7 | pc_buy | validation d'un achat au PC | 0,9 s | Purchase confirmed, warm wooden knock with a soft bright bell ding, cozy, satisfying, short, game ui |
| 8 | tree_fall | sapin qui tombe dans la neige | 1,2 s | Small pine tree falling into deep soft snow, short branch rustle then soft muffled snow thump, gentle |
| 9 | ribbon_cut | ciseaux qui coupent le ruban | 0,5 s | Scissors cutting a fabric ribbon, one crisp clean snip, close, dry, satisfying |

Chaque son : `<son>_v1.mp3`, `<son>_v2.mp3`, `<son>_v3.mp3` (MP3 44,1 kHz).

## Mesures (ffmpeg, 17/12)

- Durées réelles : 0,48 à 1,2 s (l'API refuse moins de 0,5 s).
- Niveaux très inégaux d'une variante à l'autre (crête de −19 dB à 0 dB) : **à mettre à niveau au branchement**,
  pas avant le choix. `skis_give` v1 et v2 et `skis_take` v2 touchent 0 dB (risque de saturation, à écouter).
- `stamp_v3` : la 1re prise était presque muette (−42,6 dB), elle a été refaite une fois.

## Pas encore générés (attendent la revue de tous les achats)

Serrage du boulon, arrivée de Léa, la clé qui saute dans la main.

## Choix de Mathis (17/12, 15 h 22 UTC)

| # | Son | Variante | Fichier préparé (`choisis/`) | Nom prévu sur Roblox |
|---|---|---|---|---|
| 1 | stamp | v1 | `geste_tampon.ogg` | MET_Geste_Tampon |
| 2 | coins | **abandonné** : pas de pièces, un bruit de billets à la place (voir plus bas) | | |
| 3 | skis_take | v2 | `geste_skis_prise.ogg` | MET_Geste_Skis_Prise |
| 4 | skis_give | v2 | `geste_skis_remise.ogg` | MET_Geste_Skis_Remise |
| 5 | pc_on | v2 | `pc_allumage.ogg` | MET_PC_Allumage |
| 6 | map_pick | v3 | `carte_choix.ogg` | MET_Carte_Choix |
| 7 | pc_buy | v2 | `pc_achat.ogg` | MET_PC_Achat |
| 8 | tree_fall | v3 | `piste_sapin_tombe.ogg` | MET_Piste_Sapin |
| 9 | ribbon_cut | v1 | `piste_ciseaux.ogg` | MET_Piste_Ciseaux |

## Fichiers préparés pour le branchement (`choisis/`, 17/12)

OGG Vorbis, mono, 48 kHz, crête ramenée à environ −3 dB (mesurée après encodage : −2,5 à −3,2 dB), fondu d'entrée
de 5 ms et de sortie de 30 ms contre les clics. Rien n'est coupé. Les deux prises qui touchaient 0 dB (prise et
remise des skis) ont été baissées de 5 à 7 dB.

## Billets (paiement), candidats à écouter

Règle de Mathis du 17/12 : 3 variantes ou plus générées, **2 présentées**. Le tri est fait **sur des mesures, pas à
l'oreille** (niveau, durée, saturation, silence).

`billets_ECOUTE.mp3` : 2 variantes à la suite, **`bills_v2.mp3` puis `bills_v3.mp3`** (0,8 s chacune, remontées de
4,8 dB dans le fichier d'écoute). Écartée : `bills_v1.mp3` (crête à -0,5 dB, presque au maximum, et le son le plus
court : 0,24 s de silence à la fin ; le fichier est gardé).

| Variante | Crête | Niveau moyen | Silence de fin |
|---|---|---|---|
| v1 (écartée) | -0,5 dB | -25,1 dB | 0,24 s |
| v2 | -7,9 dB | -31,0 dB | 0,18 s |
| v3 | -7,8 dB | -33,0 dB | 0,16 s |

Consigne : « A few paper banknotes counted and flicked quickly then slapped on a wooden counter, crisp paper rustle,
warm, satisfying, short, no coins ». Pas encore choisi : le paiement garde son son actuel en attendant.

## Envoi sur Roblox (17/12, 15 h 27 UTC, oui de Mathis pour ces 8 fichiers)

Open Cloud par Studio (`/assets/v1/assets`), type Audio, sur le compte du créateur (comme `MET_Chest_Drop`).
État à l'envoi : **modération « Reviewing »** pour les 8. Pas encore branchés dans le jeu.

| Fichier (`choisis/`) | Nom sur Roblox | Asset ID |
|---|---|---|
| geste_tampon.ogg | MET_Geste_Tampon | 116102774450738 |
| geste_skis_prise.ogg | MET_Geste_Skis_Prise | 131353521145789 |
| geste_skis_remise.ogg | MET_Geste_Skis_Remise | 137426885033754 |
| pc_allumage.ogg | MET_PC_Allumage | 72689795952689 |
| carte_choix.ogg | MET_Carte_Choix | 98292291994029 |
| pc_achat.ogg | MET_PC_Achat | 127482647396611 |
| piste_sapin_tombe.ogg | MET_Piste_Sapin | 73618924213286 |
| piste_ciseaux.ogg | MET_Piste_Ciseaux | 100155801047767 |

## Billets : REFUSÉS (Mathis, 17/12)

Les 2 variantes de billets sont refusées : c'est un bruit de papier, plat, pas agréable pour un paiement. Les fichiers
`bills_*` restent dans le dossier, rien n'a été envoyé ni branché.

## Paiement : ding et ka-ching (choix de Mathis du 17/12), candidats à écouter

- **Ding** : une clochette claire, une seule note, pour CHAQUE client qui paie. Dans le jeu, la note montera quand
  plusieurs clients paient d'affilée (vitesse de lecture du même échantillon).
- **Ka-ching** : caisse enregistreuse façon dessin animé, pour les gros moments (embauche, gros achat).

3 variantes générées de chacun, **2 présentées**. Tri fait **sur des mesures, pas à l'oreille**.

`ding_ECOUTE.mp3` : **`ding_v1.mp3` puis `ding_v2.mp3`**. `kaching_ECOUTE.mp3` : **`kaching_v1.mp3` puis
`kaching_v2.mp3`**. Dans les fichiers d'écoute, chaque variante est ramenée à une crête d'environ -3 dB ; les fichiers
séparés sont bruts.

| Variante | Fichier | Crête | Son utile | Attaque | Hauteur estimée | Tri |
|---|---|---|---|---|---|---|
| ding v1 | 0,48 s | -13,0 dB | 0,28 s | 7 ms | ≈ 6,4 kHz | gardée : queue la plus longue |
| ding v2 | 0,48 s | -17,7 dB | 0,25 s | 4 ms | ≈ 5,4 kHz | gardée : la plus grave, attaque la plus nette |
| ding v3 | 0,48 s | -12,3 dB | 0,26 s | 7 ms | ≈ 7,9 kHz | écartée : la plus aiguë (risque de fatigue à la répétition) |
| ka-ching v1 | 0,88 s | -10,1 dB | 0,45 s | 0 ms | | gardée ; à l'écoute : vérifier que le début n'est pas coupé |
| ka-ching v2 | 0,88 s | -0,3 dB | 0,54 s | 16 ms | | gardée : la plus pleine ; presque au maximum, à baisser avant envoi |
| ka-ching v3 | 0,88 s | -5,1 dB | 0,29 s | 9 ms | | écartée : son utile trop court pour un tiroir et sa clochette |

Aucun échantillon saturé, aucun silence au début. « Son utile » : jusqu'à 30 dB sous la crête. La hauteur est une
estimation grossière (passages par zéro), elle sert seulement à comparer les 3 dings. Limite : le son utile des dings
(0,25 à 0,28 s) est un peu sous la durée demandée (0,3 à 0,6 s), et celui des ka-ching (0,45 et 0,54 s) sous les 0,6 s.

## Paiement : choix de Mathis (17/12, après écoute)

- **Ka-ching : `kaching_v2.mp3` RETENU** pour les gros moments (embauche, gros achat). Sa crête est à -0,3 dB : à
  baisser vers -3 dB avant l'envoi.
- **Ding : REFUSÉ** (pas satisfaisant). Les fichiers `ding_*` restent dans le dossier.
- À la place, pour chaque client qui paie : un petit **pop** doux et rond, comme une bulle. Il sera joué plus tard avec
  des billets qui jaillissent du guichet, et montera un peu quand plusieurs clients paient d'affilée.

## Pop (un par client), candidats à écouter

6 variantes générées avec 2 consignes (`popa_*` : « bulle » ; `popb_*` : « bouchon, goutte »), **2 présentées**. Tri
fait **sur des mesures, pas à l'oreille**.

`pop_ECOUTE.mp3` : **`pop_v1.mp3` puis `pop_v2.mp3`**. Ce sont `popb_v3` et `popb_v2`, dont le silence du début est
retiré (33 et 56 ms) et la crête ramenée vers -3 dB ; les bruts sont gardés.

| Variante | Crête | Son utile | Silence au début | Hauteur estimée | Coups entendus | Tri |
|---|---|---|---|---|---|---|
| popa v1 | -2,8 dB | 0,33 s | 33 ms | ≈ 540 Hz | 3 | écartée : plusieurs pops, pas un seul |
| popa v2 | -0,1 dB | 0,48 s | 0 ms | ≈ 650 Hz | 3 | écartée : plusieurs pops, presque au maximum |
| popa v3 | 0,0 dB | 0,48 s | 0 ms | ≈ 640 Hz | 3 | écartée : plusieurs pops, 6 échantillons saturés |
| popb v1 | -3,4 dB | 0,06 s | 153 ms | ≈ 670 Hz | 1 | écartée : la plus courte et la plus aiguë |
| popb v2 → `pop_v2.mp3` | -2,2 dB | 0,08 s | 56 ms | ≈ 530 Hz | 1 | gardée |
| popb v3 → `pop_v1.mp3` | -6,2 dB | 0,12 s | 33 ms | ≈ 415 Hz | 1 | gardée : la plus grave et la plus longue |

Limite : les 2 pops gardés durent 0,08 et 0,12 s, moins que les 0,15 à 0,4 s demandés. La consigne « bulle » a donné
des séries de pops, pas un pop seul. Hauteur et nombre de coups : estimations grossières, pour comparer seulement.

## Paiement : choix finaux de Mathis (17/12)

- **Pop : `pop_v2.mp3` RETENU** (un par client qui paie). **Ka-ching : `kaching_v2.mp3` confirmé** (gros moments).
- Préparés dans `choisis/`, comme les 8 autres (OGG Vorbis, mono, 48 kHz, crête vers -3 dB mesurée après encodage,
  fondu d'entrée de 5 ms et de sortie de 30 ms) : `paiement_pop.ogg` (nom prévu sur Roblox : MET_Paiement_Pop, depuis
  `popb_v2.mp3` sans son silence du début) et `paiement_kaching.ogg` (MET_Paiement_Kaching, baissé depuis -0,3 dB).
- **Pas envoyés sur Roblox** (il faut le oui de Mathis pour ces 2 fichiers), pas branchés dans le jeu.

## Paiement : envoyés sur Roblox (17/12, oui de Mathis pour ces 2 fichiers)

Même méthode et même compte que les 8 autres (Open Cloud par Studio). **Pas branchés dans le jeu.**

| Fichier | Nom sur Roblox | Identifiant | Modération (à l'envoi) |
|---|---|---|---|
| `choisis/paiement_pop.ogg` | MET_Paiement_Pop | `rbxassetid://71457701134877` | en cours d'examen (Reviewing) |
| `choisis/paiement_kaching.ogg` | MET_Paiement_Kaching | `rbxassetid://99971271470114` | en cours d'examen (Reviewing) |

## Remise des skis : nouveau son, candidats à écouter (17/12, soir)

L'ancien son de remise (`geste_skis_remise`) a été refusé au Play. Nouveau : skis en bois posés dans des mains gantées,
avec un « clac » franc, sans froissement. 6 variantes générées avec 2 consignes (`givea_*`, `giveb_*`),
**2 présentées**. Tri fait **sur des mesures, pas à l'oreille**. Rien envoyé sur Roblox, rien branché.

`remise_ECOUTE.mp3` : **`remise_v1.mp3` puis `remise_v2.mp3`** (crête ramenée vers -3 dB ; les bruts sont gardés).

| Variante | Crête | Son utile | Hauteur estimée | Coups | Tri |
|---|---|---|---|---|---|
| givea v1 → `remise_v2.mp3` | -7,7 dB | 0,10 s | ≈ 490 Hz | 1 | gardée : clac de bois médium, aucune saturation |
| givea v2 | -4,3 dB | 0,09 s | ≈ 140 Hz | 1 | écartée : très grave, un choc sourd plus qu'un clac |
| givea v3 | -2,0 dB | 0,07 s | ≈ 310 Hz | 1 | écartée : 91 ms de silence au début, plus courte |
| giveb v1 | 0,0 dB | 0,05 s | ≈ 1 850 Hz | 1 | écartée : 6 échantillons saturés, la plus aiguë et la plus courte |
| giveb v2 | -0,3 dB | 0,06 s | ≈ 1 130 Hz | 1 | écartée : presque au maximum, très courte |
| giveb v3 → `remise_v1.mp3` | -0,1 dB | 0,21 s | ≈ 1 240 Hz | 2 | gardée : la seule en deux temps (pose puis clac), la plus longue ; 1 échantillon saturé, baissée de 3 dB |

Limite : toutes les variantes sont plus courtes que les 0,4 à 0,8 s demandés (0,05 à 0,21 s utiles). Si aucune ne
convient, relancer avec une consigne en deux temps plus marquée. Hauteur et nombre de coups : estimations grossières.
