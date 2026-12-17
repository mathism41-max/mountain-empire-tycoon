# Plan technique : poser une piste par forme prédéfinie (brouillon 17/12 — à relire par le Lead, rien n'est codé)

Décidé par Mathis (17/12) : au PC (onglet Carte, vue de dessus, on touche un terrain), un bouton en haut de l'emplacement qu'on tire vers le bas pour l'étirer ; choix entre des formes prédéfinies ; les sapins tombent à la pose ; ruban devant la piste, ciseaux dans la main, on coupe pour ouvrir ; pistes naturelles (bords fondus, plus de blocs) ; pas de placement libre.
Source de lecture : `src/server/Services/SlopeService.luau`, `src/shared/Utilities/SlopeRules.luau` (dépôt cloud du 15/12 : vérifier sur le PC).

## Réutiliser tel quel
- `SlopeRules.Check / Evaluate / Measure` : couloir autorisé, descente, longueur, pente, difficulté.
- `StationLedger.InsertThenPay`, remboursement, sauvegarde et reconstruction au chargement (`rebuild`), objectif, usure, damage, infos des skieurs (`GetDriveInfo`).
- `PlaceForPad` et `AutoRoute` existent déjà : point d'appui pour « forme + longueur ».

## Changer
1. **Contrat réseau** : remplacer `SlopePlace(points libres)` par `SlopePlace(padId, shapeId, lengthFraction)`. Le serveur reconstruit les points depuis une table de formes (Config), les passe à `Check`. Aucun point venant du client.
2. **Table de formes** (Config, nouvelle) : par emplacement, des points de contrôle dans le couloir ; A : « droite douce » et « en S » (coordonnées dans `MAQUETTE_PALIER_VERT.md`). La longueur étirée tronque la forme (de 40 % à 100 %), bornée par `MinLength / MaxLength`.
3. **Rendu** : remplacer `spawnModel` (ruban de Parts + fanions) par un modèle 3D préparé dans Blender par forme (ruban moulé sur le terrain, bords fondus, ~500 triangles), tronqué à la longueur choisie (découpe côté serveur ou plusieurs segments préfabriqués). Bords : tas de neige, rochers, sapins isolés pour se fondre dans la forêt.
4. **Sapins** : forêt en lots ; à la pose, animer seulement les sapins visibles (≈ 30), les autres disparaissent d'un coup ; côté client uniquement (visuel), l'état « piste posée » reste côté serveur.
5. **Interface** : onglet Carte du PC (vue de dessus, toucher un terrain) ; manette d'abord. Pas de placement libre.
6. **Ouverture (décision du 17/12, remplace ruban + ciseaux sur place)** : tout se passe sur le PC. Le joueur choisit la piste, l'étire, choisit la forme, puis valide. Le serveur valide et paie comme avant (état « posée et ouverte » en une seule étape : plus d'état intermédiaire « en attente de coupe », donc plus de bug possible entre les deux). Le client joue ensuite une **mini-cinématique automatique d'environ 4 s** : sapins qui tombent en cascade, ciseaux qui coupent le ruban d'eux-mêmes, premiers skieurs qui descendent, retour au PC. Un appui la passe. La caméra ne quitte pas la zone (travelling court, pas de vol).
   - Ne dépend que de l'état serveur déjà validé ; si la cinématique échoue ou est passée, la piste est quand même ouverte.
   - Cinématique = effet visuel du client, jouée une seule fois par pose ; ne pas la rejouer au chargement.
7. **Retrait** (décision de Mathis du 17/12) : le tracé libre côté client et la validation de points libres seront retirés **une fois que la nouvelle pose fonctionne** ; l'ancien code reste dans l'historique GitHub. Pas de migration : toutes les anciennes parties sont remises à zéro (les joueurs rejoueront un nouveau jeu ; d'éventuelles sauvegardes de test plus avancées seront décidées plus tard avec Mathis). **La remise à zéro ne se fait qu'avec un dernier feu vert de Mathis au moment voulu.**

## Risques à tester en Play
Skieurs qui suivent la courbe en S sans couper ; forme étirée qui sort du couloir ; reconstruction au chargement avec une forme enregistrée (stocker `shapeId + longueur`, pas des points ; aucune migration d'anciennes pistes) ;  perfs mobile (1 objet par piste).
