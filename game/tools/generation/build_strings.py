"""Builds localization/strings.csv from strings_src.py and checks coverage:
every tr("KEY") / translation-key literal used in scripts must exist."""
import csv, os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from strings_src import S

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
out = os.path.join(ROOT, "localization", "strings.csv")
with open(out, "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["keys", "bs", "en"])
    for k in sorted(S):
        w.writerow([k, S[k][0], S[k][1]])
print("wrote", len(S), "keys")
# Coverage check
pat = re.compile(r'"((?:UI|HINT|PROMPT|SET|ACTION|LVL|LVLDESC|WORLD|NAME|BOSS|BARK|CREDITS|COMPANION|SWITCH_DENIED|ABILITY|INPUT|SPLASH|GAME|HUD)_[A-Z0-9_]+)"')
missing = set()
for dp, dn, fn in os.walk(os.path.join(ROOT, "scripts")):
    for f in fn:
        if f.endswith(".gd"):
            for m in pat.finditer(open(os.path.join(dp, f), encoding="utf-8").read()):
                if m.group(1) not in S:
                    missing.add(m.group(1))
for m in sorted(missing):
    print("MISSING", m)
