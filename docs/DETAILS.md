# DSD in detail

Every feature, how DSD finds fights, how sharing works, and the tests. The short version is in the [README](../README.md).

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

## Tests
`lua5.1 tests/run_tests.lua` runs pretend clients against a WoW API mock: detection, rumbles, every announcer
call 1 to 12, voice line sets, own files, falls, map spots, points, zones, the new window and its settings,
German texts, live sharing, login catch-up, relaying, moving 3.x data to 4.0, the trophy collection, the big window,
the map marks and the About page.
