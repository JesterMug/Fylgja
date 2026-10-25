# Fylgja

Fylgja is an iPhone app that turns your Apple Health data into a character sheet. Workouts, steps, sleep and mindful minutes earn XP, raise four stats and move you up a rank from E to S. Every morning it hands out three quests aimed at whatever is holding your rank back.

In Norse folklore a fylgja is a spirit that follows a person through their life. This one follows your Health history.

I built it as a university project for an iOS development unit.

<p>
  <img src="docs/screenshots/status.png" alt="Status screen with level, rank and the four stats" width="260">
  &nbsp;
  <img src="docs/screenshots/rank.png" alt="Rank screen showing the requirements for each rank" width="260">
</p>

## How it works

### XP and levels

You get XP for:

- workouts, 2 XP a minute, scaled by how hard the session was (heart rate, energy and pace against your own past sessions)
- sleep, 1 XP for every 10 minutes between 5 and 9 hours a night
- mindful minutes, 1 XP a minute
- days that meet two or three pillars, 20 XP
- any day with food logged, 15 XP

Each level costs `120 × level^1.4` XP, so level 1 takes 120 XP and level 22 takes about 9,100.

On first launch it reads up to ten years of your existing Health history, so you start with a level and rank that reflect what you have already done.

### Stats

| Stat | Comes from | Starts fading after | Half-life |
| --- | --- | --- | --- |
| Strength (STR) | Strength, functional and core training, climbing. HIIT and cross training count half here and half for Agility | 7 days | 35 days |
| Agility (AGI) | Every other workout type, daily steps over 5,000, VO2 max | 7 days | 21 days |
| Vitality (VIT) | Sleep length and how regular your bedtime is, resting heart rate and HRV against your 30-day baseline, mindful minutes | 4 days | 10 days |
| Willpower (WILL) | Days that meet at least two pillars, with a bonus for streaks | 2 days | 7 days |

The three pillars are training (a workout of 10 minutes or more), recovery (6 hours of sleep or 5 mindful minutes) and food (anything logged that day).

Stats fade if you stop, but toward a floor instead of back to zero. If you return after a break you get a retraining bonus until you are close to your old value. One huge session can't stand in for a month of steady training, because each day's gain is capped.

Tap a stat to open its ledger, which lists every session and night that moved it and by how much.

### Ranks

| Rank | Level | Stats needed |
| --- | --- | --- |
| E | 1 | Where everyone starts |
| D | 4 | Three stats at 25 |
| C | 9 | Three at 75, two of them at 110 |
| B | 15 | Three at 150, two of them at 220 |
| A | 22 | All four at 250, three of them at 330 |
| S | 30 | All four at 350, three of them at 480, and the assessment passed again |

Without any sleep data there is no Vitality, so you stay unranked until a night is recorded.

### Quests

Three quests are issued each morning, one for each pillar. They aim at your weakest stat and are sized from what you actually did over the last four weeks, so a runner gets a run of about their usual length rather than a generic target. The Quests screen also says what is holding back your next rank, for example "Willpower is 106 short of the 250 Rank A asks for". Quests close on their own when Health or the food log shows you did them, and past quests are kept in a history screen.

### Food

Search for a food by name or scan its barcode, and the details come from [Open Food Facts](https://world.openfoodfacts.org). There is a strip for the last seven days so you can log something you forgot, plus a nutrition history chart. One logged food a day meets the food pillar.

### Demo data

Settings (the profile button on the Status screen) has a Demo Data switch. It swaps in a generated player with a few months of Health history, which is the easiest way to try the app in Simulator, where there is no real Health data. The screenshots above use it.

## Privacy

Health data is read on the device and stored there with SwiftData. Nothing is uploaded. The only network requests are food searches and barcode lookups to Open Food Facts.

## Requirements

- Xcode 26.5 or later
- iOS 26.5 or later on iPhone or iPad
- Apple Health data for real use. A camera is needed for barcode scanning.

## Running it

1. Open `Fylgja.xcodeproj`.
2. Choose your team under Signing & Capabilities. HealthKit only works in a signed build on a device.
3. Run it on your iPhone and allow access to Health when asked.

To try it in Simulator, run it there, open Settings from the Status screen and turn on Demo Data.

## Tests

There are 118 tests in the `FylgjaTests` target, written with Swift Testing. They cover the level curve, XP awards, the stat engine, rank rules, the signal builder, the ledger, the food log store, the Open Food Facts client and the demo data. Run them with ⌘U, or:

```bash
xcodebuild test -project Fylgja.xcodeproj -scheme Fylgja -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

## Project layout

```
Fylgja/
  App/        app entry, root tabs, app model
  Engine/     level curve, XP, stats, ranks, quests, nutrition history
  Models/     SwiftData models
  Services/   HealthKit reads, demo Health data, Open Food Facts client
  Stores/     progression, quests and food log state
  Views/      Status, Quests, Skills, Food, onboarding, settings
FylgjaTests/  unit tests
```

## Built with

SwiftUI, SwiftData, HealthKit, VisionKit for barcode scanning, Swift Charts, and the Open Food Facts API.

Food data comes from Open Food Facts and is available under the [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/).

## Still to do

The Skills tab isn't wired up yet. It's meant to turn each type of workout you record into a skill of its own.
