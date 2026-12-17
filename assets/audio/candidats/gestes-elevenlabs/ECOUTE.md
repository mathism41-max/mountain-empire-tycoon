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

`billets_ECOUTE.mp3` : les 3 variantes à la suite (`bills_v1.mp3`, `bills_v2.mp3`, `bills_v3.mp3`, 0,8 s chacune).
Consigne : « A few paper banknotes counted and flicked quickly then slapped on a wooden counter, crisp paper rustle,
warm, satisfying, short, no coins ». Pas encore choisi : le paiement garde son son actuel en attendant.

## Envoi sur Roblox

Oui de Mathis le 17/12 (15 h 23 UTC) pour les 8 fichiers de `choisis/` seulement. Même méthode que les coffres : Open
Cloud par Studio, sur le compte du créateur (comme `MET_Chest_Drop`), type Audio.
**Pas encore envoyés** : Studio refuse le dossier tant qu'il n'est pas dans les dossiers d'envoi approuvés
(Assistant Settings -> MCP Permissions). Identifiants à noter ici après l'envoi.
