# Le début de jeu, seconde par seconde (DEC-108)

Studio Director, 2026-12-09. **À valider par Mathis avant tout code.**

**Sources** :
- `docs/reports/point-tuto-ftue-2026-12-09.md` §3 (déroulé validé) ;
- l'audit du 2e consultant ;
- l'ordre réel des premiers objets dans le code : guichet, téléski d'Émile, vieille buvette, garage de la dameuse, coin photo, casiers, piste de luge, vin chaud ;
- DEC-107 H (faisceau).

**Règle d'or** : à chaque instant, le joueur a **une seule chose à faire**, il voit **où**, et il ressent **une petite victoire** toutes les 15 à 20 s jusqu'à 3 min. Les explications n'arrivent qu'au moment où il en a besoin, une seule fois.

---

## 1. Le projecteur (l'écran qui se grise)

### Deux formes, selon l'endroit où il faut agir
| Où est la cible | Ce qu'on voit | Pourquoi |
|---|---|---|
| **Un bouton de l'interface** (Améliorer, Embaucher, l'arbre…) | L'écran se grise à 60 %, avec un trou net et lumineux autour du bouton. Une bulle de 8 mots au plus, avec l'icône de la touche. | Le joueur n'a rien d'autre à regarder. |
| **Un endroit du monde** (une plaque, le guichet) | Les bords de l'écran s'assombrissent légèrement (30 %), le centre reste clair. Un **faisceau doré** et un anneau lumineux sont posés sur la cible, avec la bulle au-dessus. | Griser tout l'écran empêcherait de marcher. Le joueur doit pouvoir bouger. |

### Les règles
- **Une seule fois par notion.** C'est un drapeau sauvegardé. Un joueur qui revient ne revoit jamais une aide déjà vue.
- **Juste à temps.** Une aide n'apparaît que si le joueur ne fait pas le geste seul dans un délai court : 3 s pour les tout premiers gestes, 8 s ensuite. **Le joueur qui a compris n'est jamais interrompu.**
- **Jamais bloquant.**
  - On peut toujours le passer : maintenir Rond sur PS5, « Passer » au tactile, Échap au PC.
  - Il s'efface seul dès que le geste est fait.
  - Sans geste au bout de 10 s, il redevient une petite flèche discrète.
- **Les trois façons de jouer.**
  - **Manette** : la sélection va d'office sur le bouton éclairé, et seul ce bouton est sélectionnable tant que le voile est là. La bulle montre l'icône PS5 de la bonne touche, ou Xbox selon la manette.
  - **Tactile** : seul le trou répond au doigt, et un appui ailleurs ne fait rien. Le trou fait au moins 56 px, il n'est jamais sous le joystick, le bouton de saut ou la barre Roblox, et la bulle se place du côté libre.
  - **PC** : clic dans le trou, ou la touche montrée.
- **Accessibilité** : avec « Réduire les mouvements », pas de pulsation. La bulle a toujours une icône et un texte, jamais la couleur seule.
- **Option** dans Paramètres › Interface : « Aides à l'écran » (activées / désactivées), et « Revoir les aides » qui remet tous les drapeaux à zéro.

---

## 2. Le scénario

Les temps comptent depuis l'apparition du personnage, sans le chargement.

