class_name Haul
## The lettering aboard, drawn for this game (docs/design/lettering/make_fonts.py writes the files:
## change a letter there, never in a font). One alphabet in four cuts, and the shipyard's own script
## made of the same strokes, which has a sign for each letter and number.

## Heavy and narrow: signs, stencils and name plates.
const SIGN := preload("res://assets/fonts/haul/HaulSign.ttf")
## Monospaced: the tube screens.
const TUBE := preload("res://assets/fonts/haul/HaulTube.ttf")
## Menus, the HUD and small print. It's the project's font too.
const TEXT := preload("res://assets/fonts/haul/HaulText.ttf")
## Written by hand: the crew's own notes and labels.
const HAND := preload("res://assets/fonts/haul/HaulHand.ttf")
## The yard's script, for what the yard put up. It says the same as the letters under it.
const YARD := preload("res://assets/fonts/haul/HaulScript.ttf")
