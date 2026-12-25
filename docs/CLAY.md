# How our clay looks

One page. Everything solid follows it. The mockups it comes from are in the git history (`mockups/clay`, commit 8904b36 and before).

**The idea:** a stop-motion film set. Somebody has kneaded all this by hand, moves it a little and takes the next picture. Fire, smoke and water are the only real things on the set.

## Rules

1. **Kneaded, not built.** No straight edge, no perfect circle, no sharp corner. Edges are at least 2 cm round, a wall bends by 1 to 2 cm.
2. **Fat and simple.** Few big shapes. What is thinner than a finger (3 cm) gets thicker or goes away. Details are rolled sausages, squashed balls or flat patches pressed on top: buttons, letters, eyebrows, stripes.
3. **One lump, one colour.** Clay is not painted. Another colour is another piece, and you see where it was pressed on.
4. **Thumb prints** come from the shader by themselves, always in the same real size (a thumb is about 14 cm wide on our scale: the figures are puppets).
5. **Faces make the joke.** Big nose, ball eyes close together, rolled eyebrows, mouth as a replacement part. Heads are a third of the height.
6. **Figures move like puppets:** 12 pictures per second, big clear poses, wind up before and swing over after a move. The camera, the player's position, water, fire and smoke stay smooth.
7. **You may see that it is a film set** (lamps, clapperboard, painted sky), but only at the edge.
8. **Burnt clay** goes brown, then black, cracks, glows in the cracks, sags, crumbles. **Wet clay** is darker and shiny.

## Colours

| Use | Colour |
|---|---|
| Uniform | navy `#3a5684`, hem `#f0bd3c`, stripes `#f1e2c0` |
| Boots, tyres, handles | `#3a3134` |
| Truck, helmets, noses | red `#c8372b` |
| Metal | brass `#e0ab3a`, steel `#c5cbca` |
| Hose | blue `#3f8fc4` with cream rings `#f1e2c0` |
| Wood | `#c58d52` |
| Gloves | `#f0bd3c` |

White is always cream. Black is always dark brown. Fire is the brightest and most orange thing in every picture, so nothing big is orange.

## Light

One big warm lamp from the front left, a weak cool one from the other side, soft shadows, painted sky (`src/style.gd`, `shaders/sky.gdshader`).

## How to make a new thing

- **Simple prop:** in the game with the kit in `src/clay.gd`: `Clay.slab()`, `Clay.lump()`, `Clay.sausage()`, `Clay.add()`. No files.
- **Something with character** (people, truck, animals): with Blender from Python code in `models/`, which writes a `.glb` into `assets/clay/`. Load it with `Clay.model("name")`. Never change a `.glb` by hand, change the code.
- Things that burn get their own material: `Clay.mat({...}, true)`, then set `char_`, `wet` and `ember`.

Budget per picture: 250,000 triangles, a person 16,000, a big prop 10,000, a small one 1,500.

### Building the models

Needs Python 3.13, no installed Blender:

```bash
python3.13 -m venv ~/clay && ~/clay/bin/pip install bpy numpy scipy scikit-image trimesh embreex pillow fast-simplification
```

```bash
~/clay/bin/python models/make.py nozzle truck
```

Without a name it builds everything. `models/skin.py` makes the picture with the thumb prints. `tests/look.gd` (through `tools/pic.sh look 1280x720 --from=x,y,z --to=x,y,z`) shows the result in a few seconds.
