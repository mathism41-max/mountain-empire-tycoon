# Bandeau « Sauvegarde en attente » (relecture QA SAV-02)

Propriétaire : ui-ux · Relecteur : lead-luau-developer · 2026-12-11 · Statut : **généré** (`stylua --check`, `rojo build` des deux projets, `check_top_locals`), spec non lancée. Vu en Play le 2026-12-11 (`docs/reports/img/play-bandeau-sauvegarde.jpg`) : 2e ligne coupée (« Tout est gardé, on ») ; corrigé le jour même (§8), **correctif pas encore revu en Play**.
Code : `src/client/UI/SaveBanner.luau` (affichage), `src/client/UI/SaveBannerRules.luau` (règles pures), `Strings.SaveBanner`, branché dans `UI/Refonte` ; place lue par `RefonteHud.TopRowSlot`. Spec : `tests/unit/SaveBanner.spec.luau`.

## 1. Objectif
Prévenir calmement le joueur quand le serveur n'arrive pas à sauvegarder (panne DataStore), sans l'inquiéter ni bloquer le jeu, puis lui confirmer que c'est réglé.

## 2. Données
Attribut Player `SavePending` (contrat `Types/ClientContract`, posé par `PlayerDataService`) :
| Valeur | Sens | Bandeau |
|---|---|---|
| absent | jamais en attente | rien |
| `true` | 2 écritures ratées de suite | « Sauvegarde en attente » + « Tout est gardé, on réessaie. » (carnet qui se balance) |
| `false` après `true` | rétablie | « Sauvegardé ! » (coche, texte doré) pendant 2,5 s, puis l'onglet rentre |
| `false` à l'arrivée | attente levée avant l'abonnement | rien |
Seule la valeur `true` compte comme « en attente ». Repasser à `true` pendant « Sauvegardé ! » remet le texte d'attente sans sortie ni entrée. Affichage seulement : aucun envoi au serveur.

