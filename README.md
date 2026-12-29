# MTG Life Counter

[![Download on the App Store](appstore.svg)](https://apps.apple.com/us/app/tabletop-life-counter/id6811382804)

![demo1](demo1.gif)
![demo2](demo2.gif)
![demo3](demo3.gif)

## About
Track the life totals of 1-4 players in a game of Magic the Gathering if you don't have any D20s. My friend asked if I could make this for him since we both like MTG, and I figured this would be relatively simple to make with SwiftUI; indeed it was. I did say I would not work on it much more, but I came back to it with some free time and rewrote the whole thing, so there are now proper seating layouts, a second counter, a dice bag, and a history you can undo out of. If you like this app or found it useful, I would appreciate if you starred it or even shared it with your friends. It is also on the App Store, linked above, though under a slightly different name, since Apple does not allow a trademark like `MTG` in the name of an app.

## Usage
Tap the right half of a tile to go up by one, the left half to go down by one, or hold either side to run the number quickly. The small `+` and `-` in the bottom corners are there as a reminder of which side does what, and a tile fades once its player is out. The screen stays awake the whole time, and everything grows with the window, so it reads the same on an iPad as it does on a phone. <br>
The control bar holds, from left to right, settings, the dice bag, a reset menu, the game clock, and the history. It sits along the bottom of the screen, or through the middle when the layout leaves room for it there. On iPhone Duo, it can move beside the board, under the time and Wi-Fi. Tap the clock to pause or resume it and hold it to set it back to zero. The reset button asks whether you want a whole new game, only the life totals, or only the counters. <br>
When the second counter is on, each tile carries a badge along its bottom edge. Tap it and that tile switches over to the counter, which you then change with the very same taps. It slips back to life totals on its own after five seconds, or as soon as you tap the badge again.

## Features
* Seating - There are four layouts, for one, two, three, and four players. Every tile is rotated to face the seat it belongs to, so the device can sit flat on the table and nobody has to read a number upside down or pass it around.
* Counters - The second counter can track commander damage, poison, energy, wins, experience, or storm. Pick which one in settings, or turn it off if you are only counting life.
* Dice - The bag has a D4 through D20, a coin, and a custom die of any size up to 1000. Every seated player gets their own, thrown at once, and ties can be re-rolled automatically if you are deciding who goes first.
* History - Every change is written down with the time, the player, and the total it left them on. Swipe a line away and that change is undone, so a mistake costs one swipe instead of counting back by hand.
* Settings - Name each player, give them one of eight colors, choose the layout, and set a starting total of 20, 30, 40, or 50, or anything from 1 to 999. You can also go black, hide the status bar, set how far a hold moves the number, and turn on a two-finger tap that hands life to your opponent for lifelink.
* Storage - The game and all of your settings are saved on the device between launches. There is no networking of any kind, so nothing ever leaves it.
* Siri - Four shortcuts, each one followed by the name of the app: `Roll the dice`, `Start a new game`, `Reset the counters`, and `Show the history`.

## Installation
1. Clone this repository or download it as a zip folder and uncompress it.
2. Open up the `.xcodeproj` file, which should automatically launch Xcode.
3. You might need to change the signing of the app from the current one.
4. Click the `Run` button near the top left of Xcode to build and install.

#### Prerequisites
Hopefully this goes without saying, but you need Xcode, which is only available on Macs.

#### Notes
You can run this app on the Xcode simulator or connect a physical device. <br>
The device must be either an iPhone or iPad running iOS 17.0 or newer. <br>

## SDKs
* [SwiftUI](https://developer.apple.com/xcode/swiftui/) - Helps you build great-looking apps across all Apple platforms.
* [AppIntents](https://developer.apple.com/documentation/appintents) - Make your app’s actions discoverable with system experiences.
* [UIKit](https://developer.apple.com/documentation/uikit/) - Construct and manage a graphical, event-driven user interface.

## Bugs
If you find one, feel free to open up a new issue or even better, create a pull request fixing it. 

#### Resolved
- [x] If a player hits zero, and then presses `cancel` in the restart dialogue, any subsequent swipes will also invoke the dialogue. Fixed by storing an array of players who have lost and skipping them in the check for other player who have hit zero.
- [x] If a player keeps on trying to decrease their score below zero, it will take that many swipes to bring it back up, even though the text would still say `0`. Fixed by simply not allowing that.

## Change Log
* v1.0 - initial release
* v1.1 - more player support
* v1.2 - restart bug fix
* v1.3 - negative score fix
* v1.4 - support iOS 18 icons
* v1.5 - rewrite & App Store
* v1.6 - iPhone Duo layout

## Contributors
Sachin Agrawal: I'm a self-taught programmer who knows many languages and I'm into app, game, and web development. For more information, check out my website or Github profile. If you would like to contact me, my email is [github@sachin.email](mailto:github@sachin.email).

## License
This package is licensed under the [MIT License](LICENSE.txt).
