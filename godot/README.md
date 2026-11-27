# Arlo's Animal Adventure – Godot edition (landscape levels)

A Godot 4.7 rebuild of the landscape levels: ranger, jumping, rescuing a baby animal, Ranger Signs, and the Safe Tent questions.

## Open it in Godot
1. Download Godot 4.7.1 (standard, not .NET) from godotengine.org.
2. Run Godot, click Import, choose `project.godot` in this folder, then press F5 to play.

## Controls
Keyboard: arrows or A/D to move, Space or Up to jump, E to search, H for a hint, Esc to pause.
Xbox pad: stick or D-pad, A jump, X search, Y hint, Start pause.
Touch: on-screen buttons, or tap the ground to walk.

## Play on the web
The `web/` folder is a ready-made export. Put its contents on any static host (GitHub Pages works) and open index.html.
Locally: `cd web && python3 -m http.server`, then visit http://localhost:8000

## Switching edition
Edit `edition.json` to change the title, ranger, question level and save name.

## What's new in this version
- Graphics: layered skies with a glowing sun or moon, soft light rays, clouds, far mountains,
  hills with tree outlines and haze between them. Grass sways and bends as Arlo walks through,
  with flowers, pebbles and roots in the ground, plus soft shadows, glowing treasure and nicer
  water. There's a gentle colour and lighting pass, and a warm lantern glow around Arlo at night.
- Sound: all new calm sounds (soft chimes and kalimba, no harsh beeps), relaxing music, and
  nature sounds for each place. The end-of-level sound is a slow, soft chime. The music dips
  while the game reads aloud.
- Voice: picks the clearest natural English voice on the device (UK voices first), at full
  volume and a slightly slower pace. On Windows/Xbox Edge, the "Online (Natural)" voices sound best.
- Less text: icons for treasure, hints, the baby you're looking for and level progress. Arrows
  with a small picture point the way. Questions use a speaker button, progress dots and a tick.
  A calm star card at the end of each level.

## Questions
745 short questions in `data/questions.json`, built by `tools/make_questions.py`. Each question is
at most 44 characters and every answer at most 10, with plenty of silly wrong answers
("What do bees make? Honey / Jam / Socks"). They cover maths, words and phonics, the world around
us, and three fun facts for each rescued animal. There are ten difficulty steps, and the step goes
up every three babies rescued. Every question asked is remembered, so nothing repeats until a
whole set has been used. A short cheer is spoken after each right answer ("Wowzers!", "Da iawn!").

## Voice
Aled (Microsoft's Welsh voice) reads everything by default when the device has him. Edge on
Windows and the Xbox does. "Voice: Clear" on the title screen or in the pause menu switches to the
clearest standard English voice.

## Changing the sounds
All audio is made by `tools/make_audio.py` (Python with numpy and scipy, plus ffmpeg).
Run `python3 tools/make_audio.py` to rebuild `assets/audio`.

## Not ported yet
Poacher, Sanctuary/island, eclipse intro, clock and coin questions, gem shop.

## Animal Sanctuary (new look)
Open it from the title screen (paw button). Calm island, no timers, no fail states.
- **Move:** arrows / WASD / D-pad / left stick, or tap where you want to go.
- **Use tool:** Space / Enter / E / A, or tap the thing. Hands auto-switch to axe (trees) or shovel (rocks, reeds).
- **Tools:** 1-5, or R/Q (RB/LB) to cycle. Bag: B (Y). Goals: G (X). Map: M (Back). Pause button top right.
- **Pens:** tap or drag two opposite corners with the fence; a gate is added. Trees and boulders count as walls.
- Icons show what each animal needs (n/m with tick or cross). Hearts show happiness. Babies grow after feeding.
- Day and night cycle (4 min), fireflies at night, soft cloud shadows by day, foam on the shore.
- Touch buttons appear after the first touch.

Not ported from the web version yet: shark, boat, visitors, jobs, raids, release day, sign painting/spelling/naming, blueprint/undo, gem shop, store.

## Play on tablets and phones
The web build in `web/` runs in any modern browser (landscape, full screen, touch, Xbox/Bluetooth controllers) and installs like an app.
1. Host the `web/` folder over HTTPS (GitHub Pages: Settings > Pages > branch `godot`, folder `/web`).
2. Open the link on the device, let it load once (about 15 MB), then install:
   - **Android / Fire tablet (Chrome or Silk):** menu > Install app / Add to Home screen.
   - **iPhone / iPad (Safari):** Share > Add to Home Screen.
3. Launch from the home icon: full screen, works offline after the first load.
Tip: turn on Guided Access (iPad) or Screen Pinning (Android) so little hands stay in the game.

## Rebuilding
Godot 4.7.1, GL Compatibility. Web: `godot --headless --path . --export-release Web web/index.html` (needs the Web export template).