## 3. Place et règles d'écran
```
[≡ 💬](⚙)  [ (📒) Sauvegarde en attente     ]  [💵 1 250,00 €]   [NIV.] [★ RÉP.]
 PARAMÈTRES [      Tout est gardé, on réessaie. ]   ( 21 SKIEURS )
```
- **Rangée du haut, entre Paramètres (médaillon et étiquette) et la plaque d'argent**, haut aligné sur l'argent, écart de 12 de chaque côté : place vide sur tous les appareils, hors de la zone de jeu, sous la bande où se posent la planche du Réveil, les objectifs, les messages et les annonces.
- **Largeur selon les textes** (`SaveBannerRules.Sizes`, Play du 2026-12-11) : titre et détail tiennent chacun sur **une ligne** (plus de retour à la ligne), à la taille réellement affichée (titre 18, détail 16 en référence, jamais sous 14 px écran). Bandeau complet ≥ 280 × 72 (≈ 308 à la télé, ≈ 340 dans une petite fenêtre) ; titre seul ≥ 196 × 40. Rangée assez large : complet ; sinon titre seul ; sinon sous la bande du haut, jamais plus large que l'écran (le texte rétrécit alors). Moins : bandeau complet centré sous la bande du haut (repli rare ; il peut alors croiser une annonce du serveur ou un message, qui passent devant).
- HUD caché par une fenêtre : la place mesurée avant reste. Cinématique : bandeau caché (`SaveBanner.SetSuppressed`), l'état continue.
- **Ne bloque jamais** : rien de sélectionnable (aucun `SelectedObject`, aucun focus manette), aucune entrée captée, `DisplayOrder` 8 : au-dessus du HUD (7), sous les annonces (9) et sous toutes les fenêtres et menus (12 et plus).
- Zone sûre : `Components.scaledScreen` (`CoreUISafeInsets`, référence 1280 × 720, réglage Taille d'interface) ; plafonds de texte suivis par `TextCaps.Follow`.
- Style Carnet (DEC-076) : onglet de cuir surpiqué, disque de papier avec l'icône du carnet (`Icons` « Notebook », puis « Check »), titre manuscrit (Kalam, fil sur cuir 5,9:1), détail en Builder Sans, « Sauvegardé ! » en or sur cuir (4,6:1). Jamais la couleur seule : texte et icône changent.

## 4. Mouvement (skill motion-design, « Premium calme »)
| Moment | Animation | Réduire les mouvements / Confort |
|---|---|---|
| Entrée | l'onglet glisse de derrière la rangée du haut (découpe), 0,25 s, Quint Out | apparaît sur place |
| En attente | seul élément qui respire : le carnet se balance de ±5°, 1,2 s, Sine InOut | immobile |
| Rétablie | coche qui pointe (échelle 0,75 → 1, Back Out 0,25 s) + petit bruit de page (`UiTab`, volume 0,35, Interface) | coche sans pointe, son gardé |
| Sortie | l'onglet rentre, 0,18 s, Quad In | disparaît sur place |
Aucun son à l'entrée (ne pas alarmer). Jeton d'annulation : une sortie en cours est annulée par une nouvelle attente.

## 5. Textes (`Strings.SaveBanner`)
`Pending` « Sauvegarde en attente » (≤ 22), `PendingDetail` « Tout est gardé, on réessaie. » (≤ 34), `Saved` « Sauvegardé ! » (≤ 14). Ton calme et rassurant, dans la voix de la station ; pas de « ne quitte pas » (le serveur réessaie aussi après le départ, SAV-02).

## 6. Essai dans Studio
1. Play (Studio, store de test), barre de commande en contexte **Server** : `game:GetService("ServerScriptService").MET_Debug:Invoke("SaveFail", true)`, puis attendre **2 sauvegardes automatiques** (une toutes les 120 s : jusqu'à 4 min) : le bandeau sort entre Paramètres et l'argent.
2. `…MET_Debug:Invoke("SaveFail", false)` puis attendre la sauvegarde suivante (≤ 120 s) : « Sauvegardé ! » 2,5 s, puis l'onglet rentre. `…:Invoke("SaveHealth")` montre l'état côté serveur.
3. Sans panne, côté client : `SaveBanner.Preview(true)` / `Preview(false)` (module `StarterPlayerScripts.Client.UI.SaveBanner`).
4. Mesurer (`AbsolutePosition` / `AbsoluteSize` de `MET_SaveBanner.Root.Slot` contre Paramètres et `MET_Carnet…` argent) : télé 1080p, PC 1080p barre de Roblox, téléphone paysage, Taille d'interface 200 %. Ouvrir une fenêtre : elle passe devant, la manette ne sélectionne jamais le bandeau. Réduire les mouvements : aucun glissement.

## 7. Veille (sans rien copier)
Grands jeux console : petite icône d'écriture discrète dans un coin, texte seulement en cas d'échec ; jeux Roblox : rarement un indicateur, souvent une alerte plein écran à la sortie. Propositions classées pour le créateur :
1. (petit) Dans le menu Roblox ouvert (Échap / Options) pendant une attente, rien à faire : le serveur réessaie 8 min après le départ (SAV-02).
2. (moyen) Ligne « Dernière sauvegarde : il y a 1 min » dans Paramètres > Compte (demande un attribut d'heure au Lead).
3. (moyen) Vibration courte à « Sauvegardé ! » sur manette (DEC-110) : non faite pour rester discret ; à trancher.

## 8. Correctif du 2026-12-11 (texte coupé)
Capture du Play (fenêtre 1734 × 584, échelle 0,81) : le détail « Tout est gardé, on réessaie. » passait sur 2 lignes dans une boîte de 36 de haut ; le plancher de lisibilité (14 px écran, `Components.MinText`) empêchait `TextScaled` de rétrécir, donc la 2e ligne était coupée. Correctif : titre et détail sur une ligne (`TextWrapped = false`), boîtes 30 et 28 de haut, et largeur calculée d'après la longueur des textes et l'échelle (`SaveBannerRules.Sizes`, largeur moyenne d'un caractère 0,56 × taille pour le manuscrit, 0,5 pour Builder Sans), passée à `SaveBannerRules.Place`. Toujours dans la rangée du haut (la place mesurée sur la capture fait ≈ 560 de référence entre Paramètres et l'argent). Estimation de largeur : à confirmer en Play (mesurer `MET_SaveBanner.Root.Slot.Tab.Detail.TextFits`).
