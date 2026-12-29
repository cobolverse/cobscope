# cobscope

An XY phosphor oscilloscope and modular stereo synthesizer written in COBOL, powered by [cobgl](https://github.com/cobolverse/cobgl).

- `cob/SYNTH.cob` — compiled to JavaScript (`target: 'js'`), generating stereo audio samples (Lissajous, spinning 3D wireframe cube, FM chimes, polar spiral).
- `cob/SCOPE-V.cob` + `cob/SCOPE-P.cob` — vertex & fragment shaders reading `WAVE-XY` to draw an electron beam whose brightness tracks beam speed.
- `cob/CRT.cob` — etched graticule, scanlines, phosphor bloom, and P31 / Amber / Cyan tube presets.

