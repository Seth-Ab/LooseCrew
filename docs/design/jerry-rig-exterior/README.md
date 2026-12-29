# Jerry-Rig exterior: the interactive page

A copy of the [Jerry-Rig exterior](https://claude.ai/artifact/JFEReKBHc1w58UMMNn9eai) artifact, version `1798259142-b9c2`. It's pinned here so that work on the outside of the ship keeps the same reference if the page changes. [SHIP.md](../../SHIP.md#outside) says what's built from it.

**The owner's picks:** hull **Tug**, window **Wheelhouse**, paint **Faded slate**, name **Stencil**. The page opens on other ones, so choose these first. The other options on it aren't part of the design.

| File | What it holds |
| --- | --- |
| `index.html` | The page and its styles |
| `hull.js` | The new outside, all in `build()`, in the game's coordinates (meters, bow −z, port −x, main deck y 0, crew deck y 3.5) |
| `view.js` | The viewer: cameras, light, sky and the panel |
| `ship.js` | The ship as it was before, for **Today** and for the rooms in the see-through views |

To view it, serve this folder and open <http://localhost:8000>:

```sh
python3 -m http.server --directory docs/design/jerry-rig-exterior
```

It needs an internet connection: three.js and the fonts load from a CDN.

Don't edit these files. To take a newer version of the artifact, replace all four, update the version and the picks above, and bring `SHIP.md` in line. The `.gdignore` in the folder above keeps Godot from importing any of this.
