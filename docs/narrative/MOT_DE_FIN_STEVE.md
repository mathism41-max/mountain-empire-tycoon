# Le mot de fin de Steve et l'objectif de collection

Propriétaire : narrative-designer · Date : 2026-12-11 · Statut : **généré** (document seulement ; rien n'est en jeu, rien n'est codé)
Cadre : revue de `docs/design/CARTE_6_HEURES.md` par le créateur (un joueur rapide finit le contenu vers 5 h : il lui faut un mot de fin et un but pour la suite), DEC-112 (Steve), DEC-131 (6 premières heures, chalets 2 et 3 hors du plan du 26/12), DEC-020 (retour visuel, sonore, vibration), `docs/NARRATIVE_BIBLE.md` §1, §4.2, §9, §12, `docs/design/COFFRES_V7.md` §1.4.
**Hors périmètre, pour plus tard** : le grand mot de fin de l'histoire (chapitres 8 à 10) et la suite du chapitre. Ce mot ne les remplace pas et ne les annonce pas.

---

## 1. Le moment

### 1.1 Déclencheur
- **Quand** : au moment où le joueur **termine le grand chalet** (dernier bloc, « mezzanine et suite VIP (chalet complet) »). D'après la carte des 6 heures, c'est le dernier gros achat du contenu du lancement : vers **4 h 55** pour le joueur rapide, **6 h 08** pour le moyen. Il reste ensuite des petites améliorations, qui ne sont pas des « nouveautés ».
- **Pourquoi pas la fin du chapitre 7** : un joueur qui ignore l'histoire (jamais obligatoire, D13) n'y arriverait jamais. Le mot ne parle donc **d'aucun chapitre ni d'aucune mission** : il se comprend sans avoir suivi l'histoire. Un joueur qui suit l'histoire a en général fini le chapitre 7 avant (vers 3 h 45 à 4 h) ; si ce n'est pas le cas, le mot arrive quand même, et le chapitre 7 reste disponible.
- **Une seule fois** par joueur, mémorisé dans la sauvegarde (un simple « vu / pas vu »). Il n'est pas rejoué si le joueur reçoit plus tard d'autres chalets.
- **Moment calme** (règle de la bible §9) : jamais pendant la pose en mode construction, ni dans un menu, ni dans une cinématique ; si le joueur est occupé, le mot attend et se déclenche au premier moment calme.
- **Pas de nouvelle cinématique, pas de voix** : ce n'est pas un chapitre. Le chalet complet a déjà son retour de fête habituel (DEC-020) ; le mot de Steve vient **juste après**, sans le couvrir.

### 1.2 Où il apparaît : une page du carnet, pas une scène
Choix : **la page du carnet de Steve** (style « Carnet de Steve », DEC-076 : cahier au cordon rouge, écriture au crayon). C'est le plus simple, le plus cohérent (Steve n'apparaît jamais au présent, il parle par ses pages) et il ne crée aucun système.

Déroulé (8 à 12 secondes si le joueur lit, passable à tout moment) :
1. **Marcel**, une bulle d'une ligne : « Hum… Steve a laissé une dernière page pour toi. » / "Hm… Steve left one last page for you."
2. Un petit **son de page tournée**, le carnet s'ouvre au centre de l'écran sur une page intitulée **« Dernière page »**.
3. Le texte (§2) s'écrit **ligne par ligne**, comme au crayon (un appui avance ou affiche tout ; un autre referme).
4. Sous le texte, **un seul bouton** : « Voir ma collection » (ouvre la Collection) et le bouton ordinaire « Fermer ». Pas de pression, pas de compte à rebours.
5. La page reste **relisible** dans le carnet (onglet du journal, entrée « Dernière page »). Si les cinématiques sont désactivées, le mot s'affiche quand même (c'est une page, pas une cinématique).

Indication de jeu d'acteur (pour un éventuel doublage futur, non commandé) : Steve est chaleureux, un peu espiègle, jamais solennel ; un sourire dans la voix à la phrase des secrets, une pause avant la dernière ligne.

---

## 2. Le texte de Steve

Voix du carnet : crayon, phrases courtes et imagées, la montagne comme une amie, « mon petit-enfant », jamais triste, une note d'espoir (bible §4.2). Adresse neutre : aucun accord au masculin ni au féminin qui vise le joueur. Le nom affiché est « Steve » (DEC-112).

