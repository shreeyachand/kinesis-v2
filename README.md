<picture>
  <source media="(prefers-color-scheme: dark)" srcset="design/kinesis-links-dark.svg">
  <img src="design/kinesis-links.svg" width="80" alt="kinesis">
</picture>

# kinesis-v2

use your meta neural band to control your mac

**website:** https://weisser-dev.github.io/kinesis-v2/

> **kinesis-v2** is an actively maintained continuation of [callbacked/kinesis](https://github.com/callbacked/kinesis), which has been quiet since october 2026.
> it adds support for newer band firmware and gestures for presentations. not affiliated with or endorsed by meta.

## what's new in v2

- **newer band firmware**: pairing and connecting on firmware with l2cap psm 129 and airshield scheme 26, from [callbacked/kinesis#13](https://github.com/callbacked/kinesis/pull/13) by [@hariDasu](https://github.com/hariDasu) (ported from band-core, mit)
- **reconnect after a missing link status**: no more "missing protobuf integer" after a successful claim, from [callbacked/kinesis#15](https://github.com/callbacked/kinesis/pull/15) by [@dardevelin](https://github.com/dardevelin)
- **presentation actions**: next slide (→), previous slide (←), black screen (b), and full screen (f). they send plain keys, so they work in powerpoint, keynote, pdf viewers and html decks. browser tabs were already there (previous / next tab)
- **recorded keyboard shortcuts and push-to-talk**: put any shortcut on a gesture, hold a shortcut for as long as you pinch, a release action for the middle hold, and a pinch tab where each finger pinches or turns like a dial, from [darushimo/kinesis](https://github.com/darushimo/kinesis) by shimo
- **handwriting on renumbered firmware**: the band's model settings are found by name instead of fixed ids, from [matthewnau/kinesis](https://github.com/matthewnau/kinesis) by matthew nau (fixes callbacked/kinesis#10, not yet verified on every firmware)
- **back, forward, scroll up and scroll down** actions, from [bedej/kinesis](https://github.com/bedej/kinesis) by bede jordan
- **five languages**: english, deutsch, español, русский and 中文. kinesis follows your mac's language, or pick one under **band › language**
- **update check**: about kinesis and the menu bar show when a newer release is out. every push to `main` is tested, built and published as a [release](https://github.com/weisser-dev/kinesis-v2/releases)
- **builds on newer macos**: the build script checks each architecture on its own, which newer `lipo` requires
- **own band artwork**: the meta product photo is replaced by a drawn illustration, so everything in the repo is under the mit license




https://github.com/user-attachments/assets/43ed6094-5c66-4992-aacd-e010dae3f4fa





swipe between desktops, open mission control, control your music, and pinch + turn for volume or brightness. pick your own mappings, practice in setup, then keep it in the menu bar.

built on some tinkering i did with astra in [neural-band-poc](https://github.com/callbacked/neural-band-poc) (feel free to go through that repo to do your own thing), so naturally i wanted to harness it to make it do something useful

some things may act quirky or not work at all, if that is the case i would love to know why, but this is all highly experimental

## run it
**[factory reset](https://www.meta.com/help/ai-glasses/1481163499576351/) your band before you get started** (hold its button for about 16 seconds), so it starts fresh

if this mac was paired with the band before, forget it under system settings › bluetooth too. an old entry there can cause pairing issues

download the latest [kinesis-v2 release](https://github.com/weisser-dev/kinesis-v2/releases/latest), unzip it and move kinesis to applications. the build is signed ad hoc, not notarized, so right-click › open it the first time, and allow it again under accessibility after an update. or [build it](#build-it) yourself. needs macos 14+ and a neural band. works on apple silicon and intel. the original [kinesis release](https://github.com/callbacked/kinesis/releases/latest) does not pair with newer band firmware.

set your band in pairing mode, hit pair band, and sign in with meta once. allow bluetooth + accessibility when prompted, and accept the bluetooth pairing request from macos. enable controls and you're in.

## why the meta sign-in

the band only works with an owner that meta has enrolled. the meta ai app does that enrollment when you set up a band, and kinesis does the same enrollment for your mac. it opens meta's own sign-in page once and keeps the session token in your keychain. it only gets that token, not your password. once the band is enrolled, connecting doesn't need meta. forget this band clears the key and the sign-in.

## build it

xcode with swift 6.

```sh
git clone https://github.com/weisser-dev/kinesis-v2.git
cd kinesis-v2
./scripts/build.sh
open dist/Kinesis.app
```

quit kinesis before rebuilding. `./scripts/build.sh --dev` builds the same app with experiments and developer tools in it.

## presentations

under **gestures**, map swipe left / right to previous / next slide, and a tap or the middle hold to full screen or black screen. start the slideshow and click it once so it has focus. kinesis sends keys to the app in front, and its window can stay open behind it. close the window with the red button, not ⌘q, so kinesis keeps running in the menu bar.

## credits

kinesis was created by [callbacked](https://github.com/callbacked) and alex. kinesis-v2 is continued by [weisser-dev](https://github.com/weisser-dev). newer firmware support by [srihari rao](https://github.com/hariDasu), reconnect fix by [darcy brás da silva](https://github.com/dardevelin), shortcuts and pinch modes by [shimo](https://github.com/darushimo), handwriting settings lookup by [matthew nau](https://github.com/matthewnau), navigation and scroll actions by [bede jordan](https://github.com/bedej). the hand model is mit licensed by amazon, see `Sources/Kinesis/Resources/Hand-LICENSE.txt`.

## license

[mit](LICENSE).
