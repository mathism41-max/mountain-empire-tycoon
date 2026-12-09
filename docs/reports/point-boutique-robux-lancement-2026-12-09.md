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

## 7. Ajouts après le 4e avis du consultant (2026-12-09, 18:30 UTC)

**Réponse au consultant (prête à coller)**
- Le profil est sauvegardé dans un DataStore maison (pas ProfileStore), avec un **verrou de session déjà en place**. Le verrou `{ jobId, sessionId, lockedAt }` est :
  - posé au chargement dans le même `UpdateAsync` ;
  - rafraîchi à chaque sauvegarde ;
  - libéré au départ.
- Un nouveau serveur attend que l'ancien ait relâché le profil : il réessaie toutes les 5 s pendant 30 s, puis le joueur est déconnecté avec un message. Les deux serveurs se préviennent par MessagingService pour accélérer, et le verrou expire seul au bout de 10 min si l'ancien serveur est tombé.
- **Chaque sauvegarde vérifie dans son `UpdateAsync` que le verrou est toujours le sien.** Sinon, elle n'écrit rien et le joueur est déconnecté de l'ancien serveur. L'écrasement que vous décrivez est donc bloqué dans le code.
- **Limite connue :** le verrou entre deux vrais serveurs n'a jamais été vérifié, car Studio n'a pas de JobId. Votre test de reconnexion rapide sur un autre serveur se fera donc sur le jeu publié, pendant la bêta. Comptez une heure de travail, pas une journée.

**Ce qui change dans le plan**
1. **Test de reconnexion rapide**, sur le jeu publié avec 2 serveurs : acheter, rejoindre tout de suite un autre serveur, puis vérifier l'argent, l'objet et l'historique au bout de 2 min. Même test pour un pass et pour un numéro de diamant.
2. **3 pannes provoquées**, avec des interrupteurs serveur dans le menu admin. Ils ne fonctionnent que sur le place de test ou dans Studio, avec le store `_DEV` :
   - `FailAfterGrant` : erreur juste après l'`UpdateAsync` du crédit, avant la réponse à Roblox ;
   - `FailSave` : la sauvegarde échoue ;
   - `FailPolicy` : PolicyService échoue, et le joueur doit être traité comme restreint.

   **Mathis lance lui-même ces 3 scénarios au moins une fois.** On juge sur le profil observé, pas sur l'avis d'un agent.
3. **Pack « Pionnier », précisions pour l'économie.**
   - La recette de référence exclut le ×2, le VIP, les soirées, les potions et le boost de 30 min.
   - Les thermos n'accélèrent que les déplacements (code du 9 décembre : +10 % à pied et sur les skis) : aucun effet sur l'argent.
   - Le ×2 de 30 min du pack ne se cumule pas avec le pass ×2. L'économie propose une compensation pour les acheteurs du pass.
   - **Règle : les objets du pack « Pionnier » restent exclusifs pour toujours.** Ils ne reviennent jamais dans un coffre, un pass de saison ou un événement.
4. **Produits créés le 10/12.** Mathis coche les autorisations dans Studio, puis le Studio crée les produits hors vente le jour même, avec l'accord de Mathis pour chacun.
5. **Indicateurs à lire chaque jour après la bêta**, à envoyer au consultant après 48 h :

| Indicateur | Seuil d'alerte |
|---|---|
| Départs avant 60 s | au-dessus de 30 % |
| Joueurs qui passent la cinématique | au-dessus de 40 % |
| Nouveaux joueurs qui atteignent Léa | sous 60 % |
| Heure médiane de l'embauche de Léa | après 4 min |
| Joueurs signalés par earnRate | plus de 0 (vérifier un par un) |
| Écart entre achats lancés et achats crédités | plus de 0 |
| J1 de la bêta | sous 10 % |

## 8. Ajouts après le 5e avis du consultant (2026-12-09, 18:35 UTC)

**Réponse au consultant (prête à coller)**
1. **Sauvegarde automatique : toutes les 120 s.** Elle rafraîchit aussi le verrou, qui expire en 10 min : 5 rafraîchissements peuvent donc manquer avant l'expiration. Une action importante (achat, construction) déclenche en plus une sauvegarde groupée sous 10 s.
2. **Fermeture du serveur (BindToClose) : déjà en parallèle.** Un `task.spawn` par joueur, une attente bornée à 25 s, et les chargements en cours sont aussi attendus.
3. **ProcessReceipt** (pas encore codé) : il passera par `PlayerDataService.GetProfile`, qui renvoie `nil` tant que le profil n'est pas chargé et verrouillé par ce serveur, et aussi pendant le départ ou après une perte du verrou. Dans ces cas : `NotProcessedYet`.
4. **Reprise du verrou après 15 s sans réponse** : accepté, avec votre raisonnement. Nos sauvegardes vérifient déjà le verrou, donc un ancien serveur qui revient n'écrit rien.
5. **Test de charge au redémarrage** : ajouté pendant la bêta (au moins 2 serveurs occupés, mise à jour publiée, comptage des déconnexions, contrôle des achats et des diamants).
6. **Pass ×2 et pack** : accepté. Pour un joueur qui possède le pass, le ×2 de 30 min devient 30 min de recette de référence en €, affichées avant l'achat. Ce boost est compté sous le plafond des boosts temporaires.
7. **Test de performances, 6 stations pleines** : le 13/12 sur PS5 et le 14/12 sur téléphone, avec un outil de test qui remplit les 6 vallées de stations complètes. Résultats avant le gel du 15 ou 16.

**Ajouts au plan**
- **Lead, avant la bêta**, relu par le QA car cela touche à la sauvegarde : reprise du verrou après 15 s sans réponse de l'ancien serveur, au lieu de déconnecter le joueur. Ajouter un interrupteur de panne `FakeDeadServer` pour le tester.
- **Lead** : commande de test `FillValleys` (6 stations pleines), seulement dans Studio et sur le place de test.
- **Économie** : la compensation pour les acheteurs du pass ×2, déjà demandée.
- **Bêta** : test de charge au redémarrage, une fois au moins, avec Mathis qui publie la mise à jour.

## 9. Ajouts après le 6e avis du consultant (2026-12-09, 18:40 UTC)
Le consultant n'a plus d'objection sur la sauvegarde ni sur la boutique.
1. **Reprise du verrou** : le profil est lu dans le même `UpdateAsync` que celui qui prend le verrou. C'est déjà le cas au chargement normal, et la reprise utilisera le même chemin. Perte maximale : 120 s de progression, ou 10 s après une action importante.
2. **Pass ×2 acheté pendant le ×2 de 30 min du pack** : les minutes restantes sont converties en recette de référence, au prorata (12 min restantes donnent 12 min de recette). Transmis à l'économie.
3. **Achats rapides** : `MarkDirty` regroupe déjà les écritures (au plus une toutes les 10 s par joueur). Test à faire : 5 plaques en 10 s donnent une seule écriture, à compter dans le journal MET_Debug.
4. **Réglages de repli pour la performance**, prêts dès maintenant dans la liste de coupe et activables par interrupteur :
   - **rendu mobile allégé** : distance d'affichage plus courte, vallées voisines en décor simplifié ;
   - **moins de PNJ visibles** par station, seulement à l'affichage ; le revenu reste calculé côté serveur ;
   - **filtres d'image coupés** sur les petits appareils (le préréglage « Actuel » de DEC-104 existe déjà).
5. **Suite** : envoyer au consultant les résultats des performances (13 et 14/12), ceux des tests avec des inconnus (13 au 15/12) et les 7 indicateurs après 48 h de bêta. La décision de gel se prend ensuite.
