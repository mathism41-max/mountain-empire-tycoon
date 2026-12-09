# Audit externe du 9 décembre 2026 : réponse au consultant et tri des recommandations

Studio Director, 2026-12-09.

**Sources** : le résumé de l'audit transmis par le coordinateur (le texte complet n'a pas pu être joint), et l'état réel du dépôt sur la branche `prototype-d3` et la branche du Lead.

**Rien n'est codé.** Les décisions de la partie 2 attendent Mathis.

---

## Partie 1 : réponse au consultant (prête à coller)

Merci pour cet audit, il est utile. Voici nos réponses factuelles, puis trois corrections.

**Corrections d'abord**
- **Cinématique.** L'ouverture dure environ 21 s. Mathis l'a validée, et elle se passe d'une touche sur toutes les plateformes. Celle de réparation dure de 10 à 15 s et se passe aussi.
- **Guidage.** Il existe déjà : des pas dans la neige mènent à l'objectif, une carte guide l'annonce, et un bouton « Y aller » lance un trajet rapide. Le test PS5 de ce soir dira s'il suffit. Si ce n'est pas le cas, nous ajouterons un faisceau lumineux sur la cible.
- **Revenu passif.** Il existe aussi. Au début, le joueur encaisse lui-même au guichet. Vers 5 min, il embauche Léa, et d'autres employés suivent : ensuite la station encaisse seule tant que le joueur est connecté. Hors ligne, il touche 15 à 25 % de son revenu de référence pendant 2 h, plus 15 min par chalet ouvert.
- **PNJ.** Les cubes ont été remplacés par des visiteurs modélisés. Léa est modélisée au guichet.

**Vos 12 questions**
1. **D'où vient l'argent.** Uniquement des clients : forfaits au guichet, location, café, école de ski, bar, nuits d'hôtel et village. Les primes, plafonnées à 35 % des gains, complètent.
2. **Robux et argent du jeu.** Aujourd'hui, aucun produit Robux n'est en vente. La boutique Robux arrive dans un lot ultérieur, avec :
   - un pass VIP ;
   - le pass « Plus de place » ;
   - des véhicules exclusifs ;
   - un pack de bienvenue de 24 h, dont le contenu n'est pas encore fixé.

   Un pass « ×2 argent » est autorisé par le créateur, mais pas encore décidé. Les coffres ne sont jamais vendus en Robux. Vous avez raison sur la zone grise : si un produit Robux donne ou multiplie l'argent du jeu, nous ajouterons le contrôle PolicyService (`ArePaidRandomItemsRestricted`) avant l'achat de coffres.
3. **Tests.** Le créateur a fait 4 tests complets sur PS5 entre le 7 et le 9 décembre, et quelques amis ont rempli un formulaire de retours. Le 1er test a montré 5 minutes sans savoir quoi faire, d'où la refonte des 10 premières minutes. Nous n'avons pas encore fait de test chronométré avec un joueur qui ne connaît pas le jeu : c'est un vrai manque.
4. **Courbe des prix.**
   - Le joueur démarre avec 180 €. Son 1er achat a lieu à 0:10 et Léa arrive vers 5:10.
   - La courbe « argent qui accélère » est faite de paliers de renommée, avec des prix exprimés en minutes de revenu.
   - Prix de base des coffres : pin 500 €, alpin 1 500 €, sommet 4 500 €, aurore 12 000 €.
   - Nous pouvons vous envoyer la liste des 20 premiers achats si vous la voulez.
5. **Multiplicateurs.** Ils se multiplient entre eux : palier, radio (+10 %), soirées (+10 ou +20 %), affiche, compétences, et le ×2 s'il est retenu. La chance des variantes rares est plafonnée à ×2,25.
   - Les simulations donnent, au pire et en cumulant tout, ×15,8 sur une minute.
   - La marge avant la limite des nombres (2^53) correspond à 59 h de contenu.
   - Un garde-fou côté serveur (earnRate) compare chaque gain au revenu théorique.
   - La fin du contenu arrive vers 29 h pour un joueur moyen, et vers 13 h avec le ×2 et la radio.
