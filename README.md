# Symbols

[![Listed on Cartouche](https://raw.githubusercontent.com/thekannen/cartouche-mods/main/badge.svg)](https://github.com/thekannen/cartouche-mods)

Keeps trees and mountains on land while you paint them, so you can sweep the
brush along a coast without planting a forest in the sea. A mod for
Wonderdraft, loaded by [Cartouche](https://github.com/thekannen/cartouche), a
free mod manager.

Symbols is free and unofficial. It is not made, sponsored or endorsed by the
makers of Wonderdraft.

![The same tree strokes along a coast, twice. On the left, trees stand in the sea. On the right, the forest ends at the shoreline.](docs/images/coast.png)

The same brush strokes with the mod's switch off (left) and on (right).

## Install

1. Install Cartouche.
2. In Cartouche, open **Browse**, find **Symbols** and install it. Or download
   the ZIP from this repository's latest release and unpack it into Cartouche's
   mods folder.
3. Turn it on and start Wonderdraft.

## Use

Paint trees and mountains as usual. Any that would stand in water don't appear,
and undo skips them.

To change what is kept on land, open **Symbols** from the **Mods** menu:

- **Trees and mountains** (on).
- **Symbols** (off): all other symbols. Leave it off to place ships.
- **Keep off rivers and lakes too** (on). Turn it off to keep only the sea
  clear.

Good to know:

- The foot of a symbol decides. A tree by the coast can overhang the water, but
  its trunk stands on land.
- Only what you paint with the symbol, tree and mountain brushes is checked.
  Symbols already on the map, moved ones, generated ones and ones another mod
  adds stay as they are.
- Maps need nothing from this mod: they open the same without it.

Help and more detail: [Symbols docs](https://knownframe.com/symbols/docs/).

## What it touches

No network and no accounts. Cartouche remembers the three switches in the mod's
own data folder; the mod writes no other files. How it works:
[docs/how-it-works.md](docs/how-it-works.md).

## Supported versions

Wonderdraft 1.1.8.2.

## Develop

Tests run in stock Godot 3.0.6 and Python 3: set `GODOT` to its path, then
`python tools/test.py` and `python tools/check_gdscript.py`.

## License

MIT. See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md).
