---
name: roblox-ui
description: "Pièges techniques de l'interface Roblox (ScreenGui, zones sûres, barre du haut, mise à l'échelle, focus manette, console et télé, téléphone) pour Mountain Empire Tycoon. À utiliser avec game-ui-design pour coder ou relire un écran, quand une interface est coupée, mal placée, floue, trop petite, quand la manette reste bloquée dans un menu ou qu'un menu s'ouvre deux fois."
---

> **Adaptations Mountain Empire** (copie de `roblox-ui` du dépôt TabooHarmony/roblox-brain, licence MIT, fichier `LICENSE-roblox-brain-MIT.txt` ; lue le 2026-12-09, texte amont daté 2026-11-28). Ce qui change par rapport à l'original, et pourquoi :
> - **Ordre de conception** : l'original part du téléphone (« Design order ~667×375 phone… »). Le projet conçoit **manette PS5 d'abord** (agent ui-ux, D10), puis PC, puis mobile : ordre de contrôle = télé 1080p avec marge d'overscan → PC → tablette → téléphone. Les pièges téléphone restent à vérifier, mais ne décident pas de la mise en page.
> - **Style** : toutes les interfaces suivent le « Carnet d'Émile » (DEC-076, planche 101 : papier crème, cuir, laiton, chiffres dorés, titres manuscrits, tout plus petit que la planche ; zone des boutons Roblox libre en haut à gauche avec Paramètres juste à côté). Cette skill ne donne que la technique.
> - **Pas de marque ni de nom de station** affiché (DEC-050).
> - **Bibliothèques** : Fusion et Fluid (§3) ne sont pas utilisées par le projet ; ne pas les introduire sans décision du Lead. Les modules d'interface vivent dans `src/client/UI/` (propriétaire ui-ux), textes dans les tables `Strings`.
> - **Fonctions bêta** (`ParticleEmitter2D` « UI Particles ») : pas en jeu publié sans vérification de leur statut dans la documentation Roblox.
> - **Inventaire Roblox par défaut** (piège du sac à dos) : sans objet tant que le jeu n'utilise pas d'outils (`Tool`) ; la barre d'objets du bas est la nôtre (DEC-076).
> - **Renvois** : `roblox-input` et `roblox-text` sont importées ; `roblox-performance` → `roblox-performance-review` ; `roblox-studio-mcp` → skills `rbx-*` du serveur MCP Studio (notamment `rbx-device-simulator-lua`).
> - Toute modification du place ouvert dans Studio par MCP demande l'accord du créateur ; les mesures (lecture d'`AbsolutePosition`, captures) n'en demandent pas.
> - Les valeurs marquées « field-measured » viennent des projets de l'auteur amont : à remesurer chez nous. Les valeurs de plateforme datent de fin 2026.
>
> Les règles du projet (`docs/Decisions.md`, `docs/ui/`, `.claude/rules/`) priment sur ce texte en cas de contradiction.

Sources amont : Roblox Creator Docs (input mobile, micro-gamepad, console guidelines, disable UI, GuiService, ScreenGui, StarterGui, PlayerGui, Backpack, GuiNavigationDirection, ContentProvider, TextBox, UIGradient, ParticleEmitter2D, list and flex layouts, clipping), README de Fusion et de Fluid, DevForum (UI particles).

# Roblox UI

## Scope

Any Roblox screen, world or menu UI: placement, scaling, layering, gamepad focus, UI effects. Touch/gamepad bindings and on-screen action buttons: `roblox-input`; UI cost: `roblox-performance`; player text and translation: `roblox-text`.

"Field-measured" = measured in one of the owner's projects; verify on your content. Platform values (insets, top bar, hotbar, console rules) are as of 2026-11.

## Traps and review checklist (symptom -> cause -> fix)

