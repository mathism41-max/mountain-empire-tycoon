# Relecture des textes anglais du nouveau début

Date : 2026-12-18 (nuit) · Statut : **généré**, document seulement. Aucun texte du jeu n'a changé.
Lu : `UI/Strings.luau`, `UI/OpeningPhrases`, `Controllers/HandsOnController`, `HandsOnPcController`, `Services/HandsOnService`, `Config/StartKit`, `Config/CinematicShots`. Écrans non revus en jeu.

## 1. Ce qu'il faut savoir d'abord

1. **Le jeu ne s'affiche qu'en français aujourd'hui.** Les tables anglaises existent mais sont marquées « non affichées », et la langue des cinématiques est réglée sur français. Un joueur anglophone voit donc tout en français, sauf si la traduction automatique de Roblox est activée sur le jeu (pas vérifié).
2. **La nouvelle boucle du début n'a aucun texte anglais** : tampon, skis, écran du PC, phrases de Léa. Ces textes sont écrits directement dans le code. Propositions au §3.
3. **L'affichage principal non plus** (argent, messages, améliorations, boutique) : c'est le plus gros morceau, environ 640 textes à lui seul.
4. Quelques textes anglais sont **en retard sur le français** (§4).

## 2. Textes qui existent : à changer

| Où | Anglais actuel | Proposition | Pourquoi |
|---|---|---|---|
| Ouverture, phrase 3 | Today, someone finally arrives. | **Today, someone is finally here.** | plus naturel, et plus fort |
| Ouverture, bulle de Marcel | Well… your turn to bring it back to life. | **Well… it's up to you to bring it back to life.** | « your turn » fait penser à un jeu de société |
| Boulon | Tight! | **Nice and tight!** | « Tight! » seul se comprend mal |
| Boulon | Press to repair | **Tap to repair** | texte de l'option « appui simple au lieu de maintenir » ; « Tap » s'oppose mieux à « Hold » |
| Aide, plaque | Step on the plate | **Step on the pad** | ailleurs on dit déjà « pad » ; « plate » est une assiette |
| Prise en main, carte 4 | Follow the blue footprints to the plate. | **Follow the blue footprints to the pad.** | même raison |
| Prise en main, carte 2 | Fill the pips. Each pip means… | **Fill the dots. Each dot means…** | un enfant ne connaît pas « pip » |
| Aide, améliorer | Prettier = more customers | **Upgrade = more skiers** | la beauté est retirée du jeu ; le français est à corriger aussi (« Plus beau = plus de clients ») |
| Prise en main, carte 1 | Prettier means busier / it gets prettier… | **Upgrade to earn more / Upgrade a building: it earns more and brings in more skiers.** | le français a déjà changé, pas l'anglais |
| Forfait tamponné | VALID | **STAMPED** | c'est ce que le joueur vient de faire ; à vérifier en place, le mot est plus long |
| Guichet de Léa | Léa runs the ticket booth. Upgrade your resort here! | garder | clair |
| Astuce T01 | A floor button lighting up? You have enough money to buy it. | **See a pad light up? You can afford it!** | « pad » partout, et plus court |
| Astuce T04 | A pretty ticket booth makes skiers generous. Decorate it! | à revoir avec le français | parle encore de beauté |
| Astuce T07 | they serve guests while you build | **they serve skiers while you build** | un seul mot pour les clients du début |
| Objectif | Get some help: hire your first employee | **Need a hand? Hire your first worker!** | plus simple pour un enfant |
| Avertissement | (long texte sur les feux d'artifice) | **Bright lights in this game. You can reduce them.** | le français a été raccourci (DEC-190), pas l'anglais |

**À garder tels quels** : « Marcel's resort… once so full of life. », « Years went by. The skiers never came back. », « Hold to repair », « The last bolt », « LIFT PASS », « 1 day », « You need {amount} more », les 4 sous-titres de l'héritage.

## 3. Textes du début sans anglais : propositions

| Où | Français | Anglais proposé |
|---|---|---|
| Comptoir | Tamponner | Stamp |
| Comptoir | Personne au comptoir | No one at the counter |
| Comptoir | 1 forfait / {n} forfaits | 1 pass / {n} passes |
| Skis | Prendre des skis | Grab skis |
| Skis | Donner les skis | Hand over the skis |
| Skis | Va chercher les skis | Go get the skis |
| Ardoise | Clients servis | Skiers served |
| PC | Ouvrir / Valider / Sortir | Open / Confirm / Exit |
| PC | Carte / Équipe | Map / Team |
| PC | Piste verte / Guichet / Location | Green slope / Ticket booth / Rentals |
| PC | Cadeau de Marcel | Marcel's gift |
| PC | En S / Droite douce / Autre forme | S-curve / Gentle straight / Other shape |
| PC | Acheter / Conseillé / Bientôt / Nouveau ! | Buy / Suggested / Soon / New! |
| PC | Embaucher / Améliorer / Au maximum | Hire / Upgrade / Maxed out |
| PC | Léa veut travailler ici ! | Léa wants to work here! |
| PC | Léa tamponne à ta place | Léa stamps for you |
| PC | Sers 20 clients / clients servis | Serve 20 skiers / skiers served |
| PC | Forfait plus cher : +10 € | Pricier pass: +€10 |
| PC | Chaque client paie plus | Every skier pays more |
| PC | Porte 4 paires de skis | Carry 4 pairs of skis |
| PC | Location plus chère | Pricier rentals |
| PC | Un râtelier plus près | A closer ski rack |
| Panneau | Bienvenue dans la station de {name} | Welcome to {name}'s resort |
| Objets | Inspecter / La clé de Steve. | Inspect / Steve's wrench. |
| Objets | Il est tout frais… | It's freshly made… |
| Objets | Ce soir. | Tonight. |
| Objets | Gravé au couteau. Vers le haut. | Carved with a knife. Pointing up. |
| Piste | La piste se réveille ! | The slope is waking up! |

**Léa** (l'humour compte plus que le mot à mot) :

| Français | Anglais proposé |
|---|---|
| J'ai déjà mon stylo. | I brought my own pen. |
| Je tamponne très droit, promis. | I stamp super straight. Promise. |
| Mon record : zéro forfait à l'envers. | My record: zero upside-down passes. |
| 3e café. Les flocons me parlent. | Third hot chocolate. The snowflakes are talking to me. |
| J'ai tamponné ma main. Deux fois. | I stamped my hand. Twice. |
| Un client m'a dit merci. Suspect. | A skier said thank you. Suspicious. |
| Je rêve en forfaits journée. | I dream in day passes. |
| Le tampon et moi, c'est du sérieux. | Me and this stamp? It's serious. |

« 3e café » devient « third hot chocolate » : même blague, plus proche de l'âge des joueurs.

## 4. Un mot pour chaque chose

| Français | Anglais à garder partout | À ne plus mélanger avec |
|---|---|---|
| station | resort | station (un « station » est une gare) |
| plaque, bouton au sol | pad | plate, floor button |
| client, skieur | skier | customer, guest (« guest » seulement au village et à l'hôtel) |
| guichet | ticket booth | counter (le comptoir lui-même) |
| forfait | pass, lift pass | ticket |
| piste | slope | run, trail |
| téléski | T-bar | lift (le mot général) |
| location | rentals | rental shop |
| Fête | Party | event |

Autres retards à reprendre avec les écrans concernés : les compteurs de skieurs de « Ma station » n'existent qu'en français.

## Réponses de Mathis (2026-12-18, 19 h 38)

- **La station est à qui : pas encore tranché.** Son idée : Marcel devient notre grand-père et on oublie Steve. Étude dans `docs/narrative/ETUDE_STEVE_MARCEL.md`. Ne rien traduire ni changer avant sa confirmation.
- **L'anglais : après la refonte de la vallée et des menus.**
- **La monnaie : « $ » en anglais**, « € » en français. Cela remplace la recommandation écrite plus bas. Affichage seulement : les montants ne changent pas.

Les questions ci-dessous sont gardées pour mémoire.

## 5. Questions pour Mathis

1. **La station est à qui ?** L'ouverture dit « la station de **Marcel** », mais la clé, le carnet, l'arbre et la suite disent « la station de **Steve** ». Un nouveau joueur peut s'y perdre, en français aussi. Recommandé : Marcel la garde, Steve l'a créée, et une seule phrase le dit tôt. À décider avant de traduire.
2. **Quand passer le jeu en anglais ?** Recommandé : après la refonte de la vallée et des menus, pour ne pas traduire des écrans qui vont changer. Le tout début pourrait passer avant, il est court : les tableaux ci-dessus suffisent.
3. **La monnaie** : « € » pour tout le monde (recommandé, c'est l'identité du jeu), ou « $ » en anglais ?

## 6. Le jour où on l'applique

1. Sortir les textes du début du code pour les ranger avec les autres, français et anglais côte à côte.
2. Choisir la langue selon celle du joueur, avec un choix dans les Paramètres.
3. Vérifier en jeu les boutons étroits (« Hand over the skis », « STAMPED ») et le texte sur téléphone.
4. Faire relire par une personne anglophone : je propose des phrases, je ne remplace pas cette relecture.
