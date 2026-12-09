# Revue QA sécurité et argent : dameuse améliorée (DEC-085)

QA Engineer, 2026-12-09 · Branche `prototype-d3`, HEAD `ad77204` · Système sensible (argent, achat, sauvegarde, mission) : relecture DEC-071.
Périmètre : spec `docs/design/DAMEUSE_AMELIORABLE.md` v0.2 ; fusions `97aa950` (Lead), `4e3eb24` (économie), `ad77204` (ui-ux).
Procédures du Play : `tests/manual/DAMEUSE_AMELIOREE.md` (TC-DAM-01 à 10).

## Verdict
**Bon pour le place de test** (Play en `_DEV`) : aucun défaut bloquant. Un défaut moyen de sécurité (M1) à corriger **avant toute mise entre les mains de testeurs** ; un défaut moyen de contenu (M2) à arbitrer. Statut du code : *généré* ; rien n'est *vérifié en jeu* (aucun Play de la dameuse améliorée exécuté).

## Preuves réellement obtenues
| Vérification | Commande | Résultat |
|---|---|---|
| Simulation économique | `py -I -X utf8 tools/validation/economy_groomer_sim.py` | « TOUS LES CONTRÔLES PASSENT » (12/12, dont 11 « D11 » et 12 « Config = proposition ») |
| Syntaxe / format des 11 fichiers touchés | `git show HEAD:<f> \| stylua --check -` (StyLua 2.6.0) | 11/11 OK (l'arbre de travail est en CRLF : la vérification directe signale toute la fin de ligne, pas le code) |
| Construction | `rojo build default.project.json` (Rojo 7.7.1) | « Built project » |
| Taille de la sauvegarde | JSON compact de `{"Groomer":{"Speed":3,"Width":4,"Comfort":4}}` | **45 octets** (51 avec espaces) ; `SaveV8.spec` borne à 48 |
| Tests Luau | `GroomerUpgrades.spec` : RunAll 970/971 au commit `b7d82f3` (rapporté par le Studio Director, non vu par moi) ; `GroomerUi.spec` : **jamais exécuté** | à rejouer : TC-DAM « 0 » |
| Revue de code | lecture des fichiers listés ci-dessous | voir constats |

## Points demandés
| Point | Constat (revue de code) | Statut |
|---|---|---|
| Achat `StepBuy` sur l'identifiant réservé (Limits.MaxId − 3) | profil, vallée occupée, ligne de Config, pastille suivante (`Cap`), porte `playerLevels` lue de `ProgressService.GetLevel` (jamais du client ; niveau absent = refus), garage exigé (`FirstOfKind`), solde, prix Config sans remise (famille `None` → 0), débit `"Step"` unique, état défait si débit refusé | conforme |
| Double achat | `BuyStep` est entièrement synchrone (`TryDebit` ne cède pas) : deux requêtes = deux pastilles différentes, chacune payée une fois ; débit limité 6 / 3 par s | conforme |
| Garage démoli | clé `"Groomer"` gardée par `prune` (installation fixe), aucun `paid` donc rien rendu ; `Steps` recopié sur le nouveau garage | conforme |
| Pastilles sans XP | boucle des installations fixes de `ProgressService` saute `xp = false` | conforme, **sauf M1** |
| Régulateur | `drive.cruise` vient de la machine serveur (C1) ; sans C1 une intention tient 0,5 s comme avant ; vitesse = `drive.speed` serveur, pas bornés `MaxStepSeconds` ; latéral borné −1..1 | conforme (voir m2) |
| Damer de jour | `StartDrive` refuse `Daytime` (horloge serveur) ; seule une session commencée la nuit continue de jour (prévu, spec §2.5) | conforme |
| Sauter / boucler des pistes | ordre `PickSlope` décidé serveur, aucune Remote pour choisir ; `done` (une fois par session) + `allowed` (pistes connues au départ) ; boucle bornée au nombre de pistes ; aucune récompense par piste (objectifs « Dame ta piste » à usage unique) | conforme |
| Leçon de Lina | effet lu de `story.done["Ch07M1"]` (`machineOf`) ; `GroomerLesson` n'est qu'un message ; aucun champ ajouté | conforme |
| Sauvegarde | champ `upgrades` existant, aucune migration ; `decodeUpgrades` borne les compteurs (0..64) ; `Machine` borne tout (8,4 m/s, −30 %, 4 s) même sur une sauvegarde corrompue ; clés majuscules triées avant les `o<id>` (jamais coupées par `MaxUpgradeObjects`) | conforme |
| Mesure §8.1 | `LossTick` lit `report.earned` / `lost` et n'écrit que son compteur ; journal + MET_Debug | sans effet de jeu |
| Plafonds | vitesse `min(10,5 ; clamp(machine, 6, 8,4) × (1 + min(arbre, 0,25)))` ; usure `clamp((1 − arbre)(1 − min(largeur, 0,30)), 0,5, 1)` | conformes à la spec §6 |
| D11 | aucun `Credit` dans `GroomerService` ni pour la cible `Groomer` ; aucun produit Robux dans `src/` (aucune référence `MarketplaceService`) ; sim contrôle 11 vert | conforme |

## Constats
### M1 (moyen, sécurité) : achat forgé sur l'identifiant du GARAGE
Le garage a le genre `"Groomer"`, le même nom que la cible d'améliorations. `StepBuy(<id du garage>, "Speed")` passe donc par le chemin « objet » de `UpgradeService.BuyStep` : pastilles écrites sous `o<id>` (pas `"Groomer"`), prix ajouté à `paid` du garage, et `EconomyRules.PAID_CEILINGS["Groomer"]` inclut maintenant les 11 pastilles (plafond 120 € → 5 240 €).
- Scénario (client modifié, l'interface normale envoie l'identifiant réservé) : niveau ≥ 8, `R.StepBuy:FireServer(<id garage>, "Comfort")` → accepté, −60 € ; XP « Groomer#1/Comfort » versée (la règle `xp = false` n'est appliquée qu'aux installations fixes) ; démolition → 60 € rendus. Répété sur les 11 pastilles : ~55 % d'un niveau d'XP gratuits (une fois par profil, records), aucune vitesse en plus (`Machine` ne lit que `"Groomer"`). Impact faible, mais deux règles de la spec contournées (pas d'XP, jamais remboursée). Non reproduit en Play : TC-DAM-03.
- Correctif proposé (Lead, `UpgradeService.BuyStep`) : si `fixture == nil` et `UpgradeRules.SharedFixture(objectKind) ~= nil` → refus `"Invalid"`. Et (Lead, `EconomyRules`) : ne pas ajouter les lignes d'une cible qui est une installation fixe (`UpgradeRules.FixtureIds[kind]`) à `PAID_CEILINGS`. Test unitaire : `BuyStep(garageId, …)` refusé, `PaidCeiling("Groomer") = 120 €`.

### M2 (moyen, contenu payé) : ce que le joueur paie ne se voit pas encore
Aucun code client ne lit `BandStuds` ni `Kit` (seulement posés par `GroomerService`) : bande de stries 16 à 25 studs (critère §9), crampons, fraise, V8, lame, ailes : rien n'est affiché. C3 (600 €) et C4 (1 500 €) ne donnent que −1 s de sortie chacune (radio, vitres, caméra non codées ; `docs/ui/DAMEUSE_UI.md` §3). Les textes restent honnêtes (« sort du garage plus vite »), donc pas de promesse trompeuse, mais la spec veut que « chaque pastille se sente ».
- Correctif proposé : brancher le kit de l'Art (`import-groomer-kit-2026-12-09.md`) sur `Kit` / `BandStuds` (Lead), ou fermer C3 / C4 tant que leur contenu manque (arbitrage Studio Director). Ne bloque pas le place de test.

### m1 (mineur, UI) : panneau inaccessible la nuit, sans explication
Voir la réponse ci-dessous. En plus : `RefonteView.NightIn()` renvoie `nil` aussi quand les attributs du cycle manquent ; `UpgradePanel` traite ce `nil` comme « nuit » : si le cycle n'est pas publié, le panneau du garage n'est **jamais** proposé. Correctif (ui-ux) : tester la phase explicitement (nuit = phase connue ET `CanStartIn`), et un repli « jour » si l'état est inconnu.

### m2 (mineur, à confirmer en Play) : régulateur qui ne s'arrête pas à la première pression
`GroomerController` bascule le régulateur à partir de son état LOCAL (`cruiseOn`). Le stick envoie jusqu'à 10 intentions/s quand il bouge (`MIN_SEND` 0,1 s) pour un seau de 12 qui se remplit à 8/s : après quelques secondes de braquage, une intention « relâcher » peut être rejetée `rate`. Avant DEC-085, la dameuse s'arrêtait seule 0,5 s après ; avec le régulateur, elle continue et la pression suivante renvoie « avancer ». Aucun gain pour le joueur, seulement une commande qui paraît ignorée. Correctif (Lead) : basculer depuis l'attribut serveur `GroomerCruise`, ou renvoyer l'état voulu toutes les 0,5 s en mode régulateur. TC-DAM-06 étape 5.

### m3 (mineur, mesure) : la mesure §8.1 n'est valable qu'à `TimeScale` 1
La dameuse roule en temps réel, la simulation en pas accélérés : avec `TimeScale` > 1, la perte mesurée est multipliée. Écrit dans TC-DAM-10 ; aucun code à changer si le protocole est suivi.

## Changement ui-ux : « Améliorer » disparaît la nuit, est-ce cohérent ?
**Oui sur le principe, avec un petit ajout.** Cohérent : le serveur accepte l'achat à toute heure (aucune faille, l'interface seule filtre) ; la nuit est le moment de damer (retour PS5 du 2026-12-08) ; un achat pendant une session ne compte qu'à la suivante ; deux invites sur Carré au même endroit étaient un vrai conflit à la manette ; les pastilles s'ouvrent toutes les 7 à 36 min, donc attendre au plus 5 min de nuit ne change pas le rythme (DEC-043).
Ce qui manque : le joueur ne sait pas où est passé « Améliorer » (un quart du temps, le panneau est introuvable), et celui qui vient d'atteindre le niveau 8 la nuit ne peut pas acheter le régulateur avant sa première sortie. Proposition (ui-ux) : la nuit, sous « Damer la piste », une ligne grisée « Améliorer la dameuse : de jour (dans N min) », ou bien Triangle = « Améliorer » la nuit. Écart à noter dans la spec §2 (« Carré devant le garage », sans heure) par le game-economy-designer.

