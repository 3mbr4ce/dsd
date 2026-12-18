<p align="center"><img src="docs/logo.png" alt="DSD - Deal Some Death" width="160"></p>

# DSD - Deal Some Death

A world PvP tracker for **World of Warcraft: Forever** (Interface 16001). DSD keeps count of your kills,
deaths and assists out in the world, notes who was in each fight (a clean 1v1 or a **rumble**), calls out
your multi-kills and kill streaks with a DotA-style announcer and big kill popups, and shares all of it with
your friends' characters. No guild needed. Type **`/dsd`**.

**Version 3.0.0.** English only. Please report what you see in game.

<p align="center">
  <img src="docs/img/dsd-02-dashboard.png" alt="Dashboard" width="49%">
  <img src="docs/img/dsd-03-fights.png" alt="Fights" width="49%">
</p>
<p align="center">
  <img src="docs/img/dsd-04-highlights.png" alt="Highlights" width="49%">
  <img src="docs/img/dsd-05-friends.png" alt="Friends" width="49%">
</p>
<p align="center">
  <img src="docs/img/dsd-06-settings.png" alt="Settings" width="49%">
  <img src="docs/img/dsd-01-settings.png" alt="Settings (Grudge look)" width="49%">
</p>

<p align="center"><sub>Screenshots in demo mode: every name is made up.</sub></p>

## Features
* **Dashboard**: your K / D / A, KDA, current and best kill streak, rumbles, and a table of every character:
  you and your friends, with KDA, level, XP, class, K / D / A, best streak, item level and online status.
* **Sort any list**: click a column title (Dashboard, Fights, Friends) to sort by it, most to least; click again
  for least to most. An arrow marks the sorted column.
* **Profile sheets**: the person icon next to every character opens their profile: who they killed most and who
  killed them most, the class they killed most and the class that killed them most, the average level of the
  players they killed (and of their killers), their best zone, first bloods and last fights.
* **Days and calendar**: the dashboard shows **All time** by default. Step through the days with **< >**,
  or open the **Calendar** (a month grid with the group's kills per day; hover a day for everyone's K / D / A)
  and click a day. A day view ranks everyone by kills that day, shows that day's first blood (FB) and best
  streaks. The Fights tab follows the same day. Days run from local midnight to midnight.
* **Your own characters**: every character on your account that runs DSD shares the same data, so your alt
  sees your main's kills and stats (and everything your friends sent it) and the other way round. Your alts
  show on the dashboard as "(your alt)". Don't add your own characters as friends: DSD does this by itself.
* **Resizable window**: drag the bottom-right corner. Lists show more rows and Highlights spreads out.
* **Add Friend**: on the first start the dashboard is empty with a big **+ Add Friend** button. Type a
  friend's character name (First Last), or target them first and the name is filled in.
* **Fights**: every kill, death and assist (yours and your friends'), filter by All / Mine / Friends / Rumbles,
  and a **search bar** (player, enemy, zone, class or event; every word must match).
  Click one for the detail: killing blow, enemy (class, level), zone, time, **1v1 or rumble (N vs M)**,
  the friendly players who were fighting beside you and the enemy players around (each in class colour with
  level and class), the streak at that kill, and who relayed it to you.
* **Highlights**: today's first blood, who is on a kill streak right now, the biggest rumble (today and all
  time), today's top killers, the longest kill streak and best multi-kill, the enemy your group kills most,
  your nemesis (the enemy that kills your group most) and every manual change.
* **Announcer** (your own kills):
  * Multi-kills, kills within 18 seconds of each other (adjustable): Double Kill, Triple Kill, Ultra Kill,
    Rampage (5 and every further rapid kill).
  * Kill streaks, kills without dying: 3 Killing Spree, 4 Dominating, 5 Mega Kill, 6 Unstoppable,
    7 Wicked Sick, 8 M-m-m-Monster Kill, 9 Godlike, 10 Holy Shit (shown as **Beyond Godlike**),
    then a random streak call for every kill after 10. Any death ends the streak.
  * **First Blood, every day**: the first kill of the day by anyone in your friend group. Everyone's addon
    plays the first blood sound with a popup naming who killed which enemy player. If two friends kill in the
    same moment, each may hear their own first blood called; the stats then show the real first one by the
    kill times (a tie goes to the name first in the alphabet), the same for everyone.
  * A plain kill (no bigger call): one of ten sarcastic pep lines at random, like "Well played. Not by them,
    though." or "Sit down!".
  * A multi-kill and a streak on the same kill play one after the other, multi-kill first.
* **Death calls**: when you die to an enemy player in the world, a random line plays (never the same twice in
  a row): ten in a male announcer voice ("You have been slain!", "You have been deleted!", ...) and twelve in a
  female voice teasing you ("Aww, did you just die? Cute.", "Oh honey. No.", ...). Settings: Off, Male, Female or Mixed.
* **Kill popups** in three styles: **Fire** (burning glow, flames, light rays, a slash and sparks, the title
  punches in; Grudgekeeper-like), **Modern** and **Blizzard**. Size, position and how long a popup stays on
  screen (1.5 to 10 seconds) are adjustable.
* **Friends' kills and deaths** pop up small and live, with a notification voice on your side:
  **"An enemy has been slain"** when a friend gets a kill (the popup shows who it was and their current kill
  streak, like "Kill streak: 4 (DOMINATING!)"), **"An ally has been slain"** when a friend dies
  to an enemy player (toggle in the settings). With **Friends' kills play their announcer calls** (on by
  default) a friend's kill plays its real announcer line instead: Double Kill, Killing Spree, Godlike, or one of
  the pep lines for a plain kill.
