# Spec Delta

## Purpose

Capture audio from the connected AirPods (or other Bluetooth headset) microphone on iOS and Android, and handle Bluetooth route changes, so metering always reflects the intended input.

## ADDED Requirements

### Requirement: Bluetooth mic routing

The app SHALL acquire the Bluetooth headset mic as its meter input on both platforms using each OS's call/communication audio path, and SHALL fall back to the built-in mic with a visible indicator when no supported headset is connected.

#### Scenario: AirPods connected at session start

- **WHEN** a session starts with paired AirPods Pro connected
- **THEN** metering uses the headset mic input and the UI names the active input device

#### Scenario: No headset connected

- **WHEN** a session starts with no supported Bluetooth input
- **THEN** the app meters from the built-in mic and shows an "uncalibrated built-in mic" indicator

### Requirement: Route-change handling

The app SHALL listen for audio-route changes and re-assert the headset input without user action; if the headset disconnects mid-session, the session continues on the fallback input and logs a route-change marker.

#### Scenario: AirPods inserted mid-session

- **WHEN** AirPods connect during an active session
- **THEN** input switches to the headset mic within 5 seconds and a route marker is written to the session timeline

#### Scenario: AirPods removed mid-session

- **WHEN** the headset disconnects during an active session
- **THEN** the session continues on the built-in mic, a route marker is logged, and the user is notified of the input change

### Requirement: Supported-hardware auto-start hook

The app SHALL offer an opt-in "auto-start when supported hardware connects" mode that begins a session when a previously-paired supported headset connects, subject to OS background-launch limits (best-effort on iOS, which cannot cold-launch on Bluetooth connect).

#### Scenario: Known headset reconnects

- **WHEN** a paired supported headset connects and auto-start is enabled and the OS delivers the event
- **THEN** a session starts automatically and a notification confirms recording is active

#### Scenario: OS cannot deliver connect event

- **WHEN** the OS does not wake the app on headset connect
- **THEN** the app starts metering on next foreground open and documents this limitation in-app
