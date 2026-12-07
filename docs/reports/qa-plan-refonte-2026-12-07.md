# Plan QA : vérifications en Play dans Studio avant le test PS5 du créateur

QA Engineer · 2026-12-07 · Statut : **plan généré, rien n'a été exécuté en Studio par le QA**.
Pour : le Studio Director (session principale, outils MCP Studio). Checklist envoyée ensuite au créateur : `tests/manual/PS5_PREMIERES_10_MINUTES.md` (L1 à L87).
Sources : `docs/ui/REFONTE_UI.md` v0.3 (§3 à §9, §15.3, §16), `docs/design/CONSTRUCTION_ENCADREE.md` (§7, critères 1 à 15), `docs/narrative/CINEMATIQUE_OUVERTURE_V2.md` v2.2 (§1.5, §2, §8), `docs/ui/RELECTURE_REFONTE_2026-12-07.md` (constats 1 à 16), `docs/TechnicalArchitecture.md` §8 novodecies à §8 unvicies, DEC-043 à DEC-053. Commandes relues dans `src/server/Services/DebugService.luau` (liste `Help`) et `src/client/Controllers/CinematicController.luau`, `src/client/UI/IconSheet.luau`.

Règles : une ligne **bloquante** qui échoue = on n'envoie pas la checklist ; on transmet au propriétaire du module (Lead pour `src/`, ui-ux pour `src/client/UI/`) et on refait la ligne après correction. Chaque résultat se note avec sa preuve (réponse de `MET_Debug`, sortie Studio, capture).

## 0. Notations
- Barre de commande **Server** : `local D = game.ServerScriptService.MET_Debug` puis `D:Invoke("…")`. Montants en **centimes**. Cible en dernier (rien = premier joueur).
- Barre de commande **Client** : `local P = game.Players.LocalPlayer` ; Remotes : `local R = game.ReplicatedStorage.Remotes`.
- Pour lire les réponses du serveur côté client (requêtes forgées) : `R.ActionResult.OnClientEvent:Connect(function(r) print(r.ok, r.error, r.kind) end)`.

