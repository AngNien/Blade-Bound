# Online leaderboards and friends (Talo)

The game runs without this. Until you add a key, the online screens say it isn't set up.

## 1. On https://trytalo.com
1. Create an account and a game.
2. Create three leaderboards. The internal names must match exactly.

| Internal name | Sort     | Unique entries | Unique by props | Refresh |
|---------------|----------|----------------|-----------------|---------|
| `bb_endless`  | highest first | on        | **off**         | never   |
| `bb_timed`    | highest first | on        | **off**         | never   |
| `bb_daily`    | highest first | on        | **on**          | never   |

   "Unique by props" keeps one best daily score per player for each date.
3. Create an access key with these scopes:
   read:players, write:players, read:leaderboards, write:leaderboards,
   read:playerRelationships, write:playerRelationships, write:continuityRequests

## 2. In the project
Create `addons/talo/settings.cfg` (or open it if Godot already made it) and set:

    access_key="paste-your-key-here"
    auto_connect_socket=false

`.gitignore` already excludes this file, because the repository is public.
Each computer you build from needs its own copy. Restart Godot after editing it.
If Godot shows Talo errors the first time you open the project, use
Project > Reload Current Project, and check that Talo is enabled under
Project Settings > Plugins.

## Good to know
- Runs from the editor and debug exports create **dev data**. Release builds don't show it.
  For real rankings with friends, give them a release export.
- A score is sent only if you are signed in when the run is banked. Old local bests aren't uploaded.
- Closing the game in the middle of a run can stop its score from being sent.
- No email is asked, so there is **no password recovery**.
- The key can be extracted from a released game, and scores are sent by the game itself,
  so a determined player could fake one. That is fine among friends, not for prizes.
- The friends ranking includes up to 30 friends.
- To add a friend, type their exact username. They must have created an account.
  With very short or common names, the search may miss them.

## Test checklist
1. Tap the account icon (top left of the main menu), create an account, sign out and sign in again.
2. Close and reopen the game: you should still be signed in.
3. Finish one Endless, one Daily and one Time Attack run. On each mode's page, check the world top 3
   and the leaderboard button at the top right.
4. Beat your Daily score: your line should update, not appear twice.
5. With a second account: open the account icon > FRIENDS, send a request, accept it,
   check a leaderboard's Friends view, then remove the friend.
6. Try Decline and Cancel too.
7. Turn off the internet: the screens should show a message, and the game should still play.

The Talo plugin in `addons/talo` is version 1.3.0 (MIT licence, see its LICENSE file).
