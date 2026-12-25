# PrismGo design system

One system for the web app and the Android app. It borrows from the road: highway-sign
lettering, a green sign, number plates, and a line from pickup to drop.

|                      | Web                        | Android                               |
| -------------------- | -------------------------- | ------------------------------------- |
| Tokens               | `apps/web/src/index.css`   | `apps/mobile/lib/app/theme.dart`      |
| Components           | `apps/web/src/components/` | `apps/mobile/lib/shared/widgets.dart` |
| Trip rules and words | `apps/web/src/lib/trip.ts` | `apps/mobile/lib/shared/trip.dart`    |

Change a colour on the web first, then in the app. `apps/mobile/test/trip_test.dart` fails if
the two differ, and `apps/web/src/lib/contrast.test.ts` fails if text gets too hard to read.

## Principles

1. **Next thing first.** Each role lands on what they need to do now, not on a menu.
2. **Colour has a job.** If a colour isn't saying one of the things below, use a neutral.
3. **Say what happens next.** Every trip carries one plain sentence, so nobody has to call
   the transport desk to ask.
4. **Show the plate.** It is what people look for at the gate.

## Brand mark

A "P" drawn as a route: up, around, and into the coral drop-off square. It is the trip line
from the app, bent into a letter.

- On the green sign: cream route, coral square, next to the name. This is `Logo` in both apps.
- Anywhere else: the green tile (`favicon.svg`, app icons). Never put the cream mark on white.
- One colour (status bar, themed icons): all white, with a gap around the square.
- Every icon, start screen and store image comes from `apps/mobile/tool/make_icon.py`. Change
  the measurements there, then in `Logo.tsx` and `logo.dart`.

## Colour

| Token                 | Light                           | Dark                            | Use it for                                             |
| --------------------- | ------------------------------- | ------------------------------- | ------------------------------------------------------ |
| `action`              | `#fc6b3f`                       | same                            | The one next step. One filled coral button per task.   |
| `route`               | `#0b5f4b`                       | `#84f2d6`                       | Progress, links, the current page, "free"              |
| `wait`                | `#7d4a00`                       | `#ffc968`                       | Someone else has to act                                |
| `bad`                 | `#ad231b`                       | `#ff9f96`                       | Declined, expired, destructive                         |
| `sign`                | `#0c4a3b`                       | `#0d2e26`                       | Navigation and app bars. Lettering is cream `#fff6da`. |
| `canvas`              | `#eef2f0`                       | `#121917`                       | Page background                                        |
| `surface`             | `#ffffff`                       | `#1b2421`                       | Panels and fields                                      |
| `sunken`              | `#e3e9e6`                       | `#0d1311`                       | Quiet areas, disabled buttons                          |
| `line`, `line-strong` | `#d2dbd7`, `#7d8c86`            | `#2e3a36`, `#72827c`            | Dividers; field edges                                  |
| `fg`, `fg-2`, `fg-3`  | `#1d2623`, `#47554f`, `#5d6b65` | `#e8efec`, `#b6c3be`, `#94a39d` | Text, by importance                                    |

`route`, `wait`, `bad` and `action` each have a `-soft` background for tags and notices.
Never rely on colour alone: a status always has its words.

### Light and dark

People choose under Preferences (web: the cog beside their name; app: the account button).
App colours: Auto (follows the device), Light or Dark. Map colours: Like the app, Light or Dark. The
choice is kept on the device, not the account. On the web it becomes `data-theme` and
`data-map` on `<html>`; use those in CSS, not `prefers-color-scheme`.

## Type, shape and motion

- **Overpass** everywhere (SIL Open Font License). Body 15px, 1.25 scale. Digits are tabular,
  so times line up.
- Corners: 4 for plates and tags, 6 for buttons and fields, 10 for panels.
- Panels have a hairline edge and no shadow. Only things that float (dialogs, messages) do.
- Touch targets are at least 44px on the web and 48dp in the app.
- Motion only answers something the person did, under 300 ms, and respects reduced motion.

## Signature pieces

- **Plate**: the number plate, spaced as painted. White in dark mode too, like a real one.
- **Route line**: ring for pickup, square for drop.
- **Trip progress**: Requested, Approved, Vehicle, On the way, Done.

## Words

Use these for a trip's status, in both apps:

| Status             | Shown as              |
| ------------------ | --------------------- |
| `draft`            | Draft                 |
| `pending_approval` | Waiting for approval  |
| `approved`         | Waiting for a vehicle |
| `assigned`         | Vehicle booked        |
| `in_progress`      | On the way            |
| `completed`        | Completed             |
| `rejected`         | Not approved          |
| `cancelled`        | Cancelled             |

- Sentence case. No all-caps labels.
- A button says what it does, and the message after it uses the same word: "Approve", then
  "Approved Rahul's trip".
- Errors say what went wrong and what to do. Empty screens say what will appear and when.

## Flow by role

| Role              | Lands on                                                   | Main job                                            |
| ----------------- | ---------------------------------------------------------- | --------------------------------------------------- |
| Requester         | Their next trip: time, route, progress, plate, call driver | Request a vehicle, or repeat an old trip            |
| HOD               | Requests waiting for them                                  | Approve in one tap; decline with a reason           |
| Transport manager | Trips that need a vehicle                                  | Pick a vehicle; its usual driver is filled in; book |
| Super admin       | Same as transport manager                                  | Also manages people and roles                       |

A trip whose time passed without starting is kept apart from upcoming trips, so old requests
don't crowd out today's.

## Motion: the route is alive

The line in the logo is the thing that moves. Trips, choices and pages travel along it; nothing
moves only for show in screens people use all day.

- **Two curves.** `--go` for things that travel, `--settle` for things that land. Controls answer
  in 200 to 400 ms; only trip progress takes longer (1.1 s), because the ride is the message.
- **Sliders for ranges and choices.** `TimeSlider` (a day from midnight to midnight),
  `PeopleSlider` (seats that fill), `Segmented` (two to four answers), all in
  `components/ui/sliders.tsx` and, for the phone app, `lib/shared/motion.dart`. Exact values can
  always be typed as well.
- **`SlideToConfirm`** for a decision that tells other people something, such as approving. A tap,
  click or Enter drives the car to the end by itself, so dragging is never required. Don't use it
  for work someone repeats all day, such as booking vehicles.
- **The car** (`CarTop`) always means "where we are now": trip progress, the day on Today, messages.
- **The city** (`lib/city.ts`, `features/auth/city.dart`) is for signed-out pages only. It pauses when off screen.
- **Reduce motion** turns all of this off. Check it for anything new.