- Cut off / offset on a notched phone -> a ScreenGui's canvas is smaller than the screen: even with `IgnoreGuiInset = true` it defaults to `ScreenInsets = DeviceSafeInsets` (780×360 phone -> 685×338 canvas, field-measured). Lay out on the ScreenGui's `AbsoluteSize`; interactive UI in `CoreUISafeInsets`; crosshair and backgrounds in their own ScreenGui with `None` (§1).
- Overlap maths off by the top bar -> `AbsolutePosition` is measured from below the top-bar inset in **every** ScreenGui, whatever `IgnoreGuiInset` says. Screen Y = `AbsolutePosition.Y + GuiService:GetGuiInset().Y`; compare across ScreenGuis in raw `AbsolutePosition` (Studio-measured).
- Top-centre pill off-centre -> `TopbarSafeInsets` is lopsided (a centred pill sat at 63% of width). Place by `GuiService.TopbarInset`, which changes at runtime (§1).
- Button under the thumb -> lower-left is the thumbstick zone, jump bottom-right, Roblox menu/chat top-left; top-centre is usually free. Place custom touch buttons from the live jump button in `PlayerGui.TouchGui` (§1).
- Overlaps only in play -> overlap comes from state pairs (weapon button + round menu, spectate bar + hotbar, toast + timer). Check every pair that can show together on the smallest phone with touch controls up.
- Text tiny on PC / huge on phone under a `UIScale` stage -> `UITextSizeConstraint` caps are screen pixels and ignore `UIScale` (field-measured, two projects). Scale caps with the stage or drop the constraint. `TextScaled` stops at 100 px.
- Whole screen soft/blurry -> it lives in a `CanvasGroup`, whose texture resolution the quality level caps. Keep screens in a plain `Frame`; reparent into a `CanvasGroup` only for the fade (field-measured). A `UIGradient` on a `CanvasGroup` tints everything inside.
- Controller stuck, or focus jumps to the HUD behind a menu -> no `SelectionGroup` boundary (default `SelectionBehavior` is `Escape`), entry focus on a hidden button, or a top-bar library binding D-pad Up (§2).
- Jump/attack dead after closing a menu on gamepad -> `GuiService.SelectedObject` still set, so gamepad buttons drive UI. Clear it on close; gate gameplay input on it.
- Mobile players in portrait in a landscape game -> `StarterGui.ScreenOrientation` defaults to `Sensor` (portrait allowed). Set `LandscapeSensor` in **every place's** StarterGui (lobby, stages); it only applies on join, so set `PlayerGui.ScreenOrientation` for players already in.
- 4th+ tool missing on phones, 11th+ unreachable on PC -> the default hotbar shows **10 slots on desktop but only 3 on touch devices** (iPhone 13 and iPad 10th gen, both landscape; set at spawn by touch input, not screen width; Studio-verified 2026-11-29), and keys 1-9, 0 reach only 10. For 4+ tools on mobile or 10+ anywhere disable `Enum.CoreGuiType.Backpack` (`StarterGui:SetCoreGuiEnabled`) and build a hotbar + bag; phones need tap-to-pick from a list (field case).
- Console detected wrong -> `GuiService:IsTenFootInterface()` is deprecated and hardcoded `true` on consoles. Layout: `ViewportDisplaySize == Enum.DisplaySize.Large`; controls: `UserInputService.PreferredInput`. TV: inset from every edge (overscan), no chat window, remote = D-pad + centre (`ButtonA`) + back (`ButtonB`).
- Menu opens twice / reopens blank -> a stale close tween's `Completed` ran after reopen. One controller per window, every open path through it, a token that cancels stale tweens, undo list for outside changes (hidden HUD, `TouchControlsEnabled`, mouse) run on close, destroy and respawn. Leak test: descendants back to baseline after 10 open/close cycles, including close mid-tween.
- Outside-click closes the menu when clicking inside -> a plain `Frame` passes input. `Active = true` on the panel, panel above the close button.
- List opens scrolled to the middle -> `UIListLayout.VerticalAlignment = Center` in a `ScrollingFrame`. Use `Top`.
- Kit piece drawn over its own button -> `ZIndexBehavior` differs from the kit's (`Sibling`: children above parent; `Global`: `ZIndex` across the ScreenGui). Match the kit.

## Limits

