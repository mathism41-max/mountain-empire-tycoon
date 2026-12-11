"""Verification statique S3-27 : seules les raisons cumulees de PromptGate coupent les invites de proximite.

Proprietaire : qa-engineer. Origine : docs/reports/qa-relecture-correctifs-2026-12-11.md (relecture de S3-27).
Lancement (racine du depot) :  py -3 -I tests/integration/check_prompt_gate.py

Regle (src/client/Controllers/PromptGate.luau) : tout code qui veut couper les invites appelle
PromptGate.Set(raison, true / false) et n'ecrit JAMAIS ProximityPromptService.Enabled lui-meme. Sinon un systeme
peut rallumer les invites pendant qu'un autre les veut coupees (ou les laisser coupees pour toujours).
Codes de sortie : 0 = conforme, 1 = ecriture interdite trouvee, 2 = erreur du script (chemin, auto-test).
"""

import pathlib
import re
import sys

ALLOWED = {"client/Controllers/PromptGate.luau"}

# Ecriture directe (ProximityPromptService.Enabled = ...) ou par un alias local du service (pps.Enabled = ...).
SERVICE_ALIAS = re.compile(r"local\s+(\w+)\s*=\s*game:GetService\(\s*[\"']ProximityPromptService[\"']\s*\)")
DIRECT_WRITE = re.compile(r"ProximityPromptService\s*\.\s*Enabled\s*=(?!=)")


def writes_in(text: str) -> list[int]:
    lines: list[int] = []
    aliases = set(SERVICE_ALIAS.findall(text)) - {"ProximityPromptService"}
    alias_writes = [re.compile(rf"\b{re.escape(a)}\s*\.\s*Enabled\s*=(?!=)") for a in aliases]
    for number, line in enumerate(text.splitlines(), start=1):
        code = line.split("--", 1)[0]
        if DIRECT_WRITE.search(code) or any(p.search(code) for p in alias_writes):
            lines.append(number)
    return lines


def self_test() -> None:
    bad = 'local P = game:GetService("ProximityPromptService")\nP.Enabled = false\n'
    good = "-- ProximityPromptService.Enabled = false (commentaire)\nif ProximityPromptService.Enabled == true then end\n"
    direct = "ProximityPromptService.Enabled = saved.prompts\n"
    assert writes_in(bad) == [2], writes_in(bad)
    assert writes_in(good) == [], writes_in(good)
    assert writes_in(direct) == [1], writes_in(direct)


def main() -> int:
    try:
        self_test()
    except AssertionError as error:
        print(f"[prompt-gate] auto-test en echec : {error}")
        return 2
    root = pathlib.Path(__file__).resolve().parents[2] / "src"
    if not root.is_dir():
        print(f"[prompt-gate] dossier introuvable : {root}")
        return 2
    found: list[str] = []
    scanned = 0
    for path in sorted(root.rglob("*.luau")):
        scanned += 1
        relative = path.relative_to(root).as_posix()
        if relative in ALLOWED:
            continue
        for number in writes_in(path.read_text(encoding="utf-8")):
            found.append(f"{relative}:{number}")
    if found:
        print("[prompt-gate] ecriture directe de ProximityPromptService.Enabled hors de PromptGate :")
        for entry in found:
            print(f"  {entry}")
        return 1
    print(f"[prompt-gate] OK : {scanned} fichier(s), aucune ecriture directe hors de PromptGate")
    return 0


if __name__ == "__main__":
    sys.exit(main())
