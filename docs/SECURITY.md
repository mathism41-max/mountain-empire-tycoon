> **EN PAUSE depuis le 2026-12-06 (DEC-008)** : document gardé tel quel, plus mis à jour. Les décisions D1 à D8 de `docs/Decisions.md` priment sur son contenu.

# Sécurité

Propriétaire : security-engineer · Dernière mise à jour : 2026-12-06 · Statut : **phase 1 auditée par relecture statique (code jamais exécuté)**

## Principe
Le serveur est toujours l'autorité pour les opérations sensibles.

## Périmètre d'audit
RemoteEvents/RemoteFunctions, achats (ProcessReceipt), permissions, sauvegardes, manipulation client, abus économiques, limites de requêtes, données des joueurs. Checklist : skill `roblox-security-review`.

## Secrets
Aucune clé API ni mot de passe dans le dépôt. Les clés Open Cloud éventuelles restent hors du projet.

## Phase 1 — Station Héritage (audit du 2026-12-06)
Rapport détaillé : `docs/reports/security-phase1.md` (8 constats : 0 critique, 0 haute, 3 moyennes, 5 basses).

### Garanties en place (vérifiées à la lecture, pas encore à l'exécution)
| Domaine | Garantie | Où |
|---|---|---|
| Réseau | Aucune Remote client → serveur. Toute future Remote passe par `Net` : catalogue unique, sens imposé, rate limit par joueur et par Remote, validation `Guard` sous `pcall`, pas d'`InvokeClient`. | `src/shared/Net.luau`, `Types/Network.luau` |
| Achats en jeu | Achat seulement par `ProximityPrompt.Triggered` côté serveur. Parcelle et élément capturés côté serveur. Contrôles dans l'ordre : rate limit 1/s, profil chargé, propriétaire, élément connu, distance, niveau suivant, fonds. Coût lu dans la Config serveur. Aucun yield entre l'évaluation et l'écriture. | `EconomyService.luau:90-150` |
| Solde | Modifié uniquement par `AdjustEuros` : entier fini, jamais négatif, refusé si le profil n'est pas chargé ou en cours de départ. | `PlayerDataService.luau:444-474` |
| Attributs | Le serveur ne lit aucun attribut qui pourrait venir du client. Le client ne fait que lire, et ne change `Enabled` des invites qu'en local. | `ClientContract.luau`, `PlotPromptController.luau` |
| Sauvegarde | Verrou de session dans `UpdateAsync` (chargement et pose du verrou dans une seule écriture). `sessionId` vérifié à chaque écriture. Verrou perdu : écriture abandonnée et Kick. Aucune écriture pour un profil non chargé. Schéma plus récent ou illisible : Kick sans écriture. | `PlayerDataService.luau:188-363` |
| Concurrence | File de sauvegarde par session (une écriture à la fois, demandes regroupées). Plus aucune mutation après l'instantané de départ. | `PlayerDataService.luau:367-418` |
| Hors ligne | Gain plafonné (7 200 s, 25 %). Crédit et nouveau `lastSavedAt` écrits ensemble, donc pas de double versement. | `EconomyService.luau:54-77` |
| Stores | En Studio, toujours `PlayerData_v1_DEV`. Hors Studio, production seulement si le `PlaceId` est dans la liste blanche (vide). Repli en mémoire seulement en Studio. | `PlayerDataService.luau:493-507`, `Config/Deployment.luau` |
| Budget | Environ 3 `UpdateAsync`/min pour 6 joueurs, retries 1/2/4 s, attente de budget ≤ 10 s. | `PlayerDataService.luau:134-173` |

### Risques acceptés
- **Verrou de 30 min** : après un crash serveur, ou une libération impossible, le joueur ne peut pas jouer pendant 30 min au plus (décision du Studio Director, `TechnicalArchitecture.md` §13).
- **Distance contournable** : la position du personnage est gérée par le client. Sans conséquence en phase 1 : on n'achète que sur sa parcelle et avec ses fonds.
- **Reste fractionnaire du revenu non sauvegardé** : moins de 1 € perdu par session.
- **Achat ignoré sans retour** s'il suit le précédent de moins d'une seconde (UX).
- **Kick au changement de serveur** si l'ancien serveur met plus de 30 s à libérer le verrou : c'est le comportement sûr.

### Corrections demandées avant la première publication
| Réf. | Gravité | Sujet | Agent |
|---|---|---|---|
| S1-01 | moyenne | Ne pas charger tant que la libération locale du même joueur n'est pas terminée (risque de retour en arrière) | lead-luau-developer |
| S1-02 | moyenne | Fermer par défaut les places inconnues (`TestPlaceIds`) et ajouter la vérification du store à la checklist de publication | lead-luau-developer, Studio Director |
| S1-03 | moyenne | Réécrire TC-P1-16 B, 17 B et 18 autour du déclenchement forcé des `ProximityPrompt` (aucune Remote d'achat) | qa-engineer |
| S1-04 | basse | BindToClose : attendre les chargements en cours, réduire les tentatives pendant l'arrêt | lead-luau-developer |
| S1-05 | basse | Identifiant serveur unique en Studio (`JobId` vide) | lead-luau-developer |
| S1-06 | basse | `pcall` autour de `writeSnapshot` | lead-luau-developer |
| S1-07 | basse | Plafond de solde et alerte sur crédit anormal | lead-luau-developer, economy-designer |
| S1-08 | basse | Ne jamais envoyer `math.huge` au client | lead-luau-developer, ui-ux-designer |

### Checklist sécurité, état en phase 1
- [x] Catalogue unique des Remotes, validation et rate limit imposés par `Net`
- [x] Aucun `InvokeClient`
- [x] Aucun prix ni montant venant du client
- [x] Verrou de session et vérification du `sessionId` à chaque écriture
- [x] Sauvegarde à `PlayerRemoving` et à `BindToClose` (voir S1-04)
- [x] Schéma versionné et migrations
- [x] Store `_DEV` en Studio (voir S1-02 pour la publication)
- [ ] Gains bornés avec détection d'anomalies (S1-07)
- [ ] `ProcessReceipt` idempotent : sans objet en phase 1. Au premier produit Robux : `PurchaseId` enregistré **et sauvegardé** avant `PurchaseGranted`, `NotProcessedYet` si le profil n'est pas chargé, en départ ou si la sauvegarde échoue
- [ ] Vérification à l'exécution : TC-P1-16 à 18 (après S1-03), verrou entre serveurs sur une place publiée (S1-05)