6. **Limited.** Ils ne sont pas encore codés. Les numéros de série des diamants existent déjà :
   - un compteur global par objet, dans un DataStore, mis à jour avec `UpdateAsync` ;
   - la réservation du joueur est gardée dans la clé, donc jamais de double ni de perte ;
   - si le compteur est injoignable, le numéro reste « en attente » et le serveur réessaie.

   Le stock des Limited réutilisera ce mécanisme. Il n'y a aucun échange entre joueurs, donc pas de duplication par échange.
7. **Fait et restant.** 1 338 tests unitaires passent. La V1 jouable tourne sur un place de test. Un grand nombre de systèmes (coffres, modèles de station, télésiège animé, dameuse, filtres d'image) sont codés derrière des interrupteurs, éteints jusqu'à leur validation en jeu. Il reste à intégrer et tester les lots des coffres v7, des soirées et de la boutique. Le lancement est visé vers le 26 décembre, entre le 22 et le 30.
8. **Vérification du compte et questionnaire.** Le créateur s'en occupe lui-même.
9. **Les stations des autres.** Un serveur réunit de 4 à 6 joueurs : 6 vallées autour d'un massif commun, explorable et skiable. Chaque joueur voit les stations voisines. Les visites guidées et la coopération sont prévues après le lancement.
10. **Pourquoi la PS5 d'abord.** C'est la machine de test du créateur. Le jeu vise PC, mobile et console dès le départ : Input Action System, bouton de sprint sur mobile. Votre chiffre (environ 2 % des sessions sur console) est noté : un test sur mobile d'entrée de gamme est ajouté avant le lancement.
11. **Les 2 premières mises à jour.** Elles sont prêtes en idées validées, et une partie est déjà modélisée ou codée :
    - la grande montagne ;
    - des Limited d'événement (Nouvel An, Saint-Valentin, carnaval) ;
    - le pass de saison ;
    - la téléportation ;
    - des monuments ;
    - des objets secrets supplémentaires ;
    - des compagnons.
12. **Rétention et analyse.** Aucun objectif n'est encore écrit et aucun événement d'analyse n'est codé : c'est un manque. Nous adoptons vos cibles (J1 ≥ 13 %, J7 ≥ 3 %) et nous allons mesurer l'entonnoir des 10 premières minutes avant le lancement.

---

## Partie 2 : tri des recommandations (avis du Studio)

### Déjà fait ou prévu
| Recommandation | État |
|---|---|
| Guidage pendant le début | Fait : pas dans la neige, carte guide, « Y aller ». Un faisceau est à ajouter seulement si le test de ce soir montre des joueurs perdus. |
| Cinématique de moins de 10 s | **À rejeter.** 21 s validées par Mathis et passables. |
| Pannes sans coût lourd | Prévu : la remontée ralentit de 50 % au lieu de s'arrêter, pas de panne pendant les 15 premières minutes, cinématique passable. |
| Revenu passif | Fait : employés, puis la station encaisse seule (voir partie 1). Relever les coûts de 15 à 25 % est **inutile** : l'économie est simulée sur cette base. |
| Pas de PNJ en cubes | Fait : visiteurs modélisés. |
| Chances affichées avant l'ouverture | Fait (ECONOMIE_BOUTIQUE_V2 §17.6). |
| Attribution atomique des numéros | Fait pour les diamants (SerialService). Les Limited le réutiliseront. |

### Bonnes idées à proposer à Mathis
1. **Test chronométré avec un inconnu** avant le lancement : un ami qui n'a jamais vu le jeu, en notant le moment où il bloque.
2. **Événements d'analyse avant le lancement** : entonnoir des 10 premières minutes, sources d'argent, coffres (skill `rbx-instrument-analytics`), avec les cibles J1 ≥ 13 % et J7 ≥ 3 %.
3. **Léa avant 3 min** (aujourd'hui vers 5:10) et **au moins 5 achats dans les 3 premières minutes** : l'économie peut le simuler, à juger après le test de ce soir.
4. **Cinématique de réparation vue une seule fois en entier**, puis une version courte.
5. **Arbre de compétences** : n'afficher que 40 à 60 nœuds visibles à la fois (par branche), plus simple à la manette.
6. **Prestige** dans la 1re ou la 2e mise à jour, avant le 7e jour des premiers joueurs.
7. **Bonus entre amis**, car l'algorithme compte les jours joués avec des amis : petit bonus quand un ami est sur le serveur, et visites de stations.
8. **Traduction automatique de Roblox** : peu coûteuse, puisque nos textes sont déjà regroupés dans `Strings`.
9. **Tracé des pistes au stick** : aimant ou tracés prédéfinis, si le tracé point par point reste pénible au test.
10. **Indicateur « prochain soir violet »** : le tirage est déterministe, on peut donc l'afficher à l'avance. L'annonce reste une minute avant, comme validé par Mathis.

### À rejeter ou à garder pour plus tard
- **Revoir la priorité PS5** : rejeté, c'est le choix du créateur (D6). On ajoute seulement le test mobile.
- **Abonnement VIP** : à voir dans la boutique Robux (U6), pas avant.
- **Histoire comme tutoriel** : c'est déjà le guide d'Émile qui sert de tutoriel. Pas de changement.
- **Objets secrets pensés pour TikTok** : plus tard, avec l'agent « vitrine ».

### Décisions de Mathis (recommandation du Studio)
1. **Conformité des coffres.** Si un produit Robux donne ou multiplie les €, les coffres achetés en € deviennent des « objets aléatoires payants » selon Roblox.
   - **Recommandation** : garder le ×2 et le pack, et ajouter le contrôle PolicyService.
   - Dans les pays concernés, les coffres ne s'obtiennent alors que gratuitement : cadeau du jour, quêtes, récompenses.
   - Il faut aussi le déclarer dans le questionnaire de maturité.
   - La radio et les potions restent dans les coffres.
2. **Plafond des multiplicateurs** : oui. Un budget écrit, vérifié par le simulateur.
   - Au-delà du ×2 et de la radio, tout facteur permanent reste sous ×1,54.
   - Les boosts temporaires sont plafonnés.
   - La chance des variantes reste plafonnée à ×2,25.
3. **Moins de 16 ans et bêta.** Mathis fait les démarches lui-même. Les seuils officiels sont à lire sur la page d'éligibilité de publication de Roblox : les articles ne s'accordent pas sur le nombre de joueurs très actifs (100, 250 ou 500 selon les sources).
   - **Recommandation** : vérifier maintenant et lancer une bêta entre amis dès que la V2 est stable.
4. **Mobile et performances** : oui. Test sur un téléphone d'entrée de gamme avec 6 stations sur le serveur, plus un contrôle des boutons tactiles, avant le lancement.
5. **Revenu passif** : rien à décider, il existe déjà. Pas de hausse des coûts.
6. **Périmètre du lancement.**
   - **Recommandation** : vers le 20 décembre, faire une liste de coupe. On lance ce qui est poli ; le reste, déjà derrière des interrupteurs, arrive en mises à jour.
   - On ne coupe rien maintenant.
7. **Limited : stock fixe ou vagues.**
   - **Recommandation, une formule mixte** : un stock par vague (par exemple 500 exemplaires par saison), avec une numérotation qui continue d'une vague à l'autre.
   - Les coffres s'achètent avec des € gagnés en jouant, donc les comptes multiples doivent jouer longtemps.
   - Il n'y a pas d'échange entre joueurs.
8. **Revenus hors ligne.**
   - **Recommandation** : 2 h au lancement, puis jusqu'à 8 h grâce aux améliorations et aux chalets, à simuler par l'économie.
