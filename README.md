<p align="center"><img src="docs/logo.png" alt="DSD - Deal Some Death" width="160"></p>

# DSD - Deal Some Death

A world PvP tracker for **World of Warcraft: Forever** (Interface 16001). DSD keeps count of your kills,
deaths and assists out in the world, calls out your multi-kills, kill streaks and milestones with a DotA-style
announcer and big kill popups, paints your fights on a hex map of the world, and turns it all into points,
trophies and a weekly ranking with your friends. No guild needed. Type **`/dsd`**.

**Version 4.1.0.** English and German (Deutsch). Please report what you see in game.

<p align="center">
  <img src="docs/img/dsd4-home.png" alt="Home" width="49%">
  <img src="docs/img/dsd4-map.png" alt="Map" width="49%">
</p>
<p align="center">
  <img src="docs/img/dsd4-fights.png" alt="Fights" width="49%">
  <img src="docs/img/dsd4-leaderboard.png" alt="Leaderboard" width="49%">
</p>
<p align="center">
  <img src="docs/img/dsd4-friends.png" alt="Friends" width="49%">
  <img src="docs/img/dsd4-settings.png" alt="Settings" width="49%">
</p>

<p align="center"><sub>Pictures of the 4.0.0 design with sample data: every name is made up.</sub></p>

## Features
* **First start**: three quick choices (language, how much DSD should say, a first friend) and you are done.
  Until your first fight, Home shows the next steps instead of empty numbers.
* **Home**: your kills, deaths, assists and streak for today, this week, this month or all time, your friends
  with level, K/D, their kill streak right now and status, your latest fights and the highlights of that time.
* **Profile** on the left: level and XP, all-time numbers and points, the streak right now, your next goal, your rivals and your best
  zone. Click a friend's name to see their profile there.
* **Map**: every open-world zone of Kalimdor and the Eastern Kingdoms on a honeycomb, after Grudgekeeper's War
  Map. **Me**: gold where you win, brown where it is even, red where you lose, with your K/D in the zone.
  **Friends**: the friend with the most kills and assists holds the zone, in their own colour; a tie is grey
  (contested). Today, Week, Month or All time. Click a zone to open it: the game's own map of it with a mark for
  every fight (circle kill, triangle assist, X death) and who did what there. Hover a mark to see who killed whom,
  class, level, time, points and helpers; click it to open that fight on the Fights tab. Fights on the same spot share
  one mark with a number: its tooltip lists them all and a click lets you pick one.
* **Win-back challenges**: where you lose a lot, DSD sets a goal (kills in a row there without dying). Reach it
  and the zone is **liberated**.
* **Fights**: every fight by day, yours and your friends' (or only yours, or one friend's), with filters and a search. Click one for the enemy, the players around, what
  was special about it and **Show on map**.
* **Leaderboard**: points this week (a new round every Monday), **All time** (everyone by total points, with
  K/D/A and best streak), the best of the week, a weekly group challenge
  and a bounty on the enemy who kills your group most (both can be switched off). **Classes**: how you do against
  every enemy class.
* **Trophies** (own tab): a collection to gather, like achievements. Cups to fight over, goals to reach and a few
  just for fun ("Trampled by a Gnome"). Earned trophies light up with their date, the rest show your progress, and
  the top shows your total ("5 of 19"). Hover a trophy for your progress and what is still missing; click it for
  every friend's progress bar and who holds or has earned it. Trophies come in **sets**: Set 1 has the 14 from 4.0,
  new versions add new sets (Set 2: Winter, 5 trophies, came with 4.1.0) with a "New" badge. Each trophy says whether
  your older fights count or whether it starts at zero. Earned stays earned; a cup moves on to whoever is best, but
  your collection remembers that you held it. A popup tells you when you earn one.
* **Points** by the enemy's level colour: red 3, orange 2, yellow 1, green 0.5, grey 0.25. Kills within 18 seconds
  of each other form a chain: its points are added up and multiplied once (double x1.5, triple x2, four or more
  x3). Grey kills give at most 3 points a day. Killing your nemesis gives 2 extra. Fights from before 4.0.0
  count 1 point each. Example: two orange kills in a row = (2 + 2) x 1.5 = 6 points.
