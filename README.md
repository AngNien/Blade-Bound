# BladeBound: Blink & Strike v1.1
A one-finger arena game made in Godot. You throw a blade, teleport to where it lands, and the landing kills whatever is standing there. Survive waves, beat bosses, unlock new blades.

## Playing
Press and drag backwards, slingshot style, to aim. Time slows while you aim, but your focus runs out. Release to throw. If the blade doesn't hit anything, you have to wait for it to recharge.

## Running it
Open project.godot in Godot 4.4 and press F5.
Or install one of the release and play directly

## Layout
Folders are grouped by what things are. Each one holds both the scenes (.tscn) and the scripts (.gd) that go with them.
 >- main/ the main scene and game.gd (screens, menus and the main loop)
 >- core/ shared state and numbers: Run (the run in progress), Field (what is on screen), Stats, Tuning, TestOptions, Palette, Arena, plus Data (blades, power-ups, prices) and Save (the save file)
 >- combat/ Combat (hits and kills), Thrower (aiming and the blade), Battle (what the arena does each frame)
 >- player/ the player, the blade and the aim preview
 >- arena/ the arena, the wave director and spawn markers
 >- enemies/ one scene and script per enemy, with reusable parts in components/
 >- bosses/ one scene and script per boss
 >- projectiles/ bullets, bombs, mines and poison trails
 >- fx/ small effect scenes and effects.gd
 >- modes/ Endless, Story, Daily and Timed
 >- online/ leaderboards and update check
 >- ui/ the theme and ui_root.gd, with a folder per screen group (hud, menus, armory, upgrades, perks, story, social, achievements)
 >- audio/ audio.tscn and the sound files
 >- Assets/ images and fonts

## License
Personal, non-commercial use only. See the LICENSE file.
