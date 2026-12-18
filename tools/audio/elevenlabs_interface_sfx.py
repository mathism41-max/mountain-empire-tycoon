# Sons de l'interface (18/12, accord du createur) : meme famille que le "bop" du paiement, ronds, doux, en bois et papier.
# Candidats a ecouter : rien sur Roblox. Cle lue dans ELEVENLABS_API_KEY, jamais affichee. Fichier present = pas refait.
# Usage : py -3 tools/audio/elevenlabs_interface_sfx.py
import importlib.util, os, urllib.error
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
H = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("sfx", H / "elevenlabs_sfx.py"); sfx = importlib.util.module_from_spec(spec); spec.loader.exec_module(sfx)
OUT = H.parents[1] / "assets/audio/candidats/interface-elevenlabs"
END = ", dry, close, clean, high quality cozy game ui sound, no music, no reverb"
S = {
    "confirm": ("One soft round juicy pop, like a small cork leaving a wooden bottle, warm, bright on top, instant attack, very short and satisfying button press" + END, .5),
    "back": ("One soft low round pop going downward, muted cork pushed back into a wooden bottle, gentle, very short" + END, .5),
    "move": ("One single tiny soft tap of a fingertip on a small hollow wooden box, extremely short, delicate, warm" + END, .5),
    "tab": ("One thick paper notebook page flicked quickly, crisp soft paper, one single movement, very short" + END, .5),
    "open": ("Leather notebook cover opened quickly, soft leather and paper lift with a small round pop at the start, upward feeling, short" + END, .6),
    "close": ("Leather notebook closed gently, soft padded paper thump, warm low, one single hit, short" + END, .5),
    "refuse": ("Two quick soft dull knocks on a hollow wooden box, low pitched, second one lower, muted, gentle no, not harsh, no buzzer" + END, .6),
}
def one(job):
    n, v = job; p = OUT / f"{n}_v{v}.mp3"
    if p.exists(): return f"deja {p.name}"
    try: p.write_bytes(sfx.generate(os.environ["ELEVENLABS_API_KEY"].strip(), S[n][0], S[n][1], False, .6)); return f"ok {p.name}"
    except urllib.error.HTTPError as e: return f"ECHEC {p.name} HTTP {e.code} {e.read().decode('utf-8', 'replace')[:200]}"
    except Exception as e: return f"ECHEC {p.name} {type(e).__name__}"
if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(3) as ex: print("\n".join(ex.map(one, [(n, v) for n in S for v in (1, 2, 3)])))
