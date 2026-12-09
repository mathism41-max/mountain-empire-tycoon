# Boutique Robux au lancement : contenu du pack, règle de secours, tests et feuille de route

Studio Director, 2026-12-09.

**Contexte** : DEC-107 B (toute la boutique au lancement) et E (les produits Robux peuvent donner des €), plus les conseils du consultant (3e échange). **Rien n'est codé** avant que Mathis valide le contenu du pack.

## 1. Réponse au consultant (prête à coller)

**Qui fait la relecture indépendante ?**
- C'est notre agent QA, distinct de l'agent qui écrit le code. Il repart de zéro, avec nos règles de sécurité Roblox et de relecture du code écrit par une IA.
- La relecture par un 2e agent est obligatoire pour tout ce qui touche à l'argent et à la sauvegarde. Le créateur l'a décidé le 8 décembre.
- Ce reste une relecture faite par une IA : nous la complétons par les achats réels de la bêta et par vos tests A à F.

**Calendrier**
- Les passes et PolicyService sont codés les 10 et 11 décembre, relus le 11, et les corrections sont faites avant la bêta du 12.
- Les reçus du pack sont codés le 12, relus le 13, et testés du 13 au 15.
- Si la relecture des passes n'est pas finie le 12, la bêta s'ouvre avec la boutique éteinte : son interrupteur le permet.

**Pack de bienvenue**
- Il ne contient aucun coffre : notre règle interdit de vendre un coffre en Robux, même dans un pack.
- Il n'y a donc pas d'objet aléatoire payant direct dans le pack.

## 2. Contenu du pack de bienvenue : proposition pour Mathis

**Règles fixes** : une seule fois par joueur, disponible 24 h en temps réel (minuteur côté serveur), pas de coffre (DEC-097 point 14).

| | Proposition A (recommandée) | Proposition B (sans argent) |
|---|---|---|
| Argent | **20 min de recette de référence** en €, calculées au moment de l'achat. Au début de partie, cela fait environ 200 à 400 € : on gagne de l'avance sans sauter plusieurs paliers. | aucun |
| Objet exclusif | 1 objet garanti, jamais en coffre : par exemple un habillage « Pionnier » pour le téléski ou la motoneige | le même |
| Potions | 3 thermos de vitesse | 3 thermos de vitesse + 3 affiches publicitaires |
| Prix proposé | 99 Robux (à valider par Mathis) | 99 Robux |

**Pourquoi A** : le joueur sent tout de suite l'achat (argent et objet), et ces 20 minutes de recette restent toujours de 20 minutes, au début comme plus tard. L'économie le vérifiera avec le simulateur avant le code.

## 3. Règle de secours au gel

**D'accord avec le consultant.** Le 15 ou le 16 décembre, si un seul test critique des reçus échoue, on lance avec les **passes seulement**, et le pack arrive à la 1re mise à jour. Les tests critiques sont :
- crédit en double ;
- crédit perdu ;
- minuteur de 24 h ;
- PolicyService.

Il en va de même pour un pass : si son test échoue, ce pass seul est éteint.

## 4. Feuille de route de la boutique jusqu'au gel

| Date | Travail | Qui |
|---|---|---|
| 10/12 | Contenu du pack fixé par Mathis, puis simulé (budget des multiplicateurs avec le ×2, la radio en progression et le pack ; earnRate) | Mathis, économie |
| 10–11/12 | Passes (VIP, Plus de place, ×2, véhicules) + PolicyService + écrans de boutique | Lead, ui-ux |
| 11/12 | Relecture par un 2e agent des passes et de PolicyService | QA |
| 12/12 | Bêta publique, boutique active si la relecture est verte | Mathis (publication) |
| 12–13/12 | Pack : produit de développeur, ProcessReceipt, historique des achats | Lead, relecture QA le 13 |
| 13–15/12 | Tests A à F, achats réels sur PC, téléphone et PS5 | QA, Mathis pour les achats réels |
| 15–16/12 | Décision : tout validé, ou passes seulement | Mathis |

**Création des produits dans Creator Hub** (passes, produit de développeur, prix) : c'est Mathis qui la fait, ou nous avec son accord pour chaque produit (règle de sécurité : création de produits Robux).

## 5. Tests obligatoires avant le gel

D'après le consultant, et vérifiés par nous dans la documentation Roblox.

**A. Reçus (pack et tout produit qui donne des €)**
- [ ] Un seul gestionnaire `ProcessReceipt`, dans un seul script serveur.
- [ ] `PurchaseGranted` seulement après la sauvegarde. `NotProcessedYet` si le joueur est absent ou si l'attribution échoue. Le tout dans un `pcall`.
- [ ] `PurchaseId` enregistré dans le profil, dans le même `UpdateAsync` que l'attribution : jamais de double crédit.
- [ ] Serveur coupé entre l'attribution et la réponse, puis retour : un seul crédit.
- [ ] Joueur qui quitte pendant l'achat, puis revient : un seul crédit.
- [ ] Panne de sauvegarde simulée : `NotProcessedYet`, puis crédit au retour.
- [ ] Jamais de crédit sur `PromptProductPurchaseFinished`.
- [ ] Historique des achats gardé dans le profil, pour répondre aux réclamations.
- [ ] Pack de 24 h : minuteur côté serveur (`os.time`) qui survit à une reconnexion et à un changement de serveur. Le pack ne s'achète jamais deux fois.

**B. Passes**
- [ ] Possession vérifiée à l'arrivée. L'effet s'applique sans reconnexion juste après l'achat.
- [ ] Le ×2 n'est compté qu'une fois, même si le contrôle est fait deux fois.
- [ ] Un pass acheté sur téléphone fonctionne sur PS5.

**C. PolicyService**
- [ ] Appel côté serveur, dans un `pcall`. En cas d'échec, le joueur est traité comme restreint.
- [ ] Joueur restreint : **tout achat de coffre en € est bloqué**, avec un message « indisponible dans ta région ». Le cadeau du jour, les quêtes et les récompenses marchent toujours.
- [ ] Les chances affichées correspondent aux tirages : simulation de 100 000 ouvertures côté serveur.
- [ ] Déclaration des objets aléatoires payants dans le questionnaire de classification.

**D. Économie et anti-triche**
- [ ] La garde earnRate connaît le ×2, le VIP et le pack : un acheteur n'est jamais pris pour un tricheur.
- [ ] Le simulateur vérifie le budget des multiplicateurs (×2, radio en progression, pack).

**E. Plateformes et affichage**
- [ ] Un achat réel du produit le moins cher sur PC, sur téléphone et sur PS5 (Robux achetés avec le porte-monnaie du PlayStation Store).
- [ ] Boutique entièrement parcourable à la croix directionnelle. Retour ferme la boutique. La fenêtre d'achat marche à la manette et au doigt.
- [ ] Prix lus avec `GetProductInfo`, jamais écrits en dur.

**F. Suivi de la boutique**
- [ ] Entonnoir répété avec un identifiant de visite : ouverture, produit vu, achat lancé, achat crédité.

## 6. Échéance liée au ×2
Avec le ×2, un acheteur atteint la fin du contenu en environ 14 h 38. **Le prestige de la 1re mise à jour est une échéance** : il doit sortir dans les 2 semaines qui suivent le lancement. Sa conception commence dès la fin du gel.
