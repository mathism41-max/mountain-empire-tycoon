# Sons de l'ouverture des coffres : état et proposition (2026-12-18)

Statut : **les 6 moments sont validés ; pistes des 7 raretés générées, rien n'est envoyé sur Roblox ni branché en jeu**.

Retour du créateur (18/12) : la transformation vers la rareté supérieure va bien ; l'ouverture est « horrible » : plusieurs
sons en même temps, un coffre en bois qui grince, de petits effets posés au hasard.

## Ce qui joue aujourd'hui (journal des sons en jeu, coffre Épique, 0 s = l'aspiration juste après l'appui)

| Temps | Image | Son | Origine |
|---|---|---|---|
| 0,0 s | aspiration | WhooshIn | ElevenLabs, choisi le 17/12 |
| 0,2 s | le coffre tombe | ChestDrop | ElevenLabs |
| 0,4 s | la glace se fend | IceCrack | ElevenLabs |
| 0,6 s | il touche le sol | ChestImpact | ElevenLabs |
| 1,1 à 2,5 s | il tremble | ChestRattle, 5 fois | ElevenLabs |
| 2,7 / 4,2 / 6,0 s | changement de rareté | Palier (+ CounterTick au même instant) | ElevenLabs |
| 3,9 / 5,6 s | juste avant un changement | Hold (souffle) | ElevenLabs |
| 7,6 s | avant l'ouverture | Level Up 08 (Commun et Rare : Shimmering, 1,3 s avant) | Pixabay, choisi les 11 et 12/12 |
| 8,4 s | le couvercle s'ouvre | LidBurst (généré avec « grincement puis éclat magique, étincelles ») | ElevenLabs |
| 8,4 s | l'objet monte | ItemRise (scintillement) | ElevenLabs |
| environ 11 s | l'objet est montré | rien, ou FrostReveal / DiamondReveal (version givrée) | ElevenLabs |

Boucles en fond : grotte et battement grave.

**Cause** : à l'ouverture, trois sons se superposent (jingle encore en cours, couvercle, montée de l'objet), et celui du
couvercle contient déjà à lui seul un grincement, un éclat et des étincelles.

## Proposition : un moment = un son

| Moment | Son proposé | Ce qu'on enlève |
|---|---|---|
| 1. Arrivée | un souffle de chute qui finit en un seul gros choc sur la glace | aspiration, craquement |
| 2. Tremblement | 3 coups sourds au lieu de 5, de plus en plus forts | 2 coups |
| 3. Changement de rareté | **inchangé** | le tic du compteur au même instant |
| 4. Juste avant l'ouverture | un court silence (environ 0,4 s), tout se coupe | jingle Pixabay, souffle |
| 5. Ouverture | **un seul son** : un éclat net et lumineux, sans bois ni grincement, dont la fin accompagne la montée de l'objet | couvercle, montée de l'objet |
| 6. Objet montré | une petite signature par rareté, de plus en plus riche ; version givrée : elle remplace la signature | FrostReveal ajouté par-dessus |

Méthode : 3 versions du son d'ouverture posées sur la vidéo, écoute du créateur, puis envoi seulement avec son oui.

## Décisions du créateur du 2026-12-18 (soir)

- Les 6 moments sont validés. **Aucune musique** pendant l'ouverture : seulement des bruitages.
- Les sons font « banque de sons », « comme si on appuyait sur un bouton » : on passe à **une seule piste continue par
  ouverture**, calée sur l'image (montée, silence d'environ 0,5 s, un seul impact avec de la basse, étincelles de glace).
- 17 h 51 : **tout est refait de zéro**, y compris le changement de rareté et les lumières qui s'éteignent ; aucun ancien son.
- Règle pour tout le jeu : une piste mixée par moment, jamais un son sans quelque chose à l'écran.
- Anciens jingles débranchés (`Config.ChestArena.BurstJingle = false`), vérifié au journal des sons sur une vraie ouverture.
- Essais à écouter : Commun et Légendaire (`tools/audio/coffre_piste_neuve.py`). Statut : généré, rien sur Roblox.
- Ensuite : le petit « pop » de paiement (variantes proches, note qui monte quand les paiements s'enchaînent), à écouter
  sur vidéo avant tout envoi.

## Suite du 2026-12-18 (après 16 h 53)

- Commun et Légendaire : « 10 sur 10 ». Rare, Épique, Mythique, Divin et Limitée générés avec la même méthode.
- Clic du compteur calé sur chaque changement du chiffre. Il est dans les vidéos pour l'écoute ; en jeu il sera joué par le
  code (au moins 40 ms entre deux clics), donc les pistes à envoyer seront exportées **sans** clic.
- Les vidéos envoyées montrent encore l'ancien texte du compteur (rareté suivante annoncée), corrigé depuis dans le jeu.
- Bop de paiement : 5 variantes, +0,8 demi-ton par paiement enchaîné (moins de 1,2 s d'écart, 9 au plus), caisse maison
  plus douce pendant l'enchaînement (`tools/audio/bop_paiement.py`).

### À faire après son oui
1. Divin et Limité : la rareté n'arrive plus qu'à la porte (durées inchangées) ; revérifier le mixage à l'image.
2. Exporter les pistes sans clic, les envoyer, une piste par ouverture.
3. Prévoir le saut, les modes court et rapide, les lots, le faux bug, les versions givrée et diamant, et le choix de porte
   (moment variable : piste coupée en morceaux).
4. Clic par le code, bop et caisse, puis Play et tests complets.
