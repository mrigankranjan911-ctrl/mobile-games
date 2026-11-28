# Crown & Hearth: Credits

| Asset | Source | Licence |
|---|---|---|
| All game text, story, characters, world | Written for this project | Ours |
| Title painting, Vale map, 7 location paintings (`assets/bg`) | Generated for this project with Figma AI (gpt-image model) on the owner's Figma account | Ours (generated) |
| 52 character portraits (`assets/portraits`) | Generated for this project with Figma AI, sliced from 2x2 sheets | Ours (generated) |
| Housekeeper portrait `p53` | Generated for this project with Scenario (Seedream 5.5), using portrait p27 as a style reference | Ours (generated) |
| 12 enemy paintings (`assets/enemies`) | Generated for this project with Figma AI | Ours (generated) |
| Player face layers: 12 base heads, 8 hairstyles, skin/brow/lip/iris/face masks (`assets/face`) | Generated with Figma AI, then cut into layers by `tools/stage1-4.py` (dlib face landmarks, OpenCV GrabCut) | Ours (generated) |
| Parchment, wood, frame, vignette textures and all icons (`assets/ui`) | Drawn procedurally by `tools/make_ui.py` | Ours (generated) |
| Living-map sprites: villagers, carriage, birds, leaves, smoke, glints, eyes (`assets/ui/fx_*`) | Drawn procedurally by `tools/make_fx.py` | Ours (generated) |
| Sound effects and music loop (`audio/`) | Synthesised by `tools/make_audio.py` | Ours (generated) |
| Font: Cinzel (bold instance) | Natanael Gama, via Google Fonts | SIL Open Font License 1.1 (`assets/fonts/OFL-Cinzel.txt`) |
| Font: Alegreya (regular and bold instances) | Juan Pablo del Peral / Huerta Tipografica, via Google Fonts | SIL Open Font License 1.1 (`assets/fonts/OFL-Alegreya.txt`) |
| Vibration extension | github.com/subsoap/vibrate | MIT (code dependency, not bundled art) |
| Engine | Defold | Defold licence (free) |

## Known gaps
- Hairstyle "Ponytail" was generated but dropped: the painted asset is one-sided and does not fit any head.
- No nose/mouth shape variants, outfit colours or accessories yet (needs more art; the tunic recolour left visible seams at the collar).
