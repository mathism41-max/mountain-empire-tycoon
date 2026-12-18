# Liste tous les « Steve » (et « Émile » affiches) du jeu et des documents. Lecture seule ; ecrit docs/narrative/LISTE_STEVE.md.
# Usage : py -3 -X utf8 tools/validation/liste_steve.py
import re, glob, io
from collections import OrderedDict
NAME = re.compile(r'Steve|Émile'); STR = re.compile(r'"((?:[^"\\]|\\.)*)"|`((?:[^`\\]|\\.)*)`')
def code_part(line):  # retire le commentaire final (hors chaines)
    q = None; i = 0
    while i < len(line) - 1:
        c = line[i]
        if q: 
            if c == '\\': i += 1
            elif c == q: q = None
        elif c in '"`': q = c
        elif line[i:i + 2] == '--': return line[:i]
        i += 1
    return line
shown, inner, comments = OrderedDict(), OrderedDict(), {}
for f in sorted(glob.glob('src/**/*.luau', recursive=True)):
    p = f.replace('\\', '/')
    for n, line in enumerate(io.open(f, encoding='utf-8'), 1):
        if not NAME.search(line): continue
        code = code_part(line); hit = False
        for a, b in STR.findall(code):
            s = a or b
            if NAME.search(s):
                hit = True; (shown if re.search(r'[ \'’]', s) or s == 'Steve' else inner).setdefault(p, []).append((n, s))
        if not hit:
            if NAME.search(code): inner.setdefault(p, []).append((n, code.strip()[:110]))
            else: comments[p] = comments.get(p, 0) + 1
docs = {p.replace('\\', '/'): len(NAME.findall(io.open(p, encoding='utf-8').read())) for p in glob.glob('docs/**/*.md', recursive=True)}
docs = {p: n for p, n in docs.items() if n and not p.endswith('LISTE_STEVE.md')}
esc = lambda s: s.replace('|', '\\|').replace('`', "'")
marcel = [(p, n, s) for p, v in shown.items() for n, s in v if 'Marcel' in s]
o = ['# Liste de tous les « Steve »', '', 'Faite par `tools/validation/liste_steve.py` (lecture seule). Statut : **généré**. Rien n\'est changé dans le jeu.', '',
 '## Résumé', '', '| Quoi | Combien |', '|---|---|',
 f'| Textes à relire dans le code (phrases, français et anglais, plus quelques messages internes) | {sum(map(len, shown.values()))} dans {len(shown)} fichiers |',
 f'| Dont phrases qui citent Marcel **et** Steve : à réécrire, jamais à remplacer | {len(marcel)} |',
 f'| Noms internes du code (à garder) | {sum(map(len, inner.values()))} |', f'| Commentaires du code (sans effet pour le joueur) | {sum(comments.values())} |',
 f'| Documents qui en parlent | {len(docs)} |', '', 'Non vus par cette liste : un nom dessiné dans une image ou un modèle 3D, et les textes posés directement dans la place Studio.', '', '## 1. Textes à relire, fichier par fichier', '']
for p, v in shown.items():
    o += [f'### {p} ({len(v)})', '', '| Ligne | Texte |', '|---|---|'] + [f'| {n} | {esc(s)} |' for n, s in v] + ['']
o += ['## 2. Noms internes : ne pas changer', ''] + [f'- `{p}` : lignes {", ".join(str(n) for n, _ in v)}' for p, v in inner.items()]
o += ['', '## 3. Documents', '', '| Document | Fois |', '|---|---|'] + [f'| {p} | {n} |' for p, n in sorted(docs.items(), key=lambda x: -x[1])]
io.open('docs/narrative/LISTE_STEVE.md', 'w', encoding='utf-8', newline='\n').write('\n'.join(o) + '\n'); print('\n'.join(o[:18]))
