# Web version and Netlify

The browser build of Road Rage Wallah lives in `web/`. It keeps Stage 1 **Dabbawala Dash** and adds **Gully Circuit**, a small open 3D Mumbai neighborhood with free steering, deliveries on different routes, a horn, and a red-light sprint. Both modes share the Mumbai arcade HUD. The iOS app, signing, and TestFlight workflow are unchanged.

## Play locally

```bash
cd web
npm install
npm run dev
```

Open the URL Vite prints. The Netlify Vite plugin serves `/api/leaderboard` during local development.

```bash
npm run build
npm run preview
```

`vite preview` serves the static build only. Leaderboard writes then fall back to this browser's `localStorage` unless you run the site through Netlify (`npx netlify dev` from `web/`, or a real deploy).

## Controls

### Gully Circuit

| Input | Action |
| --- | --- |
| A / D or arrows, or the left stick | Steer and turn |
| W / Up, or hold PEDAL | Pedal faster |
| S / Down, or hold BRAKE | Brake; hold while slow to steady the dabbas |
| Space or JUMP | Jump potholes and puddles |
| E or STEADY | Steady the tiffin stack |
| H or HORN | Honk to nudge taxis, a cow, or pedestrians |
| Shift / B or CHAI BOOST | Cutting Chai nitro |
| P or Escape | Pause |

The bike cruises on its own. Sharp turns at speed wobble the stack. Four lunch stops can be reached by different streets and gullies.

### Dabbawala Dash

| Input | Action |
| --- | --- |
| Swipe / drag left or right, or A / D / arrows | Change lane |
| Swipe / drag up, or W / Up / Space | Jump |
| Swipe / drag down, or S / Down | Steady the dabbas |
| Tap the road, CHAI BOOST, or Shift / B | Cutting Chai nitro |
| P or Escape | Pause |

Lane changes ease with a spring, the bike leans into the turn, speed ramps smoothly, and the camera widens as the run gets faster.

## Leaderboard

Each finished run can be saved with a rider name and an optional public X handle. Handles are display names only. The game never asks for an X password and never posts to X on its own.

After a score is saved, **Share on X** opens `https://x.com/intent/tweet` with the score text. The player chooses whether to post.

Persistence:

1. **Netlify Blobs** through `web/netlify/functions/leaderboard.mts` at `/api/leaderboard`.
2. **This device** (`localStorage`) if the function is unavailable, so local testing still works.

Blobs stores one JSON object per score under `entries/{id}` in the site-wide `leaderboard` store. The function keeps the top 80 runs per mode and returns the top 20. `modeId` is `dabbawala-dash` or `gully-circuit`. Handles are validated as `A–Z`, `a–z`, `0–9`, and `_`, up to 15 characters.

Scores are submitted by the browser. Treat the board as a casual arcade ranking, not a cheat-proof contest.

## Netlify setup (do this yourself)

This repo does not deploy the site. After the pull request is merged, or from this branch:

1. In Netlify, create a site from `gautamdn/road-rage-wallah`.
2. Confirm build settings. Root `netlify.toml` already sets:
   - Base directory: `web`
   - Build command: `npm run build`
   - Publish directory: `dist` (resolves to `web/dist`)
   - Functions directory: `netlify/functions` (resolves to `web/netlify/functions`)
   If you prefer the UI package-directory field, set it to `web` so `web/netlify.toml` is used. Leave the UI base directory at `/`.
3. Deploy. Netlify Blobs is available on the site automatically; no extra database or X API keys are required.
4. Open the published URL, finish a run, submit a score, and confirm it appears on Leaderboard from another browser.

No environment variables are required for the leaderboard or X share link.

If a build fails, read the deploy log in the Netlify UI. Do not work around a failed Git deploy with a manual production upload unless you intend to replace the Git-built site.

## What stays on iOS

`RoadRageWallah/`, signing, and `.github/workflows/testflight.yml` are not part of the web deploy. Pushes that only change those files can still trigger a Netlify build unless you add an ignore rule later.
