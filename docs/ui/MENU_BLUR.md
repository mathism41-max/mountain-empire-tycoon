# Flou derrière les menus (ui-ux, 2026-12-11)

Statut : **généré** (code, règles pures et spec écrits ; `stylua --check`, `rojo build` et `check_top_locals` passés ; rien lancé dans Studio).
Demande du créateur (obligatoire avant la sortie) : le léger flou vu autour de la carte « Pendant ton absence » derrière tous les menus.

## 1. D'où venait l'effet de la carte « Pendant ton absence »
Aucun `BlurEffect` ni profondeur de champ n'est posé par `UI/OfflineCard`. Ce qui entoure la carte est le **voile** de `RefonteKit.Window` (cadre plein écran `NightDeep`, transparence 0,45, adoucie à 0,65 par `CarnetKit.DressWindow`), qui assombrit le jeu. La profondeur de champ d'ImageGrade (`MET_CinematicDof`) n'est allumée que pendant les cinématiques et s'éteint à leur fin (`ImageGradeController`, `CinematicController.Ended`), avant que la carte ne s'ouvre.
Le vrai flou est donc **ajouté** : un `BlurEffect` léger sous le voile existant, pour la carte comme pour les autres menus.

## 2. Règles (`UI/MenuBlurRules`, testées par `tests/unit/MenuBlur.spec.luau`)
| Point | Valeur |
|---|---|
| Effet | UN `BlurEffect` « MET_MenuBlur » dans `Lighting`, éteint (`Enabled = false`) dès qu'aucun menu ne le tient |
| Taille | 8 sur télé et PC, 5 sur téléphone (tactile et petit côté < 600) ; Roblox par défaut : 24 |
| Empilement | aucun : 1 ou 5 menus = même taille |
| Fondu | 0,25 s (temps réel) ; instantané si « Réduire les mouvements » (Roblox ou Paramètres) |
| Effets visuels « Désactivés » | aucun flou (le voile reste) |
| Garde-fou | 2 contrôles par seconde tant qu'un menu tient le flou ; un menu dont l'écran n'est plus visible deux fois de suite le rend |

## 3. Cohabitation
- Ne touche jamais la profondeur de champ ni le filtre d'image d'ImageGrade.
- Allumer et éteindre passent par `ChestArena/ArenaLight.WriteEffect` : pendant l'arène des coffres, le souhait est noté et rendu à la sortie.
- Un module qui rallume l'effet sans menu ouvert (fin de l'arène, fin de « L'héritage ») : réteint aussitôt.
- Le flou ne touche que le monde 3D : le HUD et les fenêtres restent nets.

## 4. Menus branchés
| Menu | Branchement |
|---|---|
| Toutes les fenêtres `RefonteKit.Window` à voile : Boutique (cadeau du jour, onglets), coffres (choix, Détails, historique), Boutique Robux, Carte, Ma station / Améliorations (tous les onglets), quêtes du jour, carte « Pendant ton absence », Nouveautés, carrousel de prise en main, sac (choix), « Construire ici » des plaques | `RefonteKit.Window` (une fois pour toutes) |
| Paramètres | `SettingsScreen.Open` / `Close` |
| Quêtes (journal) | `StoryJournal.Open` / `Close` |
| Construire (plateau du catalogue) | `BuildTray.ShowTray` ; rendu sur le bandeau (choix de la place, tracés, pose) et à la fermeture |

Volontairement nets : panneau des sous-améliorations collé à droite (le bâtiment reste visible), carrousel en bandeau, palette de couleurs, arène et résultats des coffres, conduite de la dameuse, cinématiques.

## 5. À vérifier en jeu (Studio Director, puis PS5)
1. Ouvrir puis fermer chaque menu du §4 : flou en 0,25 s, retour net ; `MenuBlur.GetDebug()` vide après fermeture.
2. Boutique puis coffres par-dessus : le flou ne double pas ; fermer les deux : net.
3. Construire : plateau flou, choix de la place net, Rond : plateau flou de nouveau.
4. « Réduire les mouvements » : flou sans fondu.
5. Ouvrir un coffre (arène) depuis la boutique, puis fermer : rien ne reste flou.
6. Mesurer le coût sur PS5 (images par seconde, menu ouvert / fermé) ; régler la taille (`MenuBlurRules.Sizes`) si le créateur la veut plus ou moins forte.
