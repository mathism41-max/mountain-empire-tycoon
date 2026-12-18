# Sons des moments (etoile, niveau, cadeau, station ouverte, embauche, telesiege...) : famille "pop" ronde validee le 18/12.
# Candidats a ecouter : rien sur Roblox. Cle lue dans ELEVENLABS_API_KEY, jamais affichee. Fichier present = pas refait.
# Usage : py -3 tools/audio/elevenlabs_moments_sfx.py [--credits]   (accord du createur : 3 000 credits au plus)
import json, os, sys, urllib.request
import elevenlabs_interface_sfx as base
base.OUT = base.H.parents[1] / "assets/audio/candidats/moments-elevenlabs"
E = ", smooth, round, close, clean, high quality cozy game sound effect, no hiss, no crackle, no paper, no voice"
base.S.clear()
base.S.update({
    "star": ("Three quick round juicy pops climbing in pitch, then one warm soft marimba and glockenspiel note that rings briefly, proud little reward" + E, 1.5),
    "level": ("Cheerful short run of five soft marimba notes climbing quickly, each with a round pop, ending on a warm bright glassy chord, level up" + E, 1.8),
    "gift": ("One round bouncy pop of a gift box lid opening, immediately followed by a few tiny soft glass bell sparkles" + E, 1.2),
    "bell": ("One small warm brass mountain chalet hand bell rung twice softly, mellow, friendly, short ring" + E, 1.6),
    "hire": ("Two friendly soft hollow wooden knocks immediately followed by one round juicy pop" + E, .8),
    "lift": ("One slow gentle creak of an old wooden and steel ski chairlift seat swinging on its cable, soft, low, mellow" + E, 1.6),
    "hop": ("One small soft muffled hop landing in fresh powder snow, light padded thump, single hit" + E, .5),
    "spark": ("A soft cluster of four tiny round glass bell notes rising gently, delicate, warm, magical" + E, 1.0),
    "whoosh": ("One short soft round airy whoosh rising upward, smooth like a thick scarf in the air, gentle" + E, .8),
    "fanfare": ("Joyful tiny fanfare of soft marimba, celesta and round pops, four quick rising notes then one warm full chord, celebration, cozy" + E, 2.2),
})
def credits():
    q = urllib.request.Request("https://api.elevenlabs.io/v1/user/subscription", headers={"xi-api-key": os.environ["ELEVENLABS_API_KEY"].strip()})
    try: r = json.load(urllib.request.urlopen(q, timeout=20)); return f"{r['character_count']} / {r['character_limit']}"
    except Exception as e: return f"illisible ({getattr(e, 'code', type(e).__name__)})"
if __name__ == "__main__":
    print("credits utilises :", credits())
    if "--credits" not in sys.argv:
        base.OUT.mkdir(parents=True, exist_ok=True); print("secondes demandees au plus :", round(3 * sum(d for _, d in base.S.values()), 1))
        with base.ThreadPoolExecutor(3) as ex: print("\n".join(ex.map(base.one, [(n, v) for n in base.S for v in (1, 2, 3)])))
        print("credits utilises :", credits())
