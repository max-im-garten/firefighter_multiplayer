# Working on this project

A 3D first-person multiplayer party game about a volunteer fire brigade. Sister game of "Drop Everything!" (`max-im-garten/firefighter_game`): same town, same people, same equipment, same feeling. Funny, not serious. The world is modelling clay like in a stop-motion film; fire, smoke and water look realistic. One look only, no switchable art styles. Before you make anything visible, read `docs/CLAY.md`.

## Platform: Linux first

Build, test and release for **Linux only** for now. Windows comes later (and perhaps Steam). Do not spend time on Windows builds yet, but do not use anything that exists only on Linux either.

## Subtasks: use subagents with a fitting model

Hand subtasks to subagents whenever that is feasible, and choose the model by how hard the task is:

- **Small, fast model:** clear, mechanical work. Finding code, running tests and reporting the results, taking screenshots, simple text changes.
- **Middle model:** normal, well-described work. One training level, one test, one prop, one sound, updating the docs.
- **Strongest model:** hard work. Changes to the fire simulation or the networking, bugs without a known cause, design decisions, reviews of large changes.

Run agents at the same time when their tasks do not touch the same files. Give each one the files, the goal and how to check the result. Check their work before you commit it. Very small steps are quicker without an agent.

## Rules for the code

- Godot 4.8, GDScript, renderer "Compatibility" (runs on old laptops). No add-ons.
- Everything is made by code: models, sounds, pictures. Clay models come from Python code in `models/` (Blender as a Python module) and are saved in `assets/clay/`; never edit those files by hand. Simple props are kneaded in the running game (`src/clay.gd`).
- A mechanic belongs to a thing, never to a level. A level only says what stands where and what the steps are.
- The host decides about fire, hoses, tank and steps. Every player decides about their own movement. See `docs/DESIGN.md`.
- Numbers that decide how fire and water feel live in `src/tune.gd`, nowhere else. They show up in the tuning panel (F3) by themselves.
- Controls are the same as in "Drop Everything!": E for the world, hold E to take apart, click or F for the tool, mouse wheel or R to adjust it.
- Controllers must work for everything new.

## Checking

`tools/check.sh` runs all tests without a window. `tools/shots.sh` takes pictures, `tools/pic.sh look 1280x720 --from=x,y,z --to=x,y,z` a single one from anywhere in seconds. `tools/film.sh <folder> <part>` films the test stage. `tools/build.sh` makes the Linux build in `dist/`.