| Temps | Ce que le joueur voit | Ce qu'il fait | Ce qu'il doit comprendre | Ce qu'il ressent | Mise en évidence |
|---|---|---|---|---|---|
| **0-6 s** | **Plan d'ouverture de 6 s** : la caméra descend de la montagne et passe devant le **téléski d'Émile, rouillé et à l'arrêt**, puis arrive sur Émile qui tend la lettre au joueur devant le guichet fermé. Une ligne d'Émile : « Elle est à toi maintenant. » | Rien, ou il passe le plan d'un appui (icône « passer » visible dès la 1re seconde). | Cette station est à moi, et il y a un téléski à réparer là-haut. | Curiosité, envie d'agir. | — |
| **6-15 s** | La main est rendue. L'argent s'affiche en haut, **seul** : « 180 € », le cadeau d'Émile. **Faisceau doré** sur la plaque 1, avec un grand panneau vertical **« Rouvrir la piste · payé par Émile »**. Les pas dans la neige y mènent aussi. | Il marche dessus. | On achète en marchant sur une plaque. | « C'est facile. » | Monde : faisceau et anneau. Bulle « Marche sur la plaque » seulement après 3 s sans bouger. |
| **~12 s** | **Achat 1** : la piste d'Émile se dessine dans la neige (son, poudreuse). Il est payé par l'argent de départ, donc gratuit pour le joueur. | — | Une plaque fait quelque chose. | **1re victoire.** | Célébration courte. |
| **15-25 s** | Le faisceau passe sur la plaque 2, **« Remettre le téléski en route »**, à 15 m, déjà payée par le reste des 180 €. | Achat 2 : le téléski d'Émile redémarre en grinçant, encore en cubes de bois. **La station est ouverte.** | Ma station s'ouvre. | « Ça repart ! » | Le téléski s'ébranle. Les skieurs arrivent tout de suite par le parking : 2 sont déjà en route. |
| **25-50 s** | Les skieurs font la queue au guichet. Un anneau doré et l'icône de la touche apparaissent au-dessus du guichet. **Avant Léa, personne ne repart : les clients attendent sans limite.** | Il encaisse 3 ou 4 clients (forfait 5 €). | Je gagne de l'argent en encaissant les clients. | « Je gagne de l'argent ! » | Monde : anneau sur le guichet. Bulle « Encaisse les clients » après 3 s. À chaque client, « +5 € » vole vers le compteur, avec un son de caisse. |
| **50-60 s** | Le faisceau passe sur la plaque 3, la **cabane de location** (8 €). Les 2 plaques suivantes sont visibles avec leur prix. | Achat 3, puis retour au guichet. | Chaque achat fait venir plus de clients ou rapporte plus. | « Ma station grandit. » | Faisceau. |
| **1:00-2:00** | Les plaques suivantes : publicité (« Venir 1, 2, 3 ») et pastilles du téléski. Les prix seront calés par l'économie pour faire 6 à 8 achats en 3 min. | Achats 4 à 6, en revenant encaisser entre deux. | Plus de bâtiments, c'est plus de clients et plus d'argent. | « Ma station grandit vite. » | Faisceau sur la plaque suivante. Des « +€ » volent au-dessus de chaque bâtiment qui rapporte. |
| **~2:00** | **Léa arrive** à pied jusqu'au guichet, avec une ligne d'Émile : « Léa peut tenir la caisse pour toi. » Une plaque **« Embaucher Léa »** s'allume au sol, à côté du guichet (c'est déjà une plaque du parcours). | Il marche dessus. | Des employés travaillent à ma place. | **Soulagement** : « Ça tourne tout seul ! » | Faisceau sur la plaque. Bulle « Embauche Léa » après 3 s. |
| **2:00-2:30** | Léa encaisse seule. **Quand le joueur repasse au guichet, il encaisse avec elle et la file fond plus vite** (bonus, il ne la remplace pas). Le faisceau mène aux plaques suivantes. | Achats 7 et 8, libre de ses mouvements. | Je peux construire pendant que la station gagne, et aider au guichet si je veux. | Liberté. | Faisceau seulement. |
| **~2:30** | Une flèche « Améliorer » apparaît sur le guichet, qui est encore en cubes. | 1re amélioration : le guichet passe des cubes au **modèle simple**. | Améliorer rend plus beau et rapporte plus. | **Fierté** : avant et après visibles. | **Voile gris** et trou sur « Améliorer » dans la fenêtre. Bulle « Plus beau = plus de clients ». |
| **~2:45** | **La réputation apparaît**, avec sa 1re étoile et une petite fanfare. | — | La beauté et les clients font monter ma réputation. | — | Le compteur apparaît avec un éclat. |
| **3:00** | Émile, sur une carte de quête : **« La grande réparation du téléski · 0/3 »**. Les 3 étapes sont visibles sur le téléski : pylône, câble, gare. | — | J'ai un grand objectif. | Un cap. | La carte de quête glisse en haut à droite, puis se range. |
| **3:00-5:00** | Achats et améliorations. **La 1re fois qu'une file déborde**, l'icône « + capacité » s'allume sur le bâtiment concerné. **La capacité ne fait jamais perdre d'argent pendant les 5 premières minutes.** | Il construit et améliore. | La capacité compte quand la file est pleine. | Maîtrise. | **Voile gris** et trou sur la ligne « + capacité » de la fenêtre d'amélioration, une seule fois. |
| **~4:00** | **Niveau 2**, avec une courte célébration. Le niveau apparaît à ce moment dans le HUD. | — | Je gagne des niveaux. | — | Le compteur de niveau apparaît. |
| **5:00-7:00** | **Niveau 3** : l'icône « Savoir-faire d'Émile » s'allume, avec 1 point offert. | 1re compétence : un choix évident, des clients plus rapides. | Je choisis comment ma station évolue. | Contrôle. | **Voile gris** en 2 temps : trou sur l'icône « Ma station », puis sur la 1re compétence. |
| **7:00-9:00** | Les 3 étapes du téléski, chacune une plaque mise en évidence. | Il finance pylône, câble, puis gare. | — | Montée vers le but. | La barre de quête se remplit, à 1/3, puis 2/3. |
| **~9:00** | **Le téléski d'Émile est entièrement restauré** : il passe au vrai modèle, sa capacité augmente et les premiers skieurs montent. **La cinématique de 21 s est rejouée en souvenir**, passable : la fermeture de nuit, la vallée au matin, « Deviens le maître de la vallée ». À la fin, Émile sourit. | Il regarde. | — | **Accomplissement.** C'est le grand moment des 10 premières minutes. | Plein écran. |
| **9:00-10:00** | **Aucune fenêtre.** Une bulle d'Émile : « Reviens demain, j'aurai un cadeau. » Le gain hors ligne est annoncé avec son chiffre réel (« Pendant ton absence, ta station gagnera environ 240 € par heure »). La piste suivante est visible, avec un cadenas et son prix. Le cadeau du jour et le pack « Pionnier » apparaissent comme **deux icônes qui pulsent** sur le bord de l'écran, sans s'ouvrir seuls. | Il continue ou il part. | La station gagne même hors ligne. | **Envie de revenir.** | — |

