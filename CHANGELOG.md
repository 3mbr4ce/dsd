# Changelog

## 5.0.0 (2027-01-01)
**Welcome to the WASD AddOn Suite.** AWA, DSD, DWD and WSW now belong together: same look, same version number, and an update every second Saturday.

### New
* DSD is now part of the WASD AddOn Suite by 3mbr4ce.
* The About page shows all four addons of the suite, in English and German. It is in DSD's own window now: Settings > About DSD, or `/dsd about`.
* On a first start, DSD picks German by itself if your game is in German. Your saved choice stays as it is.

## 4.1.0 (2026-12-31)
### Trophies: their own tab, a collection to gather
* Trophies moved out of the Leaderboard into their own **Trophies** tab, like achievements.
* Your collection: earned trophies light up with the date you earned them, the rest show how far you are. The top shows your total, for example "5 of 19", and each set's own count.
* Hover a trophy: what it is for, your number against the goal or the current holder, and what is still missing.
* Click a trophy: the details, who holds it or has earned it, and a progress bar for every friend.
* Trophies come in **sets**. The 14 trophies from 4.0 are **Set 1**. New versions add new sets, and new trophies carry a **New** badge until you have seen them. Older sets can still be earned.
* **Set 2: Winter** (new): Kill Machine (2000 kills), Night Owl (25 kills between midnight and 5 am), Hat Trick (three kills in one chain), Colour Wheel (a red, orange, yellow and green kill in one day), Old Grudge (kill your nemesis 5 times).
* Each trophy says whether your older fights count (big goals like Kill Machine and Night Owl) or whether it starts at zero (Hat Trick, Colour Wheel and Old Grudge count fights from 1 January 2027 on).
* Earned trophies stay earned, with their date. What you already had when you install 4.1.0 shows as "Earned before 4.1.0".
* Cups still move to whoever is best right now, but your collection remembers that you held one.
* A popup and a chat line when you earn a trophy. It waits until a fight is over, so it never holds up the kill calls. Settings > Popups > Trophy popups switches it off.
* Your friends' progress comes from the fights they already share, so friends need no update to show up.
* `/dsd trophies` opens the tab.

### Maximize
* A new button beside the close button makes the whole window big. Most of the extra room goes to the map; the text grows a little and Home and Fights show more rows.
* A second click brings back the normal window. DSD remembers the choice.

### Map marks you can hover and click
* In an opened zone, hover a mark: it grows a little and a tooltip shows who killed whom, class, level, how long ago, points and who helped.
* Click a mark: the Fights tab opens with every filter off, scrolls to that fight, selects it and lights it up for a moment.
* The same for assists, deaths and your friends' marks.
* Fights on the same spot share one mark with a small number. Its tooltip lists them all, and a click lets you pick one.
* Fights from before 4.0.0 or indoors still have no spot, so they have no mark.

### Fixes
* The About page in the game's Options no longer asks for a donation, and the Ko-fi link is gone from it (Blizzard's addon rules).
* Friends: the table no longer runs about 46 pixels past the window while the profile is open.
* Popups: in the Modern and Blizzard styles, the third line no longer sits on the edge of the box.
* Settings: rows light up under the mouse again, also while the mouse is on the row's switch or slider.
* The licence now names every part that comes from Grudgekeeper, including the map pictures and map data.
* The repository no longer carries an old copy of the tests in tests/tests.

## 4.0.3 (2026-12-28)
### Fixes
* Sharing: your new fights are sent to a friend even when the game's own friend list wrongly reports that friend as offline. Before, DSD trusted the friend list and sent nothing, while the friend still showed as online in DSD.
* Fights: shows your friends' fights again, not only your own ("Kira Stonewell killed ..."). A new menu picks Everyone, Only mine or one friend. The search also finds a friend's name.
* Map: in the Friends view, an opened zone shows everyone's fights and marks, not only yours.

### New
* `/dsd status`: for each friend, whether they are online, their DSD version, how many of their fights you hold, and when the last message and the last new fight arrived. Use it if a friend's fights don't show up.

## 4.0.2 (2026-12-26)
### Fixes
* Tables: the numbers now sit right under their column titles. Before, the values drifted further right with every column (Leaderboard, Home, Friends, Classes).
* Hovering a row or a button no longer hides its text. The hover is now a faint light behind the text, in every look.
* Column titles are always shown in full ("Assists", "Best streak", also in German). A column is never narrower than its title; the name column gives up the space.

### Tables
* Easier to read: a header bar, a faint line between columns and every second row slightly lighter.

