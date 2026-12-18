# Sons acheter / construire / ameliorer (18/12) : meme famille "pop" ronde que l'interface validee. Ni papier, ni grain.
# Candidats a ecouter : rien sur Roblox. Cle lue dans ELEVENLABS_API_KEY, jamais affichee. Fichier present = pas refait.
# Usage : py -3 tools/audio/elevenlabs_build_sfx.py
import elevenlabs_interface_sfx as base
base.OUT = base.H.parents[1] / "assets/audio/candidats/construction-elevenlabs"
E = ", smooth, dry, close, clean, high quality cozy game sound effect, no hiss, no crackle, no paper, no voice, no music, no reverb"
base.S.clear()
base.S.update({
    "buy": ("One satisfying round juicy pop immediately followed by one soft warm small bell note, single joyful purchase confirmation" + E, .8),
    "place": ("One soft heavy rounded wooden block set down on packed snow, warm low thump with a round pop on top, single hit" + E, .6),
    "rise": ("Smooth rubbery round swell rising upward for one second then one deep soft wooden thump landing, a toy house popping up into place" + E, 1.4),
    "upgrade": ("Three quick round juicy pops climbing in pitch, last one brightest with a tiny soft glassy shimmer, rewarding level up" + E, .9),
    "ready": ("One gentle round bubble pop with a soft warm marimba note, inviting, light" + E, .6),
})
if __name__ == "__main__":
    base.OUT.mkdir(parents=True, exist_ok=True)
    with base.ThreadPoolExecutor(3) as ex: print("\n".join(ex.map(base.one, [(n, v) for n in base.S for v in (1, 2, 3)])))
