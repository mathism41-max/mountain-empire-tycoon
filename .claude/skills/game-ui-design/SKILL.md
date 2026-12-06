---
name: game-ui-design
description: "Règles de conception d'interface Roblox multi-plateforme (mobile, PC, manette) : hiérarchie, tailles, navigation, états, accessibilité, intégration Luau. À utiliser pour concevoir ou coder un écran."
---
# UI de jeu Roblox

## Plateformes
- Concevoir **mobile d'abord** (petit écran tactile), puis vérifier PC (souris) et manette (navigation par sélection `GuiService.SelectedObject`).
- Cibles tactiles ≥ 44×44 px ; texte ≥ 14 px sur mobile (TextScaled avec `UITextSizeConstraint`).
- Respecter les zones sûres (`ScreenGui.ScreenInsets = CoreUISafeInsets`).

## Hiérarchie
- HUD permanent minimal : argent, réputation, Mountain Pulse (résumé), bouton construction, bouton menu.
- Un seul panneau modal à la fois ; fermeture par bouton, Échap et B (manette).
- Couleurs d'état cohérentes : succès, avertissement, erreur, neutre (définies dans `docs/ui/`).

## Construction technique
- `ScreenGui` par écran, `ResetOnSpawn = false`.
- Mise en page par `UIListLayout`/`UIGridLayout` + `UIPadding` ; tailles en Scale avec `UIAspectRatioConstraint`.
- L'UI émet des intentions vers un contrôleur client, qui appelle les Remotes. **Aucune** validation d'autorité dans l'UI.
- Textes centralisés (table de chaînes) pour la future localisation.

## Livrable d'un écran
Objectif, données affichées, actions, états (vide, chargement, erreur, succès), navigation manette, maquette (ASCII ou image), limites de longueur des textes.

## Vérification
Device Simulator de Studio (téléphone, tablette, console) ; sinon demander un test manuel au propriétaire.
