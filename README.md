![DSD - Deal Some Death](docs/logo.png)

# DSD - Deal Some Death

**Part of [WASD AddOn Suite](https://github.com/3mbr4ce/wasd-addon-suite) by 3mbr4ce**

[![YouTube](https://img.shields.io/badge/youtube-FF0000?logo=youtube)](https://www.youtube.com/@3mbr4ce) [![Ko-fi](https://img.shields.io/badge/ko--fi-FF5E5B?logo=kofi)](https://ko-fi.com/T1Y62C3ZJB) [![Linktree](https://img.shields.io/badge/linktree-43E55E?logo=linktree)](https://linktr.ee/3mbr4ce)

***
**World PvP tracker for World of Warcraft: Forever.** DSD counts your kills, deaths and assists out in the world, calls out your multi-kills, kill streaks and milestones with an arena-style announcer and big kill popups, paints your fights on a hex map of the world, and turns it all into points, trophies and a weekly ranking with your friends. No guild needed. In English and German. Type **/dsd**.

![Home](docs/img/dsd4-home.png)

***
## Features

* **Quick start**: three choices (language, how much DSD should say, a first friend) and you are ready. Until your first fight, Home shows what to do next.
* **Home**: kills, deaths, assists and your streak for today, this week, this month or all time, your friends with level, K/D, their streak right now and status, your latest fights and the highlights.
* **Profile**: level and XP, all-time numbers and points, your next goal, your rivals and your best zone. Click a friend to see their profile.
* **Map**: every open-world zone on a honeycomb. **Me** shows where you win (gold), where it is even (brown) and where you lose (red), with your K/D in every zone. **Friends** shows who holds each zone: the most kills and assists, in that friend's own colour. Today, Week, Month or All time.
![Map](docs/img/dsd4-map.png)

* **Open a zone** to see the zone's own map with a mark for every fight (circle kill, triangle assist, X death) and who did what there. **Hover a mark** for who killed whom, class, level, time, points and helpers, and **click it** to jump to that fight.
![One zone](docs/img/dsd4-zone.png)

* **Win-back challenges**: where you lose a lot, DSD gives you a goal. Reach it and hear **"Area liberated!"**
* **Fights**: every fight by day, yours and your friends', with filters and a search. Click one for the enemy, the players around, what was special about it and **Show on map**.
![Fights](docs/img/dsd4-fights.png)

* **Leaderboard**: points this week (new round every Monday), an **All time** ranking, the best of the week, a weekly group challenge and a bounty on the enemy who kills your group most. **Classes**: how you do against every enemy class.
![Leaderboard](docs/img/dsd4-leaderboard.png)

* **Trophies**: a collection to gather, like achievements. Cups to take from your friends, goals to reach and a few just for fun, like "Trampled by a Gnome". Earned trophies keep their date, the rest show your progress. Click one to see every friend's progress. They come in sets, and older sets can still be earned.
![Trophies](docs/img/dsd4-trophies.png)

* **Points** by the enemy's level colour: red 3, orange 2, yellow 1, green 0.5, grey 0.25. Quick kills multiply: double x1.5, triple x2, four or more x3. Killing your nemesis gives 2 extra.
* **Announcer**:
  * **First Blood, every day**: the first kill of the day in your friend group. Everyone hears it.
  * **Multi-kills**: Double Kill, Triple Kill, Ultra Kill, Rampage.
  * **Kill streaks**: Killing Spree up to Godlike, then Beyond Godlike.
  * **Milestones and special moments**: kills today, kills in a row and lifetime kills, David vs Goliath, Area captured, Area liberated, Nemesis, Low-level fail and Gravity fail.
  * **Voice lines**: Classic, New or Mixed.
  * Death calls that tease you, and sarcastic lines for plain kills.
* **Every call your way**: voice on or off, popup on or off, the DSD voice or **your own sound file**, and a Test button. Or pick a preset: Default, First blood only, Off.
![Kill popup](docs/img/dsd4-popup.png)

* **Popups** in three styles (Fire, Modern, Blizzard) with size, duration and position.
* **Three looks** for the window (Modern, Blizzard, Grudge), a window size setting and a **maximize** button for a big window with a big map.
* **Settings** sorted into pages, with a search. **Show all settings** adds a page for every group of calls.
* Falling deaths never count, your streak survives a /reload, and battlegrounds can count if you want.
![Settings](docs/img/dsd4-settings.png)

***
## Playing with friends

Add your friends' characters on the **Friends** tab (or `/dsd add First Last`, or target them first). DSD shares kills over hidden addon whispers, only between the characters on your list, so you don't need a guild. When you log in, it fetches everything you missed from whoever is online. Every friend picks their own colour for the map.

* Your friends need DSD too, and you need to be on each other's list. Your own characters don't need adding: they share their data automatically.
* Addon whispers only work within your faction, and trial or Veteran accounts can't send them.

![Friends](docs/img/dsd4-friends.png)

***
## How it works

Forever closes the combat log to addons, so DSD uses what the game still gives: killing blows, the death recap, the players it sees around you (nameplates, target, mouseover, group) and where you stand on the map. Open world only, battlegrounds if you switch them on. There are no damage numbers. DSD is all about K / D / A.

**Your own sounds**: name your files 01, 02, 03 ... (.ogg or .mp3), put them into `Interface/AddOns/DSD/Media/Custom`, restart the game completely and pick them in the Sound column of any call.

More for the curious: [how detection and sharing work](docs/DETAILS.md) and [every voice line](docs/SOUNDS.md).

***
## Installation

1. Download **DSD-5.0.0.zip** from [Releases](https://github.com/3mbr4ce/dsd/releases) and put the **`DSD`** folder into `<WoW Forever>/_forever_/Interface/AddOns/` (the folder must contain `DSD.toc` directly). Your fights, friends and settings from earlier versions stay.
2. Start the game and type `/dsd`.

***
## Commands

* `/dsd` opens or closes DSD
* `/dsd add First Last` / `/dsd remove First Last`
* `/dsd home`, `/dsd map`, `/dsd fights`, `/dsd board`, `/dsd trophies`, `/dsd friends`, `/dsd settings`
* `/dsd add-fight` adds a fight by hand
* `/dsd sync` asks every friend for what you missed
* `/dsd status` shows how sharing with each friend is doing
* `/dsd files` looks for your own sound files again
* `/dsd demo` turns sample data on or off (made-up data, display only)
* `/dsd test` plays the next kill of a test streak, `/dsd sounds` plays every sound
* `/dsd about` opens the About page: the suite, links and credits
* `/dsd help` lists all commands

***
## Why "DSD"?

The addon had its three letters before it had a name. D, S, D sit right under your fingers on WASD, so it's quick to type and easy to remember. The full name came afterwards to fit the letters: **Deal Some Death**. That's the whole idea: go out into the world, deal some death, and let your friends hear about it.

***
## Credits

The popup effect textures, the effect sounds, the War Map's honeycomb and zone art, and the way the map reads zones and spots come from [Grudgekeeper](https://www.curseforge.com/wow/addons/grudgekeeper) by vebjorn, under the MIT licence (Copyright (c) 2026 vebjorn). The full licence text ships with DSD in `LICENSE-Grudgekeeper.txt`. The kill detection also follows Grudgekeeper's findings. DSD does not need Grudgekeeper installed. Thank you, vebjorn! All classic voice lines were recorded for DSD; the newer lines are spoken by a computer voice. And part of the credit goes to my real-life friends: DSD started with us challenging each other in world PvP. The licence text is in [LICENSE-Grudgekeeper.txt](DSD/LICENSE-Grudgekeeper.txt).

***
## WASD AddOn Suite

Four small addons for World of Warcraft: Forever, each made for one job. Same look, same version, an update every second Saturday.

| Addon | Type | What it does |
|---|---|---|
| [**AWA** - Azeroth Weighing & Assay](https://github.com/3mbr4ce/awa) | `/awa` | Counts the ore and herbs you gather and tells you what they are worth. |
| [**DSD** - Deal Some Death](https://github.com/3mbr4ce/dsd) | `/dsd` | Tracks your world PvP kills, deaths and assists, and shares them with your friends. |
| [**DWD** - Ding When Done](https://github.com/3mbr4ce/dwd) | `/dwd` | Shows the time and kills left until your next level. |
| [**WSW** - Whisper Some Wishes](https://github.com/3mbr4ce/wsw) | `/wsw` | Asks players near you for buffs and portals with one click. |

I build these addons for the way I play: small, simple, and each one made for one job. I still use plenty of other addons too. If you were looking for something this simple, they are for you as well.

***
## Author

Made by **3mbr4ce**. Find all my addons on [CurseForge](https://www.curseforge.com/members/3mbr4ce/projects) and everything else on [Linktree](https://linktr.ee/3mbr4ce).

Found a bug or have an idea? Open an [issue on GitHub](https://github.com/3mbr4ce/dsd/issues).

***
## Support

DSD is free, like everything in the WASD AddOn Suite. If it makes your time in Azeroth a bit more fun, feel free to buy me a coffee. No obligation at all.

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/T1Y62C3ZJB)

***
## License

© 2026-2027 3mbr4ce. All rights reserved. You may download DSD from its official pages (CurseForge and the GitHub releases) and use it in World of Warcraft. Please do not copy, modify or redistribute it without written permission. The Grudgekeeper parts stay under the MIT licence.

***
<sub>**Made with the help of AI.** I'm a generalist. I grew up with PCs and have been experimenting with all sorts of software since 2000, and in another community I'm a 3D artist who makes visual novels. So I know both sides: AI has hurt real artists of all kinds, and I take that seriously. I think the problem is the people who abuse it, not the tool. In the right hands, and in artists' hands too, it opens doors to so much more.</sub>
