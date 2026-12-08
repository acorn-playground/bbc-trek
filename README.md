# BBC-Trek

BBC-Trek is a port of [ts-trek](https://github.com/JamesRandall/ts-trek) to the BBC Micro in Mode 1, played with an AMX mouse.

![BBC-Trek on a Master 128: the short range scanner with a warbird's details open](docs/screenshot.png)

## Box and flight handbook

[![BBC-Trek disc box, front and back](output/artwork/BBC-Trek-Box-Preview.png)](output/artwork/BBC-Trek-Box-Preview.png)

The [flight handbook](output/pdf/BBC-Trek-Flight-Handbook.pdf) is a 12-page A5 booklet with illustrated AMX mouse controls, a worked Warbird encounter, warp costs and a command card on the back. To fold a printed copy, use your PDF viewer’s booklet setting with A4 paper and double-sided printing.

[Front cover](output/artwork/BBC-Trek-Box-Front.png) · [Back cover](output/artwork/BBC-Trek-Box-Back.png) · [3D box (GLB)](output/artwork/BBC-Trek-Box.glb) · [Apple Quick Look (USDZ)](output/artwork/BBC-Trek-Box.usdz)

## Build

    tools/build.sh

This needs Python 3 with Pillow, and the BeebAsm that ships with MacBeeb (or set `BEEBASM`).
It produces `build/trek.ssd` (boot with SHIFT-BREAK) and `build/trek.sym`, debugger labels for MacBeeb.

## Machines

- **Master 128**, or any **BBC Model B/B+ with 32K of sideways RAM**: the same disc runs on both.
  The loader finds two free sideways RAM banks on its own.
- A plain 32K Model B is planned as a separate build.

## Layout

| Path | Contents |
|---|---|
| `src/defs.asm` | memory map, hardware, zero page |
| `src/loader.asm` | finds sideways RAM, loads BANK and CORE |
| `src/core/` | low memory (&0E00-&27FF): interrupts, AMX mouse, graphics, text, maths, pointer, bank switching |
| `src/game/` | game rules: galaxy, turns, warp/impulse, repair, docking, sensors (core) and combat (bank A) |
| `src/common/` | font, widgets and formatting, copied into both sideways RAM banks at the same address |
| `src/bank/` | bank A: the main game screen, input, effects, popovers |
| `src/overlay/` | bank B: long range scanner, status, logs, menu, game over (reports choices back to bank A) |
| `tools/checkbanks.py` | build check: bank B code must not use bank A labels |
| `assets/font.txt` | hand-drawn Orbitron-style pixel font |
| `assets/*.png` | the original game's board pieces and title ship, converted by `tools/mkassets.py` |
| `tools/mkassets.py` | generates font, sprites, title image and dial data into `build/` |

## License

BBC-Trek is released under the [MIT License](LICENSE).
