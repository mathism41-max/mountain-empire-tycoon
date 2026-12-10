# Forfait de l'enfant (vue de près)

Propriétaire : ui-ux. Statut : `généré` (2026-12-10), non joué. Code : `src/client/UI/KidPassView.luau`, règles pures `src/client/UI/KidPassCardRules.luau` (tests `tests/unit/KidPassCard.spec.luau`), textes `Strings.KidPass`. Contrat inchangé : `src/shared/Types/KidPass.luau` (Lead). Scène et cadence : `Controllers/KidPassController` (Lead).

## 1. Objectif
Monde vivant (DEC-103), approuvé par le créateur : un enfant court vers le joueur et lui montre fièrement son forfait. « Voir son forfait » (Carré / E, ou toucher l'invite) montre la carte de près, quelques secondes, puis l'enfant repart. Aucun effet de jeu.

## 2. Données affichées
| Zone | Texte | Repli |
|---|---|---|
| Bande orange | « Forfait journée » + flocon générique | — |
| Nom (écrit à la main) | prénom de l'enfant (≤ 14 caractères) | « Petit skieur » |
| Station | « La station de {DisplayName} », élidé devant une voyelle (« d'Alex ») | « Ta station » |
| Valable le | « 10 décembre 2026 », « 1er janvier 2027 » (horloge locale) | ligne cachée |
| Bas | code-barres décoratif (même dessin pour un même forfait), pastille « Enfant » | — |

Jamais de logo ni de nom de station réelle (DEC-050). La photo est **vide et stylisée** : ciel pâle, silhouette au bonnet orange à pompon, aucun visage.

## 3. Maquette (pixels de référence 1280 × 720, carte 440 × 290 penchée de -4°)
```
            (voile sombre à 60 % : l'enfant reste visible derrière)
        ┌──────────────────────────────────────────────┐
        │ ❄  FORFAIT JOURNÉE                        ◯  │  bande orange (encre 5,2:1), trou du cordon
        ├──────────────────────────────────────────────┤
        │ ┌────────┐  Nom                               │
        │ │  (•)   │  Léo              (manuscrit, 40)  │
        │ │ /███\  │  Station                           │
        │ │ █████  │  La station de Paul     (22)       │
        │ └────────┘  Valable le                        │
        │             10 décembre 2026        (22)      │
       ▐█▌  ▌▌▐▌▌▐▐▌▌▌▐▌▌▐▌▐▐▌▌▌▐▌        ( Enfant )   │
      ▐███▌─────────────────────────────────────────────┘
      (moufle bleu nuit : pouce devant la carte, manche orange)

                  ( [Rond] Fermer )     aide sur cuir, droite
```

## 4. Actions et navigation
- **Manette (d'abord)** : la carte est choisie à l'ouverture (`GuiService.SelectedObject`, sans contour : seul objet). Rond ferme ; Croix (carte choisie) ferme ; 2e Carré ferme (contrôleur). La sélection précédente est rendue à la fermeture. Les boutons de la manette vont à l'interface : Rond ne fait pas venir la motoneige.
- **Clavier et souris** : Échap (le menu de Roblox s'ouvre et la carte se ferme avec lui), E, Retour arrière (hors zone de texte), clic sur la carte ou le voile. Curseur libéré (`Modal`).
- **Tactile** : toucher la carte ou le voile.
- Fermeture automatique : `ViewMaxSeconds` (contrôleur).

## 5. Invite du bas de l'écran
Quand l'invite flottante ne tient pas au-dessus de l'enfant (`WorldPrompt.IsScreen("KidPass")`), la vue montre une invite papier en bas au centre (même place que celle des vestiges) : prénom en manuscrit, puis glyphe Carré + « Voir son forfait » (clavier : « E : Voir son forfait » ; tactile : le texte seul, l'invite est un bouton). Texte lu dans `WorldPrompt.Get`, toucher = `WorldPrompt.Press` (ajoutés le 2026-12-10). Cachée pendant que la carte est ouverte. `WorldPromptRules.Order` range « KidPass » après Interact et Heritage.

## 6. Mouvement (skill motion-design, matière papier)
- Entrée 0,3 s : la carte monte de 40 px (Quint Out) en se redressant de -12° à -4° et de 0,92 à 1 (Back Out, dépassement léger) ; voile 0,2 s ; l'aide suit 0,1 s après.
- Ambiance (une seule couche) : la main bouge à peine, ±0,8° en 1,7 s (Sine aller-retour).
- Sortie 0,14 s (Quad In) : la carte descend de 24 px.
- « Réduire les mouvements » : carte posée sans mouvement, voile en fondu 0,15 s.
- Sons : `UiOpen`, `UiClose` (les grelots de l'enfant sont joués par le contrôleur).

## 7. États
| État | Rendu |
|---|---|
| Ouverte | carte, voile, aide |
| Données absentes ou absurdes | textes de repli (§2), jamais d'erreur |
| PlayerGui absent | `onClose` rappelé tout de suite (contrat) |
| Rouverte pendant la sortie | animation annulée (jeton), carte remplie à neuf |

## 8. Points à vérifier en Play
1. La rotation du support penche bien la carte, la moufle et la photo ensemble (rotation héritée par les enfants).
2. Rond ferme sans faire venir la motoneige ; Croix sur la carte ferme ; après fermeture, la manette fait de nouveau marcher le personnage (sélection rendue à `nil`).
3. Échap sur PC : le menu de Roblox s'ouvre et la carte est fermée en revenant.
4. Invite du bas : caméra très proche de l'enfant ou enfant en bord d'écran → l'invite papier apparaît, toucher l'ouvre.
5. Lisibilité à 2-3 m sur télé 1080p ; « Réduire les mouvements » activé.
