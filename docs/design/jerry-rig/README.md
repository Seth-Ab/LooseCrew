# Jerry-Rig ship design: the interactive page

A copy of the [Jerry-Rig ship design](https://claude.ai/artifact/72WFgDrHdHpiSunEm8nSAJ) artifact, version `1797994468-a960`. It's pinned here so that work on the ship keeps the same reference if the page changes. [SHIP.md](../../SHIP.md) is the same design in words.

| File | What it holds |
| --- | --- |
| `index.html` | The page and its styles |
| `ship.js` | The ship's geometry, in the game's coordinates (meters, bow −z, port −x, main deck y 0, crew deck y 3.5) |
| `view.js` | The viewer, the room notes, and the engine and gravity numbers |
| `crew.js` | The crew characters who stand in the ship |

To view it, serve this folder and open <http://localhost:8000>:

```sh
python3 -m http.server --directory docs/design/jerry-rig
```

It needs an internet connection: three.js and the Rubik font load from a CDN.

Don't edit these files. To take a newer version of the artifact, replace all four, update the version above, and bring `SHIP.md` in line. The `.gdignore` in the folder above keeps Godot from importing any of this.
