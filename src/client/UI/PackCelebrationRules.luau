--!strict
-- PackCelebrationRules : règles PURES de la célébration du pack « Pionnier » (DEC-107) : déroulé selon le mode calme, cadence de la pluie de pièces, confettis déterministes, touches qui passent. Propriétaire : ui-ux.
-- Aucune Instance, aucun service : lisible par les tests (tests/unit/LaunchShopUi.spec.luau). Vue : UI/PackCelebration.
-- Budget (Art Bible §55.3, PS5 et téléphone) : au plus 48 confettis et 16 pièces, une seule boucle Heartbeat, tout
-- détruit à la fin (≈ 3 s d'animation). Mode calme (Réduire les mouvements de Roblox, ou Confort du joueur) : ni
-- confettis, ni pluie, ni montée de la carte ; la carte apparaît en place, le son reste.

local PackCelebrationRules = {}

export type Plan = {
	confetti: number, -- morceaux de papier qui tombent
	coins: number, -- pièces qui pleuvent sur le solde
	rise: boolean, -- la carte de Steve monte et grandit à l'entrée
	trail: boolean, -- traînée de flocons dorés derrière la motoneige
	autoClose: number, -- secondes : la célébration se ferme seule (le jeu n'est jamais bloqué)
}

export type Piece = {
	x: number, -- départ, part de la largeur (0..1)
	delay: number, -- secondes avant de tomber
	speed: number, -- part de la hauteur par seconde
	sway: number, -- amplitude du balancement (part de la largeur)
	phase: number, -- décalage du balancement (radians)
	spin: number, -- degrés par seconde
	color: number, -- indice dans la palette (1..PaletteSize)
	wide: boolean, -- morceau large ou fin
}

PackCelebrationRules.PaletteSize = 5
PackCelebrationRules.RainSeconds = 0.9 -- toutes les pièces sont parties en moins de 0,9 s
PackCelebrationRules.ConfettiSeconds = 3.2 -- dernier confetti sorti de l'écran

-- Déroulé selon le mode : complet ou calme.
function PackCelebrationRules.Plan(calm: boolean): Plan
	if calm then
		return { confetti = 0, coins = 0, rise = false, trail = false, autoClose = 12 }
	end
	return { confetti = 48, coins = 16, rise = true, trail = true, autoClose = 12 }
end

-- Départ de la pièce `index` (1..count) : réparties sur RainSeconds, un peu plus serrées à la fin (pluie qui
-- s'intensifie). Toujours dans [0, RainSeconds].
function PackCelebrationRules.CoinDelay(index: number, count: number): number
	if count <= 1 then
		return 0
	end
	local share = math.clamp((index - 1) / (count - 1), 0, 1)
	return PackCelebrationRules.RainSeconds * (1 - (1 - share) ^ 1.6)
end

-- Hauteur du son de la pièce `index` : monte d'un ton tous les 4 (au plus 1,5) ; un son sur deux seulement.
function PackCelebrationRules.CoinPitch(index: number): number?
	if index % 2 == 0 then
		return nil
	end
	return math.min(1.5, 1 + (index // 4) * 0.08)
end

-- Petit générateur déterministe (congruence linéaire) : mêmes confettis à chaque lecture (tests, captures).
local function lcg(seed: number): () -> number
	local state = math.floor(seed) % 2147483647
	if state <= 0 then
		state += 2147483646
	end
	return function(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

-- Morceaux de confettis (count au plus 48), déterministes pour une graine donnée.
function PackCelebrationRules.Confetti(count: number, seed: number?): { Piece }
	local random = lcg(seed or 2612)
	local pieces: { Piece } = {}
	for index = 1, math.clamp(math.floor(count), 0, 48) do
		table.insert(pieces, {
			x = 0.04 + random() * 0.92,
			delay = random() * 0.5,
			speed = 0.42 + random() * 0.2, -- le plus lent sort de l'écran avant ConfettiSeconds (spec)
			sway = 0.01 + random() * 0.025,
			phase = random() * math.pi * 2,
			spin = (random() - 0.5) * 540,
			color = 1 + (index % PackCelebrationRules.PaletteSize),
			wide = random() > 0.5,
		})
	end
	return pieces
end

-- Position d'un morceau à l'instant `t` (secondes depuis le début) : (x, y) en parts de l'écran ; y < 0 avant sa
-- chute. Sortie de l'écran quand y > 1,05.
function PackCelebrationRules.PieceAt(piece: Piece, t: number): (number, number, number)
	local elapsed = math.max(0, t - piece.delay)
	local y = -0.05 + elapsed * piece.speed
	local x = piece.x + math.sin(elapsed * 3 + piece.phase) * piece.sway
	return x, y, piece.spin * elapsed
end

-- Touches qui passent ou ferment la célébration (manette, clavier) ; le clic et le toucher passent par les boutons.
local SKIP_KEYS: { [string]: boolean } = {
	ButtonA = true,
	ButtonB = true,
	Return = true,
	KeypadEnter = true,
	Space = true,
	Backspace = true,
}

function PackCelebrationRules.IsSkipKey(keyName: string): boolean
	return SKIP_KEYS[keyName] == true
end

return table.freeze(PackCelebrationRules)
