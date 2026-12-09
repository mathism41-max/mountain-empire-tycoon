# Telechargement des ressources CC0 validees (DEC-085). Lance avec py -I, hors des dossiers telecharges.
import json, hashlib, os, sys, urllib.request, zipfile, datetime

ROOT = sys.argv[1]
TP = os.path.join(ROOT, "assets", "thirdparty")
UA = {"User-Agent": "MET-asset-fetch/1.0"}
LOG = []

def get(url, headers=None):
    req = urllib.request.Request(url, headers=dict(UA, **(headers or {})))
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()

def save(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)

def ph_texture(aid, maps=("Diffuse", "nor_gl", "Rough")):
    d = os.path.join(TP, "polyhaven", aid)
    assert not os.path.exists(d), d
    info = json.loads(get(f"https://api.polyhaven.com/info/{aid}"))
    files = json.loads(get(f"https://api.polyhaven.com/files/{aid}"))
    save(os.path.join(d, "polyhaven_info.json"), json.dumps(info, indent=1, ensure_ascii=False).encode("utf8"))
    total = 0
    for m in maps:
        e = files[m]["1k"]["png"]
        data = get(e["url"])
        assert hashlib.md5(data).hexdigest() == e["md5"], (aid, m)
        save(os.path.join(d, os.path.basename(e["url"])), data)
        total += len(data)
    LOG.append(dict(src="polyhaven", id=aid, kind="texture", bytes=total, authors=list(info.get("authors", {}).keys()),
                    url=f"https://polyhaven.com/a/{aid}", dir=os.path.relpath(d, ROOT)))

def ph_model(aid):
    d = os.path.join(TP, "polyhaven", aid)
    assert not os.path.exists(d), d
    info = json.loads(get(f"https://api.polyhaven.com/info/{aid}"))
    files = json.loads(get(f"https://api.polyhaven.com/files/{aid}"))
    save(os.path.join(d, "polyhaven_info.json"), json.dumps(info, indent=1, ensure_ascii=False).encode("utf8"))
    g = files["gltf"]["1k"]["gltf"]
    data = get(g["url"])
    assert hashlib.md5(data).hexdigest() == g["md5"]
    save(os.path.join(d, os.path.basename(g["url"])), data)
    total = len(data)
    for rel, e in g["include"].items():
        assert ".." not in rel
        b = get(e["url"])
        assert hashlib.md5(b).hexdigest() == e["md5"], (aid, rel)
        save(os.path.join(d, *rel.split("/")), b)
        total += len(b)
    LOG.append(dict(src="polyhaven", id=aid, kind="model", bytes=total, authors=list(info.get("authors", {}).keys()),
                    polycount=info.get("polycount"), url=f"https://polyhaven.com/a/{aid}", dir=os.path.relpath(d, ROOT)))

def kenney(slug, did):
    d = os.path.join(TP, "kenney", slug)
    assert not os.path.exists(d), d
    import http.cookiejar
    cj = http.cookiejar.CookieJar()
    op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))
    def oget(url, ref=None):
        h = dict(UA)
        if ref:
            h["Referer"] = ref
        with op.open(urllib.request.Request(url, headers=h), timeout=180) as r:
            return r.read()
    page = f"https://kenney.nl/assets/{slug}"
    oget(page)
    link = json.loads(oget(f"https://kenney.nl/download-link/{did}", page))["url"]
    assert link.startswith("https://kenney.nl/download/"), link
    data = oget(link, page)
    zpath = os.path.join(d, f"kenney_{slug}.zip")
    save(zpath, data)
    sha = hashlib.sha256(data).hexdigest()
    ex = os.path.join(d, "extracted")
    with zipfile.ZipFile(zpath) as z:
        names = z.namelist()
        for n in names:
            assert not n.startswith("/") and ".." not in n.replace("\\", "/").split("/"), n
        z.extractall(ex)
    LOG.append(dict(src="kenney", id=slug, kind="pack", bytes=len(data), sha256=sha, files=len(names),
                    url=page, dir=os.path.relpath(d, ROOT)))

if __name__ == "__main__":
    jobs = [("tex", "white_stucco_02"), ("tex", "dark_planks"),
            ("model", "wine_barrel_01"), ("model", "wooden_crate_01"), ("model", "wooden_crate_02"),
            ("model", "wooden_bucket_01"), ("model", "CheeseBox_01"),
            ("kenney", ("holiday-kit", "6173736574732f686f6c696461792d6b6974")),
            ("kenney", ("furniture-kit", "6173736574732f6675726e69747572652d6b6974"))]
    for kind, arg in jobs:
        try:
            if kind == "tex":
                ph_texture(arg)
            elif kind == "model":
                ph_model(arg)
            else:
                kenney(*arg)
            print("OK", kind, arg)
        except Exception as e:
            print("ECHEC", kind, arg, repr(e))
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fetch_log.json")
    with open(out, "w", encoding="utf8") as f:
        json.dump(dict(date=datetime.date.today().isoformat(), items=LOG), f, indent=1, ensure_ascii=False)
    print("log", out)
