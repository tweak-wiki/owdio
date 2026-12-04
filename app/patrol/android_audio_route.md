# Android audio route — manual Patrol flow

Human-executed on a real Android phone (API 31+) with a Bluetooth
headset. Do not run from an agent or CI; the steps below need hands
on hardware.

## Setup

1. Install the app, grant the microphone permission when prompted.
2. Pair the headset; keep Bluetooth on and the headset connected.

## 1. Headset connected at session start

1. Confirm the headset is the active communication device
   (connected in Bluetooth settings, HFP/HSP profile).
2. Start a metering session.
3. **Expect:** the active input names the headset (bluetooth) mic.

## 2. Mid-session connect (within 5 s + marker)

1. With a session running on the built-in mic (headset disconnected),
   connect the headset.
2. **Expect:** input switches to the headset mic within 5 seconds and
   a route marker appears on the session timeline.

## 3. Mid-session disconnect (fallback + marker)

1. With a session running on the headset mic, disconnect the headset
   (or toggle Bluetooth off).
2. **Expect:** metering continues on the built-in mic, a route marker
   is logged, and the UI shows the built-in fallback indicator plus
   an input-change notice.

## 4. No headset (built-in fallback indicator)

1. With no headset connected, start a session.
2. **Expect:** metering uses the built-in mic with the visible
   "uncalibrated built-in mic" indicator.

## 5. No SCO fallback below API 31

1. (Only if an API-30-or-lower device is available.) Connect a
   headset and start a session.
2. **Expect:** the app stays on the built-in mic; no crash, no
   route error. Below API 31 `setCommunicationDevice` does not
   exist and the app does not attempt SCO.
