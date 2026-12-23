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

## Keeping off paths

With these switches on, a new symbol that would cover a path is taken back in the
same way. The path is taken as it is drawn, with its curves, wobble and width. A
symbol covers it when the path crosses the main part of its picture, down to its
foot; the picture's mostly empty edges may touch it. Hidden paths don't count.

Space beside paths is measured in map pixels from the drawn edge of the path to a
box around the main part of the picture. The picture's outer edges can reach a
little into that space, and where a picture doesn't fill the box, the gap looks
wider.

## Snapping to the grid

With this switch on, each new symbol is first moved so that the middle of what
shows of it is in the middle of its grid cell. The cell is the one the symbol was
painted in, and follows the grid's shape, size and offset. Then the checks
above look at it in its new place. If the same stroke already filled the cell,
the symbol is taken back. The undo step gets the new place too, and a symbol
tinted by the ground takes the colour there.

The preview under the pointer is only shown in its cell; painting still goes by
the mouse. With its switch off, the preview follows the mouse as usual.

Nothing moves on a map without a grid, or with the grid hidden, or in a cell whose
middle is off the map, and changing the grid later moves nothing.

## Colors

Symbols on the sea: the mod keeps a small picture of the map's water as it is
drawn, with its texture, its sliders and what was painted on it, and makes a new
one when the water changed. A symbol that takes its color from the ground, and
whose foot is on the sea, gets the color there instead, evened out over a small
area. The undo step gets it too, and the map stores it like any other tint. The
paper effect isn't counted: it is drawn over symbols as well. Rivers and lakes
are part of the land and keep the ground's color. Symbols that are kept on land
never get this far.

Custom colors in the tree and mountain panels are Wonderdraft's own three, shown
in a second place.

Inverting the symbol list swaps light and dark in its pictures and keeps their
hues. Pictures with custom colors stay as they are.

## What was checked, and what wasn't

Checked live with Wonderdraft 1.1.8.2 on macOS and Windows, with simulated mouse
input. Keeping symbols off water was tried by hand on Windows too. The space beside
paths was checked on macOS only.

- Clicks and very quick clicks on land, sea, rivers and lakes; drags and the
  spray brush across a coast.
- Undo and redo of strokes that were partly or wholly taken back.
- A map from the generator, and a stroke cut short by changing tool: nothing
  that was already there is removed.
- Maps up to 8192 x 4608, a second map in one session, saving and reopening, and
  on macOS reloading Wonderdraft's assets.
- The largest spray: 2 to 4 ms more per frame on the large map.
- Snapping on square and hex grids, also after the map was enlarged, scaled and
  cropped; keeping off paths; the colors from the sea.

Untested:

- Linux.
- Custom asset packs, with custom-colored trees or mountains too.
