# DSD sounds

WoW addons can only play **.ogg** and **.mp3** files that were there when the game started.
All classic voice lines in `Media/Sounds` were supplied by the repository owner (converted to .ogg, with quieter
copies for the volume setting in `v75`, `v50`, `v25`). The lines added in 4.0.0
are spoken by a computer voice:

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
