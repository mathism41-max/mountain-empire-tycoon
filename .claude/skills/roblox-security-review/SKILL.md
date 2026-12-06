---
name: roblox-security-review
description: "Checklist d'audit sécurité Roblox : Remotes, achats ProcessReceipt, DataStore, permissions, rate limiting, abus économiques. À utiliser pour écrire ou relire tout code réseau, d'achat ou de sauvegarde."
---
# Revue de sécurité Roblox

Principe : **le serveur est l'autorité**. Tout ce qui vient du client est hostile.

## 1. Chaque RemoteEvent / RemoteFunction
- [ ] Déclaré dans un catalogue unique (`src/shared/Types/Network*`) avec nom, sens, schéma des arguments.
- [ ] Vérification de **type** de chaque argument (`typeof(x) == "number"`, pas de NaN : `x == x`, bornes, longueur de chaîne).
- [ ] Vérification de **propriété** : le joueur possède la parcelle / l'objet visé, ou a la permission (matrice du Multiplayer Engineer).
- [ ] Vérification de **faisabilité** : distance, fonds suffisants, cooldown, état du jeu.
- [ ] **Rate limit** par joueur et par Remote (jeton/seau), rejet silencieux + compteur.
- [ ] Jamais de RemoteFunction serveur → client (`InvokeClient`) : un client peut ne jamais répondre.
- [ ] Aucun montant, prix ou résultat calculé par le client n'est accepté.

## 2. Achats (MarketplaceService)
- [ ] `ProcessReceipt` défini une seule fois, côté serveur.
- [ ] Idempotence : `PurchaseId` enregistré dans les données du joueur avant de renvoyer `PurchaseGranted`.
- [ ] Retourner `NotProcessedYet` si les données ne sont pas chargées ou si la sauvegarde échoue.
- [ ] Les gamepass sont vérifiés côté serveur (`UserOwnsGamePassAsync` avec cache et pcall).

## 3. Sauvegardes (DataStore)
- [ ] Session locking (ou `UpdateAsync` avec verrou de session) pour éviter la duplication entre serveurs.
- [ ] Retries avec backoff, respect des budgets (`GetRequestBudgetForRequestType`).
- [ ] Sauvegarde à `PlayerRemoving` **et** `game:BindToClose`.
- [ ] Schéma versionné + migrations.
- [ ] DataStore de test distinct en Studio (nom suffixé `_DEV`). Jamais d'écriture dans le DataStore de production depuis un test.

## 4. Économie
- [ ] Gains bornés par unité de temps côté serveur (détection d'anomalies).
- [ ] Aucune boucle vendre/racheter rentable (vérifier avec l'Economy Designer).

## 5. Format de constat
`[GRAVITÉ: critique|haute|moyenne|basse] fichier:ligne — problème — scénario d'exploitation — correctif proposé`
