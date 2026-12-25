# Style mockups

Six completely different looks for the game, to choose one. Each look has its own models, not just other colours. The scene, the cameras and the (realistic) fire, smoke and water are the same everywhere, so that the pictures can be compared.

Each style lives in `mockups/<name>/`: `make.py` builds all models with Blender from code into `out/*.glb`, `world.gd` (extends `MockWorld`) puts them in place and sets sky, light, ground and materials.

    /home/user/tools/py/bin/python mockups/<name>/make.py            builds the models (split into several files if it takes long)
    tools/mockup.sh <name> play,crew,yard 960x540                    takes the pictures: shots/mockups/<name>_<view>.png
    tools/mockup.sh <name> free 960x540 "--from=2,1.5,0 --to=0,1,-3 --fov=30"      a camera of your own, for checking details

The models are not in the repository (`out/` is ignored), build them first. Blender comes as a Python module: `python3.13 -m venv /home/user/tools/py && /home/user/tools/py/bin/pip install bpy numpy scipy scikit-image trimesh embreex pillow fast-simplification`.
This folder is not part of the finished game. When a style is chosen, the other five go.

## The scene (Godot: Y up, metres; looking into the picture is -Z)

| Thing | Where | Must be |
|---|---|---|
| Burning shed | middle (0, 0, -9) | 6 m wide (x -3..3), 5 m deep (z -11.5..-6.5), OPEN FRONT towards +Z, walls 2.8 m high, ridge along Z at about 4.4 m (roof slopes to left and right). The fire burns on the back wall (z -11.2), the right wall (x 2.75) and the right half of the roof, so there must be something there: black, charred boards/bricks/clay near the fire, fresh ones on the left. A few things inside (shelf, crate, tools, a bicycle, whatever is funny). |
| Colleague A, node `play` | (-2.2, 0, -3.4), faces the shed (-Z, a little to the right) | holds a nozzle with both hands, legs apart, leaning back against the push. `nozzle` = tip of that nozzle in world coordinates: water starts there. A hose runs from the nozzle along the ground to the truck. |
| Colleague B, node `play` | (3.7, 0, -3.6), seen half from behind and the side | does something silly, for example toasts a sausage on a long fork at the fire, naps in a deck chair, films it with a phone |
| Portrait, node `crew` | two people at (-0.75, 0, -2.6) and (0.8, 0, -2.9), facing the camera at (0.1, 1.45, 1.35) | the most important picture for the character style. Two clearly different characters (body, face, helmet colour), funny poses or faces. NOT the same pose twice. Waist to helmet fills the picture, feet just visible or cut off. |
| Your own hands, node `hands` | hung on the camera (looks along -Z, right is +X) | two gloved hands and sleeves holding the nozzle, lower right part of the picture, about a third of its width; nothing closer than 0.15 m. `my_nozzle` = tip, seen from the camera, about (0.32, -0.22, -0.95), pointing to the middle of the shed |
| Fire truck | about (-7.6, 0, -5.5), front turned towards the camera and to the right (yaw about 35) | the pride of the brigade, about 6 to 7 m long, ladder on top, blue lights, hose connection |
| House | (8.5, 0, -20) | a home of this world, about 7 m wide |
| Also | around | 5 to 8 trees or whatever grows here, a fence or border, a hydrant at (4.6, 0, -1.6), a horizon: hills, a village, a wall, whatever the world ends with. No empty grey horizon. |

Cameras: `play` from (1.1, 1.65, -0.6) to (0.1, 1.95, -9), 72 degrees. `crew` from (0.1, 1.45, 1.35) to (0.05, 1.12, -3), 40 degrees. `yard` from (9, 4.4, 9) to (-1.4, 1.3, -6.5), 55 degrees. People are 1.7 to 1.9 m tall (a style may squash that to about 1.5).

A Blender model looks towards -Y and stands on z = 0; in Godot it then looks towards +Z (to the camera). `put(file, position, yaw, size, parent)`.

## Rules

- It is a funny party game about a clumsy volunteer fire brigade. Fun first, in every style.
- Everything is made by code. No downloaded models, textures or fonts.
- It must run in the game's renderer (Godot 4.8 "Compatibility") on an old laptop: whole scene under 250,000 triangles (realistic: 400,000), use `many()` for things that repeat. No screen-space effects, they do not exist there. `bake_ao()` in the kit gives soft contact shadows for free: use it on everything.
- Do not change anything outside your own folder. No git. The fire, smoke and water are given.
- Shadows of the sun reach 45 m. The sun should come from behind the camera on the left or right, so that faces are lit in `crew`.
