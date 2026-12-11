# Test manuel : aurore boréale et son bandeau (Play à 2 joueurs)

QA Engineer, 2026-12-11 · Pour : Studio Director (Play dans Studio, **place de test MET_Sandbox**, store `MET_PlayerData_DEV`) · Code : `ItemsV7Service` (aurore, `ConsumableUse`), `ChestBonusService` (aurore offerte), `ConsumablesController`, `UI/PotionsWindow`, `UI/ConsumablesHud`, `UI/PotionsRules`, `UI/ServerBannerRules` · Spec : `docs/design/COFFRES_V7.md` §4, `docs/design/BONUS_COFFRES.md` · Rapport : `docs/reports/qa-itemsv7-2026-12-11.md` · Statut : **non exécuté** (procédure).

Valeurs de la Config au 2026-12-11 : aurore 10 min (`AuroraMinutes`), ciel calme 20 min après (`AuroraServerCalmMinutes`), recharge du propriétaire 4 h (`AuroraRechargeMinutes`).

## Préparation

1. Studio, onglet **Test** : **« Clients et serveur »**, **2 joueurs** (`Player1`, `Player2`). Ouvrir la console **serveur** et la barre de commande de **chaque client**.
2. Serveur :
   ```lua
   local D = game:GetService("ServerScriptService").MET_Debug
   D:Invoke("ItemsV7On", true, "Player1")
   D:Invoke("ItemsV7On", true, "Player2")
   D:Invoke("GiveItem", "SkyAurora", "Player1")
   D:Invoke("AuroraReset", "Player1")
   ```
   Attendu : chaque réponse `ok = true`. Sur le client 1 : `game.Players.LocalPlayer:GetAttribute("AuroraOwned") == true` (au plus 2 s).
3. Mouchards (chaque client) :
   ```lua
   local R = game.ReplicatedStorage:WaitForChild("Remotes")
   R.ActionResult.OnClientEvent:Connect(function(r)
       if r.action == "ConsumableUse" then print("[QA] ConsumableUse", r.ok, r.error, r.item, r.endsAt, r.waitSeconds) end
   end)
   for _, n in { "AuroraUntil", "AuroraCalmUntil", "AuroraOwner" } do
       workspace:GetAttributeChangedSignal(n):Connect(function() print("[QA]", n, workspace:GetAttribute(n)) end)
   end
   ```
4. RunAll d'abord : `require(game.ServerStorage.UnitTests.RunAll)()` (attendu : 0 échec, `PotionsUi.spec`, `ConsumableView.spec`, `ItemsV7.spec`, `ChestBonus.spec`, `V1Offline.spec` compris).

## TC-AUR-01 · Player1 lance l'aurore, Player2 voit le bandeau

Étapes :
1. Client 1 : Boutique (Rond droit / R) → L1 / R1 jusqu'à l'onglet **Potions** → ligne **Aurore** → « Lancer » (Croix).
2. Regarder les 2 écrans pendant 3 s. Capturer l'écran 2.

Attendu :
- Client 1 : `[QA] ConsumableUse true nil SkyAurora <endsAt>` ; notification de réussite ; son « BoostOn » ; **pas** de bandeau « lancée par » pour lui-même ; pastille « Aurore » en haut à droite (liseré bleu nuit qui respire ; fixe si « Réduire les mouvements »).
- Client 2 : en moins d'1 s, bandeau du serveur **« Aurore lancée par Player1 »** (genre `Aurora`, nom écrit) ; pastille « Aurore » ; aucune action demandée.
- Les 2 clients : `AuroraUntil` = heure serveur + 600 (± 1), `AuroraCalmUntil` = `AuroraUntil` + 1 200, `AuroraOwner = "Player1"`.
- Serveur : `D:Invoke("ItemsV7", "Player1").auroraNext` ≈ `now + 14 400`.

## TC-AUR-02 · Une seule aurore par serveur (Player2 refusé sans rien dépenser)

1. Serveur, aurore de Player1 en cours : `D:Invoke("GiveItem", "SkyAurora", "Player2")` seulement. **Pas** d'`AuroraReset` ici : il libérerait aussi le ciel du serveur.
2. Client 2 : Potions → Aurore → « Lancer ».

Attendu : refus local ou serveur « Une aurore brille déjà sur le serveur : profites-en ! » avec le temps restant ; `D:Invoke("ItemsV7", "Player2").auroraNext == 0` (charge **non** dépensée) ; aucun 2e bandeau.

## TC-AUR-03 · Recharge du propriétaire

1. Client 1 : relancer l'aurore (même ligne).