**Ce que le joueur a appris en 10 min**, une notion à la fois :
- les plaques ;
- encaisser ;
- l'argent ;
- les achats qui font venir des clients ;
- embaucher ;
- améliorer ;
- la réputation ;
- une quête ;
- la capacité ;
- les niveaux ;
- l'arbre.

Rien d'autre n'est expliqué avant d'être utile : dameuse, coffres, soirées, village, etc.

---

## 3. Un point que j'ai choisi (dis-moi si ça ne te va pas)

**Le téléski d'Émile** est aujourd'hui le 2e achat : c'est lui qui fait venir les skieurs dès la 1re minute. Pour qu'il soit aussi la fin de l'accueil, je l'ai coupé en deux :
- **vers 50 s**, une **remise en marche** rapide : il tourne, mais en cubes ;
- **vers 9 min**, une **grande réparation** en 3 étapes : il passe au vrai modèle avec plus de capacité, puis vient la cinématique de 21 s.

Le joueur voit donc le téléski rouillé dès l'arrivée, il le relance tout de suite, puis il le restaure pour de bon.

---

## 4. Ce qu'on mesure (entonnoir)

Les étapes à ajouter, chacune avec les secondes depuis l'arrivée :
- plan d'ouverture passé ou vu ;
- achat 1 ;
- 1er encaissement ;
- achat 3 ;
- Léa ;
- 1re amélioration ;
- niveau 2 ;
- quête du téléski commencée ;
- téléski restauré.

Pour chaque aide du projecteur : affichée, réussie ou passée. On saura ainsi lesquelles servent vraiment.

**Objectifs de départ** :
- 1er achat en 15 s au plus (médiane) ;
- 6 achats à 3 min ;
- Léa entre 2 et 2,5 min ;
- moins de 40 % de départs avant 1 min.

---

## 5. Qui fait quoi, après ton accord

1. **Économie**, en premier : prix des 8 premières plaques (6 à 8 achats en 3 min, achat 1 gratuit), Léa à 2 min avec 60 à 70 % du rythme du joueur, coût des 3 étapes du téléski vers 9 min, et la capacité qui ne fait rien perdre pendant 5 min. Simulation obligatoire, et la courbe après 10 min ne change pas.
2. **Lead** :
   - plan de 6 s et cinématique de 21 s rejouée ;
   - clients déjà présents ;
   - téléski en deux temps ;
   - quête « grande réparation » ;
   - récompense quotidienne déplacée ;
   - drapeaux « aide vue » sauvegardés ;
   - entonnoir enrichi.
3. **ui-ux** :
   - le **projecteur**, un module unique réutilisable pour les trois façons de jouer ;
   - retrait du carrousel ;
   - HUD progressif ;
   - bulles et panneaux verticaux ;
   - options dans les Paramètres.
