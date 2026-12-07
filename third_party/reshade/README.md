# ReShade add-on headers

`include/` holds the add-on API headers of ReShade v6.8.0 (https://github.com/crosire/reshade, tag `v6.8.0`,
commit 18deaa52de0c425a78b329e9cb3c497281cd00ec), unchanged. Copyright 2014 Patrick Mours, BSD 3-Clause
(LICENSE.md; the headers also allow MIT). Lucent uses them, header-only, to register itself as a ReShade add-on
so ReShade's effects and overlay stay on the picture's own window (src/lucent/LucentReShade.cpp).

ReShade itself (ReShade64.dll) is built from the same tag by `.github/workflows/build-windows.yml` and shipped in
the release's `reshade` folder with this licence. Change both together.
