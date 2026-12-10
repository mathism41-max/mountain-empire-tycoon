--!strict
-- WorldPromptRules : règles PURES de l'invite d'action au-dessus de l'objet (UI/WorldPrompt) : quelle invite s'affiche (une seule), où (au-dessus de l'objet ou en bas de l'écran), hauteur du point d'ancrage, appareil d'après PreferredInput. Propriétaire : ui-ux.
-- Spécification : docs/ui/SOUS_TITRES_ET_INVITES.md §2 (demande du créateur après son test PS5 du 2026-12-10 : « ajouter
-- le bouton au-dessus de l'objet, c'est une bonne idée… faut juste pas qu'ils se chevauchent »). Testé par
-- tests/unit/SubtitlesPrompts.spec. Aucune Instance (sauf des types Vector2 / Vector3) : lisible par les tests.

local WorldPromptRules = {}

-- Ordre des propriétaires d'invite = ordre des contextes d'entrée du Lead (Config/InputActions : Interact 1 600 au-dessus
-- de Heritage 1 500, tous deux sur Carré / E). L'invite montrée est TOUJOURS celle que la touche déclenche.
-- « KidPass » (2026-12-10, forfait de l'enfant) : jamais proposé en même temps qu'Interact ou Heritage
-- (KidPassController) ; rangé après eux pour que l'ordre reste écrit, pas laissé à l'ordre d'une table.
WorldPromptRules.Order = table.freeze({ "Interact", "Heritage", "KidPass" })

WorldPromptRules.EdgeShare = 0.05 -- zone sûre de la télévision (5 % de chaque bord)
WorldPromptRules.Hysteresis = 12 -- px : une invite repassée en bas de l'écran ne remonte que bien dégagée
WorldPromptRules.Dwell = 0.3 -- s : un changement de place doit durer ce temps (pas de clignotement)
-- Hauteur du point d'ancrage au-dessus du pied de l'objet (studs) : au-dessus de l'objet, sans monter au toit d'un
-- grand bâtiment (sinon hors de l'écran ou sous la bande du haut).
WorldPromptRules.MinRise = 3.5
WorldPromptRules.MaxRise = 8
WorldPromptRules.Lift = 0.8 -- studs au-dessus du haut de l'objet

export type Mode = "World" | "Screen"
export type Device = "Gamepad" | "KeyboardMouse" | "Touch"

-- Propriétaire de l'invite à montrer parmi ceux qui en proposent une (nil : aucune). `present[owner] = true`.
function WorldPromptRules.Choose(present: { [string]: boolean }): string?
	for _, owner in WorldPromptRules.Order do
		if present[owner] == true then
			return owner
		end
	end
	for owner, on in present do
		if on == true then
			return owner -- propriétaire inconnu de l'ordre : après les connus (jamais deux à la fois)
		end
	end
	return nil
end

-- Rectangle écran de l'invite (pointe en bas au centre posée sur le point projeté).
function WorldPromptRules.Rect(point: Vector2, size: Vector2): (Vector2, Vector2)
	return Vector2.new(point.X - size.X / 2, point.Y - size.Y), Vector2.new(point.X + size.X / 2, point.Y)
end

export type PlaceInput = {
	hasAnchor: boolean, -- l'invite a un objet (sinon : bas de l'écran)
	onScreen: boolean, -- point projeté devant la caméra et dans l'image
	min: Vector2,
	max: Vector2,
	viewport: Vector2, -- taille de l'image dans le repère de AbsolutePosition (barre de Roblox retirée)
	covered: boolean, -- touche un élément du HUD, une bulle, les sous-titres (avec l'hystérésis si déjà en bas)
	enabled: boolean, -- invites au-dessus des objets permises
}

-- Place voulue : au-dessus de l'objet si l'invite entière tient dans la zone sûre TV sans rien toucher, sinon en bas
-- de l'écran (DEC-018 : le joueur voit toujours quoi faire).
function WorldPromptRules.Want(input: PlaceInput): Mode
	if not input.enabled or not input.hasAnchor or not input.onScreen or input.covered then
		return "Screen"
	end
	local edgeX = input.viewport.X * WorldPromptRules.EdgeShare
	local edgeY = input.viewport.Y * WorldPromptRules.EdgeShare
	if
		input.min.X < edgeX
		or input.min.Y < edgeY
		or input.max.X > input.viewport.X - edgeX
		or input.max.Y > input.viewport.Y - edgeY
	then
		return "Screen"
	end
	return "World"
end

-- Place retenue : une nouvelle cible prend tout de suite sa place ; sinon un changement doit durer Dwell secondes.
-- Rend (mode, instant où le souhait actuel a commencé).
function WorldPromptRules.Settle(
	current: Mode?,
	wanted: Mode,
	wantedSince: number?,
	now: number,
	newTarget: boolean
): (Mode, number?)
	if current == nil or newTarget then
		return wanted, nil
	end
	if wanted == current then
		return current, nil
	end
	local since = wantedSince or now
	if now - since >= WorldPromptRules.Dwell then
		return wanted, nil
	end
	return current, since
end

-- Hauteur du point d'ancrage : haut de l'objet + Lift, borné entre pied + MinRise et pied + MaxRise.
function WorldPromptRules.AnchorY(baseY: number, top: number?): number
	local low = baseY + WorldPromptRules.MinRise
	local high = baseY + WorldPromptRules.MaxRise
	if top == nil or top ~= top then
		return low
	end
	return math.clamp(top + WorldPromptRules.Lift, low, high)
end

-- Appareil d'après le nom de UserInputService.PreferredInput (« Gamepad », « MicroGamepad », « Touch »,
-- « KeyboardAndMouse ») ; inconnu : clavier et souris.
function WorldPromptRules.Device(preferred: string?): Device
	if preferred == "Gamepad" or preferred == "MicroGamepad" then
		return "Gamepad"
	elseif preferred == "Touch" then
		return "Touch"
	end
	return "KeyboardMouse"
end

-- Relecture QA S3-7 : Enabled n'est réécrit que si notre souhait diffère de la dernière valeur écrite (jamais à chaque
-- tick : une invite éteinte par un autre module, UiHider, reste éteinte).
function WorldPromptRules.WriteEnabled(written: boolean, wanted: boolean): boolean
	return written ~= wanted
end

-- Changement de Enabled vu par la garde : nil = c'est notre propre écriture (valeur = dernière écrite) ; "Hidden" = un
-- autre module l'a éteinte ; "Shown" = un autre module l'a rallumée (UiHider.End).
function WorldPromptRules.ExternalChange(written: boolean, now: boolean): ("Hidden" | "Shown")?
	if now == written then
		return nil
	end
	return if now then "Shown" else "Hidden"
end

-- Relecture QA S3-9 : glyphe de repli quand Roblox ne donne pas l'image de la touche (GetImageForKeyCode vide). Une
-- forme DESSINÉE (cadres et traits, aucune police) pour les 4 touches de la manette PS5 ; sinon un texte ASCII court
-- (« L1 », « R2 »), présent dans toutes les polices. Jamais un caractère Unicode (« □ » pouvait sortir en carré vide).
export type PadShape = "Square" | "Circle" | "Cross" | "Triangle"
local SHAPES: { [string]: PadShape } = {
	ButtonX = "Square",
	ButtonB = "Circle",
	ButtonA = "Cross",
	ButtonY = "Triangle",
}

function WorldPromptRules.PadFallback(keyName: string): (PadShape?, string)
	local shape = SHAPES[keyName]
	if shape then
		return shape, ""
	end
	local short = string.gsub(keyName, "^Button", "")
	if short == "" or #short > 3 then
		short = "?"
	end
	return nil, short
end

-- Deux rectangles se touchent-ils (agrandis de `margin` px) ?
function WorldPromptRules.Overlap(aMin: Vector2, aMax: Vector2, bMin: Vector2, bMax: Vector2, margin: number?): boolean
	local pad = margin or 0
	return aMax.X > bMin.X - pad and aMin.X < bMax.X + pad and aMax.Y > bMin.Y - pad and aMin.Y < bMax.Y + pad
end

return table.freeze(WorldPromptRules)
