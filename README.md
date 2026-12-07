# TitanBand

A realistic analogue watch face for Apple Watch. It's a fan project inspired by the look of the
bracelet in *Sym-Bionic Titan*: a thick metal ring with printed white markers around a recessed black dial,
with bright yellow at the centre. The artwork is all original and drawn in code.

Apple doesn't allow third-party watch faces, so TitanBand is a full-screen watchOS app that you keep
in front instead of the clock (see below).

## Features

- **Proportions taken from the reference**: the chapter ring is thick, and the black dial is about 60% of
  the ring's diameter.
- **Anodised chapter ring** with a circular brushed finish, sheens and bevels lit from the top left, and
  sixteen printed white glyph markers with dots between them.
- **Recessed black dial** with a fine sunburst finish, a shadow cast by the ring, a printed minute track and a
  date window at 3 o'clock.
- **Lacquered yellow sword hands**: two-tone facets with a light ridge. Each hand casts a shadow that grows
  with its height above the dial. There's a slim seconds needle with a yellow tip.
- **Domed bullseye hub**: a metal collar, a yellow lacquer ring and a polished cap.
- **Crystal**: a faint reflection on the glass.
- **Motion kept restrained**:
  - When the face appears, the hands spring from 12 to the time (critically underdamped, damping 0.8).
  - The seconds hand sweeps smoothly.
  - Tapping makes the markers and hands glow briefly, like charged lume, with a light haptic.
    The same glow plays at the top of each hour.
- **Digital Crown** changes the ring finish: SLATE, LAVENDER or GRAPHITE (with orange hands).
- **Always-On**: the face dims to flat hands and markers, with no seconds hand.

## Preview in a browser

Open `preview/index.html`. It's a JavaScript port of the same renderer, with buttons for themes,
activation and always-on mode.

## Build and install (needs a Mac with Xcode 15 or later)

1. Install XcodeGen with `brew install xcodegen`, then run `xcodegen` in this folder to generate `TitanBand.xcodeproj`.
   You can skip XcodeGen instead: in Xcode, create a new **watchOS → App** project named TitanBand
   (Watch-only), and drag the four files from `TitanBand/` into it, replacing the template files.
2. Open the project. Under *Signing & Capabilities*, select your Apple ID team and change the bundle ID
   from `com.example.titanband` to something unique.
3. Pair your iPhone and Apple Watch with Xcode, select the watch as the run destination and press Run.
   A free Apple ID works, but the app has to be reinstalled every 7 days.

## Make it act like a watch face

On the watch, go to **Settings → General → Return to Clock → TitanBand** and turn on
**Return to App**. When you raise your wrist, TitanBand stays on screen, including in always-on mode.
You can also add the app to the Smart Stack or a complication slot so it's one tap away.

## Files

| File | What it does |
| --- | --- |
| `TitanBand/FaceRenderer.swift` | Draws every layer of the face with a SwiftUI `Canvas` |
| `TitanBand/FaceView.swift` | Timeline loop, tap and crown input, haptics, battery |
| `TitanBand/Theme.swift` | Colour themes |
| `preview/index.html` | Browser preview |
