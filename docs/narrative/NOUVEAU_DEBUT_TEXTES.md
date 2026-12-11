# Nouveau début : cinématique recadrée, répliques de Marcel, tableau de la station, bulles de la dameuse (DEC-137)

Propriétaire : narrative-designer · Relecteur : Studio Director · Date : 2026-12-11 · Statut : **généré** (document seulement ; rien n'est en jeu, aucun code touché).

**Sources** : DEC-137 (nouveau début), DEC-112 (Émile s'appelle Steve), `docs/design/PLAN_NOUVEAU_DEBUT.html` (le tour de la place), `docs/design/CHIFFRAGE_NOUVEAU_DEBUT.md` §1.3 et lots 0, 4, 7, 9, `src/shared/Config/HeritageCinematic.luau` (6 plans, 44 s, lu pour la comparaison), `docs/narrative/CINEMATIQUE_HERITAGE.md` (grammaire visuelle) et `CINEMATIQUE_OUVERTURE_V2.md` §5 (voix de Marcel).

**Légende** : **[Repris]** = gardé tel quel · **[Changé]** = modifié pour le nouveau début · **[Ajout]** = proposé ici, à valider.

**Règles tenues** :
- Voix de la bible : Marcel parle en phrases courtes, chaleureuses, un peu bourrues. Il appelle le joueur par son nom (`{joueur}` / `{player}`). Il ne ment jamais.
- Nom affiché **Steve** partout. Les identifiants techniques (`EmileYoung_TightenBolt`, `MET_Char_Emile_A`…) ne changent pas (DEC-112).
- Aucun secret des chapitres 8 à 10 : pas un mot sur la Lueur, la promesse de Marcel, Darmont, la grotte ni la raison de la fermeture. La lanterne de Marcel est un accessoire, jamais un sujet.
- Aucune dépense, aucune voix à commander : textes et jeu d'acteur seulement.

---

## 1. Cinématique « L'héritage de Steve » recadrée (44 s)

### 1.1 Ce qui change en une phrase
Elle passe de **8 min (après la grande réparation)** à **avant 3 min** ; elle **ouvre** le téléski au lieu de le fêter ; **Marcel tire le levier** (avant, c'était le joueur qui réparait seul) ; tout se passe **sur l'axe droit**.

### 1.2 Ce qui ne bouge pas (pour limiter le travail et le risque)
- **6 plans fixes, 44 s**, mêmes instants : 0 · 8 · 15 · 23 · 31 · 38 · 44. Moins de 45 s. [Repris]
- Mêmes transitions (noir, voile), mêmes étalonnages G1 à G5, mêmes **4 sous-titres validés** (« Il y a 30 ans, Steve faisait vivre cette station. » · « Puis, hiver après hiver, les skieurs ne sont plus venus. » · « Un soir, il a tout arrêté. » · « Aujourd'hui, c'est à toi de la faire revivre. »). Pas de 5e ligne. [Repris]
- Mêmes musiques et calage, mêmes bruitages, mêmes règles de mise en scène (caméra fixe, avancée de 2 studs au plus, 2 personnages au plus, tout est posé sous le noir). [Repris]
- Toujours passable, version courte (plans 5 et 6), « réduire les mouvements », vue du seul joueur concerné, la station continue de tourner (D12). [Repris]
- Aucun personnage ne parle : le texte de Marcel reste hors cinématique (§2).

### 1.3 Le joueur n'a presque rien construit : ce que le scénario en tient
À moins de 3 min, le joueur a seulement : l'arche redressée (plaque skieurs niveau 1), le café réparé, le guichet, 1 à 3 clients. **Pas de Léa, pas de buvette, pas de dameuse, pas de village, téléski fermé.**
- **Aucun plan ne montre ce qui n'existe pas encore** : ni foule, ni Léa, ni buvette bâtie, ni village. Le dernier plan montre la **vraie petite station** et le texte « c'est à toi de la faire revivre » sonne juste : il reste tout à faire.
- **Le passé répond au présent, objet par objet** : la même arche (entière, lanternes allumées), le même café (ouvert, de la fumée), le même guichet (une queue), la même place (sapin décoré, feu allumé). On les retrouve abîmés ou neufs au plan 6. Le joueur voit **ce que ses premiers achats ont déjà rendu**.
- Pas de promesse chiffrée : aucune image de foule. Le plan 6 reste modeste (vrais clients, 3 skieurs locaux sur les perches si aucun client n'y est).

### 1.4 Plan par plan : aujourd'hui → nouveau début

Sujets (ancres) à fournir par la scène client : `Arch` (pied de l'arche, face à l'axe), `Square` (place : sapin et feu), `Counter` (guichet), `Bench` (banc de Steve, à côté du guichet), `Kit` (gare aval du téléski, au bout de l'axe), `Lever` (levier, flanc de la cabane moteur), `Window` (fenêtre du chalet, voir Q2). Les coordonnées sont à caler en Play par le Lead sur le plan de l'Art (lot 0).

| # | Temps | Aujourd'hui (code) | Nouveau début | Ce qui change |
|---|---|---|---|---|
| **1** « La station de Steve » | 0 → 8 | Passé doré. File de 4 skieurs devant la gare du téléski (`Queue`), Steve jeune au loin. Sous-titre 1 | **[Changé]** Même plan, mais **cadré dans l'axe, depuis le pied de l'arche** : au premier plan l'**arche entière, lanternes allumées** ; au milieu la place (sapin décoré, feu allumé) ; au fond le téléski qui tourne avec sa file. Avancée de 1,5 stud vers la place | Nouvelle position de caméra ; arche, place et café du passé ajoutés (copies locales). La file passe devant le téléski (comme avant). Le vrai décor du joueur est caché |
| **2** « Steve au boulon » | 8 → 15 | Steve jeune serre le boulon de la poulie, caméra calculée sur le modèle (`BoltCamera`) | **[Repris]** Identique. Seule l'ancre change : le boulon est celui de la **gare aval sur l'axe** | Ancre `Kit` ; aucun changement de geste ni de caméra (elle est déjà calculée sur le modèle) |
| **3** « Le banc » | 15 → 23 | Steve âgé assis sur le banc, hivers qui passent. Sous-titre 2 | **[Changé]** Même banc, devant le guichet. **L'arrière-plan raconte les hivers à lui seul** : le feu de la place est éteint, le sapin est nu et sous la neige, l'arche est sombre. Steve âgé reste seul | Place et arche du passé en « état éteint » ; pas d'effacement de skieurs |
| **4** « Le levier » | 23 → 31 | Nuit. Steve âgé tire le levier, la poulie s'arrête, lanterne au mur. Sous-titre 3 | **[Repris]** Identique, vu de l'axe. La **lanterne de laiton est accrochée au mur de la cabane** (elle servira au plan 5) | Ancres `Lever` et `Kit` seulement |
| **5** « À toi » → **« À nous deux »** | 31 → 38 | Présent froid. **Les mains du joueur seules** serrent le boulon rouillé ; les lampes de la ligne s'allument vers 35 s. Sous-titre 4 | **[Changé, voir 1.5]** Même gare rouillée. Le joueur (bras gantés) serre le boulon. **Marcel**, déjà posé sous le noir près de la cabane, regarde les mains du joueur. À 33,0 il **prend le levier à deux mains**, **clac à 34,6** (même geste, même bruit que Steve au plan 4, mais dans l'autre sens). Le moteur démarre à 35,0, les lampes s'allument de 35,2 à 37,0, la lumière devient or | Nouvel acteur **Marcel** (le clip `EmileOld_PullLever` est réutilisé, 33,0 → 37,0). Nouveau déclencheur `Pull` du présent à 34,6. Cadrage large pour tenir le boulon et Marcel (2 personnages, pas plus). La lanterne du plan 4 est toujours au mur : la rime est volontaire |
| **6** « La station revit » | 38 → 44 | Plan large calculé sur le téléski réparé, vraie station, silhouette à la fenêtre (41,6 → 42,2), fin au noir | **[Changé]** Plan large calculé pour **tenir tout l'axe** : au premier plan le téléski qui tourne (3 skieurs locaux sur les perches au besoin), le guichet et ses vrais clients, la place avec son sapin, le café réparé à gauche, l'arche redressée au fond. La silhouette suit **[Repris]**, sous réserve de la fenêtre (Q2) | Le cadrage est calculé sur l'axe (un seul point visé sur l'arche) ; aucun décor de plus à montrer |

### 1.5 Pourquoi Marcel tire le levier (plan 5)
- **Dramaturgie** : Steve a arrêté le téléski en tirant ce levier ; Marcel le **remet en marche** avec le même geste. Le joueur, lui, a serré le boulon : il a réparé, Marcel redémarre. C'est un **passage de relais**, et ça se fait avec les éléments existants.
- **Marcel reste lui-même** : il est présent, aide, ne dit rien de plus (aucun secret). Sa **lanterne** est celle du plan 4 : un indice visuel loyal, sans commentaire.
- **Public jeune** : aucun danger, aucune ombre, un geste lisible.
- **Alternative** (Q1) : Marcel seul au levier, le joueur spectateur. Je ne la recommande pas : on perd le geste du joueur.

### 1.6 Fin et état identique, qu'elle soit vue ou passée
- À 44 s (ou si le joueur passe), la caméra revient derrière le personnage, **face au téléski ouvert**. Marcel dit alors la réplique **N6** (§2). Le serveur a accordé l'ouverture du téléski **avant** la lecture : la cinématique ne décide de rien (risque 8).
- « Cinématiques : désactivées » : le téléski s'ouvre avec ses vrais effets et la bannière « Le téléski de Steve tourne de nouveau ! » / "Steve's T-bar lift is running again!" (texte de `CINEMATIQUE_HERITAGE.md` §5.5, inchangé).
- Revoir : « L'héritage de Steve » / "Steve's Legacy" au journal (inchangé).

---

## 2. Répliques de Marcel pour les 3 premières minutes

**Format** : dialogue du bas de l'écran (`MarcelLine` / `SubtitleBar`), il **défile tout seul** : 4 s à l'écran (3,5 s au minimum), une phrase, jamais plus de 2 lignes, nom « Marcel » devant. Toujours passable d'une touche. Jamais deux répliques en même temps : si une en chasse une autre, la plus ancienne se retire. Aucune ne bloque.
**Temps** : propositions, à caler par l'Économie avec la nouvelle séquence (café vers 2:00, cinématique avant 3:00).

| Id | Étape | Déclencheur proposé | FR | EN |
|---|---|---|---|---|
| **N1** | Apparition face à l'arche | 0:00, à l'arrivée | Te voilà, {joueur} ! Pose le pied sur la plaque : l'arche se redresse ! | There you are, {player}! Step on the pad and the arch stands tall again! |
| **N2** | Plaque skieurs | Arche réparée (1er niveau acheté) | Regarde ça : la vieille arche est debout, et voici tes premiers skieurs ! | Look at that: the old arch is standing, and here come your first skiers! |
| **N3** | Café | La plaque du café devient abordable | La buvette de Steve servait le meilleur chocolat de la vallée ! | Steve's old stand served the best hot chocolate in the valley! |
| **N4** | Guichet | 1er client au guichet | Ho là ! Un skieur ! Vite au guichet, il veut son forfait ! | Whoa! A skier! Quick, to the ticket desk, he wants his pass! |
| **N5** | Avant la cinématique | Quelques secondes avant le lancement | Viens avec moi, {joueur}. Je vais te montrer la station de Steve. | Come with me, {player}. I'll show you Steve's station. |
| **N6** | Téléski (après la cinématique) | Fin ou saut de la cinématique | La cloche du téléski… Trente ans que je ne l'avais pas entendue ! | The lift bell… I haven't heard it in thirty years! |
| **N7** | Buvette (à droite) | La plaque de la buvette devient abordable | Une buvette, pour réchauffer les skieurs qui redescendent ! | A refreshment stand, to warm up the skiers on their way down! |
| **N8** | Flèche verte de l'arche | La flèche apparaît (1er niveau suivant abordable) | La flèche verte, là-haut : elle fait venir encore plus de skieurs ! | That green arrow up there brings in even more skiers! |

**Relances facultatives** (si le joueur reste 10 s sans rien faire, au plus une toutes les 20 s ; la 1re reprend la voix de l'ancienne M2) :

| Id | Quand | FR | EN |
|---|---|---|---|
| **N9** | 10 s sans action, une plaque abordable | Ho là ! La plaque, juste devant toi ! | Whoa there! The pad, right in front of you! |
| **N10** | 10 s sans action, rien d'abordable | Suis les empreintes bleues : elles mènent où ça compte. | Follow the blue footprints: they lead where it matters. |

**Remarques de mise en scène**
- N6 reprend, mot pour mot, la réplique de Marcel à l'ouverture du téléski (`CHAPITRE_01_HERITAGE.md`, `OpenTBar`) : c'est le même moment, avancé.
- N3 reprend le « meilleur chocolat de la vallée » de `CHAPITRE_01_HERITAGE.md` (mission 1.2).
- N1, N2, N8 ne nomment aucune touche : l'UI/UX ajoute le pictogramme de la plateforme.
- Aucune réplique ne parle de Léa, de la dameuse ni du village (ils viennent plus tard).
- Le « Hum. » de Marcel est gardé pour les moments gênés ; il n'en faut pas ici.

---

## 3. Le « tableau de la station » (première ouverture)

**Une phrase de Marcel**, quand le tableau s'ouvre pour la première fois (au moins 3 améliorations possibles hors de vue, drapeau « déjà vu » sauvegardé, ~30 à 45 min). Réplique **N11**, 4 s, passable, sans pression :

| Id | FR | EN |
|---|---|---|
| **N11** | Voici le tableau de la station : tout ce que tu peux améliorer, d'un seul coup d'œil ! | This is the station board: everything you can upgrade, at a glance! |

**Variante** (si l'UI/UX préfère un ton plus chaleureux, ne pas utiliser les deux) : « Steve notait tout ici, au crayon. Voilà le tableau de ta station ! » / "Steve wrote everything down right here, in pencil. Here's your station board!"

---

## 4. Bulles drôles de la dameuse

**Règles**
- Bulle courte au-dessus de la dameuse, **3 s**, **une par passage** au plus, jamais pendant une réplique de Marcel ni une cinématique. Tirée dans l'ordre, sans hasard qui répète deux fois la même de suite.
- C'est **la dameuse qui parle**, avec un petit ton joyeux de machine. **Jamais une moquerie** : ni envers les skieurs, ni envers un joueur qui tombe. Aucun mot qui gêne un jeune public.
- **Aucun nom propre** (ni Lina, ni Marmotte : secrets du chapitre 7) et rien sur l'histoire.
- Un petit son « pouet » ou « vroum » est possible côté Audio, sans voix.

| # | Moment suggéré | FR | EN |
|---|---|---|---|
| 1 | Elle sort du garage | Vroum vroum ! Zéro bosse, aujourd'hui ! | Vroom vroom! Zero bumps today! |
| 2 | Début d'une passe | Je peigne la neige : raie au milieu ! | Combing the snow: part down the middle! |
| 3 | Elle croise un skieur | Salut, skieur ! Je te fais une piste neuve ! | Hi, skier! A brand-new slope, coming up! |
| 4 | Passe de nuit | Mes phares et moi, on dessine des rayures ! | My headlights and I are drawing stripes! |
| 5 | Pente raide | Ça grimpe ! Mais moi, je ne lâche pas ma neige. | Steep climb! But I never let go of my snow. |
| 6 | Fin de passe | Neige fraîchement repassée ! | Freshly pressed snow! |
| 7 | Elle tourne | Hop ! Un petit virage de star ! | Hop! A little star turn! |
| 8 | Piste lisse | Lisse comme une crème glacée ! | Smooth as ice cream! |
| 9 | Elle revient au garage | Une piste réussie, un moteur content. | One great slope, one happy engine. |
| 10 | Neige qui tombe | Chut… la neige va se coucher. | Shh… the snow is going to bed. |

---

## 5. Questions ouvertes pour le créateur (classées)

1. **Q1, plan 5** : le joueur serre le boulon pendant que Marcel tire le levier (recommandé), ou Marcel seul au levier ?
2. **Q2, plan 6** : la silhouette à la fenêtre (héritée du script validé) est gardée si un chalet est dans l'axe ; sinon retirée. Où est ce chalet dans l'axe droit ? (Art, lot 0). Je ne lui donne aucune explication.
3. **Q3, dameuse** : les effets actuels montrent Lina au volant. Cela touche le chapitre 7 : faut-il la cacher dans les bulles ? (Les bulles ne la nomment pas.)
4. **Q4, noms anglais** : « stand », « ticket desk », « pad » sont à aligner avec les noms déjà dans `Strings.luau` (café, guichet, plaque) par l'UI/UX.

## 6. Demandes aux autres agents

- **Lead** : ancres `Arch`, `Square`, `Counter`, `Bench`, `Kit`, `Lever`, `Window` ; acteur `Marcel` (plan 5, clip `EmileOld_PullLever`, 33,0 → 37,0, `Pull` du présent à 34,6) ; copies locales passé / présent pour arche, café, place, téléski (le vrai décor est caché) ; déclencheur (avec l'Économie) ; tableau : drapeau « déjà vu ».
- **UI/UX** : clés proposées `Story.Start.Marcel.N1` … `N11` et `Story.Groomer.Bubble.1` … `10`, avec FR et EN du §2, §3, §4 ; dialogues du bas qui défilent seuls (4 s) ; pictogramme de touche ajouté après la phrase.
- **Économie** : choisir le déclencheur de la cinématique (par exemple café réparé + 1er client encaissé) et la valeur d'argent du joueur à ce moment. Aucune nouvelle prime n'est créée ici.
- **Art** : Marcel en personnage R15 (lanterne, moustache, bonnet) ; arche, café, place « passé » (éclairé) et « éteint » (hiver) ; lanterne de laiton au mur de la cabane ; fenêtre du chalet visible dans l'axe, si possible.
