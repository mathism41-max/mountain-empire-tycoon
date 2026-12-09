# Chapitres 2 à 7 : résumé, règles communes, questions

Propriétaire : narrative-designer · Relecteur : Studio Director · Dernière mise à jour : 2026-12-08 · Statut : **généré** (documents seulement ; rien n'est codé ni vu en jeu).
Cadre : `docs/NARRATIVE_BIBLE.md` v1.3, D13 (DEC-028), D12, D11, D9, D1, DEC-031, DEC-049, DEC-052, DEC-053, DEC-056, DEC-059, DEC-062 ; contenu de la V1 d'après la passation du 2026-12-08 (`docs/design/CONTENU_V1.md` pas encore écrit : **aucune heure ni aucun prix n'est fixé ici** ; les déblocages renvoient aux éléments de contenu).

---

## 1. Vue d'ensemble

| Ch. | Fichier | S'ouvre avec (palier) | Contenu V1 utilisé | Missions principales | Indice / rebondissement | Fin |
|---|---|---|---|---|---|---|
| 2 | `CHAPITRE_02_PREMIERS_CLIENTS.md` | Fin du carnet de Steve (≈ 12:41, DEC-052) | Sections 1 et 2 du télésiège de Steve, guichet | Les sièges de Steve · Les rumeurs du guichet · Les empreintes | Empreintes géantes qui s'arrêtent net | n° 3 « Les empreintes » (doublée) |
| 3 | `CHAPITRE_03_VIEILLE_REMONTEE.md` | Plaque de la section 3 proposée | Section 3, sentier et pierre de Steve (grand chalet), 2e piste | Le haut de la ligne · La photo | Photo de la veille ; **2e morceau de carte** | n° 4 « Le réveil du vieux télésiège » (doublée) |
| 4 | `CHAPITRE_04_GUIDE_DES_NEIGES.md` | 1re note du Guide des Neiges | Guide des Neiges, école de ski, 3e piste | L'homme au carnet rouge · Deux flocons · Le code des couleurs | Code 3-1-4-2 ; « six branches, six pierres » | « La boîte de Steve » (courte, sans voix) |
| 5 | `CHAPITRE_05_LEGENDE_DU_SOMMET.md` | Cabane dans les arbres | Cabane (carnet du gardien), bar d'altitude | Le carnet du gardien · Six pierres · Quelqu'un d'autre cherche | **3e morceau** ; traces de motoneige | « Les traces » (courte, sans voix) |
| 6 | `CHAPITRE_06_RIVAL.md` | Hôtel | Hôtel, réputation, clients, Fête, village (affiche) | L'offre · Le défi Darmont (3 manches) · La montre | L'homme de la photo = le père de Victor | Ouverture : n° 5 « L'arrivée de Darmont » (doublée) ; fin : « La montre » (courte, sans voix) |
| 7 | `CHAPITRE_07_NOUVELLE_VALLEE.md` | Audit : nouvelle vallée · **V1 : éclairage nocturne** (Q-A) | Éclairage nocturne, dameuse de nuit, Fête, village | La dameuse de nuit · Le marché de Lina · La grande nuit | **4e morceau** ; carte complète, destination sans nom | n° 6 « L'alliance » (doublée) |

Repères du joueur central connus aujourd'hui : chapitre 2 de ≈ 12:41 à ≈ 25 min ; section 3 vers 26 min ; site du sommet 28 à 34 min ; village à ≈ 40 min (hors histoire) ; grand chalet de 50 min à ≈ 6 h (hors histoire). Les chapitres 4 à 7 durent **≈ 45 min à 1 h 15 chacun** selon `CONTENU_V1.md` (à recaler quand il existera).

---

## 2. Règles communes aux chapitres 2 à 7 [Ajout, dans le cadre de D13]

### 2.1 Ouverture en chaîne
- Un chapitre s'ouvre quand **son palier est atteint ET que le chapitre précédent est fini** (cinématique de fin jouée, passée ou désactivée). Si le palier est déjà atteint, il s'ouvre juste après la fin du précédent (comme les chapitres 1 et 2, DEC-053). Ouverture = message d'une ligne de 4 s (DEC-056), aucune pression demandée.
- **Exception** : une cinématique liée à un **achat** (le réveil du télésiège, section 3) passe au moment de l'achat ; elle ouvre son chapitre et le précédent se finit ensuite (chevauchement, journal comme en DEC-053).
- Les paliers sont des éléments du tycoon payés avec les revenus des clients. **Aucune construction n'est verrouillée par l'histoire.**

