# BladeBound: Blink & Strike - version 1.1

Import `project.godot` from a NEW folder in Godot 4.2+. Main scene:
`scenes/main.tscn`. This build has not been run in Godot before delivery. Report errors with the file name and line.
Saved progress carries over (same project name).

## Where things are
scenes/main.tscn        World (arena, player, enemies...), WaveDirector, Audio, UI
scenes/player.tscn      ship, shield rings, orbit daggers, recharge ring
scenes/arena.tscn       grid and border (visual; play bounds = ARENA in game.gd)
scenes/enemies/         one scene per enemy
scenes/bosses/          one scene per boss
scenes/projectiles/     bullet, mine, bomb, poison trail, spawn marker
scenes/fx/              particles, slash, ring, floating text
scenes/ui/              HUD and every menu
theme.tres              button, panel and label style
scripts/                same layout; game.gd holds the rules
scripts/data.gd         blades, power-ups, permanent upgrades and prices

## Editing without running
- Open any scene to see and move its parts.
- In main.tscn, use the eye icons under UI to preview a screen. The game sets
  screen visibility itself at runtime, so what you leave visible doesn't matter.
- Menus show placeholder text. Names, descriptions and prices of blades,
  power-ups and upgrades are filled from data.gd when the game runs, so edit
  those there. Button positions, sizes and styles are edited in the scenes.
- Enemy stats: open the enemy scene, select the root, use the Inspector.
- Enemy hitbox: select `Hitbox` and resize its circle. Resize the art
  under `Visual` separately.
- Some telegraphs start hidden (AimLine, BlastArea, Warning). Click the eye.
- Add an enemy: duplicate a scene, edit it, then add it to
  WaveDirector > Roster in main.tscn. Keep the basic filler enemy first.

## Testing (select Main > Inspector > Debug)
skip_menu, invincible, start_wave, sandbox_enemy + sandbox_count (drag in any
enemy or boss), test_blade, test_perk_levels.
Debug options work only in debug builds. Runs using invincible, start_wave,
sandbox, test blade or test perks are not saved. Reset them to play normally.

Tuning values are in the same Inspector under "Feel".
While the game runs, use Scene dock > Remote to inspect live nodes.
Debug > Visible Collision Shapes shows enemy hitboxes (the game does its own
hit checks using their radius).

## New in build 5
- 11 blades. The 6 new ones need gold AND a rank.
- 26 power-ups, 10 levels each.
- XP is permanent: it raises your rank. Each rank pays gold and gives 1 talent
  point (Talents screen). Test runs earn nothing.
- New enemy at waves 10, 15, 21, 25, 30, 36, 40, 45, 51, 55, 60, 66, 70, 75,
  81, 85, 90, 96 and 100. Waves 1-4 introduce the first four.
- Bosses at 5, 20, 35, 50, 65, 80, 95. From 110 they repeat with more health
  and faster movement and attack timers (WaveDirector sets the schedule).
- From wave 40, some enemies are elites with +1 health (green ring).
- Achievements pay gold automatically. List: ACHIEVEMENTS in data.gd.
  Adding one also needs a row in scenes/ui/achievements.tscn.

## Version 1.1
- The how-to-play text fades after 5 s (HUD > tutorial_seconds).
- Boss waves show a warning (scenes/ui/boss_warning.tscn). Each boss's text is
  `boss_description` in its scene's Inspector.
- New music (main theme, intensity layer, boss track) and sound effects.
  Files are in audio/; players and volumes are in scenes/audio.tscn.
  Keep WAV looping disabled in the Import dock: the game restarts music itself.