## 4.0.1 (2026-12-26)
### Points
* New points by the enemy's level colour: red 3, orange 2, yellow 1, green 0.5, grey 0.25.
* Multi-kills multiply: kills within 18 seconds of each other are added up and multiplied once. Double kill x1.5, triple x2, four or more x3. A death ends the chain.
* Example: two orange kills in a row = (2 + 2) x 1.5 = 6 points. Three quick grey kills = 0.75 x 2 = 1.5 points.
* Grey kills give at most 3 points a day, counted after the multiplier.
* Killing your nemesis (an enemy who killed you 5 times or more) gives 2 extra points, after the multiplier.
* The streak bonus is gone.
* Fights from before 4.0.0 keep a flat 1 point each.
* The fight card shows how its points came together (colour, multiplier, nemesis, grey limit).

### Streaks
* Home: a Streak column in the friends table shows everyone's kill streak right now.
* The profile shows the streak right now, for you and for any friend you click.
* A streak now carries over to the next day until a death.

### Leaderboard
* New view "All time", next to "This week": everyone ranked by total points, with kills, deaths, assists, K/D and best streak. Click a name to see the profile.

## 4.0.0 (2026-12-24)
### New window
* A new, cleaner window: Home, Map, Fights, Leaderboard and Friends along the top, Settings on the right.
* First start: three quick choices (language, how much DSD should say, a first friend). Until your first fight, Home shows the next steps.
* Home replaces the dashboard and the Highlights tab: your numbers for today, this week, this month or all time, your friends, your latest fights and the highlights.
* A profile on the left: level and XP, all-time numbers and points, next goal, rivals and best zone. Click a friend to see theirs.
* Three looks for the window (Modern, Blizzard, Grudge) and a window size setting.
* Everything in English or German (Deutsch). The voices stay English.

### Map
* A honeycomb map of every open-world zone, after Grudgekeeper's War Map.
* Me: gold where you win, brown where it is even, red where you lose, with your K/D in the zone (green, yellow or red).
* Friends: the friend with the most kills and assists holds the zone, in their own colour. A tie is grey (contested).
* Today, Week, Month and All time.
* Click a zone to open it: the zone's own map with a mark for every fight, and who did what there.
* Fights now remember where they happened.
* Win-back challenges: where you lose a lot, a goal of kills in a row there. Reach it and the zone is liberated.

### Fights
* Grouped by day, with filters (all, kills, deaths, assists) and a search.
* A card for the selected fight: the enemy, the players around, what was special, and Show on map.

### Leaderboard
* This week: points (a new round every Monday), the best of the week, a weekly group challenge and a bounty. The challenge and the bounty can be switched off.
* Trophies: cups (King of the week, The Immortal, Landlord, Early Bird, Team Player), forever goals (Goliath Slayer, Sweet Revenge, Globetrotter, Class Enemy, Liberator, Thousand Slayer) and just for fun (Flight Student, Cannon Fodder, Trampled by a Gnome).
* Classes: kills and deaths against every enemy class.

### Points
* 1 point per kill. Enemies far below your level (grey) give 1 point per 5 kills, at most 3 a day.
* Extra points for streaks and for revenge on your nemesis, against enemies at your level or above.
* Your old fights count too.

### Announcer
* New lines: kills today (5 to 50), kills in a row (5 to 50), lifetime kills (100 to 1000), David vs Goliath, Area captured, Area liberated, Nemesis, Low-level fail and Gravity fail.
* Setting "Voice lines": Classic only, New only, or Mixed. In Mixed, a new, heavier line replaces the old ones on the same kill.
* After 10 kills in a row: Beyond Godlike (Holy Shit) every time, no more random calls.
* Nemesis plays on every death from the 5th by the same enemy.
* Every call can be set on its own: voice, popup, the sound it plays, and a Test button. Presets: Default, First blood only, Off. Any change makes it Custom.
* Your own sound files: name them 01, 02, 03 ... (.ogg or .mp3) in Media/Custom and pick one for any call.
* Shared announce: with "Same as my calls", your friends' multi-kills and streaks play the calls you set for your own (voice, sound file, popup), in a smaller popup with the friend's name.
* The WoW sounds mode is gone.

### Rules
* Falling to your death counts nowhere: no death, your streak goes on, only the Gravity fail call.
* Your kill streak survives a /reload and logging out.
* A team kill counts only if the friend was in the fight.
* New setting "Count battlegrounds" (off by default).

### Settings
* Sorted into pages (General, Kill calls, Popups, Map and points, Data and help), each with a short description and a search.
* "Show all settings" adds a page for every group of calls and for your own sound files.
* Every page has "Reset this page". Changes are saved right away.
* Delete everything now asks first.

### Data
* Your fights, friends and settings carry over. The window's look follows your old skin once.
* Friends on 3.x still share kills with you; the map and colours need 4.0.0.

