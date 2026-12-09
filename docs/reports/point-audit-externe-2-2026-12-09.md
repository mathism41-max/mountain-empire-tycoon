# Audit externe, 2e échange (9 décembre 2026)

Studio Director, 2026-12-09.

**Source** : la réponse du consultant, que Mathis a transmise. Rien n'est codé.

---

## Partie 1 : réponse au consultant (prête à coller)

Merci, nous retenons vos trois points maintenus, et nous en faisons des décisions pour le créateur. Voici nos réponses à vos 5 questions.

1. **Léa ce soir.** Le test aura lieu ce soir. Seul le créateur joue, sur PS5. Notre simulation la place vers 5:10. Nous noterons l'heure réelle de son embauche et nous vous la donnerons. Un seul joueur qui connaît le jeu, ce n'est pas une mesure : les tests avec des inconnus restent à faire.
2. **Multiplicateurs sans la radio, et fin du contenu.**
   - **Pire cas sans la radio** : environ ×14,4 (×15,8 / 1,10). Votre estimation est juste ; elle sera confirmée par le simulateur.
   - **Fin du contenu d'un acheteur du ×2** :
     - ×2 seul : 14 h 38 de jeu ;
     - ×2 et radio : 13 h 22 ;
     - ×2, radio et 2e dameuse : 12 h 39.
   - **Joueur moyen sans achat** : environ 29 h.
3. **Retirer la boutique Robux du lancement.** Oui, sans rien casser : aucun produit Robux n'est codé aujourd'hui, et le code ne contient ni MarketplaceService ni ProcessReceipt. La boutique était prévue au dernier lot (U6). La sortir du lancement revient simplement à ne pas la commencer.
4. **Le prestige pour la 1re mise à jour.** Il n'est pas encore conçu. C'est faisable si nous le spécifions maintenant : simulation par l'économie, puis code et sauvegarde, avec une relecture par un 2e agent car cela touche à l'argent et à la sauvegarde. Il doit être prêt avant qu'un acheteur du ×2 atteigne environ 13 h de jeu. À 1 h par jour, cela laisse environ 2 semaines après le lancement.
5. **Les 60 et 30 images par seconde.** Ce n'est pas encore mesuré avec 6 stations pleines, ni sur PS5, ni sur téléphone. Nous avons des budgets écrits et des mesures partielles (éclairage, arbre), mais rien qui réponde à votre question. Ce test sera fait avant le gel.

---

## Partie 2 : décisions pour Mathis (recommandation du Studio)

| # | Décision | Recommandation | Pourquoi |
|---|---|---|---|
| A | Faire la liste de coupe maintenant, avec un gel au 15 décembre : tout ce qui n'est pas validé en jeu attend la 1re mise à jour. | **Oui.** Liste de coupe d'ici le 11 décembre, gel le 15 ou le 16. | Le consultant a raison : des tests unitaires ne prouvent pas que le jeu est amusant. Les interrupteurs permettent de couper sans rien perdre. |
| B | Boutique Robux au lancement ? | **Non**, elle arrive à la 1re mise à jour. | Rien n'est codé. Un achat qui bugue au lancement serait le pire scénario. |
| C | Radio à +10 % dans les coffres ? | **La sortir des coffres et la donner à tous par la progression**, par exemple à un palier, en gardant ses +10 %. Un autre objet Épique la remplace dans les coffres. | L'économie est déjà simulée avec la radio. On enlève seulement « l'avantage laissé au hasard ». |
| D | ×2 argent permanent ? | **Le garder**, avec le prestige prévu dans la 1re mise à jour. Autre choix : un boost temporaire. | C'est l'offre la plus vendue sur Roblox. 13 h de jeu représentent environ 2 semaines pour la plupart des joueurs. |
| E | Les produits Robux donnent-ils des € ? | **Au choix de Mathis.** Si oui (×2, pack avec des €) : contrôle PolicyService et coffres gratuits dans les pays concernés. Si non : aucune zone grise, le pack contient des objets, et le ×2 porte sur la renommée ou la vitesse. | C'est un arbitrage entre les revenus et la simplicité. |
| F | Bêta publique dès que la V1 est stable (vers le 12 décembre) | **Oui.** C'est la seule façon d'avoir le suivi des joueurs (Roblox n'envoie les événements que d'un jeu publié) et des parties qui comptent pour l'éligibilité. | Seuil officiel cité par le consultant : 100 parties uniques de joueurs très actifs en 60 jours, à vérifier par Mathis sur la page Kids & Select. Mathis fait les démarches lui-même. |
| G | Suivi des joueurs (entonnoir Roblox) | **Oui, en priorité**, avant la bêta. Étapes suivies : arrivée → cinématique finie ou passée → 1er achat → 5e achat → Léa → 1re remontée → fin de session, plus les départs avant 60 s. | Événements envoyés seulement par le serveur. Aucune donnée personnelle. |
| H | Faisceau de guidage actif d'office, avec une option pour le couper | **Oui**, dans le travail sur le tuto que Mathis veut faire juste après. | Coût faible. Les pas dans la neige sont peu visibles sur un petit écran. |
| I | Tests chronométrés avec des inconnus | **Oui** : 3 tests du 13 au 15 décembre, dont 2 sur téléphone. | Un test par le créateur sur PS5 ne représente pas les autres joueurs. |
| J | Revenus hors ligne de 2 h à 8 h, plafonnés à une fraction de palier | **Oui**, à simuler par l'économie. | Personne ne doit sauter un palier en dormant. |
| K | Cinématique de 21 s | Aucun changement. **On mesure** la part des joueurs qui la passent : au-delà de 40 %, on la raccourcit. | C'est la décision de Mathis, qu'on vérifie avec des chiffres. |

**Calendrier proposé**, à valider par Mathis :
- **Avant le 12/12** : liste de coupe, suivi des joueurs, faisceau.
- **Vers le 12/12** : bêta publique.
- **Du 13 au 15/12** : tests avec des inconnus, puis réglage de Léa et des 3 premières minutes.
- **15 ou 16/12** : gel.
- **Du 22 au 26/12** : lancement.