| # | Français | English (version de référence) |
|---|---|---|
| 1 | Mon petit-enfant, regarde-moi ça : ma montagne brille de nouveau. | My dear grandchild, look at that: my mountain shines again. |
| 2 | La buvette, le télésiège, le grand chalet… tout est debout, pierre après pierre. | The old café, the chairlift, the great lodge… all standing again, stone by stone. |
| 3 | Je n'aurais pas rêvé mieux. Merci, de tout mon cœur. | I could not have dreamed of better. Thank you, with all my heart. |
| 4 | Mais une montagne comme la mienne ne dit jamais tout d'un coup. | But a mountain like mine never tells everything at once. |
| 5 | Il reste des secrets là-haut. Je ne dirai pas lesquels, c'est plus drôle de chercher. | There are secrets still waiting up there. I won't say which: searching is more fun. |
| 6 | En attendant, remplis ta collection : l'album, les coffres, les objets rares. | Meanwhile, fill your collection: the album, the chests, the rare finds. |
| 7 | Chaque trouvaille a sa place dans la station. À toi de les retrouver toutes. | Every find has its place in the resort. It's up to you to gather them all. |
| 8 | À bientôt sur les pistes. — Steve | See you on the slopes. — Steve |

Notes d'écriture et de contrôle :
- **8 phrases courtes** (la limite haute demandée). Chaque phrase tient en une ligne de carnet ; la page entière tient en un écran, sans défilement.
- **Aucun secret des chapitres 8 à 10** : pas de « Lueur », « grotte », « cristal », « promesse », aucun nom de lieu ni de personnage à venir, aucun mot sur la fermeture de la station ni sur Marcel. « Là-haut » est le mot ordinaire de la montagne (déjà présent dans toute la bible) ; il ne désigne pas le sommet. Contrôlé par recherche de ces mots sur les 8 phrases.
- **Le jeu ne ment pas** (bible §1, principe 2) : « il reste des secrets » est vrai (chapitres 8 à 10, saisons suivantes). Rien n'est promis (ni date, ni chapitre, ni « la suite arrive »).
- Le mot ne dit pas « bravo, c'est fini » : la phrase 4 et la 5 gardent la montagne vivante. Un joueur qui n'a pas suivi l'histoire lit simplement un mot de remerciement.
- « La buvette, le télésiège, le grand chalet » : trois lieux que tout joueur a rencontrés dans le contenu de base, sans qu'il ait besoin de l'histoire pour les comprendre. Le grand chalet est cité comme le **dernier** des trois, sans dire qu'il appartenait à Steve.
- « Remplis ta collection » reprend le mot de l'interface (« Collection », `Strings.Collection.Title`) ; « album » est le mot de l'onglet.
- Variantes écartées : « chers » ou accords genrés ; « la suite arrive » (promesse de date) ; tout renvoi aux chapitres.

---

## 3. L'objectif de collection proposé ensuite

**Aucun système nouveau.** On reprend ce qui existe déjà : la Collection et ses pages d'album (6 pages de rareté + 18 pages de catégorie, `COFFRES_V7.md` §1.4), la récompense unique d'une page complète (coffres et éclats, jamais d'argent : `AlbumCollect`, `ECONOMIE_BOUTIQUE_V2.md`, section des pages d'album), et les coffres et la boutique (DEC-130, DEC-134).

### 3.1 La formule pour le joueur
> **« Remplis ton album. »** Chaque page complétée te rapporte sa récompense. Trouve tous les objets : des coffres, de la boutique, des quêtes et des cadeaux du jour.

Le but est donc une seule ligne, lisible par un enfant : **compléter les pages de l'album**.

### 3.2 Comment il se présente (sans rien créer)
- **La carte d'objectif existante** (la seule ligne affichée, bible §9) montre, pour un joueur qui a lu le mot : « **Remplis ton album : pages complètes {n} / {total}** ». Le total est lu dans la Config (jamais écrit en dur : 24 aujourd'hui d'après `COFFRES_V7`, il peut changer).
- **Sous-but visible** : « Prochaine page presque finie : {nom de la page} ({k} objets manquants) ». C'est le but du moment, le plus facile à finir, choisi par l'interface à partir des pages existantes.
- **Les cinq sources d'objets rappelées** (une ligne dans la Collection, pas un menu) : coffres gratuits (cadeau du jour, quêtes), coffres de la boutique, vitrine du jour, atelier (échange d'éclats), événements. Rien n'est ajouté à la boutique.
- **Ce qui est en dehors** : les objets Limited et les objets secrets restent hors du compteur de l'album, comme aujourd'hui (`COFFRES_V7.md` §3.7). Le texte ne les promet pas. La phrase « objets rares » du mot de Steve renvoie aux raretés élevées (Légendaire, Mythique, Divine) qui comptent bien dans l'album.
- **Aucune pression** : pas de minuteur, pas de « il ne te reste que… ». L'objectif disparaît de la carte d'objectif quand toutes les pages sont complètes, ou si le joueur choisit de l'ignorer (réglage existant des dialogues de l'histoire).
- **Aucune récompense nouvelle** ni valeur nouvelle : ce document n'en propose pas (règle D11 et fiche de rôle). La récompense, c'est celle des pages, déjà définie par l'économie.

