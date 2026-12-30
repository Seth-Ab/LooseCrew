# Jerry-Rig v2: the page and the layout

The [Jerry-Rig v2 page](https://claude.ai/artifact/Ehf7UJHF5HQpbgxG69Xkkp) as it was when the crew chose it, version `1798532110-2cfe`, and the layout made from it. [SHIP_V2.md](../../SHIP_V2.md) is the same design in words, and it wins where a picture differs.

| File | What it holds |
| --- | --- |
| `index.html`, `img/` | The page and its pictures, rendered in Blender. Don't edit them |
| `layout.py` | Every room, doorway, ladder, terminal and start point in the game's coordinates, the hull's shape, and the checks that they fit together |
| `layout.json` | The same numbers for a script or a test to read. Written by `layout.py` |
| `assets/ship/jerry_rig_v2.json` | The same file again, where the game reads it, because Godot skips this folder. Written by `layout.py` |
| `decks.svg` | The plans of both decks. Written by `layout.py` |

To change the layout, edit `layout.py` and run it with Python 3.8 or later. It needs nothing else:

```sh
python3 docs/design/jerry-rig-v2/layout.py          # check, then write both JSON files, decks.svg and the tables in SHIP_V2.md
python3 docs/design/jerry-rig-v2/layout.py --check  # only check
```

It fails when rooms overlap, a doorway isn't in a wall its two rooms share, a room can't be reached, a loop isn't closed, something reaches out of the hull, or a doorway opens onto a ladder's hole or the cargo lift's place. `tools/v2_test.sh` then measures the ship the game builds from it.

The `.gdignore` in the folder above keeps Godot from importing any of this.
