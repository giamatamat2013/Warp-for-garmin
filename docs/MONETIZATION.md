# Making money from Warp

Garmin lets developers sell apps in the Connect IQ Store (buyers pay with
Garmin Pay; announced Aug 2024). See
<https://developer.garmin.com/connect-iq/monetization/app-sales/> for merchant
onboarding, price points and payout terms - check them before publishing, they
change. In-app purchases/subscriptions were not announced, so the model is two
separate listings.

## Two listings, one code base

| | Free "Warp Games" | Paid "Warp Pro" |
|---|---|---|
| Jungle | `monkey.jungle` | `pro.jungle` |
| Manifest | `manifest.xml` (original app id, keeps the 4.1-star rating) | `manifest-pro.xml` (new app id) |
| Games | everything released so far | everything + `Games.PRO_ONLY` games |

Build the paid one with `monkeyc -f pro.jungle ...` (VS Code: set
`monkeyC.jungleFiles` to `pro.jungle`).

Rules of the model:
- Never lock a game that is already free - that would turn the existing good
  rating into one-star reviews. Only new games go in `Games.PRO_ONLY`.
- In the free build, Pro-only games appear with a padlock and open an upgrade
  screen (`ProInfoView`), which is the advertising for the paid listing.
- Update the text in `pro_body` (strings.xml) once the paid listing is live.

## Ideas for more paid value (not built yet)
- More Pro-only games (the Store reviews ask for jumpers/runners).
- Cosmetic themes / ball and paddle skins, ghost best-run replays.
- Daily challenge with a fixed seed and local leaderboard.

## Before publishing
None of this was compiled in the session that wrote it (no Connect IQ SDK was
available). Run a full export for all products and test `fr55`, a 96KB device
(`instinct2`), `venusq` and a touch AMOLED device in the simulator.
