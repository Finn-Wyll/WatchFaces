# TitanBand

An animated, alien-tech style watch face for Apple Watch. It's a fan project inspired by the look of the
bracelet in *Sym-Bionic Titan*: a black dial, white alien-glyph markings, and bright yellow faceted hands
on a bullseye hub. The artwork is all original and drawn in code. The face fills the whole
rectangular screen, and the watch's own case serves as the housing.

Apple doesn't allow third-party watch faces, so TitanBand is a full-screen watchOS app that you keep
in front instead of the clock (see below).

## Features

- **Full-screen dial**: a black dial that fills the rectangular screen, with no drawn bezel.
- **Edge glyphs**: twelve white "alien numeral" markers, with dots between them, follow a rounded-rectangle
  track that hugs the screen edge.
- **Yellow blade hands**: faceted, two-tone hour and minute hands that turn around a bullseye iris hub.
  The hub breathes slowly.
- **Shutter wedge**: a dark radar-style wedge rotates slowly around the dial.
- **Circuit traces**: thin yellow lines run out from the hub, with pulses of light flowing along them.
- **Seconds orbit**: a glowing dot with a trail travels around the edge track.
- **Boot-up sequence**: the glyphs light up one by one, then the hands extend and the traces draw in.
- **Activation** (tap the screen, change theme, or automatically at the top of every hour):
  white and orange beams shoot out from the hub, the hands and hub flare, the iris dilates, and a
  yellow chase runs around the glyphs. It plays a haptic.
- **Digital Crown** cycles the themes BAND (yellow), EMBER (orange) and NIGHT (cyan). Your choice is remembered.
- **Always-On**: when the wrist is down, it switches to a dim layout with outlined hands, glyphs and the date only.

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
