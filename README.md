# Symbols

[![Listed on Cartouche](https://raw.githubusercontent.com/thekannen/cartouche-mods/main/badge.svg)](https://github.com/thekannen/cartouche-mods)

Puts symbols where you want them on your map. Trees and mountains stay out of
the water while you paint, so you can sweep the brush along a coast without
planting a forest in the sea. They can keep clear of your roads too, and symbols
can snap to the middle of your grid's squares or hexes. It also helps with
symbol colors. A mod for Wonderdraft, loaded by
[Cartouche](https://github.com/thekannen/cartouche), a free mod manager.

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

To change what the mod does, open **Symbols** from the **Mods** menu.

![The Symbols panel as it is at first: nine switches under Keep on land, Keep off paths, Grid and Colors, and a slider for the space beside paths.](docs/images/panel.png)

Keep on land:

- **Trees and mountains** (on).
- **Other symbols** (off). Leave it off to place ships.
- **Keep off rivers and lakes too** (on). Turn it off to keep only the sea
  clear.

Keep off paths, both off at first:

- **Trees and mountains**: any that would cover a road, or anything else drawn
  with the path tool, don't appear.
- **Other symbols**: the same for these. Leave it off to put towns on roads.
- **Space beside paths** (0 px). How far the main part of those symbols stays from a
  path's edge, up to 200 map pixels. Grayed out while both switches are off.

![The same tree strokes over two roads, twice. On the left, the forest hides most of both roads. On the right, both roads run through clear strips.](docs/images/paths.png)

The same brush strokes with **Trees and mountains** off (left) and on (right).

Grid:

- **Snap to the middle of a square or hex** (off). Works with all three brushes
  while the map shows a grid. A stroke puts one symbol in each cell; click again
  to add another.
- **Snap the preview too** (on). While snapping is on, the picture under the
  pointer shows where a click would put it. Turn it off to have it follow the
  mouse. Grayed out while snapping is off.

![The same clicks on a hex map, twice. On the left, trees, mountains and castles stand across the lines. On the right, each stands in the middle of its hex.](docs/images/grid.png)

The same clicks with snapping off (left) and on (right).

Colors:

- **Tint symbols on the sea with its color** (off). Some symbols, such as the white
  mountains, take the color of the ground they are painted on. With this on, those
  painted on the sea take the color of the water there. For trees and mountains,
  turn off **Trees and mountains** under Keep on land first: it keeps them off the
  sea.
- **Invert the pictures in the symbol list** (off). Makes black symbols easy to see
  on the dark panel. White ones turn black. Your map doesn't change.

![Part of the list of trees, twice. On the left, black trees are hard to see on the dark panel. On the right, they are white.](docs/images/symbol-list.png)

The symbol list as it is (left) and inverted (right).

If your asset packs have trees or mountains with custom colors, the panels of
those brushes now show the three **Custom Colors** too, so you no longer have to
go to the symbol brush. They are the same three colors. Wonderdraft's own trees
and mountains don't use them, so without such a pack you won't see the row.

Good to know:

- By water, the foot of a symbol decides: a tree by the coast can overhang the
  water, but its trunk stands on land.
- Where a symbol is after snapping decides: one painted on land beside a coast can
  end up in the water, and then doesn't appear.
- In a cell cut off by the map's edge, with its middle off the map, symbols don't
  snap.
- Paths count only while they show: hide the Paths layer to paint over them.
- Draw your roads first. A path drawn later doesn't clear the symbols under it.
- Painting the ground under a symbol with Wonderdraft's ground brush can give it the
  ground's color again.
- Only what you paint with the symbol, tree and mountain brushes is checked.
  Symbols already on the map, moved ones, generated ones and ones another mod
  adds stay as they are.
- Maps need nothing from this mod: they open the same without it.

Help and more detail: [Symbols docs](https://knownframe.com/symbols/docs/).

## What it touches

No network and no accounts. Cartouche remembers the nine switches and the slider in the mod's
own data folder; the mod writes no other files. How it works:
[docs/how-it-works.md](docs/how-it-works.md).

## Supported versions

Wonderdraft 1.1.8.2.

## Develop

Tests run in stock Godot 3.0.6 and Python 3: set `GODOT` to its path, then
`python tools/test.py` and `python tools/check_gdscript.py`.

## License

MIT. See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md).