| Item | Value |
|---|---|
| Phone top bar (`GetGuiInset().Y`) | ~58 px |
| Design order | [MET : ordre du projet = TV 1080p (manette PS5, overscan) → desktop → 1024×768 tablet → phones ; l'ordre amont était] ~667×375 phone, ~780-850 × 360-390 phones, 1024×768 tablet, desktop, TV |
| `UIScale` per object | one applies; remove a kit's own before scaling the same object |
| ~1.4k-instance window built in place vs detached + parent once | 55 ms vs 24 + 17 ms (field-measured) |

## 1. Safe areas and measurement

- `CoreUISafeInsets` avoids cutouts and core UI (docs: use for interactive UI); `DeviceSafeInsets` cutouts only; `None` for non-interactive or true-centre content.
- Top-centre widget: own ScreenGui, `ScreenInsets = None`, `IgnoreGuiInset = true`; Y at the middle of `TopbarInset`, X at screen centre clamped to `TopbarInset.Min.X..Max.X`; re-place on `GetPropertyChangedSignal("TopbarInset")` and resize. Too wide -> drop a chip, never skip the clamp.
- Phone windows go under `TopbarInset.Max.Y`, centred, not slid sideways. `GuiService.TouchControlsEnabled = false` hides thumbstick and jump; restore on close.
- `PlayerGui.TouchGui` has its own insets (field: 685×280 vs a 685×338 HUD): convert before comparing. It can appear after your first layout: re-fit on `PlayerGui.ChildAdded` and when `PreferredInput` becomes `Touch`.
- `Camera:WorldToViewportPoint` matches a ScreenGui with `IgnoreGuiInset = true`. `GetMouseLocation()` includes the inset; `PlayerGui:GetGuiObjectsAtPosition()` expects it removed.
- `BillboardGui` children sized in offset don't shrink with distance and balloon across the screen: use scale + `TextScaled`.

## 2. Gamepad focus

One owner of `GuiService.SelectedObject` per view:
- **Back** unwinds one layer; **exit** restores the opener if visible, else clears. Auto panels never steal focus. Menu keys must `Pass` while any window is open (`roblox-input`).
- `SelectionGained`/`SelectionLost` pass a `GuiNavigationDirection` (`None` when not from navigation): treat as hover. Thin default outline on TV: set `PlayerGui.SelectionImageObject`.

## 3. APIs and quirks models get wrong

- Flex is `UIListLayout.HorizontalFlex`/`VerticalFlex` + `UIFlexItem` (no `UIFlexLayout`). `UIGridLayout` ignores child `Size`, wraps by `FillDirectionMaxCells`. `TextBox`: one deduplicated submit for `FocusLost(enterPressed)` and `ReturnPressedFromOnScreenKeyboard`.
- `UIGradient`: animate `Offset`/`Rotation`, not `Color`/`Transparency` (rebuilds); not on `ScrollingFrame`/`TextBox`; `Radial` ignores `Rotation`; `Type` also `Elliptical`/`Conical`; `TileMode` `Clamp/Repeat/Mirror`.
- `ParticleEmitter2D` (beta "UI Particles", enable in Beta Features) <!-- temporal: 2026-11 -->: `Emit()` works while disabled; `Clear()` removes live particles; `EmissionMode` `Point/BoundingBox`; `TimeScale = 0` freezes for capture. `Size`/`Speed` are offset units: a desktop-sized effect covered half a phone's UI (DevForum), so scale from `AbsoluteSize`.
- Fusion `Hydrate` puts the instance in the scope (cleanup destroys it); Fluid `root()` teardown does not destroy `create()` instances.
- Never `RichText` on player text (tags inject styling).
- Looping tweens with `DelayTime` park at the end between loops. `ViewportFrame` meshes can take seconds to appear after Play.

## 4. Verification

Measure first (`AbsolutePosition`/`AbsoluteSize` of anything that could collide), then screenshot. The built-in Studio MCP's `rbx-device-simulator-lua` skill plus `screen_capture` cover phone, tablet, desktop and console presets and orientations (`roblox-studio-mcp`); confirm `PreferredInput` is `Touch` before judging touch layout. Studio capture missed `BillboardGui`s that a `SurfaceGui` showed (field).