### Credits
* The hex map's data and zone art come from Grudgekeeper by vebjorn (MIT licence). The licence text ships in LICENSE-Grudgekeeper.txt.

## 3.0.0 (2026-12-18)
* Profile sheets: a person icon next to every character on the dashboard opens their profile: who they killed
  most and who killed them most, the class they killed most and the class that killed them most, the average
  level of the players they killed and of their killers, best zone, first bloods, last fights.
* Sort every list: click a column title on the Dashboard, Fights or Friends list to sort by it (most to least,
  click again for least to most). Titles light up on hover; an arrow marks the sorted column.
* Dashboard: KDA is now the second column, right after the character.
* Fights: a search bar (player, enemy, zone, class, event; every word must match).
* Friends' kills can play their real announcer calls (multi-kill, streak or a pep line) instead of the generic
  "An enemy has been slain". New setting, on by default.
* Fix: the dashboard's list count was drawn over the "c" of "Sync now"; the list's count and arrows now sit below the list.

## 0.9.3 (2026-12-13)
* Wider window (900 px), so the Fights day arrows no longer overlap the list's arrows. Drag the bottom-right
  corner to resize it: lists show more rows and Highlights spreads out. The size is remembered.
* Your own characters: DSD's data is shared by every character on your account, so your main, your alts and
  their friends' kills show on all of them (the last character you played saved the newest data). A character
  of yours can no longer be a friend (that showed your main twice); such entries are dropped at login, and
  your alts appear on the dashboard as "(your alt)".
* Demo mode replaces you and your alts too: every name on screen is made up ("Aric Vale" and an alt).

## 0.9.2 (2026-12-13)
* Demo mode: a small toggle in the settings (or `/dsd demo`) shows made-up friends, fights and stats in every
  view. Display only: real data stays untouched, keeps being tracked and shared, and nothing made up is sent or saved.
* Manual entries: Settings > "Add or remove a kill by hand" adds a kill, death or assist DSD missed, or removes
  one of your own. Manual records sync like any other, are marked with * in Fights, and every manual add or
  removal shows for everyone under Highlights > Manual changes. Friends need 0.9.2 to see removals.

## 0.9.1 (2026-12-13)
* Fight details: allies and enemies around are listed one per line in class colour, with level and class.
  Fights record and share each player's class and level.
* Setting: popup duration (1.5 to 10 s, default 2.5 s).
* Friends' kill popups read "An enemy has been slain!" with who made the kill and their current kill streak.
* New **Highlights** tab: first blood today, current kill streaks, biggest rumble (today and all time), top
  killers today, longest streak and best multi-kill, most hunted enemy, nemesis. `/dsd highlights`.

## 0.9 (2026-12-13)
First release.
* DSD page in the game's Options > AddOns: open DSD's settings or dashboard, About, links.
* Plain-kill lines: "Well played. Not by them, though.", "GG. Easy game!", "Outstanding! Do it again!" (kill_01, 02, 06).
* Every voice slot (47) checked: each has its recording and its three quieter copies.

## 0.0.2 (2026-12-13)
* Your own recordings for the plain-kill lines (kill_01..10).
* Audio setting: Voice lines or WoW sounds (the game's own sounds, no voice lines).

## 0.0.1 (2026-12-13)
First prototype.
* Dashboard (K / D / A, KDA, streaks, rumbles, every friend's character with level, XP, class, item level),
  empty first start with **+ Add Friend**.
* Fights tab with detail: killing blow, enemy, zone, 1v1 or rumble, allies fighting, enemies around.
* Kill, assist and death detection in the open world (PARTY_KILL, UNIT_DIED, death recap, nameplates).
* DotA-style announcer: first blood, multi-kills (18 s window), kill streaks 3 to 10 then random.
* Kill popups: Fire, Modern, Blizzard. Window looks: Modern, Blizzard, Grudge.
* Friends: hidden addon whispers, record IDs, live sharing, login catch-up and relaying.
* Settings, minimap button, /dsd commands.
* Days: first blood every day for the whole friend group (everyone hears it, with who killed whom), day-by-day
  dashboard and fights (< > and a calendar), All time as the main view.
* All voice lines supplied by the author.
* A plain kill plays one of ten sarcastic pep lines (kill_01..10) instead of one kill sound.
* Death calls: "You have been slain!" and nine funny variants (death_01..10), plus twelve female lines (death_f_01..12, recorded by the author); one at random when you die in world PvP (Off / Male / Female / Mixed).
* Friend notifications: "An enemy has been slain" (a friend's kill) and "An ally has been slain" (a friend's death) on the receiving addons.
