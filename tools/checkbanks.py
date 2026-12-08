"""Fails the build if bank B code refers to a label that only exists in bank A
(bank A is paged out while bank B runs). Constants (NAME = value) are fine."""
import glob, re, sys

BANK_A = glob.glob("src/bank/*.asm") + ["src/game/combat.asm", "build/sprites.asm", "build/dial.asm"]
BANK_B = glob.glob("src/overlay/*.asm")
label = re.compile(r"^\.(\w+)", re.M)

def strip_comments(text):
    return "\n".join(line.split("\\")[0] for line in text.splitlines())

a_labels = set()
for f in BANK_A:
    a_labels |= set(label.findall(open(f).read()))
bad = []
for f in BANK_B:
    text = strip_comments(open(f).read())
    for n, line in enumerate(text.splitlines(), 1):
        for word in re.findall(r"\b[a-z_][a-z0-9_]*\b", line):
            if word in a_labels:
                bad.append(f"{f}:{n}: '{word}' is in bank A")
if bad:
    print("\n".join(bad))
    sys.exit(1)
