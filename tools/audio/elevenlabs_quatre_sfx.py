# 4 grands moments (etoile, niveau, tres gros moment, cadeau) : un instrument different chacun, aucun pop (createur, 18/12 au soir).
# Candidats a ecouter : rien sur Roblox. Cle lue dans ELEVENLABS_API_KEY, jamais affichee. Fichier present = pas refait.
import elevenlabs_interface_sfx as base
base.OUT = base.H.parents[1] / "assets/audio/candidats/quatre-elevenlabs"
E = ", acoustic, warm, intimate, close, soft room, high quality cozy winter game sound, no synth, no pop, no hiss, no voice"
base.S.clear()
base.S.update({
    "etoile": ("Soft felt piano playing one quick gentle rising arpeggio, ending on one clear high piano note that rings and fades" + E, 2.2),
    "niveau": ("Mellow French horns playing one short proud rising two note call, long warm second note, distant mountain valley echo" + E, 2.4),
    "gros": ("Soft deep timpani swell into one big warm full orchestra major chord, with a mountain village church bell ringing on top, majestic, triumphant" + E, 3.5),
    "cadeau": ("Small wooden music box playing four delicate rising notes with a light shake of sleigh bells at the start, Christmas present" + E, 1.8),
})
if __name__ == "__main__":
    base.OUT.mkdir(parents=True, exist_ok=True); print("secondes demandees au plus :", round(3 * sum(d for _, d in base.S.values()), 1))
    with base.ThreadPoolExecutor(3) as ex: print("\n".join(ex.map(base.one, [(n, v) for n in base.S for v in (1, 2, 3)])))
