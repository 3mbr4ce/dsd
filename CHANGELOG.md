# Changelog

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
