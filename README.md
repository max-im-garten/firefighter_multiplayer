# Hold the Hose!

A silly first-person party game about a volunteer fire brigade, for a few friends in one team. Sister game of "Drop Everything!". Linux for now.

![Burning clay sculptures on the test stage](docs/stage.jpg)

## Play

Unpack `hold-the-hose-linux.tar.gz` and start `hold-the-hose.x86_64`. Nothing to install.

- **Alone:** "Play alone".
- **Together, same network:** one player presses "Host a game for friends", the game shows up in everybody else's menu.
- **Over the internet:** the host forwards port 24680 (UDP) in the router, the others type the address.

| | Keyboard and mouse |
|---|---|
| Walk, run, jump, crouch | WASD, Shift, Space, Ctrl or C |
| Take, connect, press, hold on to a friend | E |
| Take apart, lay down | hold E |
| Water on or off | click or F |
| Water strength | mouse wheel or R |
| Let the hose fall | Q |
| Shout | G |
| Look at yourself from outside | V |
| Tuning panel for fire, water, hose and clay | F3 |

A controller works, too.

## Work on it

Godot 4.8. `tools/check.sh` runs the tests, `tools/shots.sh` takes pictures, `tools/build.sh` makes the Linux build in `dist/`. How it is built: `docs/DESIGN.md`. How it looks: `docs/CLAY.md`.