Attendu : « Ton aurore se recharge : elle revient dans 3 h 59 » (ou équivalent) ; `auroraNext` inchangé ; rien n'est envoyé si la vue locale refuse déjà (pas de ligne `[QA] ConsumableUse`), sinon `ok = false, error = Recharging, waitSeconds ≈ 14 3xx`.

## TC-AUR-04 · Fin de l'aurore et ciel calme

1. Attendre 10 min (ou passer au TC suivant et revenir).
2. À la fin : pastille retirée sur les 2 clients ; `AuroraUntil = 0`.
3. Client 2 (qui possède l'aurore depuis TC-AUR-02) : « Lancer ».

Attendu : « Le ciel se repose après l'aurore : réessaie dans 19 min » (environ) ; charge non dépensée. Puis `D:Invoke("AuroraReset", "Player2")`, relancer : réussite, et cette fois le bandeau **« Aurore lancée par Player2 »** apparaît sur le client 1.

## TC-AUR-05 · Le propriétaire part pendant l'aurore

1. Aurore en cours lancée par Player1. Fermer le client 1 (quitter).

Attendu côté client 2 : pastille toujours là jusqu'à la fin ; `AuroraOwner` passe à `"?"` dans les 2 s ; aucun nouveau bandeau ; aucune erreur dans la console.

## TC-AUR-06 · Aurore OFFERTE par un coffre et proposition « Utiliser maintenant » (correctif QA)

Préconditions : coffres allumés (`Chests = true`), aurore du ciel libre (`AuroraReset`), Player1 **sans** aurore du catalogue prête (sinon le bonus devient des éclats, raison « Ready »).
1. Serveur : `D:Invoke("ChestOpen", "Glow", 1, "Player1")`, répéter jusqu'à `game.Players.Player1:GetAttribute("AuroraGift") == true` (table `Glow` : 30 % par coffre ; noter le nombre d'essais ; au-delà de 15, marquer **Bloqué**). Pour la rafale de l'étape 2, ouvrir par l'interface (Boutique → Coffres) plutôt que par MET_Debug si la révélation n'est pas jouée.
2. Pendant la révélation, **taper Croix en rafale** (manette) ou Entrée, jusqu'à la fin de l'ouverture, sans s'arrêter, 2 s de plus.
3. Attendre 1 s, puis Croix sur « Utiliser maintenant ».

Attendu :
- Étape 2 : la fenêtre « Utiliser maintenant / Garder » s'ouvre ; **aucune** ligne `[QA] ConsumableUse` tant que la rafale dure moins de 0,6 s après l'ouverture (correctif `PotionsRules.OfferArmed`). Une Croix tapée **après** 0,6 s lance l'aurore : c'est voulu (le joueur a eu le temps de voir la fenêtre). Noter ce qui s'est passé.
- Étape 3 : réussite ; `AuroraGift` passe à `false` ; `D:Invoke("ItemsV7", "Player1").auroraNext` **inchangé** (l'aurore offerte ne touche pas la recharge) ; bandeau « lancée par Player1 » sur le client 2.
- Variante « Garder » (Rond) : fenêtre fermée, `AuroraGift` reste `true`, l'aurore est dans l'onglet Potions.

## TC-AUR-07 · Rafale de demandes (seau, « Busy », pas de double dépense)

1. Serveur : `D:Invoke("AuroraReset", "Player1")`.
2. Client 1 (barre de commande) :
   ```lua
   local R = game.ReplicatedStorage.Remotes
   for _ = 1, 5 do R.ConsumableUse:FireServer("SkyAurora") end
   ```

Attendu : 1 réponse `ok = true`, puis des `ok = false` (`Active`) et au moins une `Busy` (seau de 2 jetons) ; **une seule** aurore (`AuroraUntil` posé une fois, un seul bandeau sur le client 2) ; `auroraNext` posé une fois.

## TC-AUR-08 · Drapeau éteint

1. Serveur : `D:Invoke("ItemsV7On", false, "Player1")` et `D:Invoke("ItemsV7On", false, "Player2")`.

Attendu : pastilles, onglet Potions et bandeau disparaissent ; attributs `AuroraUntil`, `AuroraCalmUntil`, `AuroraOwner` à `nil` (plus aucune dérogation) ; un `FireServer("SkyAurora")` reçoit `ok = false, error = Unavailable` sans rien dépenser.

## Preuves à joindre

Lignes `[QA]` des 2 clients, captures des 2 écrans à TC-AUR-01 et TC-AUR-06, sorties `D:Invoke("ItemsV7", ...)` avant / après, ligne de résultat de RunAll. Reporter le statut (Réussi / Échoué / Bloqué) de chaque TC dans `docs/reports/qa-itemsv7-2026-12-11.md` §6.
