# QA — Moments du début (coffre de Marcel, navette « waouh »), 2026-12-10

Commit relu : `e10be3d` (fusionné dans `bfbf197`, branche prototype-d3). Relecture de code seulement (skills relecture-code-ia, roblox-security-review). **Rien n'a été lancé dans Studio** : statut du lot = `généré`.

## Verdict : **OK pour ce soir**

Aucun bloquant trouvé. Ce soir, `Features.Chests = false` (src/shared/Config/Features.luau:98) : le coffre de Marcel ne part jamais. Seule la navette peut se déclencher. Elle passe par le chemin des groupes qui existe déjà (`VisitorRules.AddGroup`, la même borne que la navette du ski-club). Le lot n'ouvre aucune Remote et n'ajoute aucun montant d'argent.

## Points demandés

| Point | Constat (fichier:ligne) |
|---|---|
| Une seule fois par profil | Coffre : `ChestService.GrantEarned` (écriture synchrone dans `profile.Data`), puis `markDone` dans le même pas sans yield (EarlyMomentService.luau, `giveChest`). Le coffre et le bit sont dans le même profil : ils sont sauvegardés ensemble ou pas du tout. Il n'y a donc ni double don ni perte en cas de départ ou de crash. Navette : le bit est posé juste après `AddGroup`. Si le serveur plante avant la sauvegarde, la navette est rejouée une fois à la session suivante (les clients n'ont pas été sauvegardés non plus, donc rien n'est payé deux fois). Si le joueur part après la sauvegarde, la navette est perdue, sans risque. |
| Double serveur | `GetProfile` et `GetPlayTime` renvoient nil si `lockLost`, `removing` ou `released` (PlayerDataService.luau:807-824), donc aucun moment ne part sans le verrou de session. |
| Anciennes sauvegardes | Clé `mo` absente : `moments = nil` (RefonteSave.luau:289), ce qui donne 0 (`EarlyMomentRules.Clean`). La clé n'est écrite que si elle vaut plus que 0. `PadService.setOnboarding` recopie `moments` (PadService.luau:150). Aucun autre code ne reconstruit `onboarding` (grep), sauf `ResetRefonteForDebug` (Studio seulement). |
| Bornes de `mo` | `clampInt(r.mo, 0, 3)` au décodage ; `Clean` borne aussi NaN, les valeurs négatives et les fractions. Le pire cas de SaveV8 inclut `moments = 3`. |
| Remotes | Aucune Remote entrante. Le contrôleur client ne fait qu'écouter `ProgressEvent`. Les commandes MET_Debug sont réservées à Studio (`SetPlayOffsetForDebug`) ou au store de test (`ResetForDebug` → `CanResetProfile`). |
| `Features.Chests = false` | `chestsOn` est faux, donc le coffre n'est jamais dû et la navette n'est pas retenue. Si `GrantEarned` renvoie « Full », un nouvel essai a lieu 60 s plus tard. |
| Fuites | Une seule boucle serveur (1 s, `pcall` pour chaque joueur) et `states[player]` effacé au départ. Côté client, `whenFree` lance une tâche par événement (deux au plus par profil). |
| Plusieurs joueurs (5) | Simulation `sims[player]` et visuels `built[player]` séparés pour chaque joueur. Le coût de la boucle est négligeable. |
| API inventées | Toutes vérifiées dans le dépôt : `GrantEarned`, `GetPlayTime`, `WelcomeService.IsOver`, `PadRules.IsActive`, `CinematicRules.IsSeenValue`, `FeatureGate.IsOn`, `VisitorRules.GroupRoom/AddGroup` (GROUP_MAX 40, PENDING 60), `Net.FireClient`, `GroupArrived` (écouté par SkillVisualService:647), `MarcelLine.Show` (Strings.Story.Marcel.Hint.MarcelChest), `Feedback.Play("Gift"/"StationOpen")`, `Feedback.PlayTone`, `Notices.Toast`, icône `Bus`, `CinematicController.IsPlaying`, événement `Coin`/`Tickets` (VisitorService:880). Le service et le contrôleur sont chargés automatiquement (`Lifecycle.Run` sur les dossiers). |

## Bloquants
Aucun.

## Gênants (à traiter après ce soir)
1. **Écart avec DEC-110 n° 6** : la décision dit « la musique change ». Le lot ne joue qu'un son (`StationOpen`), une carte et une rafale de sons de caisse. Il n'y a aucun changement de musique. À signaler au créateur ou à faire dans un lot suivant.
2. **Coffre offert aux anciens profils** : le jour où `Features.Chests` passera à vrai, tout profil qui a 18 min de jeu ou plus et pas de bit recevra un coffre Pine, quelle que soit son ancienneté. Le coffre n'a pas de borne `LatestSeconds`, contrairement à la navette. C'est sans danger (coffre gagné, D11), mais c'est un choix de design à confirmer par le créateur.
3. **Écart de 3 min seulement dans la session** : `lastMomentPlayed` vit dans la mémoire de la session. Un joueur qui reçoit le coffre, se déconnecte et revient peut voir arriver la navette 20 s plus tard. C'est cosmétique.
4. **Course mineure au départ** (EarlyMomentService.luau, `check`) : si la boucle passe entre le `PlayerRemoving` de ce service et celui de PlayerDataService, `stateOf` recrée une entrée qui n'est jamais effacée (une petite table). Correctif proposé : en tête de `check`, `if player.Parent == nil then return end`, ou ne créer l'état que si `player:IsDescendantOf(Players)`.
5. **Texte provisoire** (`MarcelChest`, `WowShuttle`) : à relire par ui-ux et par la narration.

## Non vérifié
- `EarlyMoments.spec` et `SaveV8.spec` n'ont pas été lancés (pas de Studio dans cette relecture) : à lancer avec RunAll avant la publication.
- Play à faire avant ce soir : `MET_Debug EarlyMoments 1260` sur un profil de test après le carnet. Attendu dans la sortie : la carte « Grosse arrivée », 20 clients servis et le log `[EarlyMoment] … navette « waouh » de 20 clients`. Ensuite, `EarlyMoments` doit renvoyer `shuttleDone = true`, et la navette ne doit pas revenir à la reconnexion.
- Pic d'affichage de 20 visiteurs d'un coup sur la vallée (budget de 40 Humanoid) : pas mesuré. Le chemin est le même que pour un groupe déjà permis jusqu'à 40.