## Critères d'acceptation (spec §9) : état
| Critère | État |
|---|---|
| Sans pastille rien ne change | non exécuté (TC-DAM-04.1) ; unitaire rapporté vert |
| Vitesse 6,8 / 7,6 / 8,4, arbre, ≤ 10,5 même forgé | revue conforme ; Play : TC-DAM-04 |
| Usure × 0,925 … 0,70, plancher 0,5 | revue conforme ; unitaire rapporté vert |
| Bande 16 / 19 / 22 / 25 studs (capture) | **échouera** : non branchée (M2) |
| C1 régulateur | revue conforme ; Play manette : TC-DAM-06 |
| C2 enchaînement, jamais de jour | revue conforme ; Play : TC-DAM-05, 07 |
| Sortie 8 / 6 / 5 / 4 s | revue conforme ; Play : TC-DAM-04 (lire `machine.boardSeconds`) |
| Porte et prix exacts, refus sans effet, relu après reconnexion | revue conforme ; Play : TC-DAM-01 |
| Aucun argent / XP / Robux | conforme par le chemin normal ; **M1** par un client forgé |
| Simulation 12/12 | **exécuté localement**, vert |
| Lina sans C2 | revue conforme ; Play : TC-DAM-08 |
| Démolir / reconstruire : pastilles gardées, rien rendu | revue conforme ; Play : TC-DAM-02 |

## Fichiers relus
`src/server/Services/{UpgradeService,GroomerService,VisitorService,ProgressService,SlopeService,DebugService,PadService,EconomyService}.luau`, `src/shared/Utilities/{UpgradeRules,GroomerRules,EconomyRules,RefonteSave}.luau`, `src/shared/Config/{EconomyProgression,Buildings,Economy}.luau`, `src/shared/Types/{Refonte,ClientContract,Network}.luau`, `src/client/Controllers/GroomerController.luau`, `src/client/UI/{UpgradePanel,GroomerScreen,RefonteView}.luau`, `docs/ui/DAMEUSE_UI.md`, `tests/unit/{GroomerUpgrades,SaveV8}.spec.luau`.