### 2.2 Missions
- 5 à 15 min de jeu actif chacune ; conditions lues par le **serveur** sur l'état du jeu (jamais une déclaration du client).
- **Missions secondaires et secrètes** : facultatives ; elles restent ouvertes après la fin de leur chapitre.
- **Si le joueur ignore l'histoire** : la station marche exactement pareil ; l'histoire attend, avec au plus une réplique de rappel toutes les 10 min.
- **Dialogues** : 2 à 3 lignes, une touche pour avancer, une pour tout passer ; jamais pendant un menu, la construction, une cinématique ou une session de damage ; sur la **ligne du bas** (« Marcel : … ») tant que le personnage n'existe pas dans le monde (DEC-055).

### 2.3 Argent (D11)
- Les missions qui suivent un objectif existant reprennent **sa prime** (versée une seule fois par le système d'objectifs).
- Toutes les autres : **trouvaille de Steve** à la fin (GDD §11.3 : 1 chance sur 2 d'argent, jamais deux missions de suite sans argent, plafonds ; avant 25 min de station ouverte, 5 € au plus).
- **Aucune prime nouvelle n'est fixée.** Trois propositions sont faites au game-economy-designer : prime de victoire des manches de Darmont (ch. 6), prime de « la grande nuit » (ch. 7), toutes deux « aucune » par défaut.

### 2.4 Les nuits de Lueur (chapitres 2 à 7)
- **Certaines nuits** (proposition : une nuit sur trois, compteur propre à chaque joueur), la Lueur pulse **trois fois lentement** au sommet du massif, vers le milieu de la nuit. Effet **local**, au plus une pulsation par seconde, jamais de flash.
- Ces nuits-là, au crépuscule, Marcel dit (au prochain moment calme, une fois) une de ses répliques de ronde : « Bon. Je vais faire ma ronde. » ; « La nuit est claire. Une bonne nuit pour marcher. Hum. »
- **Jamais** pendant une cinématique, jamais la nuit de « la grande nuit » (ch. 7 : Marcel reste avec le joueur).
- La Lueur doit rester visible **au-dessus et au-delà** du replat du grand chalet : un joueur sur sa terrasse la voit plus haut, ailleurs (demande au Lead).

### 2.5 Secrets
La bible §12 s'applique partout. Ajout v1.3 : « Les traces de motoneige du chapitre 5 viennent de chez Darmont » : révélé au chapitre 6 (mission 6.S), jamais avant. Noms de clés et d'objets toujours neutres (`Ch0N_…`).

---

## 3. Souvenirs de Steve (suite de la liste ordonnée du chapitre 1)

Environ 28 missions dans les chapitres 2 à 7, donc ≈ 14 souvenirs attendus. La liste continue sans jamais se répéter :
5. Une plaque émaillée « 7 », tombée d'un siège du vieux télésiège.
6. Le sifflet de chef de piste de Steve.
7. Une carte postale de la station, aux couleurs passées.
8. Les moufles rouges de Steve, reprisées au fil blanc.
9. Le premier plan de la station, dessiné sur une nappe de la buvette.
10. Un ticket « Ski de nuit » en carton, jamais utilisé.
11. La médaille de la première course de la station.
12. Un bonnet de moniteur à pompon.
13. Une boîte à musique qui joue l'air de la buvette.
14. Le porte-clés de la gare, avec ses trois clés.
15. Une paire de lunettes de ski aux verres jaunes.
16. Une tasse en fer-blanc gravée « Pisteurs ».
(À allonger avant les chapitres 8 à 10.) Interdits avant leur chapitre : les raquettes de Steve (ch. 9), tout objet bleu lumineux (Lueur, ch. 8), tout objet de « cristal » (ch. 9).

---

## 4. Cinématiques des chapitres 2 à 7

| Cinématique | Chapitre | Doublée (D13) | Complète / courte | Scénario |
|---|---|---|---|---|
| n° 3 Les empreintes | fin du 2 | oui (Steve) | ≈ 40 s / 12 s | ch. 2 §5 |
| n° 4 Le réveil du vieux télésiège | fin du 3 | oui (Steve) | ≈ 45 s / 14 s | ch. 3 §5 |
| La boîte de Steve [Ajout] | fin du 4 | non (sous-titres) | ≈ 30 s / 8 s | ch. 4 §5 |
| Les traces [Ajout] | fin du 5 | non | ≈ 35 s / 10 s | ch. 5 §5 |
| n° 5 L'arrivée de Darmont | **début** du 6 | oui (Victor) | ≈ 45 s / 14 s | ch. 6 §5 |
| La montre [Ajout] | fin du 6 | non | ≈ 30 s / 8 s | ch. 6 §6 |
| n° 6 L'alliance | fin du 7 | oui (Lina) | ≈ 48 s / 14 s | ch. 7 §5 |

Toutes : passables d'une touche, jouées dans le moteur avec la vraie station, vues par le seul joueur concerné, station qui continue de tourner, version « mouvements réduits », version désactivée avec résumé au journal et « Revoir ». Les 3 cinématiques [Ajout] n'ajoutent **aucun fichier de voix** : les 10 doublées de l'audit restent 10.

---

## 5. Questions pour le créateur (classées, avec ma recommandation)

1. **Q-A — Chapitre 7 sans nouvelle vallée en V1.** L'audit ouvre le chapitre 7 avec une « nouvelle vallée », qui n'est pas dans le contenu de la V1. **Je recommande** : en V1, ouvrir le chapitre 7 avec **l'éclairage nocturne** (Lina est pilote de nuit, et l'échange porte sur un grand événement de nuit) ; garder la mission « La vallée de Lina » et le survol de la nouvelle vallée pour quand elle existera (le plan de survol de la cinématique n'a pas de voix, on pourra le remplacer sans refaire le doublage).
2. **Q-B — Le sommet arrive avant l'histoire.** Le site du sommet est découvert vers 34 min et le grand chalet se construit de 50 min à 6 h (DEC-057, DEC-059), alors que l'audit fait ouvrir le chapitre 9 par « Site du sommet » et le chapitre 10 par « Grand chalet ». **Je recommande** : pour l'histoire, le « site du sommet » du chapitre 9 devient un **deuxième site secret, plus haut** (l'entrée de la grotte gelée, jamais sur le replat du chalet) ; le palier du chapitre 10 devient **« grand chalet achevé »** (la grande baie, bloc 10). Rien ne change pour les chapitres 2 à 7 : le replat y est seulement « la pierre de Steve », l'une des six pierres.
3. **Q-C — Le rival ne prend jamais rien.** **Je recommande** : la station de Darmont est un **décor sur l'horizon** (jamais une vallée voisine, qui appartient à un autre joueur, D1) ; ses chiffres sont des **cibles affichées**, calculées d'après ta propre station pour être toujours battables ; il ne vole **aucun client** et on ne perd jamais rien, on peut toujours retenter.
4. **Q-D — Le code des couleurs et la fin de la page du flocon.** **Je recommande** : la page de l'inspecteur ouvre une boîte de Steve avec « rouge, vert, noir, bleu », en comptant comme on apprend à skier (vert 1, bleu 2, rouge 3, noir 4), donc **3-1-4-2**, avec des indices puis la solution pour ne jamais bloquer ; dans la boîte, la fin de la page déchirée du chapitre 1 : « Six branches, six **pierres** » (au lieu de « six vallées », ce qui ferme la question Q9 et donne la règle du chapitre 5).
5. **Q-E — Cinématiques.** L'audit n'en prévoit pas pour les fins des chapitres 4 et 5 (Q7), et la n° 5 « L'arrivée de Darmont » raconte le **début** de la rivalité. **Je recommande** : jouer la n° 5 **au début** du chapitre 6, et finir les chapitres 4, 5 et 6 par **trois courtes scènes sans voix** (30 à 35 s, sous-titres seulement : les 10 cinématiques doublées restent 10).

---

## 6. Contradictions et points signalés (non tranchés)

| # | Où | Constat | Proposition |
|---|---|---|---|
| 1 | Audit ch. 9 et 10 / DEC-057, DEC-059 | Site du sommet et grand chalet bien avant les chapitres 9 et 10 | Q-B |
| 2 | Audit ch. 7 / contenu V1 | Pas de nouvelle vallée en V1 ; le titre « La nouvelle vallée » ne correspond plus au chapitre en V1 | Q-A ; titre gardé tant que le créateur n'a pas répondu |
| 3 | Liste V1 de la coordination / `Config/EconomyAlpha` | Le Guide des Neiges n'est pas dans la liste V1 donnée, mais l'hôtel en dépend (3 flocons) et tout le chapitre 4 aussi | Le garder en V1 (game-economy-designer, `CONTENU_V1.md`) |
| 4 | PHASE4_ALPHA_SPEC A5 / D13 | Une visite du Guide toutes les 25 min : la mission « Deux flocons » peut dépasser 15 min | Visite avancée à 5-10 min quand la mission est active (calendrier seulement, aucune somme) : à valider par l'économie |
| 5 | Audit (≈ 2 h par chapitre) / DEC-049, DEC-052 (Q11) | Chapitres 2 et 3 : ≈ 12 et ≈ 10 min ; chapitres 4 à 7 : ≈ 45 min à 1 h 15 ; total 2 à 7 ≈ 3 h 30 à 5 h au lieu de ≈ 12 h | Accepter : la V1 dure ≈ 6 h ; les chapitres 8 à 10 (lancement) pourront être plus longs |
| 6 | Bible v1.2 §6.3 | « Le chapitre 3 s'ouvre avec la section 3 et finit par sa cinématique » : même instant | Ouverture quand la plaque de la section 3 est proposée (ch. 3 §1) ; bible corrigée en v1.3 |
| 7 | Bible v1.2 §6.2 | Cinématique n° 5 à la fin du chapitre 6 ; question du chapitre 4 (« Qu'as-tu lu dans les couleurs ? ») sans objet une fois le code résolu | Q-E ; nouvelle question (« Pourquoi Steve a-t-il arraché des pages ? ») ; bible corrigée en v1.3 |
| 8 | Audit ch. 8 (« la carte est complète ») | Les 4 morceaux sont réunis à la fin du chapitre 7 | La carte est **assemblée** au chapitre 7, mais sa destination n'est **lue** qu'au chapitre 8 (sans nom avant, bible §12) |
| 9 | DEC-043 et 2e test PS5 (ouverture ≈ 21 s, paliers 8 s) / audit (cinématiques d'histoire 30 à 90 s) | Le créateur aime les cinématiques courtes et rythmées | Versions complètes de 30 à 48 s, versions courtes de 8 à 14 s ; le réglage « courtes » de D12 suffit |
| 10 | Q10 (bible) | Noms non fixés | Propositions en attendant : l'inspecteur **Augustin Vallier**, le père de Victor **Edmond Darmont** (jamais affiché avant le chapitre 9), la dameuse de Lina **Marmotte**, l'habitué **Firmin** (ch. 2) |
| 11 | Q12 (bible) | Titre de la cinématique n° 4 | « Le réveil du vieux télésiège » (gardé dans le chapitre 3) |
| 12 | `GRAND_CHALET.md` §6.2 | La pierre de Steve porte un « motif, sans texte » | Ce motif = **le flocon à six branches** (demande à l'Art ; aucun texte, donc compatible) |
| 13 | D9 (site du sommet secret) / ch. 3 | Le 2e morceau de carte dessine un petit tas de pierres au-dessus de la gare du haut | Indice d'exploration, pas une marque ; à retirer si le Studio Director juge que c'est trop (ch. 3 §3, mission 3.2) |
| 14 | `CINEMATIQUES_VILLAGE.md` C5 (en attente) | Le village est-il habité dès le début (Mamie Jo) ? Les chapitres 2 et 4 font parler Léa de Mamie Jo | Aucun changement requis ici ; Mamie Jo reste évoquée, jamais montrée |

---

## 7. Demandes groupées aux autres agents (détail dans chaque chapitre, §8 ou §9)

- **Lead Luau** : `Config/Story` chapitres 2 à 7 (ouvertures en chaîne, missions, déclencheurs serveur), progression de l'histoire dans la sauvegarde (pierres : 6 bits ; nom des pistes ; réponse à Victor ; manches ; morceaux de carte ; réponses aux questions), nuits de Lueur (§2.4), lumières de la station d'en face sur l'horizon, Remote d'essai du cadenas (`StoryLockTry`), 7 cinématiques (`Footprints`, `ChairWakes`, `EmileBox`, `SledTracks`, `DarmontArrives`, `TheWatch`, `Alliance`), figurants locaux (Firmin, l'inspecteur, Victor, Lina et Marmotte), accessoires locaux nommés `Ch0N_…`.
- **UI/UX** : textes `Story.Ch02` à `Story.Ch07` (même schéma que le chapitre 1), boîte à deux choix (ch. 6), écran du cadenas (ch. 4), onglet « Carte » (branches du flocon, carte complète), légende des couleurs de pistes dans l'ordre de difficulté, affiche de Darmont, journal (3e question démasquée au ch. 6), textes FR et EN des cinématiques.
- **Game & Economy** : Guide des Neiges en V1 ; calendrier de visite pendant « Deux flocons » ; cibles des manches de Darmont ; seuil de damage (ch. 7) ; cible de clients de « la grande nuit » ; primes de victoire et de grande nuit (oui ou non, « non » par défaut) ; accès à une Fête sans Robux ; vérifier que chaque palier (Guide, cabane, hôtel, éclairage nocturne) s'atteint avec les revenus des clients.
- **Art** : l'inspecteur, Victor, Lina, Marmotte, Firmin (variante) ; boîtes en fer ; cadenas à 4 molettes ; photo ; 2e, 3e et 4e morceaux de carte ; flocon gravé (pierre de Steve et 6 pierres, branche longue) ; rocher fendu ; traces de chenille ; hélicoptère noir à monogramme inventé ; affiche ; silhouette et lumières de la station d'en face ; vieux garage ; montre de gousset à aigle ; empreintes géantes sans détail de raquette.
