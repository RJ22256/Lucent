ReShade in Lucent
=================

This folder is ReShade (https://reshade.me, by Patrick Mours, BSD 3-Clause: see ReShade-LICENSE.md), built
from its source at tag v6.8.0 for Lucent, with Lucent's own shader pack.

Switch it on in Lucent: Settings > ReShade, the Control Center (F1), or the box in Lucent-Setup.exe. Lucent then
loads ReShade when it starts, and ReShade's effects apply to the game picture only, never to Lucent's menus.

  End          opens ReShade's overlay (pick effects, change their settings, save presets)
  PrintScreen  saves a ReShade screenshot in Screenshots\ (Lucent's own screenshot key stays F7)

Lucent's effects (Shaders\Lucent*.fx):
  Lucent Sharpen  contrast-adaptive sharpening (on by default, at 0.3)
  Lucent Colour   vibrance, saturation, contrast, brightness, gamma, white balance
  Lucent Film     film grain, vignette, colour fringing
  Lucent CRT      scanlines, phosphor mask and a curved screen for retro consoles

More effects: put any ReShade shader pack's .fx and .fxh files in Shaders\ (and its textures in Textures\).

Your settings are ReShade.ini and LucentPreset.ini here. They are made from ReShade.default.ini and
LucentPreset.default.ini the first time ReShade is switched on, and updates of Lucent never replace them.
ReShade.log here says what ReShade did. If something goes wrong, switch ReShade off in Lucent's Settings
(or delete Lucent-ReShade-on.txt here).

Overlays: ReShade and RivaTuner (MSI Afterburner) both draw into the picture. If Lucent misbehaves with both,
leave one of them off for Lucent.
