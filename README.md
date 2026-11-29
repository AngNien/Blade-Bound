# BladeBound: Blink & Strike - build 3

Open `project.godot` in Godot 4.2+ and press F5. Import into a NEW folder.
This build has not been run in Godot before delivery. If the Debugger reports
an error, copy the message with its file and line.

## Settings
Sound effects are on. Music is OFF by default: playback was rebuilt after the
silent exit, but is not yet confirmed fixed. Turn it on in Settings to test.

## Rules
- Drag back, release, blink. The blade cuts everything in its path.
- A throw that hits nothing triggers a recharge (red ring): about 1.1 s,
  rising to about 2.15 s with repeated misses, with almost no invincibility.
  A hit resets it. You can be hit while your blade is flying.
- 15 run power-ups, 10 levels each.
- 10 permanent upgrades. 5 Vitality buys = +1 max health. Regeneration only
  matters once you have more than 1 max health.
- 5 blades. Aether (free): tap mid-flight to blink early.
- Bosses every 5th wave: Warden, Crimson Ronin, Hive Mother, Prism, repeat.
- Gold is saved when a run ends, or when you choose END RUN in pause.

## Files
data.gd   content, prices, enemy and boss stats  (balance here)
main.gd   game rules and world drawing           (feel constants at the top)
ui.gd     menus and HUD
save.gd   saved progress
audio.gd  generated sound
