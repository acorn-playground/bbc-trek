#!/bin/sh
# Builds build/trek.ssd (boots with SHIFT-BREAK)
set -e
cd "$(dirname "$0")/.."
BEEBASM="${BEEBASM:-/Applications/MacBeeb.app/Contents/MacOS/beebasm}"
python3 tools/mkassets.py
python3 tools/checkbanks.py
"$BEEBASM" -i src/trek.asm -do build/trek.ssd -opt 3 -title BBCTREK -boot LOADER -v -d -labels build/labels.txt > build/trek.lst 2>&1 || { grep -iA3 error build/trek.lst; exit 1; }
grep -E "^(Core|Bank|Zero|State)" build/trek.lst || true
# Convert BeebAsm's label dump into "name = $1234" lines for the emulator's debugger
python3 -c "
import re,sys
t=open('build/labels.txt').read()
open('build/trek.sym','w').write(''.join('%s = \$%04X\n'%(n,int(v)) for n,v in re.findall(r\"'(\w+)':(\d+)L?\",t)))
"
