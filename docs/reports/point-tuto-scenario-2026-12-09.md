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
| **6-15 s** | La main est rendue. **Faisceau doré** sur une plaque à 6 m, avec un grand panneau vertical **« Guichet · GRATUIT »** et l'icône du guichet. Les pas dans la neige y mènent aussi. | Il marche dessus. | On achète en marchant sur une plaque. | « C'est facile. » | Monde : faisceau et anneau. Bulle « Marche sur la plaque » seulement après 3 s sans bouger. |
| **~12 s** | **Achat 1 gratuit** : le guichet sort de la neige en 1,5 s (planches qui volent, son, poudreuse), avec « +1 bâtiment ». | — | Une plaque fait un bâtiment. | **1re victoire.** | Célébration courte. |
| **15-40 s** | **2 clients sont déjà dans la file bleue.** Un anneau doré et l'icône de la touche apparaissent au-dessus du guichet. | Il encaisse 3 ou 4 clients. | Je gagne de l'argent en encaissant les clients. | « Je gagne de l'argent ! » | Monde : anneau sur le guichet. Bulle « Encaisse les clients » après 3 s. À chaque client, « +5 € » vole vers le compteur, avec un son de caisse. |
| **~35 s** | L'argent s'affiche en haut, **seul** : la réputation et le niveau restent cachés. | — | Le chiffre qui compte, c'est l'argent. | — | Le compteur grossit un instant à son apparition. |
| **40-60 s** | Le faisceau passe sur la plaque 2, **« Téléski d'Émile · remise en marche »**, déjà payable. Les 2 plaques suivantes sont visibles avec leur prix. | Achat 2 : le téléski se remet en marche (encore en cubes de bois). | Chaque achat fait venir plus de clients. | « Ma station s'ouvre. » | Le téléski redémarre en grinçant, et les premiers skieurs montent. |
| **1:00-2:00** | Plaques 3 et 4 : **vieille buvette** (chocolat chaud) et **casiers à skis**. Les prix des 6 premiers achats seront calés par l'économie pour en faire 6 à 8 en 3 min. | Achats 3 et 4, en revenant encaisser entre deux. | Plus de bâtiments, c'est plus de clients et plus d'argent. | « Ma station grandit vite. » | Faisceau sur la plaque suivante. Des « +€ » volent au-dessus de chaque bâtiment qui rapporte. |
| **~2:00** | **Léa arrive** à pied jusqu'au guichet, avec une ligne d'Émile : « Léa peut tenir la caisse pour toi. » Une carte d'embauche apparaît. | Il l'embauche. | Des employés travaillent à ma place. | **Soulagement** : « Ça tourne tout seul ! » | **Voile gris** et trou sur « Embaucher ». Bulle « Embauche Léa », avec l'icône Croix. |
| **2:00-2:30** | Léa encaisse seule. Le faisceau mène aux plaques 5 et 6 (garage de la dameuse, coin photo). | Achats 5 et 6, libre de ses mouvements. | Je peux construire pendant que la station gagne. | Liberté. | Faisceau seulement. |
| **~2:30** | Une flèche « Améliorer » apparaît sur le guichet, qui est encore en cubes. | 1re amélioration : le guichet passe des cubes au **modèle simple**. | Améliorer rend plus beau et rapporte plus. | **Fierté** : avant et après visibles. | **Voile gris** et trou sur « Améliorer » dans la fenêtre. Bulle « Plus beau = plus de clients ». |
| **~2:45** | **La réputation apparaît**, avec sa 1re étoile et une petite fanfare. | — | La beauté et les clients font monter ma réputation. | — | Le compteur apparaît avec un éclat. |
| **3:00** | Émile, sur une carte de quête : **« La grande réparation du téléski · 0/3 »**. Les 3 étapes sont visibles sur le téléski : pylône, câble, gare. | — | J'ai un grand objectif. | Un cap. | La carte de quête glisse en haut à droite, puis se range. |
| **3:00-5:00** | Achats et améliorations. **La 1re fois qu'une file déborde**, l'icône « + capacité » s'allume sur le bâtiment concerné. **La capacité ne fait jamais perdre d'argent pendant les 5 premières minutes.** | Il construit et améliore. | La capacité compte quand la file est pleine. | Maîtrise. | **Voile gris** et trou sur la ligne « + capacité » de la fenêtre d'amélioration, une seule fois. |
| **~4:00** | **Niveau 2**, avec une courte célébration. Le niveau apparaît à ce moment dans le HUD. | — | Je gagne des niveaux. | — | Le compteur de niveau apparaît. |
| **5:00-7:00** | **Niveau 3** : l'icône « Savoir-faire d'Émile » s'allume, avec 1 point offert. | 1re compétence : un choix évident, des clients plus rapides. | Je choisis comment ma station évolue. | Contrôle. | **Voile gris** en 2 temps : trou sur l'icône « Ma station », puis sur la 1re compétence. |
| **7:00-9:00** | Les 3 étapes du téléski, chacune une plaque mise en évidence. | Il finance pylône, câble, puis gare. | — | Montée vers le but. | La barre de quête se remplit, à 1/3, puis 2/3. |
| **~9:00** | **Le téléski d'Émile est entièrement restauré** : il passe au vrai modèle, sa capacité augmente et les premiers skieurs montent. **La cinématique de 21 s est rejouée en souvenir**, passable : la fermeture de nuit, la vallée au matin, « Deviens le maître de la vallée ». À la fin, Émile sourit. | Il regarde. | — | **Accomplissement.** C'est le grand moment des 10 premières minutes. | Plein écran. |
| **9:00-10:00** | Émile : « Reviens demain, j'aurai un cadeau. » **La récompense quotidienne est présentée** (pour la 2e session), avec les gains hors ligne annoncés (« Ta station gagne même quand tu dors »). La piste suivante est visible, avec un cadenas et son prix. **Puis**, une seule fois, le pack « Pionnier » (24 h) en petite fenêtre facile à fermer. | Il continue ou il part. | La station gagne même hors ligne. | **Envie de revenir.** | — |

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
