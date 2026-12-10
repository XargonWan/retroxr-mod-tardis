# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Renamed from `xenu.tardis` (2026-12-08)

The id is `xargon.tardis` now, and it is written into the player's things: object types in saved rooms, the data folder, the room folders. `scripts/legacy_ids.gd` (called first in `register`, once, marked by `.legacy_ids_done`) moves them: the data folder is renamed whole, the `"xenu.tardis:"` and `res://mods/xenu.tardis/` strings in `user://scenes/**.json` are rewritten, room folders named by id are renamed. `user://mods.json` is the game's and is left alone: the renamed mod arrives switched off. The old pack, if still installed, is a SECOND mod: it must be removed. `tests/legacy_ids_tests.gd` (pure, a scratch folder). Do not write the old id anywhere else; the `XENU_*` environment variables of the probes are not ids and kept their names.

## What this is

`xargon.tardis` ("TARDIS XR") is a **RetroXR mod** in GDScript (Godot 4.8). The finished mod adds a Sonic
Screwdriver (several Doctors' models), a TARDIS you summon with it, and console rooms reached through
the TARDIS's door. `TODO.md` (git-ignored, in Italian) is the full plan; **the screwdrivers, the TARDIS exterior and the 10th Doctor's console room are built**
(see `README.md` for Built / Not built). Keep that list current.

Like `xargon.synth_rift` (the model to follow: `~/gits/retroxr-mod-synth/CLAUDE.md`), this repo is not a
Godot project. It is the folder `RetroXR/mods/xargon.tardis/` of a RetroXR checkout, and every
`res://mods/xargon.tardis/...` path assumes that. Here `~/gits/RetroXR-xargon/RetroXR/mods/xargon.tardis` is
a **symlink to this repo**. RetroXR's own docs: `~/gits/RetroXR-xargon/docs/modding.md`.

## Commands

Godot is `~/Godot/Godot_v4.8-retroxr_linux.x86_64` (written `godot` below); `RETROXR=~/gits/RetroXR-xargon`.

```sh
# Tests. A SCENE run, not --script: the screwdriver extends XRToolsPickable, which needs the autoloads.
godot --headless --path $RETROXR/RetroXR res://mods/xargon.tardis/tests/screwdriver_tests.tscn
godot --headless --path $RETROXR/RetroXR res://mods/xargon.tardis/tests/tardis_tests.tscn
godot --headless --path $RETROXR/RetroXR res://mods/xargon.tardis/tests/console_tests.tscn
# Screenshots (needs a window; OUT=dir): the screwdriver off and lit
OUT=/tmp godot --path $RETROXR/RetroXR res://mods/xargon.tardis/tests/render_probe.tscn          # screwdriver
OUT=/tmp godot --path $RETROXR/RetroXR res://mods/xargon.tardis/tests/render_tardis_probe.tscn   # TARDIS
ID=1 OUT=/tmp godot --path $RETROXR/RetroXR res://mods/xargon.tardis/tests/render_room_probe.tscn   # a console room (ID: its table id), + the ray to its door
OUT=/tmp godot --path $RETROXR/RetroXR res://mods/xargon.tardis/tests/render_bedroom_probe.tscn    # the TARDIS landing in RetroXR's own bedroom, 8 frames a second
OUT=/tmp godot --path $RETROXR/RetroXR res://mods/xargon.tardis/tests/render_bedroom_variants.tscn # the ghost drawn four ways in that room
# What a console room costs (draw calls, triangles, video memory, lights; ID: table id; add MATS=1 to list the materials)
ID=10 godot --path $RETROXR/RetroXR --rendering-method mobile res://mods/xargon.tardis/tests/render_perf_probe.tscn 2>&1 | grep -a "^\[perf\]"
# Build + verify + DEPLOY to ~/retroxr/mods/xargon.tardis.zip
python3 tools/pack.py
# Convert an original model (Blender 4.2 is at ~/gits/RetroQUEST/blender-4.2.3-linux-x64/blender)
python3 tools/build_models.py 10 11     # rebuild those GLBs from src.local/ (all if none given); each
                                        # model's settings are the table in tools/build_models.py
blender -b -P tools/render_lineup.py -- /tmp/lineup.png 2 3 4 5 10 11 12 13   # look at them
```

- **THE EXPORTED GAME USED TO CARRY ITS OWN COPY OF THIS MOD, AND IT WON (fixed 2026-11-10).** The user plays
  `~/gits/RetroXR-xargon/build_out/RetroXR.x86_64`, a release export. The symlink `RetroXR/mods/xargon.tardis` -> this repo is in
  the project, and the "Linux" preset (`export_presets.cfg`, preset.3) did not exclude `mods/*` as Quest and Windows do, so the
  mod's files (compiled `.gdc`, `.remap`) were INSIDE the binary's PCK. RetroXR mounts a mod pack with `replace_files=false`
  unless the mod claims a shipped path (`ModManager._mount_and_register`), so the embedded files beat the zip in
  `~/retroxr/mods/` and only `mod.json` was read from it: the Mods page showed the new version, the behaviour was the old
  one, and the boot log said `loaded xargon.tardis X - 1 room` when the table had 2. Every "it looks different in my game"
  report from 2026-11-06 to 11-10 was this. The user agreed to the fix: `exclude_filter="mods/*"` on preset.3 and a
  re-export with `Godot_v4.7-stable_linux.x86_64 --headless --path RetroXR --export-release Linux .../build_out/RetroXR.x86_64`
  (run through `flatpak-spawn --host`; the old binary is kept as `RetroXR.x86_64.before-tardis-fix`). A smoke run of the new binary
  (`XDG_DATA_HOME=<tmp> ./RetroXR.x86_64 --headless --quit-after 2400`, with the real `mods.json` copied into `<tmp>/godot/
  app_userdata/RetroXR/`) prints `[mods] loaded xargon.tardis 0.7.3 - 2 rooms, 2 props`: do that after any new export. If a report
  ever looks like "old behaviour, new version" again, `grep -a -c "mods/xargon.tardis"` the binary first. Do not edit RetroXR's
  checkout otherwise; that one line was done with the user's explicit OK.
- **Which build the user ran**: the game prints `[xargon.tardis X.Y.Z] ...` when a TARDIS is in the room or lands, and
  `[mods] loaded xargon.tardis X.Y.Z` at boot, in `~/.local/share/godot/app_userdata/RetroXR/logs/`. Those logs are named by
  the NEXT start's time. (My own runs from the VS Code extension are Flatpak-sandboxed and write to
  `~/.var/app/com.visualstudio.code/data/godot/`, so they do NOT touch the game's logs; the game's `user://` is
  `~/.local/share/godot/app_userdata/RetroXR/`.) A mod already running needs a restart. A TARDIS kept in a room's slot comes back SOLID, with no animation, and
  while one is in the room a summon does nothing: send it away (screwdriver on it, 1.5 s) to see a landing.
