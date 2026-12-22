# How Symbols works

While the symbol, tree or mountain brush is in use, the mod looks once a frame
at the symbols just painted, and once more when the mouse button comes up. For
each new one, it reads the land mask where the symbol stands: the middle of the
lowest part of its picture, ignoring empty margins and soft shadows and
following its size, turn and mirroring. Below the map's sea level, or on a
river or lake, the symbol is deleted and left out of the stroke's undo step. If
nothing is left, there is no undo step, and redo still works. Past the map's
edge, the nearest point on the map decides.

This happens before the frame is drawn, so the symbol never appears.

Rivers and lakes fade out at their edges. They count as water from a quarter of
full strength, about where they are plain to see.

Each symbol is looked at once, when it is made. Moving a tree into the water
later, or running the map generator, is not affected.

Symbols that weren't painted with the brush, such as ones another mod adds, are
not affected either.

## What was checked, and what wasn't

Checked live with Wonderdraft 1.1.8.2 on macOS and Windows, with simulated mouse
input, and on Windows by hand too:

- Clicks and very quick clicks on land, sea, rivers and lakes; drags and the
  spray brush across a coast.
- Undo and redo of strokes that were partly or wholly taken back.
- A map from the generator, and a stroke cut short by changing tool: nothing
  that was already there is removed.
- Maps up to 8192 x 4608, a second map in one session, and saving and reopening.
- The largest spray: 2 to 4 ms more per frame on the large map.

Untested:

- Linux.
- Custom asset packs.
