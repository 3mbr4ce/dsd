![DSD - Deal Some Death](https://raw.githubusercontent.com/3mbr4ce/dsd/main/docs/logo.png)

# DSD - Deal Some Death

[![YouTube](https://img.shields.io/badge/youtube-FF0000?logo=youtube)](https://www.youtube.com/@3mbr4ce) [![Ko-fi](https://img.shields.io/badge/ko--fi-FF5E5B?logo=kofi)](https://ko-fi.com/T1Y62C3ZJB) [![Linktree](https://img.shields.io/badge/linktree-43E55E?logo=linktree)](https://linktr.ee/3mbr4ce)

***
**World PvP tracker for World of Warcraft: Forever.** DSD keeps count of your kills, deaths and assists out in the world, notes who was in each fight (a clean 1v1 or a **rumble**), calls out your multi-kills and kill streaks with an arena-style announcer and big kill popups, and shares all of it with your friends. No guild needed. Type **/dsd**.

![Dashboard](https://raw.githubusercontent.com/3mbr4ce/dsd/main/docs/img/dsd-02-dashboard.png)


***
## Features

* **Dashboard**: your kills, deaths, assists, KDA, current and best kill streak and rumbles, plus a table of every character in your group with KDA, level, XP, class, item level and online status. Click any column title to sort.
* **Profile sheets**: the person icon next to every character opens their profile: who they killed most and who killed them most, by player and by class, the average level of the players they killed, their best zone and first bloods.
* **Your characters together**: your main and alts share all their data, so each one sees the others' kills and stats, and everything your friends sent.
* **Resizable window**: drag the bottom-right corner, the lists and Highlights grow with it.
* **Days and calendar**: All time by default. Step through the days or open the calendar to see who got how many kills on any day.
* **Fights**: every kill, death and assist, yours and your friends'. Click one for the details: killing blow, zone, time, 1v1 or rumble (N vs M), and every ally and enemy around, in class colour with level and class. A search bar finds any fight by player, enemy, zone or class.
![Fights](https://raw.githubusercontent.com/3mbr4ce/dsd/main/docs/img/dsd-03-fights.png)

* **Highlights**: today's first blood, who is on a kill streak right now, the biggest rumble, today's top killers, the longest streak, the enemy your group hunts most, your nemesis and every manual change.
![Highlights](https://raw.githubusercontent.com/3mbr4ce/dsd/main/docs/img/dsd-04-highlights.png)

* **Announcer**:
  * **First Blood, every day**: the first kill of the day in your friend group. Everyone hears it.
  * **Multi-kills** (kills within 18 seconds, adjustable): Double Kill, Triple Kill, Ultra Kill, Rampage.
  * **Kill streaks**: Killing Spree, Dominating, Mega Kill, Unstoppable, Wicked Sick, Monster Kill, Godlike, Beyond Godlike, then a random call for every kill after 10.
  * **Plain kills**: ten sarcastic pep lines, like "Well played. Not by them, though."
  * **Death calls** when you die: a male announcer ("You have been slain!") or a female voice that teases you ("Oh honey. No."). Off, male, female or mixed.
  * Prefer quiet? Switch to **WoW sounds** and every voice line becomes one of the game's own sounds.
***
* **Friends' kills and deaths** pop up live: "An enemy has been slain!" with who made the kill and their current kill streak, or "An ally has been slain". Optionally you hear the friend's real announcer call (Double Kill, Godlike ...) instead.
* **Kill popups** in three styles (Fire, Modern, Blizzard), with adjustable size, position and duration.
* **Three looks** for the window: Modern, Blizzard and Grudge.
* **Settings** for volume, sound channel, what to track, sharing and the minimap button. Your own sound files can replace any voice line.
* **Manual entries** (Settings > Add or remove a kill by hand): add a kill, death or assist DSD missed, or remove one of your own. Every manual change is marked and shown to the whole group in Highlights.
* **Demo mode**: a small toggle that fills DSD with made-up characters, friends and fights (you included), to see how it looks populated. Your real data stays untouched.
* A page in the game's **Options > AddOns** with About and links.

![Settings](https://raw.githubusercontent.com/3mbr4ce/dsd/main/docs/img/dsd-06-settings.png)
***

## Playing with friends

Add your friends' characters with **+ Add Friend** (or `/dsd add First Last`, or target them first). DSD shares kills over hidden addon whispers, only between the characters on your list, so you don't need a guild. When you log in, it fetches everything you missed from whoever is online.

* Your friends need DSD too, and you need to be on each other's list. Your own characters don't need adding: they share their data automatically.
* Addon whispers only work within your faction, and trial or Veteran accounts can't send them.

![Friends](https://raw.githubusercontent.com/3mbr4ce/dsd/main/docs/img/dsd-05-friends.png)
***

## How it works

Forever closes the combat log to addons, so DSD uses what the game still gives: killing blows, the death recap, and the players it sees around you (nameplates, target, mouseover, group). Open world only: no battlegrounds, arenas or instances. There are no damage numbers. DSD is all about K / D / A.

![Settings](https://raw.githubusercontent.com/3mbr4ce/dsd/main/docs/img/dsd-01-settings.png)
***

## Commands

* `/dsd` opens or closes the dashboard
* `/dsd add First Last` / `/dsd remove First Last`
* `/dsd fights`, `/dsd highlights`, `/dsd friends`, `/dsd settings`
* `/dsd sync` asks every friend for what you missed
* `/dsd demo` turns demo mode on or off (made-up data, display only)
* `/dsd test` plays the next kill of a test streak, `/dsd sounds` plays every sound
* `/dsd about` opens DSD's page in the game's options
* `/dsd help` lists all commands
***

## Why "DSD"?

The addon had its three letters before it had a name. D, S, D sit right under your fingers on WASD, so it's quick to type and easy to remember. The full name came afterwards to fit the letters: **Deal Some Death**. That's the whole idea: go out into the world, deal some death, and let your friends hear about it.
***

## Credits

Popup effect textures and effect sounds come from [Grudgekeeper](https://github.com/vBaustad/Grudgekeeper) by vebjorn (MIT licence). The kill detection also follows Grudgekeeper's findings. DSD does not need Grudgekeeper installed. All voice lines were recorded for DSD.
***

## Author

Made by **3mbr4ce**. Find all my addons on [CurseForge](https://www.curseforge.com/members/3mbr4ce/projects) and everything else on [Linktree](https://linktr.ee/3mbr4ce).

Found a bug or have an idea? Open an [issue on GitHub](https://github.com/3mbr4ce/dsd/issues).
***
## Support

DSD is free. If it saves you some time or makes your world PvP a bit more fun, feel free to buy me a coffee. No obligation at all.

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/T1Y62C3ZJB)

## License

© 2026 3mbr4ce. All rights reserved. You may download DSD from its official pages (CurseForge and the GitHub releases) and use it in World of Warcraft. Please do not copy, modify or redistribute it without written permission. The Grudgekeeper files stay under the MIT licence.
