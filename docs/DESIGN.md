# How the game works

Working title: **Hold the Hose!** Godot 4.8, GDScript.

## Who decides what

| Thing | Decided by | How the others learn it |
|---|---|---|
| Your movement, view, being knocked over, trousers on fire | your own computer | `Net.push_me` 30 times a second |
| Fire, embers, burnt things | host (`FireSim.step`) | changed spots, 5 times a second |
| Hoses: who holds which, connected, water on, strength | host (`Hoses.ask`) | when something changes, and 20 times a second for a loose, running hose |
| Tank, steps of the level | host | 5 times a second |
| Water drops | everybody works them out alone from hose and view; only the host's drops put out fire, and only your own computer lets drops push you | not sent |

## Files

| File | Content |
|---|---|
| `src/tune.gd` | All numbers that decide how fire and water feel (`Tune`) |
| `src/keys.gd` | Keyboard, mouse, controller (`Keys`) |
| `src/style.gd`, `src/pal.gd`, `shaders/` | Light, sky and materials (`Style`), colours (`Pal`) |
| `src/geo.gd` | Building kit for models (`Geo`) |
| `src/scenery.gd` | Truck, station, houses, trees (`Scenery`) |
| `src/figure.gd` | People (`Figure`) |
| `src/snd.gd` | All sounds, made in code (`Snd`) |
| `src/net.gd` | Hosting, joining, finding games in the local network (`Net`) |
| `src/fire_sim.gd`, `src/fire_view.gd` | Rules of the fire, and how it looks |
| `src/water.gd`, `src/hoses.gd`, `src/rope.gd` | Drops, hoses with two ends, the hose on the ground |
| `src/player.gd`, `src/people.gd` | You, and the other players |
| `src/level.gd`, `src/levels/*.gd` | What all levels share, and the levels |
| `src/hud.gd`, `src/menu.gd`, `src/tuning.gd` | Texts on the screen, menus, tuning panel |

## The look

A toy world in the late afternoon, with realistic fire, smoke and water. There is one look only. (Up to commit "last state with all art styles" there were four more: Toy Box in full sun, Pixel Storybook, Comic, Cardboard.)

- Solid things: `shaders/surface.gdshader`, one shader for everything, can get wet, burn black and glow. Colours from `Pal`, light and sky in `src/style.gd`.
- Flames: `shaders/flame.gdshader`, one soft picture per burning spot, made from moving noise. They overlap and melt together.
- Smoke, steam, spray, sparks, ash: `src/fx.gd` and `shaders/puff.gdshader`. Smoke is lit by sun and fire and drawn from back to front. How long a cloud lives, how big it gets and how it drifts stands in the table `KINDS`.
- Water: `shaders/water.gdshader`, long streaks that tear apart. `src/puddles.gd` makes the ground wet.
- `shaders/haze.gdshader` makes the air above a fire shimmer.