* **Announcer**: First Blood every day, multi-kills, streaks up to Beyond Godlike (Holy Shit after 10), plus
  **new lines**: kills today (5 to 50), kills in a row (5 to 50), lifetime kills (100 to 1000), David vs
  Goliath, Area captured, Area liberated, Nemesis, Low-level fail and Gravity fail. **Voice lines**: Classic
  only, New only or Mixed (the new, heavier line replaces the old ones on the same kill).
* **Every call on its own**: voice on or off, popup on or off, the DSD voice or one of your own sound files,
  and a Test button. Presets: Default, First blood only, Off, Custom.
* **Popups** in three styles (Fire, Modern, Blizzard), size, duration and position.
* **Friends**: they share their kills over hidden addon whispers. Pick your own map colour.
* **Three looks** (Modern, Blizzard, Grudge), a window size setting, English or German. The **maximize** button
  beside the close button makes the window big (most of the room goes to the map, the text grows and lists show more
  rows); a second click brings it back, and DSD remembers the choice.
* **Settings** sorted into pages with a search; **Show all settings** adds a page for every group of calls.
* Battlegrounds can count too (off by default). Falling deaths count nowhere. Your streak survives a /reload.
* Sample data, adding a fight by hand, a minimap button and a page in the game's **Options > AddOns**.

