# TwoVoIP 6.6.2

Opus for the voice chat. From the [official release](https://github.com/goatchurchprime/two-voip-godot-4/releases/tag/v6.6.2):
`TwoVoIP.zip`, SHA-256 `cce8bc13342897f139c2c4569d2c1352a9971e31e802403927b319b19336cdb3`.

- Only the Mac and Windows libraries are here, unchanged. `twovoip.gdextension` is cut down to those, and the
  add-on's own helper scripts and example are left out.
- `licenses/` has the add-on's license (MIT) and those of what's built into it: Opus, RNNoise and SpeexDSP
  (BSD). The release doesn't include them. They must go with every copy of the game.
- Only `scripts/network/voice_codec.gd` may use it, so that it can be replaced.
- The maintainer advised against 7.x for now ([#114](https://github.com/goatchurchprime/two-voip-godot-4/issues/114), 2026-12-12), whose classes also have other names.
