# Relecture QA (2e agent) : suivi du siège SEC-A et redistribution des ❄ SEC-06

QA Engineer, 2026-12-11. Branche `prototype-d3`. Commits relus :
- `d4844a4` (fusion `acf8291`) : SEC-A, SAV-B, SEC-C, SEC-E, procédure de restauration ;
- `265d60b` (fusion `1a9a445`) : SEC-06, DEC-136 point 3.

Skills appliquées : `relecture-code-ia`, `roblox-security-review`, `roblox-data`.

**Preuves.**
- Fichiers modifiés lus en entier : `ChairFollowRules`, `ChairRideService`, `ChairRideController`, les deux specs, et les diffs de `ProgressService`, `RefonteSave`, `SkillTreeRules`, `SkillTreeView`, `Strings`, `MovementService`, `GroomerService` et `PlayerDataService`.
- Simulation Python du gel réseau (voir SEC-A1), exécutée localement.
- **RunAll en Play : 178 specs, 2 120 réussies, 0 échec.** Ce résultat vient du Studio Director : la QA ne l'a pas relancé (pas d'outil Studio dans cette session).
- Aucun Play joué par la QA.

**Bilan : 0 S1, 0 S2, 4 S3.** Aucun correctif appliqué : aucun défaut n'est à la fois clair et sans risque à corriger dans un système sensible.

## 1. Réponses aux questions

| Question | Verdict | Preuve (lecture du code) |
|---|---|---|
| Un joueur honnête peut-il décrocher à tort à cause de la **latence** ? | Non, jusqu'à 2 s de retard régulier | Le serveur compare la position aux cibles des 2 s précédentes (`FollowLagSeconds`), et il faut 2 ratés de suite. Spec : « latence de 1,9 s à 30 studs/s ». En revanche, un **gel** du réseau de 3,5 à 7 s décroche le joueur (SEC-A1). |
| ... à l'**attente** avant le passage du siège ? | Non | Avant `boardAt`, la cible reste immobile à la place en gare (`RideDistance` bornée). Le client abandonne s'il s'éloigne de plus de 8 studs (`BoardRadius` × 2), alors que l'écart toléré est de 12 studs. Écart vertical entre un joueur debout et la cible assise : environ 1,7 stud. |
| ... au **siège qui tourne en gare** ? | Non | L'embarquement se fait 0,5 stud **après** la poulie aval (`BoardAlong`), et le débarquement à 1 stud dans la poulie amont, où la cible est bornée. Le siège ne tourne donc jamais pendant que le joueur est suivi. |
| ... à l'**arrivée** ? | Non | Le contrôle s'arrête à `arriveAt` (`Skip`). Le point de descente est à environ 4 studs de la cible, ce qui reste sous les 12 studs tolérés même si l'horloge du client est un peu en avance. |
| ... si le client et le serveur n'ont pas la même boucle ? | Non | Ils construisent la même boucle à partir des mêmes attributs (`ChairPath`, `ChairOffset`, `ChairSpeed`). `publishChair` ne pose ces attributs qu'à la création du modèle. Si le modèle est remplacé, le retrait du tag appelle `clear`. |
| L'exemption est-elle **toujours levée** ? | Oui, et elle a toujours une fin | Elle est levée par : le `task.delay` posé à `arriveAt + RideGrace` (toujours armé), `Leave`, `CharacterRemoving`, `PlayerRemoving` (la table est oubliée), le retrait du tag, et `offSeat`. Dans `offSeat`, `clear` passe **avant** le `PivotTo` : une erreur après ne laisse pas l'exemption. Pour un joueur mort, le contrôle est sauté, mais l'exemption reste bornée par le `task.delay`. |
| SEC-C, SAV-B, SEC-E | Conformes | SEC-C : l'exemption est levée juste après `sessions[player] = nil`, et le délai de grâce de 2 s couvre `releaseCharacter`. SAV-B : la copie est lancée avant le test d'annulation (`task.spawn`, au mieux pendant un arrêt). SEC-E : en Studio, le joueur est ramené, avec un `warn` et le compteur `speedKickStudio`, sans expulsion. |
| Clé `ra` **sans changer de version du schéma** | **Acceptable** | Ancien décodeur : `decodeProgress` ne lit que ses propres clés et ignore `ra`, sans correction. Nouveau décodeur : un profil d'avant donne `nil`, lu comme « jamais », sans correction (spec « profil d'avant »). Changer de version aurait fait refuser les nouveaux profils par les anciens serveurs, et écrit une copie `premigration_` pour chaque joueur (coût en `UpdateAsync`), pour protéger une simple date. Seul risque : un serveur ancien perd `ra`, et le joueur regagne une redistribution gratuite. Il n'y a ni argent ni XP en jeu. Pour fermer cette fenêtre : publier avec « Migrate to Latest Update » (action du créateur). |
| **Budget** de sauvegarde | OK | `,"ra":1800000000` pèse 16 octets, et la clé n'est écrite que si elle est posée. Le pire cas de `SaveV8.spec` inclut `ra` et vérifie `fullBytes < 24 576` (assertion, pas seulement un affichage). RunAll est vert. Marge exacte : relever la ligne `[SaveV8] Pire cas AVEC la refonte` dans la sortie de ce RunAll. |
| Redistribution **jamais consommée sans effet** | OK | `CanRespec` refuse `Empty` **avant** de regarder l'attente. Toute compétence coûte au moins 1 ❄ (Stage 1, Signature 2) : un arbre non vide rend toujours au moins 1 ❄. La date et les compétences vidées partent dans le **même** remplacement de `progress` : si la sauvegarde échoue, les deux sont annulés ensemble. Une réattribution forcée (profil corrompu, `ProgressService:464`) ne pose pas la date. Une 2e pression est refusée (`Cooldown`). |
| Contourner l'attente en **rejoignant** | Impossible | La date est sauvegardée dans le profil (verrou de session : pas de 2e serveur en même temps), et comptée avec `os.time()` du serveur. Le client n'envoie aucune heure : la Remote `SkillRespec()` n'a pas d'argument. Le seul trou est un serveur d'une version antérieure (voir plus haut). |

