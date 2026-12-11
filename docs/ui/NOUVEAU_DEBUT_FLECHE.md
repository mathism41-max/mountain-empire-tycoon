# Nouveau début, lot 3 (interface) : flèche verte, invite pendant le Réveil, « Y aller » vers l'arche, étincelles

Propriétaire : ui-ux. Créé le 2026-12-11. Statut : **généré** (code écrit, `stylua` et `rojo build` passés, pas encore essayé en Play).
Sources : DEC-141 (points 2 à 4), `docs/design/CHIFFRAGE_NOUVEAU_DEBUT.md` lot 3, `docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md` §6, `Types/NewStart` (UpgradeHint, UpgradeHintState, NotificationBadge), planches 225 et 229 (`assets/references/canva/`).

**Tout passe derrière `Features.NewStart`** (`Utilities/NewStartLayout.IsOn`, ou `MET_Debug:Invoke("NewStart", true)` en Studio). Drapeau éteint : aucune flèche, aucune étincelle, aucune invite nouvelle ; la fiche, le guidage et l'invite gardent leur comportement d'aujourd'hui.

## 1. Invite « Améliorer » pendant le Réveil

- Avant : `OneCueRules.UpgradePrompt` coupait toute invite « Améliorer » au Réveil. Comme Welcome2 à Welcome10 ne sont plus des plaques au sol (lot 2), le Réveil s'arrêtait à Welcome2.
- Maintenant (`UpgradeHintRules.PromptAllowed(phase, hinted)`) : au Réveil, seule l'invite de l'objet qui porte `HintPad` (l'arche) est permise. Pendant le Réveil, la fiche ne propose QUE cet objet, même si le guichet est plus près (`UpgradePanel` step : une seule consigne).
- Invite : « [Carré] Améliorer · 30 € » au-dessus de l'arche ; trop cher : prix grisé + « Il te manque 12 € » (même note que les plaques). Carré ouvre la fiche dans les deux cas.
- La fiche s'ouvre **sur la ligne conseillée** (`HintLine`) : Croix achète la pastille. Le serveur coche la plaque Welcome<n> (`PadService.syncDonePads`) ; la suggestion suivante arrive en ≤ 1 s.

Parcours manette (PS5) : marcher vers l'arche (empreintes) → Carré → Croix → Rond. 3 pressions, comme une plaque.

## 2. Flèche verte au-dessus des objets (planche 225)

```
      (9+)          <- pastille rouge, chiffre blanc (0 = cachée, 1..9, « 9+ »)
     ^  /
    /|\/            <- flèche qui monte (verte, bord doré), 3 barres de croissance
  ▮▮▮|
   [ toit de l'objet ]
```

| État (`UpgradeHintState`) | Quand | Regard | Réduire les mouvements |
|---|---|---|---|
| Normale | Après le Réveil : au moins une pastille payable (3 objets les plus proches au plus) | verte fixe | identique |
| Qui pulse | Suggestion du serveur payable (`HintState = Pulse`), **une seule dans le monde** | échelle 1 ↔ 1,12 (Sine InOut, 0,7 s), halo vert qui respire, contour `Highlight` de l'objet qui respire | rien ne bouge : halo et contour fixes |
| Grise | Suggestion du serveur trop chère (`HintState = Grey`) | grise, sans contour ni halo | identique |

- Pendant le Réveil : seulement les flèches suggérées par le serveur (l'arche).
- Pastille : pastilles payables de l'objet (une par ligne, même calcul que les boutons de la fiche, `UpgradePanel.AffordableCount`).
- Cachée : fenêtre ouverte, cinématique, construction, conduite (`isBlocked`) ; et quand l'invite flottante « Améliorer » la couvrirait (elle redit le verbe et le prix).
- Toucher / clic sur la flèche : ouvre la fiche (`UpgradePanel.OpenModel`). Manette : la flèche n'est pas sélectionnable (monde 3D), Carré devant l'objet.
- Nom lu par le lecteur d'écran : « Améliorer » / « Amélioration conseillée » / « Pas encore assez d'argent » (jamais la couleur seule).
- Taille : 64 × 80 px de référence 720, × échelle de l'écran × Taille d'interface × 0,85 ; visible jusqu'à 320 studs. Objets très larges (téléski) : au-dessus du pivot.
- Son : « PadAppear » quand une flèche conseillée apparaît (pas au chargement). Coût : une BillboardGui par flèche (4 au plus), 1 Highlight, boucle à 2 Hz.

## 3. « Y aller » et empreintes vers l'arche

- Guidage du Réveil (`PadGuide.chooseTarget`) : la suggestion de l'arche compte comme la plaque du chantier (payable : elle passe devant un petit plus ; trop chère : candidate « le plus tôt abordable »). Empreintes jusqu'au pied de l'arche, bandeau « prochain achat » (« Panneau du col · 30 € »), flèche de bord. Pas de chevron : la flèche verte marque déjà l'arche.
- Guichet : même règle qu'aujourd'hui (`OneCueRules.CounterFirst`) : si Marcel envoie au comptoir, le guichet passe devant.
- Onglet Guide et carte (`PadGuide.List`) : la pastille conseillée apparaît dans la liste (icône de l'accueil, prix, état). « Y aller » pose un repère sur l'arche (`PadGuide.Pin`) ; il s'efface sous l'arche (14 studs), à l'achat ou à la fin de la suggestion.

## 4. Plaque achetée : disparition en étincelles (planche 229, case 3)

- Déclencheur : réponse `PadBuy` acceptée (`PadGuide.OnResult`), drapeau allumé.
- Effet (`UI/PadBurst`) : dalle de lumière verte qui grandit (×1,5) et s'éteint (0,45 s), 36 étincelles vertes + 12 éclats dorés émis une fois, 4 morceaux de planche qui s'écartent et s'effacent, une lumière de 0,45 s ; la plaque s'efface localement en 0,35 s (remise comme avant si le serveur la garde au-delà de 3 s). Le son reste celui de l'achat (« Purchase », puis « BuildRise »).
- Réduire les mouvements : seulement l'éclat vert qui s'éteint en 0,15 s, la plaque s'efface en 0,15 s ; aucune particule ni morceau.
- Budget PS5 / mobile : une émission unique, 1 lumière brève, 5 pièces locales détruites après 1,6 s.

## 5. Texte de l'objectif `HireFirst`

`Strings.Objectives.HireFirst` = « Prends du renfort : embauche ta 1re employée » (44 caractères) ; réplique de Marcel proposée `Strings.Objectives.Marcel.HireFirst` = « Même Steve ne tenait pas la station tout seul ! ». Anglais dans `Strings.Objectives.English`.

## 6. Fichiers

`src/client/UI/UpgradeHintRules.luau` (nouveau, règles pures), `UpgradeArrows.luau` (nouveau), `PadBurst.luau` (nouveau), `UpgradePanel.luau`, `PadGuide.luau`, `Refonte.luau`, `Strings.luau`, `OneCueRules.luau` (commentaire).

## 7. À vérifier en Play (`MET_Debug:Invoke("NewStart", true)`, jamais avec reset)

1. Après Welcome1 : flèche verte qui pulse au-dessus de l'arche, contour vert, empreintes jusqu'à l'arche, bandeau « Panneau du col · prix ».
2. Sous l'arche : invite « Améliorer · prix » ; Carré ouvre la fiche sur la ligne conseillée ; Croix achète ; la flèche passe à Welcome3 en ≤ 1 s.
3. Solde trop bas : flèche grise, invite grisée avec « Il te manque … », empreintes pâles.
4. Achat d'OpenSlope / Welcome1 / CafeCrepes : étincelles, la plaque s'efface ; idem avec « Réduire les mouvements » (éclat seul).
5. Onglet Guide : ligne de la pastille conseillée, « Y aller » → empreintes vers l'arche, repère effacé sous l'arche.
6. Drapeau éteint : aucune flèche, aucun dossier `MET_UpgradeArrowsClient` / `MET_PadBurstClient`, invite « Améliorer » absente au Réveil comme avant.
7. Mesures : `AbsolutePosition` de la flèche contre l'invite flottante et le HUD (pas de chevauchement).

## 8. Demandes au Lead Luau

- Spec `tests/unit/UpgradeHintRules.spec.luau` (cas : `BadgeText` 0 / 1 / 9 / 10 / NaN → "", "1", "9", "9+", "" ; `Read` refuse un état inconnu ou un prix négatif ; `ArrowState` (suggestion > Réveil > payable) ; `PromptAllowed("Awakening", false) == false`, `("Awakening", true) == true` ; `BurstLook(true).sparks == 0`).
- Afficher l'objectif `HireFirst` (ligne d'objectif / message « Nouvel objectif ») en lisant `Strings.Objectives.HireFirst` (repli : `NewStartEconomy`), et la réplique de Marcel à son apparition.
- Menu « Améliorer » du grand chalet (complément DEC-141) : à spécifier avec le lot du chalet ; la flèche et `UpgradePanel.OpenModel` serviront si le chalet publie `Hint*` sur son modèle.