### 3.3 Pourquoi cet objectif plutôt qu'un autre
- Il existe déjà : zéro système, zéro valeur à simuler.
- Il va dans le sens de la carte des 6 heures (trou n° 3 : « Un mot de fin clair avec un but de collection »).
- Il se mesure en pages, donc par petits pas : un joueur rapide a toujours une page presque finie.
- Il laisse la place au prochain gros contenu (saison suivante) sans le dévoiler.

---

## 4. Ce que l'interface doit montrer (pour ui-ux)

1. **Page « Dernière page »** dans le style Carnet de Steve : papier crème, texte au crayon (police manuscrite du carnet), cordon rouge, texte écrit ligne par ligne. Un appui = tout afficher, un second = fermer. Fonctionne à la touche, au toucher et à la manette (aucun nom de touche écrit).
2. **Bulle de Marcel** d'une ligne avant la page, au premier moment calme ; jamais en mode construction ni dans un menu.
3. **Retour DEC-020** à l'ouverture : son de page, petite vibration réglable. **Mouvements adoucis** si « réduire les mouvements » est actif (le texte apparaît d'un coup, sans écriture lente).
4. **Bouton « Voir ma collection »** sous le texte, qui ouvre la Collection ; bouton « Fermer » toujours visible en haut à droite (règle DEC-112).
5. **Entrée « Dernière page »** relisible dans le journal, avec le texte complet.
6. **Carte d'objectif** « Remplis ton album : pages complètes {n} / {total} » et sous-but « Prochaine page presque finie : {page} » ; disparaît à 100 %.
7. **Pas d'emoji, pas de décompte, pas de pastille rouge insistante** sur la collection ; la pastille ordinaire des nouveautés suffit.

### Clés de textes proposées (à ranger par ui-ux dans `Strings.luau`, version française ci-dessus et anglaise en regard)
`Story.EndNote.MarcelLine`, `Story.EndNote.Title` (« Dernière page »), `Story.EndNote.Line1` à `Line8`, `Story.EndNote.Button` (« Voir ma collection »), `Story.EndNote.ObjectiveAlbum` (« Remplis ton album : pages complètes {n} / {total} »), `Story.EndNote.ObjectiveNextPage` (« Prochaine page presque finie : {page} ({k} objets manquants) »).
Les noms de clés ne contiennent aucun mot réservé (bible §12).

---

## 5. Demandes aux autres agents
- **Lead Luau** : déclencheur « grand chalet complet », au premier moment calme ; drapeau « mot de fin vu » dans la sauvegarde ; état de l'objectif d'album lu dans la progression existante (pages complètes, page la plus proche de la fin) ; entrée relisible dans le journal.
- **UI/UX** : §4.
- **Économie** : aucune valeur à fixer. À confirmer seulement : le nombre de pages d'album au lancement (24 ?) et que le compteur exclut bien Limited et secrets. Si une récompense de « tout l'album complet » est un jour voulue, c'est à elle de la proposer.
- **Art** : aucun nouveau modèle ; une page de carnet vide au style existant suffit.

## 6. Questions ouvertes pour le créateur
1. **Le déclencheur** : « grand chalet complet » te convient-il, ou préfères-tu un autre dernier achat ? (Pour le joueur moyen, il tombe à 6 h 08, un peu après les 5 h du joueur rapide.)
2. **Le ton « il reste des secrets »** : la phrase 5 est volontairement vague. Si tu préfères qu'elle ne parle pas de secrets avant les chapitres 8 à 10, elle peut devenir « La montagne a encore des histoires à raconter ».
3. **Le grand mot de fin** (chapitres 8 à 10) et la suite du chapitre restent à écrire plus tard ; ce mot ne les préjuge pas.