* **Three looks** for the window: **Modern** (the DWD / AWA dark slate), **Blizzard** (dialog border, red
  buttons, gold text) and **Grudge** (blood red, bronze, parchment).
* **Settings**: look, popup style and size, test buttons, volume (off / 25 / 50 / 75 / 100 %), sound
  channel, your own sound files, what to track, sharing, multi-kill window, minimap button.
* **Options > AddOns page** in the game's settings: buttons that open DSD's settings or dashboard, About,
  and copyable links (Linktree, my CurseForge projects, Ko-fi, GitHub). `/dsd about` opens it.
* **Manual entries**: Settings > **Add or remove a kill by hand**. Add a kill, death or assist DSD missed (target
  the enemy and the name, class and level are filled in), or remove one of your own records. You can only change
  your own records. Manual records are shared like any other and marked with **\*** in Fights; every manual
  add or removal is listed for the whole group under **Highlights > Manual changes**, so nobody can quietly pad
  their stats. Friends need 0.9.2 or later to see removals.
* **Demo mode** (small toggle at the bottom of the settings, or `/dsd demo`): fills every view with made-up
  characters (you and your alts included), friends, fights and stats so you can see DSD populated, for example for screenshots. Display only: your real
  data is kept aside, still tracked and shared, never overwritten, and nothing made up is ever sent or saved.
  Off again with the same toggle or at your next login.
* **Minimap button**: left-click dashboard, right-click settings, drag to move.

## How detection works
Forever closes the combat log to addons, so DSD uses what the client still gives (the same sources
Grudgekeeper uses), open world only (no battlegrounds, arenas or instances):
* **Kill**: `PARTY_KILL` with your (or your pet's) killing blow on an enemy-faction player.
* **Assist**: a groupmate's killing blow on an enemy player while you were in the fight, or an enemy
  player you had targeted in the fight dying to someone else.
* **Death**: you died and the death recap names an enemy player DSD saw around you.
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
* Fight records carry each player's class and level ("Name/8/34"). A friend still on 0.9 sees those
  suffixes in the names until they update.

## Sounds
**Voice lines or WoW sounds**: Settings > Audio switches between the voice lines (default) and **WoW sounds**,
which turns every voice line off and plays the game's own sounds instead: raid warning horn (first blood),
battleground fanfare (multi-kills), level-up chime (streaks), quest complete (kills, a friend's kill), alarm bell
(a friend's death), ready check (your own death). Popup effect sounds stay.

WoW addons can only play **.ogg** and **.mp3** files that were there when the game started. Video (.mp4)
cannot be played; popups are textures and text animated in Lua.

All voice lines in `Media/Sounds` were supplied by the repository owner (converted to .ogg, with quieter
copies for the volume setting).

**Your own voice lines**: put files named after the slots into `DSD/Media/Custom/` (`.ogg` or `.mp3`),
tick **Use my own sound files** in the settings and **restart the game** (not just `/reload`):

`first_blood`, `double_kill`, `triple_kill`, `ultra_kill`, `rampage`, `killing_spree`, `dominating`,
`mega_kill`, `unstoppable`, `wicked_sick`, `monster_kill`, `godlike`, `holy_shit`, `kill_01` ... `kill_10`,
`an_enemy_has_been_slain` (a friend got a kill), `an_ally_has_been_slain` (a friend died)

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

For example `DSD/Media/Custom/an_ally_has_been_slain.mp3`.

The volume setting picks pre-made quieter copies (`Media/Sounds/v75`, `v50`, `v25`) of the built-in sounds;
your own files play at full level on the chosen channel, so use the game's volume slider for that channel.

## Installation
1. Download **DSD-3.0.0.zip** from [Releases](https://github.com/3mbr4ce/dsd/releases) and put the **`DSD`** folder into `<WoW Forever>/_forever_/Interface/AddOns/`
   (the folder must contain `DSD.toc` directly).
2. Start the game, then type `/dsd`.

## Commands
| | |
|---|---|
| `/dsd` | open or close the dashboard |
| `/dsd add First Last` | add a friend (no name: your target) |
| `/dsd remove First Last` | remove a friend |
| `/dsd fights`, `/dsd highlights`, `/dsd friends`, `/dsd settings` | open that tab |
| `/dsd about` | DSD's page in the game's Options > AddOns |
| `/dsd demo` | demo mode on or off (made-up data, display only) |
| `/dsd sync` | ask every friend for what you missed |
| `/dsd test` | the next kill of a pretend streak (try it a few times quickly) |
| `/dsd sounds` | play every voice line |

## Tests
`lua5.1 tests/run_tests.lua` runs three pretend clients against a WoW API mock: detection, rumbles, every
announcer call 1 to 12, the multi-kill window, deaths, assists, live sharing, login catch-up and relaying.

## Credits
* Popup effect textures (`Media/FX`) and effect sounds (`Media/Sounds/fx_*.ogg`, made by their author with
  ElevenLabs) are from **[Grudgekeeper](https://github.com/vBaustad/Grudgekeeper)** by vebjorn, MIT licence
  (see `DSD/Media/FX/LICENSE-Grudgekeeper.txt`). The kill-detection approach also follows Grudgekeeper's
  findings. DSD does not need Grudgekeeper installed.
* Looks and widgets come from DWD and AWA (same author).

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

Exception: the Grudgekeeper files named under Credits stay under the MIT licence.
