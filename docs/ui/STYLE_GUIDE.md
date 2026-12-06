> **EN PAUSE depuis le 2026-12-06 (DEC-008)** : document gardé tel quel, plus mis à jour. Les décisions D1 à D8 de `docs/Decisions.md` priment sur son contenu.

# Guide de style UI — Mountain Empire Tycoon

Propriétaire : ui-ux-designer · Relecteur : art-director · Version 0.1 (phase 1) · 2026-12-06
Source unique dans le code : `src/client/UI/Theme.luau`. Style de base : `docs/ART_BIBLE.md` §2, §15, §19.

## 1. Principes
- **Mobile d'abord** : on conçoit pour un téléphone en paysage (≈ 760 × 360 px utiles), puis on vérifie PC et manette.
- **Peu de HUD permanent** : le décor est la vedette. Le HUD tient en haut au centre ; les coins sont laissés aux boutons Roblox (menu, chat, saut, joystick).
- **L'UI affiche, le serveur décide** : aucun calcul d'argent ni décision dans `src/client/UI`. Les vues reçoivent du texte prêt à afficher.
- **La couleur n'est jamais seule** : chaque état est aussi dit par le texte (« Il manque 200 € »).

## 2. Couleurs
| Rôle | Valeur | Usage |
|---|---|---|
| Fond de panneau | `#1B2A4E`, transparence 0,15 | Tous les panneaux (bleu nuit translucide) |
| Contour de panneau | `#FFFFFF`, transparence 0,82, 1 px | Détache le panneau de la neige |
| Texte principal | `#FFFFFF` | Montants, titres |
| Texte secondaire | `#C9D6EA` | Détails, notes |
| Succès / gains | `#6EE09A` | Revenu €/min, achat réussi |
| Récompense | `#FFC857` | Bienvenue, gains hors ligne (or) |
| Erreur | `#FF6B6B` | Barre d'accent des refus (jamais en petit texte) |
| Bouton principal | `#1E7B3C`, texte blanc | Valider, Continuer |

Les accents vert, or et rouge de l'Art Bible sont **éclaircis** pour le texte afin de garder un contraste d'au moins 4,5:1 sur le panneau posé devant la neige (estimation calculée, non mesurée en jeu). Le bouton vert est **assombri** pour la même raison (texte blanc ≈ 5:1).

## 3. Typographie
- Police : **Builder Sans** (police Roblox, aucun asset externe) — Bold pour les montants et titres, SemiBold pour le revenu, Regular pour les détails.
- `TextScaled` + `UITextSizeConstraint` sur chaque texte. **Plancher : 14 px**. Plafonds : solde 30, revenu 20, titre de toast 22, détail 17, titre de carte 28, corps de carte 20, bouton 20.
- Montants : toujours `Format.Euros` → `12 450 €` (espace des milliers, symbole après). Revenu : `+1 075 €/min`. Débit : `-150 €`.
- Durées : `Strings.Duration` → `45 s`, `1 min 26 s`, `2 h 05 min`.

## 4. Formes et espacements
- Coins : panneau 12 px, toast 10 px, bouton 10 px.
- Marge depuis la zone sûre : 8 px ; espace entre blocs : 8 px ; marges internes 12 × 6 px.
- Tailles en **Scale** bornées par `UISizeConstraint` (ex. panneau du solde : 28 % × 10 % de l'écran, entre 200 × 58 et 320 × 84 px).
- Cible tactile minimale : **44 × 44 px** (bouton principal : au moins 110 × 44 px).

## 5. Mouvement
- Apparitions courtes (0,18–0,22 s, Quad Out), petites mises à l'échelle (`UIScale` 0,85 → 1). Pas de clignotement.
- Option Roblox « Réduire les animations » (`GuiService.ReducedMotionEnabled`) respectée : affichage direct sans animation.
- Les animations d'interface plus riches seront fournies par l'animation-specialist puis intégrées ici.

## 6. Construction technique
- Un `ScreenGui` par écran : `ResetOnSpawn = false`, `ScreenInsets = CoreUISafeInsets`, `ZIndexBehavior = Sibling`.
- Mise en page par `UIListLayout` + `UIPadding` ; aucune position en pixels absolus sur l'écran.
- Textes dans `src/client/UI/Strings.luau` (localisation future) avec limites de longueur en commentaire.
- Fabriques communes dans `src/client/UI/Components.luau` (Panel, Label, PrimaryButton, Tween).

## 7. États standard
| État | Traitement |
|---|---|
| Chargement | Texte « Chargement… » + ligne secondaire, aucune valeur fictive |
| Succès | Toast barre verte, titre vert, 3 s |
| Erreur / refus | Toast barre rouge, titre blanc explicite, 4,5 s |
| Récompense | Carte avec contour or, bouton « Continuer » |
| Vide | (phase 2+) message court qui dit quoi faire |

## 8. Manette et clavier
- Un seul panneau modal à la fois. Fermeture : bouton, **B** à la manette. Le bouton reçoit la sélection (`GuiService.SelectedObject`) si la dernière entrée est une manette.
- Échap est réservé au menu Roblox : il ne ferme pas nos cartes (décision à revoir si un menu de jeu arrive).
