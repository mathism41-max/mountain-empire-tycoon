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
