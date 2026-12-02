# BladeBound: Blink & Strike v1.1
A one-finger arena game made in Godot. You throw a blade, teleport to where it lands, and the landing kills whatever is standing there. Survive waves, beat bosses, unlock new blades.

## Playing
Press and drag backwards, slingshot style, to aim. Time slows while you aim, but your focus runs out. Release to throw. If the blade doesn't hit anything, you have to wait for it to recharge.

## Running it
Open project.godot in Godot 4.4 and press F5.

## Layout
 >- scenes/ enemies, bosses, UI and the main scene
 >- scripts/game.gd screens, menus and the main loop
 >- scripts/core/ the shared state and numbers: Run (the run in progress), Field (what is on screen), Stats, Tuning, TestOptions
 >- scripts/combat/ Combat (hits and kills), Thrower (aiming and the blade), Battle (what the arena does each frame)
 >- scripts/enemies/ enemies and bosses, with reusable parts in components/
 >- scripts/data.gd blades, power-ups, upgrades and prices
 >- scripts/save.gd the save file (an autoload, like Audio and Online)
 >- scenes/tuning.tscn and scenes/test_options.tscn the numbers you can tune in the Inspector
 >- audio/ music and sound effects

## License
Personal, non-commercial use only. See the LICENSE file.