## How detection works
Forever closes the combat log to addons, so DSD uses what the client still gives (the same sources
Grudgekeeper uses), open world only (no battlegrounds, arenas or instances):
* **Kill**: `PARTY_KILL` with your (or your pet's) killing blow on an enemy-faction player.
* **Assist**: a groupmate's killing blow on an enemy player while you were in the fight, or an enemy
  player you had targeted in the fight dying to someone else.
* **Death**: you died and the death recap names an enemy player DSD saw around you.
* **Fall**: the death recap says "Falling": no death anywhere, your streak goes on, only the Gravity fail call.
* **Where**: the map spot (`C_Map.GetBestMapForUnit` and `GetPlayerMapPosition`, open world only), the same read
  Grudgekeeper's War Map uses. A death keeps the spot where you fell.
* **Who was in the fight**: nameplates, target, mouseover and group members during the fight (and the 45 s
  before it). Enemies are enemy players seen; allies are friendly players seen **in combat**. More than you
  against one enemy is a **rumble**. There are no damage numbers: DSD is about K / D / A only.

## Sharing with friends
Each record gets an ID: the character's name plus a running number ("Ember Brace-12"). DSD sends new
records as hidden addon whispers (`C_ChatInfo.SendAddonMessage`, WHISPER) to the friends on your list who are
online, and only accepts messages from characters on your list. At login it compares record numbers with
every online friend and fetches what it missed, also records of other friends that they relay. Your level,
XP, item level and honorable kills go along every few minutes.
* Addon whispers only work **within your faction**, and trial / Veteran accounts cannot send them.
* Both sides need each other on their DSD friend list.
* "No player named ... is currently playing." from whispering an offline friend is hidden.
* Fight records carry each player's class and level ("Name/8/34"), and since 4.0.0 the spot on the map,
  your own level then and the friend who fought with you. Friends on 3.x still get your kills; the map needs 4.0.0.

## Sounds
WoW addons can only play **.ogg** and **.mp3** files that were there when the game started.
All classic voice lines in `Media/Sounds` were supplied by the repository owner (converted to .ogg, with quieter
copies for the volume setting in `v75`, `v50`, `v25`). The **new lines of 4.0.0** are computer-voice
placeholders until they are recorded:

| File | Line | When |
|---|---|---|
| `session_05` | Five kills today. Warming up! | Your 5th kill today |
| `session_10` | Ten kills today! | Your 10th kill today |
| `session_15` | Fifteen kills today. Busy day! | Your 15th kill today |
| `session_20` | Twenty kills today. Somebody stop them! | Your 20th kill today |
| `session_25` | Twenty-five kills today! | Your 25th kill today |
| `session_30` | Thirty kills today. This is a massacre! | Your 30th kill today |
| `session_35` | Thirty-five kills today! | Your 35th kill today |
| `session_40` | Forty kills today. Legendary! | Your 40th kill today |
| `session_45` | Forty-five kills today! | Your 45th kill today |
| `session_50` | Fifty kills today. Go to bed! | Your 50th kill today |
| `streak_05` | Five in a row! | 5 kills in a row |
| `streak_10` | Ten in a row without dying! | 10 kills in a row |
| `streak_15` | Fifteen in a row! | 15 kills in a row |
| `streak_20` | Twenty in a row. Untouchable! | 20 kills in a row |
| `streak_25` | Twenty-five in a row! | 25 kills in a row |
| `streak_30` | Thirty in a row. Are you even human? | 30 kills in a row |
| `streak_35` | Thirty-five in a row! | 35 kills in a row |
| `streak_40` | Forty in a row! | 40 kills in a row |
| `streak_45` | Forty-five in a row! | 45 kills in a row |
| `streak_50` | Fifty in a row. Immortal! | 50 kills in a row |
| `lifetime_0100` | One hundred kills! | Your 100th kill in total |
| `lifetime_0200` | Two hundred kills! | Your 200th kill in total |
| `lifetime_0300` | Three hundred kills! | Your 300th kill in total |
| `lifetime_0400` | Four hundred kills! | Your 400th kill in total |
| `lifetime_0500` | Five hundred kills. Half way to a thousand! | Your 500th kill in total |
| `lifetime_0600` | Six hundred kills! | Your 600th kill in total |
| `lifetime_0700` | Seven hundred kills! | Your 700th kill in total |
| `lifetime_0800` | Eight hundred kills! | Your 800th kill in total |
| `lifetime_0900` | Nine hundred kills! | Your 900th kill in total |
| `lifetime_1000` | One thousand kills. Thousand slayer! | Your 1000th kill in total |
| `area_captured` | Area captured! | You take over a zone (with friends) |
| `area_liberated` | Area liberated! | You win back a zone (win-back challenge) |
| `david_vs_goliath` | David versus Goliath! | You kill an enemy 5+ levels above you |
| `gravity_fail` | Gravity wins again! | You fall to your death |
| `low_level_fail` | Killed by a lowbie. Embarrassing! | An enemy 10+ levels below you kills you |
| `nemesis` | Him again? Your nemesis strikes again! | Same enemy kills you the 5th time or more |

### Your own sound files
1. Name your files `01`, `02`, `03` and so on, up to `30`. Only **.ogg** and **.mp3** work (for example `01.ogg`, `02.mp3`).
2. Put them into `Interface/AddOns/DSD/Media/Custom/`.
3. Close the game completely and start it again (a /reload is not enough: the game only knows files that were there when it started).
4. In **Settings > Show all settings**, pick the file in the **Sound** column of any call. **Own sound files** lists what DSD found and where each file is used.

An addon cannot read a folder, so DSD tries every number from 01 to 30 at login (`/dsd files` looks again).
Your own files play at full level on the chosen channel; use the game's volume slider for that channel.
Files named after a slot (`first_blood.ogg` ...) from before 4.0.0 still work with the old setting.

The classic lines:

`kill_01` ... `kill_10` (a plain kill, one at random):

| File | Line |
|---|---|
| `kill_01` | Well played. Not by them, though. |
| `kill_02` | GG. Easy game! |
| `kill_03` | Was that a player or a training dummy? |
| `kill_04` | Too easy. Keep going! |
| `kill_05` | Another one for the collection! |
| `kill_06` | Outstanding! Do it again! |
| `kill_07` | Sit down! |
| `kill_08` | Don't stop now, they're still coming! |
| `kill_09` | Flawless. Well, almost. |
| `kill_10` | Somebody call them a spirit healer! |

`death_01` ... `death_10` (the male death calls, your own death in world PvP, one at random):

| File | Line |
|---|---|
| `death_01` | You have been slain! |
| `death_02` | You have been slain. Again! |
| `death_03` | You have been deleted! |
| `death_04` | You have been humbled! |
| `death_05` | You have been outplayed! |
| `death_06` | Shut down! Back to the graveyard! |
| `death_07` | You died. Blame the lag! |
| `death_08` | Spirit healer! Party of one! |
| `death_09` | Ouch! That one goes in the highlight reel! |
| `death_10` | Revenge is now on the menu! |

`death_f_01` ... `death_f_12` (the female death calls, recorded by the repository owner):

| File | Line |
|---|---|
| `death_f_01` | Aww, did you just die? Cute. |
| `death_f_02` | Wow. You made that look easy. For them. |
| `death_f_03` | Was that your plan? Bold. |
| `death_f_04` | Don't worry, sweetie. The spirit healer likes you. |
| `death_f_05` | Lying down already? It's not even nap time. |
| `death_f_06` | Try pressing your buttons next time. |
| `death_f_07` | You fought bravely. Just kidding. |
| `death_f_08` | Oh honey. No. |
| `death_f_09` | They will be laughing about that one for weeks. |
| `death_f_10` | Back to the graveyard, champ! |
| `death_f_11` | You have been slain, sweetie! |
| `death_f_12` | Well. That was embarrassing. |

## Installation
1. Download **DSD-4.1.0.zip** from [Releases](https://github.com/3mbr4ce/dsd/releases) and put the **`DSD`** folder into `<WoW Forever>/_forever_/Interface/AddOns/`
   (the folder must contain `DSD.toc` directly). Your fights, friends and settings from earlier versions stay.
2. Start the game, then type `/dsd`.

## Commands
| | |
|---|---|
| `/dsd` | open or close DSD |
| `/dsd add First Last` | add a friend (no name: your target) |
| `/dsd remove First Last` | remove a friend |
| `/dsd home`, `map`, `fights`, `board`, `trophies`, `friends`, `settings` | open that tab |
| `/dsd add-fight` | add a fight by hand |
| `/dsd sync` | ask every friend for what you missed |
| `/dsd status` | how sharing with each friend is doing |
| `/dsd files` | look for your own sound files again |
| `/dsd demo` | sample data on or off (made-up data, display only) |
| `/dsd test` | the next kill of a pretend streak (try it a few times quickly) |
| `/dsd sounds` | play every voice line |
| `/dsd about` | DSD's page in the game's Options > AddOns |
| `/dsd reset-window` | put the window back in the middle |

## Tests
`lua5.1 tests/run_tests.lua` runs pretend clients against a WoW API mock: detection, rumbles, every announcer
call 1 to 12, voice line sets, own files, falls, map spots, points, zones, the new window and its settings,
German texts, live sharing, login catch-up, relaying, moving 3.x data to 4.0, the trophy collection, the big window
and the map marks.

## Credits
* **[Grudgekeeper](https://www.curseforge.com/wow/addons/grudgekeeper)** by vebjorn
  ([GitHub](https://github.com/vBaustad/Grudgekeeper)), MIT licence: the popup effect textures (`Media/FX`),
  the effect sounds (`Media/Sounds/fx_*.ogg`), the War Map's honeycomb data and zone art (`DSD_HexData.lua`,
  `DSD_ZoneArt.lua`, `Media/Map`), and the way the map reads zones and spots. The kill detection also follows
  Grudgekeeper's findings. DSD does not need Grudgekeeper installed. The full licence is in
  `DSD/LICENSE-Grudgekeeper.txt` and below.

```
MIT License

Copyright (c) 2026 vebjorn

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Author

Made by **3mbr4ce**. Find all my addons on [CurseForge](https://www.curseforge.com/members/3mbr4ce/projects) and everything else on [Linktree](https://linktr.ee/3mbr4ce).

Found a bug or have an idea? Open an [issue on GitHub](https://github.com/3mbr4ce/dsd/issues).

## Support
DSD is free. If it saves you some time or makes your world PvP a bit more fun, feel free to buy me a coffee. No obligation at all.

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/T1Y62C3ZJB)

## License
© 2026 3mbr4ce. All rights reserved. See [LICENSE](LICENSE).
You may download DSD from its official pages (CurseForge and the GitHub releases) and use it in World of Warcraft.
Please do not copy, modify or redistribute it without written permission.

Exception: the Grudgekeeper parts named under Credits stay under the MIT licence.
