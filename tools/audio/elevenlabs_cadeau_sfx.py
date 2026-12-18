# Cadeau, 2e essai (createur, 18/12 : « pas ouf, a revoir ») : papier qu'on ouvre, puis harpe. Candidats, rien sur Roblox.
import elevenlabs_interface_sfx as base
base.OUT = base.H.parents[1] / "assets/audio/candidats/quatre-elevenlabs"
E = ", acoustic, warm, close, soft room, high quality cozy winter game sound, no synth, no pop, no hiss, no voice"
base.S.clear()
base.S.update({
    "papier": ("Hands quickly unwrapping a Christmas present, crisp thick paper tear and ribbon pulled off, one short gesture" + E, 1.0),
    "harpe": ("Warm concert harp, one quick joyful rising glissando landing on a bright full major chord that rings" + E, 2.0),
    "cordes": ("Small pizzicato string ensemble playing three quick joyful rising notes then one warm full plucked chord that rings, light sleigh bell shake on the last chord" + E, 1.8),
})
if __name__ == "__main__":
    with base.ThreadPoolExecutor(3) as ex: print("\n".join(ex.map(base.one, [(n, v) for n in base.S for v in (1, 2, 3)])))
