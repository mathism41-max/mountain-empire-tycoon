# Inventaire de tous les sons du jeu (2026-12-18)

Méthode : lecture de tous les identifiants de sons du code, noms et auteurs relus sur Roblox, place ouvert contrôlé
(aucun son posé hors du code). Rien n'a été changé. « Banque » = bibliothèque toute faite (Roblox ou Pixabay).

## 1. On garde (validé par le créateur ou fait pour le jeu et aimé)

| Moment | Son | Origine |
|---|---|---|
| Cinématique du début : piano 6A | MET Ouverture Piano | ElevenLabs, validé |
| Cinématique du début : bruits d'ambiance | MET Ouverture Ambiance | ElevenLabs, validé |
| Musique des premières minutes (boucle) | MET Theme Debut Boucle | ElevenLabs, validé |
| Réparation du téléski : grincements, clac, moteur, lampes | 5 sons `RepairLift` | ElevenLabs, « boulon » validé |
| Paiement : le « bop » | HandsPayPop (pop v2) | ElevenLabs, adoré, à varier |
| Paiement : la caisse derrière le bop | Serve, « Cash Register Open » | **Banque** (Pixabay), mais adorée avec le bop |
| Tampon | HandsStamp | ElevenLabs, « tampons parfaits » |

## 2. Coffres : tout refait de zéro (en cours)

| Moment | Aujourd'hui en jeu | Origine |
|---|---|---|
| Ouverture : aspiration, glace, chute, choc, tremblements, battement, changement de rareté, souffle, lumières éteintes, reprise, compteur, couvercle, objet, givré, diamant, ambiance | 17 sons séparés (`Config/ChestArena.Sounds`) | ElevenLabs du 17/12, **rejetés** |
| Portes et sommet (Mythique, Divin) : fissures, éclats, vent, portes | 6 sons | ElevenLabs, jamais jugés, à refaire avec le reste |
| Jingles de révélation dans la grotte | débranchés le 18/12 | Banque (Pixabay) |
| Révélation hors de la grotte, bandes de secours (lots) | RevealCommon à RevealLimited, ChestThud, ChestClimb, ChestCreak, ChestTick, ChestStop, IceCrack, IceShatter | **Banque**, encore branchés |

## 3. Nouveau début : fait pour le jeu, pas encore jugé un par un

| Moment | Clé | Origine |
|---|---|---|
| Prendre les skis | HandsSkisTake | ElevenLabs |
| Donner les skis | son remplacé par le bop ; HandsSkisGive **refusé** le 17/12, plus joué | ElevenLabs |
| PC : allumage, choix sur la carte, achat | HandsPcOn, HandsMapPick, HandsPcBuy | ElevenLabs |
| Gros achat du PC (« ka-ching ») | HandsKaching | ElevenLabs |
| Sapin qui tombe, ciseaux du ruban | HandsTreeFall, HandsRibbonCut | ElevenLabs (mini-animation de piste éteinte : plus entendus) |

## 4. Banque de sons : à refaire

| Moment | Clés | Vrai nom du son |
|---|---|---|
| Boutons des menus | UiConfirm, UiBack, UiMove, UiTab, UiOpen | ding de synthé, interrupteurs, papier, album photo |
| Fermer un menu | UiClose | woosh Pixabay |
| Refus, poser un point, sac, niveaux sans fin | Refuse, Tick, BagUse, JoyTick | **le même** coup sur une poutre en bois |
| Construire, démolir, bâtiment qui sort | Place, Remove, BuildRise | boule de neige, pelle, neige qui tombe |
| Acheter, primes, boost reçu | Purchase, Reward, BoostGet | 3 versions du même « Magic Glows » |
| Améliorer, compétence | Upgrade, SkillUnlock | clochettes de synthé |
| Plaques au sol, conseils, annonces, givré hors grotte, recul de la dameuse | PadAppear, PadReady, GuideHint, BannerChime, PlaceBeauty100, RevealFrost, dameuse | **le même** ding de synthé, 7 fois |
| Maintien sur une plaque | PadHold | Magic Glow |
| Étoile, gros moment | Star, JoyFanfare | carillon |
| Niveau supérieur | LevelUp | Pixabay |
| Ouverture de station, cloche du village, bouton « Jouer » | StationOpen, Village, BootScreen | grelots de cheval |
| Cadeaux | Gift, DailyOpen | carillon, pages d'album |
| Embauche | Hire | toc toc sur une porte |
| Boosts | BoostOn, BoostOff | souffles |
| Pièces | Coin | pièces sur une table |
| Piste damée, couleurs | GroomDone, Recolor | sons d'interface de Roblox |
| Télésiège qui « grince » | ChairLiftController | **un album photo qui s'ouvre**, pas un grincement |
| Chamois, enfant au forfait | Chamois, KidPass | la même boule de neige que Place |

## 5. Musiques et anciennes cinématiques

| Moment | Son | Origine |
|---|---|---|
| Musique de jour | Peaceful Piano Chill Neoclassical Piano | Banque (DistroKid) |
| Musique de nuit, écran d'accueil | Quiet Night Sanctuary Dream Piano | Banque (DistroKid) |
| Cinématique « L'héritage » (anciennes parties) | My Mother B, Returning Hope | Banque (APM) |
| Bruitages de « L'héritage » (clé, vent, banc, levier, lampes, moteur) | 7 sons `FoleySounds` | Banque (ProSoundEffects) |

## 6. Moments sans aucun son

Moteur de la dameuse, motoneige (démarrage, moteur, accélération, klaxon), musique du village. Les emplacements existent
et sont vides. Aucun son de glisse à ski n'a été trouvé non plus.

## Ce que ça montre

1. Deux sons font presque tout : un même ding sert à 7 moments, un même coup de bois à 4 ou 5.
2. Les moments les plus entendus (boutons, refus, plaques, achats) viennent tous d'une banque.
3. Ordre conseillé après les coffres : (a) bop de l'argent, (b) boutons et refus, (c) achat, construction, amélioration,
   (d) étoile, niveau, cadeau, (e) musiques de jour et de nuit dans le style du piano 6, (f) remontées, dameuse et glisse.

Statut : lecture du code et du place, sons non réécoutés un par un.