- **The TARDIS reports on itself**: while it materialises it appends a line every 2 s to
  `~/.local/share/godot/app_userdata/RetroXR/mods/xargon.tardis/ghost_debug.log` (the game's `user://`): version, renderer,
  how many surfaces wear the ghost and still do, how many have the depth pass, the alpha of the blended copies, and any
  other mesh drawn. When the user says the landing looks different in the game from the probes, ask them to land one and
  read that file: it is the only way to see their machine. (The depth pass is a `StandardMaterial3D`, not a shader of
  our own, so nothing depends on the renderer compiling a string.)
- **Deploy after every change meant for testing**: run `python3 tools/pack.py`. The user tries the mod in
  RetroXR from `~/retroxr/mods/` (MODS tab, enable, *Apply now*; a mod already running needs a restart).
  `mod.json`'s `version` is left alone (the release workflow computes it from the commits): the game's log tells builds
  apart by the files, so say in the hand-over what changed.
- The suite exits non-zero on a failure, on zero cases, **and on a case count other than
  `EXPECTED_CASES`**: a script error aborts the running function silently and the rest still prints
  `0 failed`. Update `EXPECTED_CASES` when adding cases.
- **This host cannot load RetroXR's native extensions** (glibc too old), so `ModApi`, `SpawnCatalog` and
  `ScenePersistence` do not compile here, and anything that calls them dies. Registration is therefore
  only checked as text; the real check is enabling the mod in the game. A `--script` run has no autoloads.
  Both produce a wall of unrelated `SCRIPT ERROR` lines; filter the output (`grep tardis-tests`).
- No linter or build step beyond `tools/pack.py`.

## Architecture

- `mod_main.gd` registers ONE screwdriver object, `xargon.tardis:sonic_screwdriver` (**permanent**: written into
  save slots), whose Doctors (`screwdriver_models.gd`, ids "2".."13") are its `variants`: the row is held to
  choose, the id reaches the object as `model_variant` metadata before it enters the room and RetroXR saves
  it (generic, in `ScenePersistence.serialize_node`). **This needs a RetroXR change** (SpawnCatalog.objects
  did not pass a mod object's `variants`): `tools/retroxr-mod-object-variants.patch`, written against
  RetroXR master and checked with `git apply --check`, NOT applied (the user decides; do not edit RetroXR's
  checkout). Without it a RetroXR shows the 10th alone, and ignores `variants` harmlessly. Model ids are
  saved too: never rename one.
- The screwdriver's usage text is NOT in the object's menu row (RetroXR reads only `label` from it): it is `mod.json`'s
  `description` (the Mods page) and `HeldHint` rows the script adds to itself (`_teach_verbs`: Shift + left click on a
  desktop, A / X or the trigger in a headset, and what it does aimed at something). The user keeps the list of what the mod
  API lacks in the issue https://github.com/XargonWan/RetroXR/issues/6 (`gh` is not installed here).
- `scripts/sonic_screwdriver.gd` is the pickable. It reads its model (GLB) and its sound (MP3) **from the
  mod's files at run time** (`GLTFDocument`, `AudioStreamMP3`), because a pack made by RetroXR's
  `pack_mod.gd` carries source files only and nothing imported. Do not `load()` a `.glb`/`.mp3` here:
  it works in the checkout and fails in the pack. The meshes are made direct children of the node,
  where `PickableHighlight` looks. Use is the pickable's own `action_pressed`/`action_released` (trigger;
  Shift + click on desktop) **and** the holding controller's `ax_button` polled in `_process`.
- In VR the screwdriver aims first along its own tip, then along the holding hand's forward (`hand_aim`): a pickable with no grab point stays as it was taken, often across the fist. The log says once per hold how far the tip is off the hand (`screwdriver held in a headset: ...`).
- It is also a remote: held on a device (anything in RetroXR's `remote_target` group, `RemoteTarget`) for
  `TARGET_HOLD` (0.9 s) with the button down, it presses the device's `power` cell once per press. The
  aim is the TV remote's (cone from the tip in VR, crosshair on desktop, layer 21 `PointerArea`s). The
  tests build a fake device (`tests/fake_remote_device.gd`).
- `scripts/tardis.gd` is the TARDIS (a cabinet-like pickable: hold-to-grab, never thrown, floor placement by RetroXR's `ray_floor_preview_default`,
  stands itself upright). It is a `RemoteTarget` with one `power` cell that sends it away, so the
  screwdriver held on it does that with no TARDIS-specific code in the screwdriver. Held on NOTHING, the
  screwdriver calls `TardisSummon.summon` (tests replace it with `summon_handler`). Where it lands is
  `TardisSummon.find_spot`: candidate spots best-first (ahead of the player), each judged by the physics
  world (a box overlaps nothing on `BLOCK_MASK`, floor under the base on layer 1, in sight). **It assumes
  rooms have a floor collider on layer 1**: if a room has none, nothing will ever land there.
  The door is a `VRButton` over the front; the leaf is the mesh the exterior's table names (origin on its
  hinge, turned about Y). Materialising is `Tardis.alpha_at` (pure), measured on a reference clip of the show: it forms in
  place and SWITCHES, almost fully on and almost fully off, once per pulse of landing.mp3 (period 2.0 s): the solid
  tops reach full by 30% of the way, the offs stay low (cubic) and shorten until the two meet, solid for good at 92%.
  Wrong first versions: a faint ghost that only filled in, a swing that was too gentle. **See-through must keep the
  TARDIS SOLID** (the user: invisible but solid, never the inside or the far wall through the near one):
  `_dress_ghosts` puts on every surface a depth-only pass (`_DEPTH_CODE`, render_priority -1, `next_pass` = the blended
  copy) and a `duplicate()` of the surface's OWN material in alpha (so nothing pops when the originals go back at the
  end). The depth pass leaves only the nearest surface able to draw. Without it (`tests/render_ghost_probe`, last shot) it
  is a glass box with doubled windows and the back sign showing, which is what the user saw. Also tried and dropped:
  Forward+'s `GeometryInstance3D.transparency` (the glass box; ignored by the Quest) and a `discard` dither (clean in a
  probe, measured to the pixel, yet the user saw the glass box in the game: cause never found; the probe cannot see it).
  Not seen in a headset. The last 20% of the curve (`TAIL_FROM`) converges on solid so the final transition is a rise.
  The open door shows a WHITE light: `Inside` is an HDR white box drawn from within and smaller than the shell's
  inner walls (+-0.394), which would otherwise hide it.
  The TARDIS is SAVED: `_init` stamps `mod_object_type` (RetroXR's `MOD_TYPE_META`) whoever makes it, and the
  scene is in the `spawned` group. Its `PointerArea` has its origin at the body's MIDDLE: the screwdriver's cone
  measures to a collider's origin, from the floor a 2.3 m box is 40 degrees below where the hand points.
- `tools/convert_tardis.py` builds the TARDIS GLB (door leaf split off by a planes cut at its four edges: `--leaf-*`).
  Entering the TARDIS (console room) is not built; `Tardis.entry` keeps where the player stood.
- Console rooms (`console_rooms.gd`: one per interior, room id `xargon.tardis:console_<id>`, permanent; **the default is
  "1", the 1st Doctor's**: the 10th's needs work. The table row has `scale`, `console` (radius, height), `door_light`,
  and `lights(id)` has each room's lights from photographs of the sets: the 10th is DARK, lit by amber roundels, a cyan
  rotor and console, the 1st is bright white with the roundels lit white. Each scene has its own Environment):
  `console_room.gd` builds the room at load from the GLB + JSON that `tools/convert_interior.py` makes
  (`tools/build_interiors.py` is not written: run the converter by hand, see its docstring; the sources are
  Blender scenes made for rendering: 4 M triangles to ~230 k, a minute and a half). The model is drawn at the table's `scale` (the 10th's is 0.7 since 2026-11-11: at 0.55 its door was 1.40 m high and a player was taller than the doorway; its real doorway is the table's `opening`, measured with rays) (it was `ROOM_SCALE` 0.75: at 1.0 it was 19 m across with a 2.3 m door, "enormous") and everything built here
  follows it, the hull points scaled by hand (a collision shape's own scale is not trusted); the rig in the
  `.tscn` stands at the door scaled the same. It adds colliders on
  layer 1 (a flat floor at y = 0, wall ring, ceiling, console cylinder, plus one convex hull per pillar and part of
  the console from `10_collision.glb`), every material drawn on both sides, lights, the rotor bobbing, the door `VRButton` and the
  console (`console_menu.gd`: a pointable + `toggle_options_ui`, the way every RetroXR object's menu opens).
  `tools/convert_interior_fbx.py` makes the 1st Doctor's room from its FBX (no textures: colours; run by hand, its
  docstring says how). **Blender: `mesh.materials.clear()` zeroes every polygon's material index**: keep them
  aside and put them back (the first version put the whole room on one grey). The 10th's door is a dark alcove, so it
  gets a white `DoorLight`; the collision hulls over the doorway are skipped (one blocked the pointer's ray to the
  door's button: `tests/render_room_probe` prints what a ray from the eye to the door meets, and the suite asserts
  it is the button, for every room). `tardis_travel.gd` is the way in and out: the origin room is `SceneManager.current_scene_id` and the
  change is `change_scene`; coming out, a TARDIS is put back if the slot did not keep it, and the player
  placed at its door. RetroXR gives the room's slots, last-room memory and fallback by itself.
  The converter puts the floor at the median height where rays dropped on rings round the console land (the
  model has a raised platform and a lower floor: "the biggest flat area" was the wrong one). **Blender 4.2 crashes on `mesh.separate(type="MATERIAL")` and on `new_from_object` here**: the converter
  splits with bmesh and copies with `to_mesh()`; keep it that way. A RetroXR room has no way to be hidden
  from the SCENE tab; `register_room` is given `"hidden": true` for when it learns.
- The LED is the mesh named `Led` in the GLB (on the 10th: the emitter dome at the tip, split off the core
  rod by `--led-above`). A see-through LED would scale its glow by alpha, so lit it is made more opaque
  (`LED_ALPHA_ON`); an opaque one is not. It is emission only, no `Light3D`: RetroXR
  documents that a tiny light near a surface renders black on Quest.
- **The pack is made by `tools/pack_mod.py`** (copied from `~/gits/retroxr-mod-synth`, with `.glb`/`.mp3` added to what it takes
  because this mod reads them at run time, and `tests/`, `src.local/`, `build/` and `res/` left out; the thumbnail is
  `res/thumbnail.png`, 16:9, put at the pack's root). `tools/pack.py` calls it, has RetroXR's loader read the zip back, and
  deploys. RetroXR refuses a pack containing a `.md` (also a Mega Drive ROM extension) or any program/ROM extension, and the
  packer never ships `.md`/`.txt` or documentation: **CREDITS.txt is therefore NOT in the zip any more**: the credits are in
  README.md and the release notes (open question for the user: CC BY wants the credit to travel with the mod).
- **Publishing rules** (CI/CD, mod.io, README with the thumbnail first and a screenshots section, `res/screenshot*.png`, commit
  style, no push without being asked): `~/gits/RetroXR-xargon/TODO-mods-prompt.md`. The workflow is the synth's
  (`.github/workflows/release.yml`, `tools/release_notes.py`, `tools/publish_modio.py`, `tests/publish_modio_test.py`,
  `tests/release_version_test.py`: `python3 -I tests/<file>` runs each). The version comes from the commits (`feat` minor,
  `fix`/`perf` patch): `mod.json`'s is not bumped by hand. The repository secret `MODIO_PAT` is NOT set (checked 2026-11-11):
  the user has to `gh secret set MODIO_PAT --repo XargonWan/retroxr-mod-tardis`, else a release only warns on mod.io.
- The 1st Doctor's way in and out is the hexagonal double door on the -Z wall (table's `door` overrides the converter's `meta.door`, which found the blue-grey panel on +Z); the rig in `console_room_1.tscn` stands in front of it facing +Z, and `_build_door` handles a door on either wall.
- `tools/convert_solids.py` makes `models/interior/<id>_solids.json` (the 10th has two: `10_core.json`, the console and the rotor, 10 cm cells inside r 2.6, and `10_solids.json`, 25 cm cells outside it; its `collision` GLB is no longer used, its convex hulls were up to 4.4 m wide; boxes for what is solid in the room's model at walking height: the 10th's pillars and railings, which `10_collision.glb` does not have; its docstring has the command, and its `--floor` must be the table's profile). `ConsoleRoom._build_solids` reads it. The 1st Doctor's armchair is a `CockpitSeat` (RetroXR's fixed seat) built by `_build_seats` from the table's `seats`; the 10th's way out is the exterior's own door leaf twice (`_build_door_leaves`). `emission_cap` limits the 10th model's glare.
- **Doors.** When RetroXR has `res://Scripts/Objects/room/vr_door.gd` (`VRDoor`, added 2026-11-11; the user's exported binary of 11-10 does NOT have it: re-export), the TARDIS's leaf is hung on one (`Tardis._build_vr_door`: handle taken in a hand, turned with the wrist and pulled; a laser or desktop press swings it open; `self_closing`), and pulled `ENTER_DEGREES` (30) open the player goes in, the door shut first so it is saved shut. `Tardis.door_script_path` is where the script is looked for: the suite points it at `tests/fake_vr_door.gd` (the real one does not compile on this host). Without a VRDoor the door is the `VRButton` as before PLUS `scripts/door_pointer.gd`, a StaticBody3D on layer 21 (a headset's laser cannot see the VRButton's Area3D) that opens the door with the laser's trigger or the A / X button, never with the grip and never from a hand that holds something (the screwdriver sent at the TARDIS uses that trigger). The console rooms' way out has the same body.
- A TARDIS made solid (a save, the way back) never runs `_show_parts`: whatever must start hidden (`Inside`, `Doorway`) is hidden when it is built. RetroXR's delete calls `drop_and_free()` on an object that has it: the TARDIS uses that to take off (from where it stood before being carried to the bin: `_rest_pose`).
- `tools/render_cutouts.py` renders the TARDIS and each screwdriver on a transparent background into `src.local/res/`, for the
  user's thumbnail collage.
- Models: the originals live in `src.local/` (git-ignored, ~300 MB, has a `.gdignore` so Godot does not
  import it). Every converted GLB must have the same frame: origin on the grip, tip toward -Z, metres,
  LED mesh named `Led`, under 6000 triangles and at most 8 meshes, textures at 256 px (Quest 3 shares its budget with a room).

## Performance of the console rooms (2026-11-12: "both rooms are VERY laggy in VR", Quest 3)

- Measured on the desktop with `render_perf_probe` (mobile renderer): the 10th is 226 k triangles / ~160-200 draw calls in view, the 1st
  73 k / ~146 (about 100 of those are RetroXR's own rig). Both had 10 omni lights over the whole room: the Quest's mobile renderer lights every
  pixel with up to 8 per object, so lights are now at most `ConsoleRooms.MAX_LIGHTS` (4), asserted in the suite.
- **`models/interior/10.glb` had a second glTF scene, "Outside Scene"** (the exterior, 35 meshes, four 4096 px textures, 20 of its 26 MB).
  Godot builds only the default scene, but `GLTFDocument` decodes every image of the file first. `tools/strip_glb.py` keeps only the default
  scene (26 -> 11.6 MB; the zip went 21 -> 9.9 MB). Run it on a GLB after any Blender export that has more than one scene.
- The host's `console_tests` now stops at `_build_door` (63 of 83 cases): RetroXR's `VRButton` does not compile here (`VRButton.new()`:
  "Nonexistent function 'new' in base 'GDScript'"). It is the host, not the room; the same stops `render_room_probe` (hence its fallback to the
  JSON's door).
- The adb on this machine is the host's: `flatpak-spawn --host adb ...` (not in the VS Code Flatpak's PATH, and the Flatpak's `/tmp` is not
  visible to it: use a folder under `~`). The Quest 3 here runs `com.xenu.retroxr` and `com.xenu.retroxr.side` (the user's test copy); mods go
  in `/sdcard/Android/data/<package>/files/mods/`. An `adb push` to the headset was refused by the permission classifier: the user has to allow it.

## Licences

Each model's licence must travel with it: `CREDITS.txt` (in the repository, and summarised in README.md and the release notes: the zip does not carry it, see above). The 10th Doctor's and
the 5th's are CC BY 4.0 (attribution). The 11th's may require linking where it was
used on the site (the user's recollection, unverified: read its page); other models and the sounds (interior-hum.mp3 included, added 2026-11-11 from `src.local/`) have no recorded licence: ask the user.

## Conventions

- Comments are `##` doc blocks that explain *why*. Pure data in node-free scripts so tests can drive it.

## 2026-11-17: "the TARDIS cannot land" (Quest, `.side` app)

- **`GroundPlacement` was removed from RetroXR** (commit 6dcc15f0, 2026-11-13; replaced by `RayFloorPreview`, switched on per pickable with
  `ray_floor_preview_default`). `tardis.gd` still named it, so the whole script did not compile and the summon's `instantiate()` gave
  nothing. Fixed: the TARDIS sets `ray_floor_preview_default = true` (guarded: an older RetroXR has no such property).
- The summon measures the floor with a ray under the head (`TardisSummon.ground_y`) instead of trusting the XR origin's height, prints
  `[xargon.tardis] landing: ...` with why spots failed (blocked / floor / view) to the log (logcat tag `godot`: `adb logcat -d | grep xargon.tardis`),
  and says so if the scene did not build. The user's `user://` on the Quest is not readable by adb (no `run-as`): logcat is the way.
- RetroXR now has a real `VRDoor`: `tardis_tests` sets `Tardis.door_script_path = NO_VR_DOOR` by default (the button door), the VRDoor case sets the fake.
- `RetroXR/mods/` is git-ignored and was missing: `ln -s ~/gits/retroxr-mod-tardis ~/gits/RetroXR-xargon/RetroXR/mods/xargon.tardis` recreates it.
- `console_tests` now fails 5 of 71 cases on this host (door pointer in the 10th's room, floor profile at r 7.5): not looked at.
- The door is RetroXR's own `VRDoor` (no door code of ours). Its grab is `knob` in the exterior's `leaf` row: the BLACK PULL HANDLE (x 0.032, y 1.145, found by rendering
  the GLB), not the white dot below it (y 0.945), which is the lock (`Material.005`: now painted brass and no longer lit). `UNLATCH_TURN` 0.1: VRDoor's default
  asks the wrist for 36 degrees of twist, which a grip-and-pull never gives. Not tried in a headset.
- **Changing the Doctor in the game (2026-11-17)**: RetroXR still drops a mod object's `variants` (its `tab_rows` keeps `[label, token]`; the user says the dev is on it, no patches in RetroXR for now).
  The screwdriver therefore answers the generic object menu's hook, `options_choices()` / `options_choose(row, item)` (ObjectOptionsPanel: point and press the left thumbstick, Tab on a desktop),
  with one row "Doctor"; `set_model(id)` swaps the meshes at run time, keeps `model_variant` metadata (what is saved), re-lights the LED and calls the highlight's `rebuild_overlays()`.
  All eight models of `src.local/screwdriver` (2, 3, 4, 5, 10, 11, 12, 13) are shipped and registered: none is missing. `tools/retroxr-mod-object-variants.patch` no longer applies (stale).

## 2026-11-17: menu of the screwdriver, the 11th's size, the 1st's grey room

- **The Doctor menu "broke" because the outline counted the menu's own meshes.** After `set_model`, `rebuild_overlays()` outlines every mesh under the
  screwdriver, the ObjectOptionsPanel's page and grip included; the panel measures "how tall is the object" from every VisualInstance3D under it
  (`ObjectOptionsPanel._top_offset`), the outline's overlays among them, so with the outline on (aimed at, held) it rose ~5.7 m per second out of
  sight. Reproduced in a probe (y 7, 12, 18 m...). `_keep_menu_out_of_outline()` puts the menu's meshes in `outline_exclude`, from `set_model` AND when
  the panel is added (`child_entered_tree`), asserted in the suite. **The user played an old zip for a while: the game's log line
  `screwdriver is now the X (N of its menu's meshes kept out of the outline)` tells the new build.** Always run `tools/pack.py` and say so.
- The 11th's GLB is 0.20 m long (`tools/build_models.py`; was 0.111, "almost half of the real one").
- **`ambient_light_source = 3` is SKY, not COLOR (2).** With a flat background colour there is no sky, so the ambient is black: the 1st Doctor's room was lit
  by its lamps alone (grey walls, a floor burnt white round each lamp, in a headset). `console_room_1.tscn` is now source 2, energy 0.6, and the lamps are
  weaker (0.45 / 0.25 / 0.3). Room 10 still has source 3 on purpose-by-accident: it is dark and was left alone. Not seen in a headset.

- **A TARDIS is refused in a console room (2026-11-17).** The screwdriver already did nothing there, but one made from the SPAWN menu (it has no menu row since 2026-12-08;
  a slot or another mod can still make one) landed. `Tardis._ready` asks `Travel.in_console_room` (`scene_manager` lets tests inject a fake) and `_refuse()`s: no model,
  no landing, `TardisSummon.refuse` plays only the fizzle (the last sound of `fail`) at once, and the node frees itself. It also clears a TARDIS a slot
  saved there by the old build.

- **The door's handle cannot be taken while the TARDIS is not SOLID (2026-12-08).** `Tardis._set_door_live` takes the VRDoor's `knob`, `hinge` (and a crash `bar`)
  off the pointable layer (`collision_layer` kept in meta `xargon_tardis_layer`), stops their `monitoring` and sets PokeWake's `poke_wake_off`; `_begin` does it for
  both the landing and the take-off, and the end of the landing gives it all back. `fake_vr_door.gd` has a `knob` and a `hinge` for the case in `tardis_tests`.
- **The TARDIS has no SPAWN menu row (2026-12-08).** `register_object(TARDIS_TYPE, TARDIS_SCENE)` with no menu: it is saved and restored like any object, and only the
  screwdriver calls it (`TardisSummon.summon` loads the scene itself).
