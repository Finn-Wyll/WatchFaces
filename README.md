# TitanBand

An animated, alien-tech style watch face for Apple Watch. It's a fan project inspired by the look of the
bracelet in *Sym-Bionic Titan*: a dark gear-toothed bezel, a yellow energy core and red accents.
The artwork is all original and drawn in code.

Apple doesn't allow third-party watch faces, so TitanBand is a full-screen watchOS app that you keep
in front instead of the clock (see below).

## Features

- **Boot-up sequence**: ticks, rings and the hex core draw themselves in when the app opens.
- **Seconds comet**: a glowing light orbits the dial and lights up the ticks behind it.
- **Minute ring**: 60 segments fill up through the hour. The current minute pulses.
- **Hour ring**: 12 red plates, with the current hour glowing and a pointer that moves smoothly.
- **Radar sweep and hex grid**: a scanning beam lights up the honeycomb background.
- **Sigil core**: an open ring inside a thin outer ring, with two compass points that push out past it. During activation the gaps widen and the points extend.
- **Higher-fidelity details**: brushed-metal bezel with hex screw heads and status LEDs, colour-fringed time digits, faint display scanlines and a vignette.
- **Activation** (tap the screen, change theme, or automatically at the top of every hour):
  the rings spin up, the bezel turns, energy arcs crackle out, shockwaves ripple out and a scan band sweeps the screen. It
  plays a haptic.
- **Battery power cells** under the time.
- **Digital Crown** cycles the themes BAND (yellow and red), TEAL, AMBER and VIOLET. Your choice is remembered.
- **Always-On**: when the wrist is down, it switches to a dim, low-power layout with no seconds.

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