## 1. Préalables (tous bloquants)
| ID | Vérification | Résultat attendu |
|---|---|---|
| P1 | B6 livré par le Lead, intégré, `rojo build` default et test, `stylua --check src tests` | Sorties sans erreur, notées avec le commit |
| P2 | Tests unitaires `tests/unit` en Studio (même procédure qu'au commit c6253b2) | 0 échec ; total ≥ 449 + les nouveaux tests B6 (`Spots`, migration, `SpotRules`) |
| P3 | `py -I -X utf8 tools/validation/economy_construction_spots_check.py` sur la Config réelle (critère 14) | « TOUS LES CONTRÔLES PASSENT (53) » (exécuté par le QA le 2026-12-07 sur la spec : 53/53 ; à refaire après le report des emplacements dans `Config/ValleyTemplate`) |
| P4 | Place `MET_Sandbox`, « Enable Studio Access to API Services » coché ; `D:Invoke("StoreName")` | `MET_PlayerData_DEV` (jamais `MET_PlayerData`) |
| P5 | Le compte connecté à Studio est le **même** que le compte PS5 du créateur | Sinon la remise à zéro du §9 ne touche pas son profil |
| P6 | Le lien PS5 pointe sur la place de test `128183074660709` (`Config/Deployment.TestPlaceIds`) | Store `_DEV`, planche d'icônes autorisée (L72) |
| P7 | Publication de la place de test avec le code B6 | **Accord du propriétaire requis** (`safety-and-permissions.md` : publication) ; jamais la place de production |

## 2. Migration du profil existant (critère 12, avant toute remise à zéro)
Le profil `_DEV` du créateur est le seul vrai cas de migration disponible : le tester **avant** `ResetProfile`.
| ID | Étapes | Résultat attendu |
|---|---|---|
| M1 | Avec l'ancien code (avant B6) : `D:Invoke("Buildings")`, `D:Invoke("Cents")`, `D:Invoke("GetProfile")` ; copier les réponses | Référence avant migration |
| M2 | Avec B6 : Play, mêmes commandes + `D:Invoke("Anomalies")` | Location et garage rattachés à l'emplacement compatible le plus proche, même niveau, même `paid` ; décors sur emplacement ou allée remboursés (anomalie `decorMigrationRefund`, message « Émile a rangé N décorations ») ; pistes et remontées identiques ; solde = avant + remboursements seulement |
| M3 | Stop, Play, mêmes commandes | Plus aucun changement (idempotence), aucune nouvelle anomalie |

## 3. Remise à zéro de travail et réglages
| ID | Commande | Résultat attendu |
|---|---|---|
| R1 | `D:Invoke("ResetProfile")` puis Stop / Play | `ok = true`, `saved = true`, `storeName = "MET_PlayerData_DEV"`, `cents = 18000`, `buildings = 0`, `slopes = 0`, `lifts = 0` |
| R2 | `D:Invoke("Refonte")` | `phase = "Awakening"`, `padsBought = 0`, `padsTotal = 43`, `level = 1`, `servedByHand = 0`, `dailyNextDay = 1`, `dailyReadyAt` ≤ maintenant, `crew` sans Léa |
| R3 | `D:Invoke("Cinematics")` | aucun identifiant vu (`Arrival` absent) |
| R4 | `D:Invoke("Settings")` (`ResetProfile` ne touche **pas** aux réglages) | Cinématiques = Complètes (0), Taille de l'interface = Auto (0), `reduceShake = false`. Sinon les remettre à la main dans l'écran Paramètres avant le test du créateur |
| R5 | `D:Invoke("Story")`, `D:Invoke("Heritage")` | Chapitre 1 neuf, vestiges en ruine |

## 4. Cinématiques (attribut Studio `MET_DebugCinematic`, côté Client, rien n'est envoyé au serveur)
Rejouer chaque variante : `P:SetAttribute("MET_DebugCinematic", nil)` puis la valeur. Capture de la dernière image de chaque variante.
| ID | Valeur / action | Résultat attendu | Bloquant |
|---|---|---|---|
| C1 | `"Opening"` | ≈ 8,0 s ; 7 plans dans l'ordre (§1.2) ; textes FR « Il y a trente ans… », « Aujourd'hui, elle est à toi. », « Achète ! », « Construis ! », « Encaisse ! », logo au plan 5 ; **un seul** flash, bleu ; fin **exacte** sur la caméra de jeu (aucun saut), regard vers `Pad_OpenSlope` | oui |
| C2 | Fin de C1 | Empreintes tracées **jusqu'à la plaque** (≈ 36 m, écart E5) ; plaque et lanterne visibles dans le cadre ; texte de la plaque « Rouvrir la piste d'Émile · 71,60 € » | oui |
| C3 | `"Opening"` puis Croix (manette) ou Espace après 1 s | Fondu 0,35 s vers la même image finale ; indice « Passer » visible dès le début avec l'**image** de la touche Rond (constat 15) ; appui pendant les 0,6 premières secondes ignoré (`SkipGrace`) | oui |
| C4 | `"OpeningOff"` | Fondu depuis le noir devant la plaque, lanterne allumée, empreintes tracées, bannière non bloquante 3 s | non |
| C5 | Réglage « Réduire les secousses » = Oui, puis `"Opening"` | Plans fixes et droits, flash → fondu bleu 0,3 s (40 %), plan 5 en fondu 0,4 s, textes sans rebond (§1.5) | non |
| C6 | `"Notebook"` | K1 à K4 ≈ 8 s ; K3 : **8 contours en 3 groupes** (Shop_1-4 à 4,5 s ; Sled_A/B à 5,0 s ; Rental_B/C à 5,5 s), `Rental_A` jamais allumé ; aucun contour sur guichet, buvette, téléski, télésiège ; avec B6, positions = `Config/ValleyTemplate.Emplacements` (fournisseur `SetNotebookSpotsProvider`), et non plus les `NotebookSpots` recopiés | oui |
| C7 | Fin de C6 | Contours au sol 60 s ou jusqu'à l'ouverture du menu ; tuile « Construire » avec glyphe Triangle et pastille « Nouveau » ; texte FR « Nouveaux emplacements ! » (≤ 30 caractères, constat 16) | oui |
| C8 | `"NotebookShort"` / `"NotebookOff"` | 3,5 s (K3 raccourci + K4) / pas de prise de caméra, emplacements surlignés en fondu + bannière | non |
| C9 | Contours de K3 en qualité graphique basse (écart E1, caméra à 200 studs) | Contours et fantômes encore lisibles ; capture | non |
| C10 | Ouverture du chapitre 2 à la fin du carnet (DEC-052) : `D:Invoke("Story")` après le vrai carnet (§7) | Chapitre 2 « Les premiers clients » ouvert. DEC-053 le liste « à reprendre après B6 » : **s'il manque, rayer L51 de la checklist** avant l'envoi | non |

## 5. HUD et lisibilité (constats 1 à 3, 7, 8, 12 à 14 de la relecture)
Émulateur d'appareil 1920 × 1080 (16:9) ; une manette branchée sur le PC pour que « Auto » vaille 1,1 ; puis réglage « Télévision » (1,2). Capture à chaque taille.
| ID | Vérification | Résultat attendu | Bloquant |
|---|---|---|---|
| H1 | Marges | Tout le HUD à 64 px des bords gauche/droit et 36 px haut/bas (référence 1280 × 720), coin haut gauche libre | oui |
| H2 | Colonne droite à 110 % et 120 % | Étoiles, niveau (y 100), boosts (y 220, 352) sur le même bord droit ; **aucun chevauchement** niveau / planche « Réveil » (planche ≤ 600 px, plancher 480) | oui |
| H3 | Boost actif près d'une plaque (`D:Invoke("Refonte")` pour le stock, activer un boost) | Plus de pastilles en bas à gauche ; anneau doré + minuteur sur la tuile ; invite du bas entièrement lisible | oui |
| H4 | Étiquettes de boosts | 1 ligne, 20 px : « Gratuit ×1 », « Jour 2 » (avec pictogramme cadeau), « Dans 19 h » ; jamais « Gratuit ×0 » ; glyphe croix droite seulement si un boost est en stock | non |
| H5 | Panneaux flottants (plaques, bulle du guichet) à 1080p | Nom ≥ 24 px réels, prix ≥ 40 px réels ; taille fixe à l'écran jusqu'à 40 m, cachés au-delà | oui |
| H6 | Phase Réveil | Pas de tuile « Construire », Triangle n'ouvre rien (critère 1) | oui |

## 6. Planche d'icônes (constats 4 et 5)
| ID | Action | Résultat attendu | Bloquant |
|---|---|---|---|
| I1 | Client : `P:SetAttribute("MET_DebugIcons", true)` | Grille de toutes les clés de `Icons` avec nom et points de code (50 au commit c6253b2) ; aucun rectangle vide sur PC ; capture | oui |
| I2 | Manette branchée : L3 + R3, puis encore L3 + R3 | La planche s'ouvre, puis se ferme | oui |
| I3 | Glyphes de texte ❄ (monnaie de l'arbre), 🔒, ✔ | Affichés. **Le PC ne prouve rien pour la PS5** : seule la photo du créateur (L72, L73) tranche | non (sur PC) |

## 7. Plaques, cadeau, guichet, Réveil jusqu'au carnet
Pour atteindre le carnet vite : `D:Invoke("Credit", 500000)` puis acheter les 43 plaques dans l'ordre (marcher ou Carré). **Aucune commande ne saute le Réveil** (voir §11, proposition au Lead).
| ID | Action | Résultat attendu | Bloquant |
|---|---|---|---|
| A1 | Profil neuf : monter sur `OpenSlope` (71,60 €) et rester | Achat après 0,5 s ; `D:Invoke("Cents")` = 10 840 ; `padsBought = 1` | oui |
| A2 | Rester immobile si la plaque suivante apparaît sous les pieds (constat 11) | Aucun achat tant qu'on ne sort pas de la zone (ou Carré) ; `D:Invoke("Rejections")` sans rejet de `PadBuy` inattendu ; solde débité une seule fois | oui |
| A3 | Zone carrée (constat 10) : s'arrêter 1 stud **hors** du bord d'une plaque 6 × 6, puis sur un coin d'une 8 × 8 | Pas d'achat hors du carré ; achat sur le coin (demi-côté + 1) | non |
| A4 | Carré sur une plaque trop chère | Refus visible (secousse, « Encore … € », son `Refuse`), solde inchangé | oui |
| A5 | Cadeau du jour | S'ouvre seul après le 1er achat et 4 s d'effet (`DailyRules.ShouldAutoOpen`), jamais pendant une cinématique ; Croix crédite ; `dailyNextDay = 2` ; ne se rouvre pas seul dans la même session. Écart à noter : la « cagnotte d'Émile » de fin d'ouverture (v2.2 §1.3) n'est pas codée, c'est le cadeau du jour 1 qui la remplace | oui |
| A6 | Guichet : Carré sur le tapis, un client présent | +1 client servi par pression ; `servedByHand` +1 ; montant crédité = prix du serveur | oui |
| A7 | Carré répété très vite (≥ 8 pressions/s) avec une file de 5 | Pas plus d'un client par pression ; limite `CounterServe` ≈ 0,25 s ; aucun double crédit (`Cents` cohérent avec `served`) | oui |
| A8 | Carré sans client | Aucune réponse, aucun son | non |
| A9 | Embaucher Léa | `crew` contient le guichet ; l'invite « Encaisser » disparaît ; patience 60 s ensuite | oui |
| A10 | Plaque du carnet | `ProgressEvent FreeBuildUnlocked` → cinématique `Notebook` ; `D:Invoke("Refonte").phase = "FreeBuild"` ; 6 plaques d'emplacement (4 Shop, 2 Sled) | oui |

## 8. Construction encadrée : critères B6 (`CONSTRUCTION_ENCADREE.md` §7)
« Créateur » = ligne de la checklist PS5 qui couvre aussi le critère ; « Studio » = seulement ici.
| Critère | Vérification en Play | Résultat attendu | Où | Bloquant |
|---|---|---|---|---|
| 1 | Réveil : Triangle, contours, plaques d'emplacement ; puis `D:Invoke("Buildings")` après les plaques location et garage | Rien pendant le Réveil ; location sur `Rental_A` (−12,5 ; −112,5 studs locaux, cran 0), garage sur `Groomer_A` (−100 ; −100, cran 12), à 0,1 stud près | Studio + L41 | oui |
| 2 | Triangle après le carnet | Onglet et carte conseillés (Bâtir, « Point photo ») ; exactement 3 onglets ; ≤ 4 cartes visibles ; une seule carte « Bientôt » | L52-L55 | oui |
| 3 | Compter les pressions | Point photo sur l'emplacement conseillé : 3 (Triangle, Croix, Croix) ; tout objet / tout emplacement : ≤ 8 pressions, ≤ 2 écrans | L58 | oui |
| 4 | Écran 2 | Seulement les emplacements **libres** de la famille, numérotés 1..n par distance au guichet, n° 1 présélectionné, ←→ boucle | L56-L57 | oui |
| 5 | Plaques d'emplacement | Une plaque seulement sur un emplacement libre constructible maintenant ; marcher dessus n'achète rien ; Carré puis Croix construit le conseillé (2 pressions) ; après les 3 commerces, plus de plaque sur le 4e | L59-L60 | oui |
| 6 | Requêtes forgées (Client) : `R.BuildAtSpot:FireServer("PhotoSpot","Shop_9")` ; `("PhotoSpot","Sled_A")` ; même emplacement déjà pris ; avant le carnet (profil neuf) ; `("FirSmall","Shop_2")` ; `("PhotoSpot", string.rep("A",200))` ; `("PhotoSpot")` ; `("PhotoSpot","Shop_2", 0, 0)` | Refus `SpotInvalid`, `SpotInvalid`, `SpotTaken`, `Phase`, `SpotInvalid`, rejet réseau, rejet réseau, rejet réseau (nombre exact d'arguments) ; **`Cents` inchangé** à chaque fois ; `Rejections` compte les rejets réseau. Lecture de `Types/Network` : aucune Remote de bâtiment ne porte position, rotation ni prix | Studio | oui |
| 7 | `D:Invoke("Buildings")` après chaque construction | Position et cran de l'emplacement (§3.3 de la spec, en studs) à 0,1 stud près ; débit = prix de la Config (point photo 6 000, casiers 4 000, luge 8 000, vin chaud 30 000) | Studio + L58 | oui |
| 8 | Déplacer la location (menu et ligne « Déplacer · gratuit » du panneau) ; puis forger `R.BuildMove:FireServer(id, "<emplacement pris>")` | 0 centime débité ; niveau, `paid`, couleurs gardés ; ancien emplacement libre ; refus `SpotTaken` sur cible prise ; 2e déplacement du même objet < 1 s refusé | Studio + L61-L62 | oui |
| 9 | Test → « Clients et serveur », 2 joueurs : joueur 2 debout au centre de `Shop_1`, joueur 1 y construit ; puis le joueur 1 lui-même sur l'emplacement | Avatar posé au point de sortie (3 m devant la façade), bouffée de neige, jamais coincé ni sous le terrain ; aucun refus `OnAvatar` | Studio | oui |
| 10 | Décor : poser sur un emplacement libre, sur un pris, sur une allée, puis ailleurs | Refus avec un mot (« Sur un emplacement », « Sur une allée ») ; accepté ailleurs ; L1/R1 = 45° ; Croix enchaîne sans revenir au plateau ; `BuildPlace` refusé pour un genre de bâtiment | Studio + L63-L66 | oui |
| 11 | Tracer successivement Court, Conseillé, Long (démolir entre deux) ; puis un virage poussé hors couloir | Les 3 acceptés (aucun rejet `SlopePlace`) ; étiquettes couleur en mot + pictogramme + longueur + prix ; 3 pressions depuis le monde si l'onglet Pistes est actif ; virage ramené avec message, jamais de refus sans solution | Studio + L67-L71 | oui |
| 12 | Migration | §2 (M1 à M3) | Studio | oui |
| 13 | Lead, en local, sans commit : décaler `Shop_1` de 1 m dans la Config, recharger | Le bâtiment suit ; `Anomalies` vide | Studio (Lead) | non |
| 14 | P3 + tests unitaires du Lead (sol plat sous chaque emplacement, `EmileChair` acceptée par `LiftRules`) | Tout passe | Studio | oui |
| 15 | Test des proches (porte G2) | Hors de ce plan ; le créateur n'est pas un nouveau joueur. L56-L58 donnent un premier indice | — | — |

## 9. Paramètres, sauvegarde, performance, sécurité rapide
| ID | Vérification | Résultat attendu | Bloquant |
|---|---|---|---|
| S1 | « Réduire les secousses » = Oui, Roblox « Reduced Motion » désactivé ; écran 2 de la construction ; chevron et empreintes | Caméra qui **saute** (pas de glissement), chevron fixe, empreintes sans pulsation. **Constat de lecture du QA, non vérifié** : `Components.reducedMotion()` et `Feedback` ne lisent que `GuiService.ReducedMotionEnabled`, alors que les cinématiques lisent aussi `reduceShake` (`CinematicRules.IsReduced`). Si le glissement reste : bug pour le Lead / ui-ux, et rayer la 2e moitié de L76 | non |
| S2 | Cinématiques = Désactivées, Stop / Play | Retour sans prise de caméra ; puis Complètes : `ArrivalReturn` passable à la Croix / au Rond | oui |
| S3 | Persistance : `GetProfile` avant Stop, Play, `GetProfile` | Bâtiments avec leur `spot`, piste, décors, solde, phase `FreeBuild`, niveau, XP, cadeau identiques ; aucun gain hors ligne | oui |
| S4 | Fuite d'objets locaux : client, `#workspace:GetDescendants()` avant, puis ouvrir / fermer 5 fois l'écran 2 et l'écran des pistes | Même nombre à ± 5 près (contours, pastilles, fantômes, rubans détruits à la fermeture) | oui |
| S5 | Images par seconde (Studio, panneau Stats ou microprofiler) pendant l'écran 2 et les 3 rubans | Pas de chute visible par rapport à l'exploration ; mesure PS5 = ressenti du créateur | non |
| S6 | Débit réseau : client, 20 × `R.BuildAtSpot:FireServer("SkiLockers","Shop_3")` dans une boucle sans attente | ≤ 3 traités par seconde (débit 3/s), un seul bâtiment construit, un seul débit ; `Rejections` > 0 | oui |
| S7 | Relecture sécurité complète des Remotes B6 (`roblox-security-review`) | À confier au QA dès la livraison du code (rapport `docs/reports/security-b6-*.md`) | avant l'alpha |

## 10. Dernière étape avant l'envoi (dans cet ordre)
1. Toutes les lignes bloquantes réussies, preuves notées.
2. Rayer les lignes de la checklist dont la fonction n'est pas livrée (C10 → L51 ; S1 → 2e moitié de L76).
3. `D:Invoke("ResetProfile")` → `ok = true`, `saved = true`. Vérifier R2, R3, R4 **dans la même session**.
4. **Stop sans relancer Play** : relancer jouerait l'ouverture et la marquerait « vue » (`CinematicSeen`), et le créateur ne la verrait plus.
5. Publication de la place de test (P7, accord du propriétaire), puis envoi du lien et de la checklist.

## 11. Manques relevés (propositions, à transmettre)
- **Lead** : aucune commande `MET_Debug` ne mène au carnet ; proposer `PadsUntil <padId>` (Studio et place de test seulement, store `_DEV`) qui achète les plaques dans l'ordre jusqu'à `padId`. Cela raccourcirait le §7 et permettrait un test PS5 en deux parties de 10 à 15 min.
- **Lead / ui-ux** : S1 (réglage du jeu « Réduire les secousses » non lu hors des cinématiques, à confirmer en Play).
- **Narration / Lead** : réplique M1 et bulles de Marcel sur la ligne du bas (écart E3) et cagnotte d'Émile non codées : pas dans la checklist.