4. **narrative-designer** : les lignes d'Émile (5 au plus, très courtes).
5. **Art** : le téléski rouillé visible de loin, puis le vrai modèle restauré.
6. **QA** : le parcours « joueur neuf » sur PS5, téléphone et PC, en chronométrant chaque étape.

**Calendrier proposé** : code du 10 au 12/12, prêt pour la bêta et les tests avec des inconnus du 13 au 15/12.

---

## 6. Après la 2e réponse du consultant (2026-12-09, 18:55 UTC)

### Corrections de mes réponses du §1 de `point-tuto-ftue`, après lecture du code
- **Patience** : avant la 1re embauche, elle est **déjà infinie**. Aucun client ne repart, et au-delà de 12 clients dans la file, les arrivées attendent au parking (DEC-046). Le minuteur de 60 s ne commence qu'après Léa. **Son point 1 est donc déjà fait.**
- **Cadeau du jour 1** : ce n'est pas un coffre. C'est **20 €** (3 min de recette, 20 € au minimum) et un boost de vitesse de 5 min. 20 € valent 3 à 5 des premiers achats : le retirer du début, c'est 20 € de moins dans les 3 premières minutes, que l'économie compensera par les prix.
- **Ouverture réelle** : on part avec 180 €. L'achat 1 (rouvrir la piste, 71,60 €) et l'achat 2 (remettre le téléski en route, 100 €) sont payés par cet argent de départ, donc gratuits pour le joueur. Le guichet existe déjà. Le scénario du §2 est corrigé dans ce sens.

### Ses autres points
| Point | Décision |
|---|---|
| Joueur au guichet après Léa : un **bonus** et non un remplacement | Accepté (Studio). L'économie fixe la valeur, avec Léa à 60-70 % du rythme du joueur. |
| L'embauche de Léa est un achat du parcours | Déjà le cas : c'est la plaque `HireTickets` (30 €), 15e aujourd'hui. L'économie la ramène vers 2 min. |
| Fin d'accueil **sans fenêtre** ; pack et cadeau en icônes qui pulsent | Accepté (Studio), le §2 est corrigé. |
| Gain hors ligne annoncé avec un **chiffre concret** | Accepté (Studio). |
| Vitesse ×2 du début **activée d'office** | Accepté (Studio). Elle ne touche que les déplacements, et on peut la couper depuis sa tuile. |
| **5 enfants de 9 à 14 ans** sur leur téléphone, observés sans aide | **Demande Mathis** : il faut trouver 5 enfants (famille, amis) pour le 13 au 15/12, avec l'accord de leurs parents. Ils peuvent compter parmi les 3 tests avec des inconnus de DEC-107 I. |
| Il pense que la cinématique de 21 s reste au début | **Signalé** : DEC-108 la remplace par un plan de 6 s, et la version de 21 s est rejouée après la grande réparation du téléski. |

### Les 10 premiers achats aujourd'hui (Config, avant recalibrage)
- **Argent de départ** : 180 €.
- **Recette par client** : forfait 5 € ; location 3 € (3,50 € après « Skis neufs ») ; chocolat 2 € à la buvette, plus tard.
- **Clients** : 1 au début, puis plus à chaque « Venir » et à chaque pastille du téléski.

| # | Plaque | Prix | Effet |
|---|---|---|---|
| 1 | Rouvrir la piste d'Émile | 71,60 € | la piste (payée par le départ) |
| 2 | Remettre le téléski en route | 100,00 € | la station ouvre (payée par le départ) |
| 3 | Cabane de location | 8,00 € | +3 € par client qui loue |
| 4 | Venir 1 : affiche | 3,00 € | + skieurs/min |
| 5 | Venir 2 : panneau du col | 4,30 € | + skieurs/min |
| 6 | Téléski 1 : perches rapprochées | 5,00 € | + capacité |
| 7 | Venir 3 : radio locale | 6,00 € | + skieurs/min |
| 8 | Téléski 2 : moteur révisé | 7,20 € | + capacité |
| 9 | Téléski 3 : câble neuf | 10,50 € | + capacité |
| 10 | Venir 4 : navette du village | 8,60 € | + skieurs/min |

Ensuite : Téléski 4 (15,20 €), Skis neufs (15 €), Venir 5 (12,20 €), Téléski 5 (22,10 €), puis **Léa (30 €)** à la 15e place, vers 5 min aujourd'hui.

Les temps exacts de chaque achat, et la nouvelle version (Léa à 2 min, cadeau retiré du début, 6 à 8 achats en 3 min), viendront de la simulation de l'économie.
