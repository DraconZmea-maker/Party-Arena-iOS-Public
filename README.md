# Party Arena for iOS

Swift / SpriteKit iPhone project. Russian interface, local preferences and statistics, landscape layout and independent touch tracking. `project.yml` is generated into an Xcode project by XcodeGen in GitHub Actions. The workflow builds an unsigned ARM64 device application and packages `Payload/PartyArena.app` into an IPA inside a ZIP artifact.

## Current development status

This repository is an early playable implementation, **not a completed release of the requested 30 polished mini-games**. All 30 titles are selectable and have rule text. Several share mechanics or have simplified graphics and AI; a number of rules, game-specific interactions, tournament manual selection, audio, vibration, safe-area refinements and physical-device tests remain outstanding. In particular, do not treat an Actions artifact as a quality-verified 1.0 release until gameplay has been reviewed on an iPhone.

## Build

Run the `Build unsigned iPhone IPA` workflow. The workflow checks the Apple device binary architecture and ZIP integrity. An unsigned IPA needs a compatible personal signing process before installation. The application is fully offline and does not contain credentials or external API calls.

## Controls

Human joystick positions: red bottom-left, blue top-right, green top-left, yellow bottom-right. Use the adjacent circle for game actions. The SpriteKit view has multitouch enabled; touches are tracked independently by touch identity. Bots fill optional open positions. In the memory game, hold the joystick in the arrow direction while tapping the circle.
