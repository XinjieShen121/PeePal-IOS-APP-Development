# PeePal design

Version 2.0, December 2026. The app follows this file; change it here first.

## 1. What PeePal is for

Someone needs a restroom now. They are standing on a street, holding a phone in one hand, and may
not know the city. Every decision below is judged by one question: does it get them to an open door
sooner?

1. **Answer first.** After a one-second welcome, the app opens on the best restroom right now, with one button to walk there.
2. **Never block the search.** Finding a place needs no account. Only rating, reporting and adding do.
3. **Say only what we know.** Hours we can't read are shown as written, with no "open" label. Nothing says "saved" until it is.
4. **Let people pitch in easily.** Contributing takes a few taps, and never a latitude.

## 2. Brand

The logo, a smiling toilet roll on yellow, stays as Serena drew it. Don't recolour it or crop it inside the app.
The app icon uses the roll without the name, because iOS prints the name underneath. The welcome redraws the same
roll so its paper can move, with the name below the tile.

Yellow `#FFE49B` means "go". It fills the best pick, the main button, a chosen option and open pins.
Don't use it as decoration or as a page background, or it stops meaning anything. The logo's own tile on the
welcome is the one exception.

## 3. Colour

Defined in `App/Style.swift`, except the two welcome colours, which the launch screen needs in the asset catalogue. Ratios are text against its background; the minimum is 4.5.

| Token | Light | Dark | Use | Contrast |
|---|---|---|---|---|
| `brand` | `#FFE49B` | `#FFE49B` | Main action, chosen state, open pin | |
| `onBrand` | `#2B2210` | `#2B2210` | Text and icons on yellow | 12.6 |
| `page` | `#FFFFFF` | `#1B1913` | Pages and the panel | |
| `tint` | `#FFF4D6` | `#2C281D` | Search field, options, notices | |
| `ink` | `#2B2210` | `#F7F0DF` | Main text | 15.7 / 15.5 |
| `inkSoft` | `#665C45` | `#B9AF98` | Second-line text, outlines | 6.6 / 8.1 |
| `rule` | `#EBE2CC` | `#3B3628` | Lines between rows | |
| `openGreen` | `#1F6B3A` | `#86D39C` | "Open until 9 PM" | 6.5 / 9.9 |
| `alert` | `#A3341F` | `#FFA48F` | Closed, reported, errors | 6.2 / 7.7 on `tint` |

Colour never carries meaning alone. Open, closed and reported are always written out.

## 4. Type

Avenir Next, from the first version. Every style grows with the reader's text size.

| Style | Size | Weight | Use |
|---|---|---|---|
| `titleLarge` | 26 | Bold | Place name, form heading |
| `titleSmall` | 20 | Bold | List heading |
| `rowTitle` | 17 | Demi Bold | Row names, buttons |
| `text` | 16 | Medium | Body, fields |
| `small`, `smallBold` | 14 | Medium, Demi Bold | Distance, hours, labels |

Nothing is smaller than 14. Sentence case everywhere.

## 5. Layout

- Page margin 20, space between groups 20, inside a group 4 to 14.
- Every touch target is at least 44 by 44 points. Main buttons are 52 high.
- Corner radius: 22 for the best pick, 14 for buttons, 12 for fields and options.
- Side-by-side buttons stack when the text no longer fits.

## 6. Liquid Glass

On iOS 26 and later, glass is for controls that float over the map: the round buttons, the panel edge
and the system's own bars. Content sits on `page` at 82% so small text stays readable over any map.
Never put glass on glass, or on a row or card. Before iOS 26 the same controls are solid circles with a soft shadow.

## 7. Components

**Welcome.** The logo on `#FFFCF4` (dark: `#1B1913`), 220 points wide. The roll closes its eyes, the paper rolls
down, then opens onto the map: 0.8 seconds, then 0.4. The map loads behind it from the first moment, so the
paper fills a wait that was there anyway. It plays only when the app starts from closed, never on coming back to it.
A tap skips it, and so does the Siri shortcut. The location question waits until the map is in view. The system launch screen
is the same picture as the first frame; change `LaunchScreen.storyboard` and `WelcomeScreen.swift` together.

**Best pick card.** The nearest open place that needs no passcode and has no reported problem. If none
qualifies, the nearest open one. Tapping the card shows details; "Walk" opens walking directions in Apple
Maps. Hidden while searching or filtering, and when the location is unknown.

**Panel.** Always present, at three heights: a strip, half the screen, and full. The map stays usable at
the first two. Choosing a pin and choosing a row do the same thing.

**Row.** Name and rating, then distance and hours, then what to expect. A report adds "Problem reported".
All actions are on the details page. Nothing is hidden behind a swipe.

**Filters.** Open now, Accessible, No passcode, Tampons. They combine, and an empty result offers to clear them.

**Pin.** Yellow when open or unknown, grey when closed.

**Forms.** The label stays above the field. Errors sit under the field they belong to and say what to
enter; where only one or two things are needed, the button stays disabled until they are there. A disabled button is an outline, so it can't be mistaken for an option.

**Add a restroom.** Move the map under a fixed pin and the address fills in. A typed address is never overwritten.

## 8. States

| Situation | What people see |
|---|---|
| Location off | The full list from A to Z, why, and a button to Settings |
| Far from Boston | A note that PeePal covers Boston, and a button to look at it anyway |
| Can't reach the database | The last list we have (the 15 starter places if there is none), a note, and "Try again" |
| Signed out | The 15 starter places. Rating, reporting or adding asks for sign-in, then carries on |
| Saving fails | The form stays filled in, with the reason |

## 9. Words

Say "restroom", not "toilet" or "bathroom". Buttons say what happens: "Walk there", "Save rating",
"Send report". Errors say what went wrong and what to do. No exclamation marks, no jokes in an urgent moment.
The logo brings the smile.

## 10. Accessibility

VoiceOver reads each row as one item and names every icon button. Layouts hold at the largest text sizes.
Light and dark are both designed. Motion is the system's own, except for the welcome: with Reduce Motion it
fades, and with VoiceOver it doesn't play.

## 11. Demo mode

The "PeePal Demo" scheme runs with `-PeePalDemo`. Everything stays on the device, ratings are invented,
and any email signs in. This only holds when Xcode or a test starts the app. Use it for screenshots, demos and `PeePalUITests`. The "PeePal" scheme uses the
team's real Firebase project.
