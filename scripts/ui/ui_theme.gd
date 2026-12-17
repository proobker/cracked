class_name UiTheme
## One palette and one widget look for every screen. Screens that build their
## own neon cards read the colours from here; every Button, slider, bar and
## panel they leave unstyled gets the same card look from install().

const CYAN := Color(0.2, 0.9, 1.0)
const GOLD := Color(1.0, 0.82, 0.22)
const MAGENTA := Color(1.0, 0.2, 0.65)
const RED := Color(1.0, 0.25, 0.3)
const PANEL := Color(0.04, 0.06, 0.1, 0.95)
const CARD := Color(0.07, 0.1, 0.16, 0.95)
const CARD_HOVER := Color(0.12, 0.17, 0.26, 0.98)
const BORDER := Color(0.2, 0.25, 0.32, 0.75)
const TEXT := Color(0.9, 0.95, 1.0)


static func box(bg: Color, border: Color, width := 1, radius := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	s.anti_aliasing = true
	return s


## Restyles Godot's default theme, so it reaches controls under CanvasLayers
## too (they don't inherit a Window theme). Call before any UI is built.
static func install() -> void:
	var t := ThemeDB.get_default_theme()
	var focus := box(Color(0, 0, 0, 0), CYAN, 2)
	focus.draw_center = false
	for type in ["Button", "OptionButton", "MenuButton", "CheckButton", "CheckBox"]:
		if type in ["Button", "OptionButton", "MenuButton"]:
			t.set_stylebox("normal", type, box(CARD, BORDER))
			t.set_stylebox("hover", type, box(CARD_HOVER, Color(1, 1, 1, 0.85)))
			t.set_stylebox("pressed", type, box(Color(0.06, 0.2, 0.27, 0.98), CYAN, 2))
			t.set_stylebox("hover_pressed", type, box(Color(0.08, 0.25, 0.33, 0.98), CYAN, 2))
			t.set_stylebox("disabled", type, box(Color(0.04, 0.05, 0.08, 0.8), Color(1, 1, 1, 0.06)))
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, CYAN)
		t.set_color("font_hover_pressed_color", type, CYAN)
		t.set_color("font_focus_color", type, Color.WHITE)
		t.set_color("font_disabled_color", type, Color(1, 1, 1, 0.3))
	for type in ["Panel", "PanelContainer"]:
		t.set_stylebox("panel", type, box(PANEL, BORDER, 1, 10))
	t.set_stylebox("panel", "PopupMenu", box(PANEL, BORDER))
	t.set_stylebox("panel", "TooltipPanel", box(PANEL, Color(CYAN, 0.5)))
	t.set_stylebox("background", "ProgressBar", box(Color(0.1, 0.13, 0.2), Color(0, 0, 0, 0), 0, 4))
	t.set_stylebox("fill", "ProgressBar", box(CYAN, Color(0, 0, 0, 0), 0, 4))
	for type in ["HSlider", "VSlider"]:
		var track := box(Color(0.1, 0.13, 0.2), Color(0, 0, 0, 0), 0, 3)
		track.content_margin_top = 3
		track.content_margin_bottom = 3
		t.set_stylebox("slider", type, track)
		var fill := track.duplicate() as StyleBoxFlat
		fill.bg_color = CYAN
		t.set_stylebox("grabber_area", type, fill)
		var fill_hi := fill.duplicate() as StyleBoxFlat
		fill_hi.bg_color = Color.WHITE.lerp(CYAN, 0.6)
		t.set_stylebox("grabber_area_highlight", type, fill_hi)
	for type in ["VScrollBar", "HScrollBar"]:
		for pair in [["scroll", Color(0.1, 0.13, 0.2, 0.6)], ["grabber", Color(CYAN, 0.35)],
				["grabber_highlight", Color(CYAN, 0.6)], ["grabber_pressed", CYAN]]:
			var bar := box(pair[1], Color(0, 0, 0, 0), 0, 3)
			bar.set_content_margin_all(3) # the margins set the bar's thickness
			t.set_stylebox(pair[0], type, bar)
	t.set_color("font_color", "Label", TEXT)
