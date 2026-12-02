# iOS audio route — manual Patrol flow

Human-executed on a real iPhone (iOS 17+) with AirPods. Do not run
from an agent or CI; the steps below need hands on hardware.

## Setup

1. Install the app, grant the microphone permission when prompted.
2. Pair the AirPods with the iPhone; leave them in the case to start.

## 1. Headset connected at session start

1. Take the AirPods out and confirm they connect (Settings > Bluetooth).
2. Start a metering session.
3. **Expect:** the active input names the headset (AirPods) mic.

## 2. Mid-session connect (within 5 s + marker)

1. With a session running on the built-in mic, connect the AirPods.
2. **Expect:** input switches to the headset mic within 5 seconds and
   a route marker appears on the session timeline.

## 3. Mid-session disconnect (fallback + marker)

1. With a session running on the headset mic, put the AirPods back
   in the case (or toggle Bluetooth off).
2. **Expect:** metering continues on the built-in mic, a route marker
   is logged, and the UI shows the built-in fallback indicator plus
   an input-change notice.

## 4. No headset (built-in fallback indicator)

1. With no headset connected, start a session.
2. **Expect:** metering uses the built-in mic with the visible
   "uncalibrated built-in mic" indicator.