## 2. Défauts

### S1
Aucun.

### S2
Aucun.

### S3

**SEC-A1 · Un gel du réseau de quelques secondes fait perdre la montée à un joueur honnête** (lead-luau-developer, `Config/ChairLift.Follow*`)
- Simulation Python (ligne droite, contrôle à chaque seconde, 20 décalages testés) :

  | Vitesse du télésiège | Décrochage possible dès | Décrochage certain à |
  |---|---|---|
  | 4 studs/s | 6,1 s de gel | 7,1 s |
  | 12,5 studs/s (5 m/s, vitesse courante) | 4,1 s | 5,0 s |
  | 30 studs/s | 3,5 s | 4,5 s |

- C'est le même ordre de grandeur que SEC-D (4,5 s à skis).
- Effet secondaire probable, non prouvé : `offSeat` fait `clear` (l'attribut) puis `PivotTo` (le CFrame). Roblox ne garantit pas l'ordre dans lequel ces deux changements arrivent au client. Si le CFrame arrive avant la fin de l'`AlignPosition` rigide, le client se replace sur le siège puis est lâché en l'air, au lieu d'être ramené à l'embarquement.
- Proposition : accepter, et le vérifier en Play (tests 6 et 7). Option : refaire le `PivotTo` 0,5 s plus tard si le joueur n'a pas réembarqué.

**SEC-A2 · Un décrochage ne compte pas pour l'expulsion, et le joueur peut réembarquer tout de suite** (lead-luau-developer, `ChairRideService.offSeat` et `Board`)
- Un tricheur peut boucler :
  - `ChairRide(true)` ;
  - environ 2 à 3 s de déplacement libre (1er contrôle à `from + 1`, décrochage au 2e) ;
  - retour à `standAt` ;
  - recommencer (seau de la Remote : 1 tous les 2 s).
- Il n'y a jamais d'expulsion, seulement un `warn` par minute.
- Aucun gain trouvé : les seules actions qui vérifient la distance sont des achats de plaques, qui coûtent de l'argent.
- Proposition :
  - refuser `Board` pendant 10 s après un `offSeat` (refus `"Cooldown"`) ;
  - et/ou compter le décrochage dans l'historique des retours forcés de `MovementService` (nouvelle API), pour que la boucle mène à l'expulsion.

**RESP-1 · Une date `ra` dans le futur fait attendre plus de 20 h** (lead-luau-developer, `ProgressService` au chargement ; commentaires de `SkillTreeRules:193-196`, `Types/Refonte:470-471`, `TechnicalArchitecture`)
- `RespecWait` ramène la date à « maintenant » à chaque appel, sans rien sauvegarder. Avec `respecAt = now + 10 jours` (horloge d'un serveur en avance, ou profil abîmé), le bouton affiche « dans 20 h » pendant 10 jours. Le joueur attend en tout 10 jours et 20 h.
- La promesse écrite (« jamais plus de 20 h ») est donc fausse dans la durée. Probabilité très faible : les horloges des serveurs Roblox sont synchronisées.
- Correctif proposé : au chargement de la progression dans `ProgressService`, `if p.respecAt and p.respecAt > os.time() then p = replace(data, p, { respecAt = os.time() }) end`.
- Spec à ajouter : « date dans le futur : 20 h au plus dans la durée » (à `now`, puis à `now + 1 h` → 19 h).

**PROC-D · Une 2e restauration écrase `prerestore_`** (lead-luau-developer, procédure §4 c)
- `SetAsync("prerestore_<UserId>")` remplace la copie précédente. Deux restaurations de suite perdent l'état d'avant la 1re. Seule la copie JSON imprimée reste.
- Correctif proposé : dans la procédure, lire `prerestore_` d'abord et s'arrêter si elle existe (ou la vider à la main après accord).

Remarques sans gravité :
- **SEC-A3** : si le client ne retrouve pas la ligne (`FindLine` nil, streaming), le joueur reste debout et le serveur le décroche (`warn`, retour sur place). C'est sans dommage pour le joueur.
- Textes `Strings.SkillRespec`, écrits par le Lead (bouton « Rendre mes ❄ · dans 19 h 05 », 27 caractères en `TextScaled`) : à relire par **ui-ux**.

## 3. Tests Play à faire (place de test, store `_DEV`)

Télésiège. Lecture : `MET_Debug "ChairRide"` → `anomalies.chairOffSeat`, `followGap`, `followMisses`.

1. **Montée normale**, 3 fois de suite. Attendu :
   - `chairOffSeat = 0` ;
   - `followGap` sous 3 studs pendant la montée ;
   - `speedPulled = 0`.
2. **Latence de 1 500 ms** (Network Simulator), 3 montées. Attendu : `chairOffSeat = 0`.
3. **Attente au bord de la ligne** (5 à 7 studs de sa place) jusqu'au passage du siège. Attendu : `chairOffSeat = 0`.
4. **Arrivée**, puis réembarquement aussitôt. Attendu : `chairOffSeat = 0`, aucune erreur dans la sortie.
5. **Renoncer** : embarquer, puis s'éloigner en courant avant le passage du siège. Attendu : attribut retiré, `chairOffSeat = 0`.
6. **Gel de 3 s** pendant la montée (perte de 100 % des paquets). Attendu : aucun décrochage.
7. **Gel de 7 s** pendant la montée. Attendu : `chairOffSeat = 1`. **Noter où le joueur finit** : à l'embarquement, ou lâché en l'air (SEC-A1).
8. **Tricheur** : après l'embarquement, `WalkSpeed = 100` côté client, puis partir en courant. Attendu :
   - décroché en 3 s au plus, ramené à l'embarquement ;
   - ligne `[ChairRide] … ne suit pas son siège` ;
   - ensuite, `speedPulled` augmente si le joueur continue.
9. **Boucle du tricheur** : refaire le test 8 cinq fois en 30 s. Noter le comportement attendu aujourd'hui : aucune expulsion (SEC-A2).
10. **Mort pendant la montée** (Reset). Attendu : après la réapparition, `IsRideExempt` vaut false en 5 s au plus.
11. **Télésiège démoli** pendant la montée. Attendu : joueur relâché, aucune erreur.
12. **SEC-C** : finir un passage de dameuse normalement, puis en quittant la cabine. Attendu : exemption levée en 2 s, vitesse normale.
13. **SEC-E** : en Studio, poser `WalkSpeed = 60` côté client jusqu'à 5 retours. Attendu :
    - aucune expulsion ;
    - `speedKickStudio = 1` ;
    - `warn` « expulsion coupée ».

    Ce test remplace l'expulsion attendue au test 11 de `qa-sauvegarde-sec01`.
14. **SAV-B** : procédure de restauration §6 étape 2 (profil v21 dans `_DEV`), puis Play et quitter dans la seconde qui suit le chargement. Attendu : `premigration_<id>` écrite.

Redistribution des ❄ :

15. **1re redistribution** avec des compétences. Attendu :
    - acceptée ;
    - attribut `RespecReadyAt` ≈ heure du serveur + 72 000 ;
    - bouton « … dans 20 h ».
16. **2e redistribution tout de suite.** Attendu : refus « Prochaine redistribution dans 20 h », compétences inchangées.
17. **Quitter, puis rejoindre** (même serveur, puis un autre). Attendu : temps restant conservé, 2e redistribution toujours refusée.
18. **Profil sans compétence** (`ResetProfile`). Attendu :
    - « Aucun ❄ à rendre » ;
    - acheter une compétence, puis la 1re redistribution est **acceptée** (rien n'a été consommé).
19. **Taille de la sauvegarde** après le test 15 : `MET_Debug "SaveHealth"`, octets sous 24 576.
