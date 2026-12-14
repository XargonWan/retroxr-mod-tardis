## Floating grid adapted from XargonWan/RetroXR TVRemote (d75b0cbc, GPL-3.0).
## The sonic supplies aim and hold state. No second pickable or handset is spawned.
extends Node3D

# Grid geometry (metres)
const CELL_W       := 0.05
const CELL_H       := 0.036
const GAP          := 0.006
const GRID_COLS    := 3
const PANEL_PAD    := 0.012
const FLOAT_HEIGHT := 0.16

## Cell glyph sizing. The label is authored at CELL_FONT_MAX and then shrunk per
## cell to fit — see _fit_font_size. A fixed size cannot work here: these icons
## come from three different Nerd Font families and their ink boxes differ by 2x
## at the same point size, so one size that suits the arrows spills the speaker
## pair and the power ring off the tile.
const LABEL_PIXEL_SIZE := 0.0011
const CELL_FONT_MAX := 40
const CELL_FONT_MIN := 8
## Every glyph is normalised to this much of the tile's HEIGHT, which is what
## makes a grid of icons read at one weight rather than at whatever weight each
## font family happened to draw.
const CELL_INK_FRACTION := 0.75
## …and nothing may be wider than this much of its own cell.
const CELL_WIDTH_FRACTION := 0.85
## Outline thickness as a fraction of the font size, so a shrunk glyph doesn't
## keep a halo sized for the big one. 0.15 x CELL_FONT_MAX reproduces the 6 px
## outline these labels were authored with.
const OUTLINE_RATIO := 0.15
## VR only: the grid is authored at desktop size, where it sits in a corner of a
## ~70° screen. Filling that much of a headset's view is overbearing, so shrink it
## for the floating panel.
const VR_MENU_SCALE := 0.6
# Thumbstick step/latch thresholds
const STICK_STEP  := 0.6
const STICK_REARM := 0.3

const COLOR_MAROON          := Color(0.5, 0.0, 0.13, 0.9)
const COLOR_CELL_BG         := Color(0.12, 0.12, 0.16, 0.92)
const COLOR_PANEL_BG        := Color(0.05, 0.05, 0.1, 0.85)
const COLOR_GLYPH           := Color(0.88, 0.90, 0.98)
const COLOR_GLYPH_SELECTED  := Color(1.0, 1.0, 1.0)
const COLOR_GLYPH_DISABLED  := Color(0.42, 0.42, 0.48, 0.55)
const COLOR_HILITE          := Color(0.62, 0.10, 0.22, 0.7)

# Symbol codepoints live in TransportGlyphs, shared with the front panels of the
# decks this drives. Built into the _glyphs string map in _ready so layouts can
# name glyphs by key.

signal activated(device: Node3D)
var _holding_ctrl: XRController3D
var _desktop_held := false
var _target: Node3D
var _movement: LocomotionManager
## The target's RemoteTarget.layout_key at the last grid build: the grid is rebuilt
## when it changes (a set's 3D key comes and goes with 3D content).
var _layout_key: Variant = null

# Selection state
var _selection: int = -1
var _stick_latched := false
var _prev_confirm := false

# Menu nodes (built in code)
var _menu: Node3D = null
var _menu_bg: MeshInstance3D = null
var _hilite: MeshInstance3D = null
# Per-cell state: each is {id, glyph, col, row, span, cx, enabled, face, label}.
var _cells: Array = []
var _nrows: int = 0
# key -> glyph String (built from GLYPH_CODES in _ready)
var _glyphs: Dictionary = {}
# Combined font: project default + the Symbols Nerd Font as a fallback for icons.
var _font: Font = null


var _hud: Control


# Desktop uses a screen-space panel, independent of the held prop's visibility,
# camera layers, depth buffer and the viewport's aspect ratio.
func _make_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.custom_viewport = get_tree().root
	add_child(layer)
	_hud = Control.new()
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hud)
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.draw.connect(_draw_grid)


func _draw_grid() -> void:
	if _cells.is_empty():
		return
	var screen := _hud.size
	var panel := (_menu_bg.mesh as QuadMesh).size
	var scale_px := minf(screen.x * 0.30 / panel.x, screen.y * 0.64 / panel.y)
	var origin := Vector2(screen.x * 0.97 - panel.x * scale_px, screen.y * 0.06)
	_hud.draw_rect(Rect2(origin, panel * scale_px), COLOR_PANEL_BG)
	for i in _cells.size():
		var cell: Dictionary = _cells[i]
		var label := cell["label"] as Label3D
		var pos := origin + scale_px * Vector2(PANEL_PAD + float(cell.col) * (CELL_W + GAP),
			PANEL_PAD + int(cell.row) * (CELL_H + GAP))
		var rect := Rect2(pos, Vector2(float(cell.width), CELL_H) * scale_px)
		_hud.draw_rect(rect, COLOR_CELL_BG)
		if i == _selection:
			_hud.draw_rect(rect, COLOR_HILITE)
		var pixels := maxi(8, roundi(label.font_size * LABEL_PIXEL_SIZE * scale_px))
		var baseline := rect.get_center().y + (_font.get_ascent(pixels) - _font.get_descent(pixels)) * 0.5
		_hud.draw_string(_font, Vector2(pos.x, baseline), label.text, HORIZONTAL_ALIGNMENT_CENTER,
			rect.size.x, pixels, label.modulate)


func _ready() -> void:
	for k: String in TransportGlyphs.CODES:
		_glyphs[k] = TransportGlyphs.glyph(k)
	_font = TransportGlyphs.font()
	_build_menu()


func _release_stick() -> void:
	if is_instance_valid(_movement):
		_movement.clear_owner(VrHold.vr_block_owner(self))
	_movement = null
	_holding_ctrl = null


func _exit_tree() -> void:
	_release_stick()


func follow(device: Node3D, controller: XRController3D, desktop: bool) -> void:
	if not is_instance_valid(device):
		_release_stick()
		_target = null
		_desktop_held = false
		_menu.visible = false
		if _hud != null:
			_hud.hide()
		return
	if desktop and _hud == null:
		_make_hud()
	_desktop_held = desktop
	if controller != _holding_ctrl:
		_release_stick()
		_holding_ctrl = controller
		if controller != null:
			_movement = SceneServices.locomotion(self) as LocomotionManager
			if _movement != null:
				var channel := LocomotionManager.CHANNEL_LEFT if controller.tracker == &"left_hand" else LocomotionManager.CHANNEL_RIGHT
				_movement.set_block(VrHold.vr_block_owner(self), channel, true)
	if device != _target:
		_target = device
		_selection = -1
		_rebuild_grid()
		print("[xargon.tardis] Sonic target ", device.name, " cells=", _cells.size(), " desktop=", desktop)
		# A held during acquisition must not press the new device's first key.
		_prev_confirm = controller != null and (controller.get_float("ax_button") > 0.5 or controller.get_float("primary_click") > 0.5)
		_stick_latched = false
	else:
		_refresh_states()
	if _hud != null:
		_hud.visible = desktop and not _cells.is_empty()
		if _hud.visible:
			_hud.queue_redraw()
	_menu.visible = not desktop and not _cells.is_empty()
	_update_menu_transform()
	if controller != null:
		_process_vr_selection()


func _layout_for_target() -> Array:
	if not is_instance_valid(_target):
		return []
	return RemoteTarget.layout(_target)


## A cell is 50 mm wide against the set's 25 mm cap, so a face's lean is bigger here.
const CELL_LEAN := 0.009


func _lean(label: Label3D, side: float) -> void:
	if not label.has_meta("home_x"):
		label.set_meta("home_x", label.position.x)
	label.position.x = float(label.get_meta("home_x")) + side * CELL_LEAN


## Whether a cell id is usable against the current target's state.
func _cell_enabled(id: String) -> bool:
	if not is_instance_valid(_target):
		return false
	return RemoteTarget.cell_enabled(_target, id)


# ── Grid widget ───────────────────────────────────────────────────────────────

func _build_menu() -> void:
	_menu = Node3D.new()
	_menu.top_level = true
	_menu.visible = false
	# Repositioned every frame; interpolation would render a visible slide on show.
	_menu.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_menu)

	_menu_bg = MeshInstance3D.new()
	_menu_bg.mesh = QuadMesh.new()
	_menu_bg.material_override = _flat_mat(COLOR_PANEL_BG, 10)
	_menu_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Keep the menu out of PickableHighlight's outline overlays (a big highlighted
	# quad would draw a huge hull and mask other objects' outlines behind it).
	_menu_bg.add_to_group("outline_exclude")
	_menu.add_child(_menu_bg)

	_hilite = MeshInstance3D.new()
	_hilite.mesh = QuadMesh.new()
	_hilite.material_override = _flat_mat(COLOR_HILITE, 12)
	_hilite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hilite.add_to_group("outline_exclude")
	_hilite.visible = false
	_menu.add_child(_hilite)


## An unshaded, alpha-blended, depth-test-off material at the given render priority.
func _flat_mat(color: Color, priority: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.no_depth_test = true
	m.render_priority = priority
	return m


## Width of a cell spanning `span` columns.
func _cell_width(span: float) -> float:
	return span * CELL_W + (span - 1.0) * GAP


## What a layout spec prints: its own literal `text` when it carries one (the
## picture-shape key says "16:9"), otherwise the glyph its `glyph` key names.
func _spec_text(spec: Dictionary) -> String:
	if spec.has("text"):
		return str(spec["text"])
	return _glyph(str(spec.get("glyph", "")))


## Print `text` on a cell and size it to that cell.
func _set_cell_text(cell: Dictionary, text: String) -> void:
	var label := cell["label"] as Label3D
	if not is_instance_valid(label):
		return
	label.text = text
	var w := float(cell["width"])
	var size := CELL_FONT_MAX
	for face: String in _sizing_faces(str(cell["id"]), text):
		size = mini(size, _fit_font_size(face, w))
	label.font_size = size
	label.outline_size = maxi(1, roundi(float(size) * OUTLINE_RATIO))


## Every face a key can wear. A state key is sized for the largest of them, so
## toggling it changes what it says and not how big it says it.
func _sizing_faces(id: String, text: String) -> Array:
	var out: Array = []
	if is_instance_valid(_target):
		for face: Variant in RemoteTarget.faces(_target, id):
			if face is Dictionary:
				out.append(_spec_text(face))
	return out if not out.is_empty() else [text]


## A TransportGlyphs key's symbol. A key it does not know (a mod's) prints as the
## key's own text rather than a "?".
func _glyph(key: String) -> String:
	if _glyphs.has(key):
		return str(_glyphs[key])
	return key if not key.is_empty() else "?"


## Font size at which `text` fills CELL_INK_FRACTION of the tile's height without
## exceeding CELL_WIDTH_FRACTION of `cell_w`, capped at CELL_FONT_MAX.
##
## Normalising on the INK box rather than the line box is the whole point. This
## font's em box is 60 mm at CELL_FONT_MAX against a 36 mm tile, so on line
## metrics every glyph "overflows" and a global shrink would be the only answer —
## yet the ink of md-video_3d is barely half the height of md-speaker-multiple at
## the same point size. Measure what is actually drawn and every icon lands at one
## weight, which is what a row of keys is supposed to look like.
##
## Memoised: the answer depends on nothing but the string and the cell, and the
## per-frame refresh asks for it whenever a state key changes face.
static var _fit_cache: Dictionary = {}

func _fit_font_size(text: String, cell_w: float) -> int:
	var key := "%s|%.4f" % [text, cell_w]
	if _fit_cache.has(key):
		return int(_fit_cache[key])
	var ink := _ink_extent(text, CELL_FONT_MAX)
	var k := 1.0
	if ink.y > 0.0:
		k = CELL_H * CELL_INK_FRACTION / ink.y
	if ink.x > 0.0:
		k = minf(k, cell_w * CELL_WIDTH_FRACTION / ink.x)
	var size := clampi(roundi(float(CELL_FONT_MAX) * k), CELL_FONT_MIN, CELL_FONT_MAX)
	_fit_cache[key] = size
	return size


## Drawn extent of `text` at `size`, in METRES, outline included.
##
## Height is the tallest glyph's rasterised box — the only honest measure for an
## icon, whose ink sits wherever its family chose to put it inside the em. Width
## is the advance run (right for a word) or the glyph's own box, whichever is
## wider: a single icon is routinely drawn wider than it advances.
func _ink_extent(text: String, size: int) -> Vector2:
	var ts := TextServerManager.get_primary_interface()
	var ink := Vector2.ZERO
	for i in text.length():
		var c := text.unicode_at(i)
		for rid: RID in _font.get_rids():
			var gi := ts.font_get_glyph_index(rid, size, c, 0)
			if gi == 0:
				continue
			var gs: Vector2 = ts.font_get_glyph_size(rid, Vector2i(size, 0), gi)
			ink.x = maxf(ink.x, gs.x)
			ink.y = maxf(ink.y, gs.y)
			break
	ink.x = maxf(ink.x, _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x)
	if ink.y <= 0.0:
		ink.y = _font.get_ascent(size)      # a face with no rasterised box yet
	# The halo is part of what spills off the tile, and it scales with the size
	# this is solving for (see OUTLINE_RATIO).
	var outline := float(size) * OUTLINE_RATIO * 2.0
	return (ink + Vector2(outline, outline)) * LABEL_PIXEL_SIZE


## Local position of a cell's centre (row 0 on top). col/span may be fractional
## (e.g. two 1.5-span cells filling a 3-wide row).
func _cell_center(col: float, row: int, span: float) -> Vector3:
	var cx := col + (span - 1.0) * 0.5
	var x := (cx - float(GRID_COLS - 1) * 0.5) * (CELL_W + GAP)
	var y := (float(_nrows - 1) * 0.5 - float(row)) * (CELL_H + GAP)
	return Vector3(x, y, 0.0)


## Rebuild the grid for the current target: free old cells, create new faces +
## labels from the layout, size the panel, and select the first enabled cell.
func _rebuild_grid() -> void:
	for cell: Dictionary in _cells:
		var f: Node = cell.get("face")
		if is_instance_valid(f):
			f.queue_free()
		var l: Node = cell.get("label")
		if is_instance_valid(l):
			l.queue_free()
	_cells.clear()

	var layout := _layout_for_target()
	_layout_key = RemoteTarget.layout_key(_target) if is_instance_valid(_target) else null
	_nrows = 0
	for spec: Dictionary in layout:
		_nrows = maxi(_nrows, int(spec["row"]) + 1)

	# Size the background panel to the grid bounds.
	var panel_w := float(GRID_COLS) * CELL_W + float(GRID_COLS - 1) * GAP + PANEL_PAD * 2.0
	var panel_h := float(_nrows) * CELL_H + float(_nrows - 1) * GAP + PANEL_PAD * 2.0
	(_menu_bg.mesh as QuadMesh).size = Vector2(panel_w, panel_h)
	_menu_bg.position = Vector3(0, 0, -0.001)

	for spec: Dictionary in layout:
		var span := float(spec.get("span", 1))
		var col := float(spec["col"])
		var row := int(spec["row"])
		var center := _cell_center(col, row, span)
		var w := _cell_width(span)

		var face := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(w, CELL_H)
		face.mesh = qm
		face.material_override = _flat_mat(COLOR_CELL_BG, 11)
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face.add_to_group("outline_exclude")
		face.position = center + Vector3(0, 0, 0.001)
		_menu.add_child(face)

		var label := Label3D.new()
		label.font = _font
		label.pixel_size = LABEL_PIXEL_SIZE
		label.no_depth_test = true
		label.render_priority = 13
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.position = center + Vector3(0, 0, 0.004)
		_menu.add_child(label)

		var cell := {
			"id": str(spec["id"]),
			"glyph": str(spec.get("glyph", "")),
			"col": col, "row": row, "span": span, "width": w,
			"cx": float(col) + float(span - 1) * 0.5,
			"enabled": true, "face": face, "label": label,
		}
		_set_cell_text(cell, _spec_text(spec))
		_cells.append(cell)

	_selection = -1
	_refresh_states()


## Recompute each cell's enabled state + dynamic glyph/tint, keep the selection on
## an enabled cell, and move the highlight. Cheap — runs each frame while shown.
func _refresh_states() -> void:
	if not is_instance_valid(_target):
		return
	# 3D content can start or stop while the remote stays aimed at the same set,
	# and the grid is otherwise only built on a target change — so the key would
	# never appear. Rebuilding is cheap and only happens on the flip.
	if RemoteTarget.layout_changed(RemoteTarget.layout_key(_target), _layout_key):
		print("[TVRemote] %s: %s changed its layout, rebuilding the grid" % [name, _target.name])
		_rebuild_grid()
		return
	for i in _cells.size():
		var cell: Dictionary = _cells[i]
		var id := str(cell["id"])
		var en := _cell_enabled(id)
		cell["enabled"] = en
		var label := cell["label"] as Label3D
		if not is_instance_valid(label):
			continue
		# Keys that print the state they are IN re-read it here; the rest keep what
		# _rebuild_grid gave them. Only written on an actual change, because the fit
		# that follows a write measures the font.
		var face := RemoteTarget.face(_target, id)
		if face.has("text") or face.has("glyph"):
			var live := _spec_text(face)
			if live != label.text:
				_set_cell_text(cell, live)
		if face.has("lean"):
			_lean(label, clampf(float(face["lean"]), -1.0, 1.0))
		# Colour: the device's state tint first, then disabled/selected overrides.
		var col := COLOR_GLYPH
		if face.get("tint") is Color:
			col = face["tint"]
		if not en:
			col = COLOR_GLYPH_DISABLED
		elif i == _selection:
			col = COLOR_GLYPH_SELECTED if col == COLOR_GLYPH else col
		label.modulate = col

	# Keep selection valid (target flipped a group off, or first build).
	if _selection < 0 or _selection >= _cells.size() or not bool(_cells[_selection]["enabled"]):
		_selection = _first_enabled()
	_refresh_highlight()


func _first_enabled() -> int:
	for i in _cells.size():
		if bool(_cells[i]["enabled"]):
			return i
	return -1


func _refresh_highlight() -> void:
	if _selection < 0 or _selection >= _cells.size():
		_hilite.visible = false
		return
	var cell: Dictionary = _cells[_selection]
	var span := float(cell["span"])
	(_hilite.mesh as QuadMesh).size = Vector2(_cell_width(span) + 0.005, CELL_H + 0.005)
	_hilite.position = _cell_center(float(cell["col"]), int(cell["row"]), span) + Vector3(0, 0, 0.0016)
	_hilite.visible = true


# ── Selection input ───────────────────────────────────────────────────────────

func _process_vr_selection() -> void:
	var ctrl := _holding_ctrl
	var v := ctrl.get_vector2("primary")
	if _stick_latched:
		if v.length() < STICK_REARM:
			_stick_latched = false
	elif absf(v.y) >= absf(v.x):
		if v.y > STICK_STEP:
			_move_grid(0, -1); _stick_latched = true
		elif v.y < -STICK_STEP:
			_move_grid(0, 1); _stick_latched = true
	else:
		if v.x > STICK_STEP:
			_move_grid(1, 0); _stick_latched = true
		elif v.x < -STICK_STEP:
			_move_grid(-1, 0); _stick_latched = true

	var confirm := ctrl.get_float("ax_button") > 0.5 or ctrl.get_float("primary_click") > 0.5
	if confirm and not _prev_confirm:
		_activate_selected()
	_prev_confirm = confirm


## Move the highlight to the nearest enabled cell in the given grid direction
## (dcol/drow ∈ {-1,0,1}); no-op if there's no enabled cell that way.
func _move_grid(dcol: int, drow: int) -> void:
	if _selection < 0 or _selection >= _cells.size():
		_selection = _first_enabled()
		_refresh_highlight()
		return
	var cur: Dictionary = _cells[_selection]
	var best := -1
	var best_score := INF
	for i in _cells.size():
		if i == _selection or not bool(_cells[i]["enabled"]):
			continue
		var c: Dictionary = _cells[i]
		var ddc := float(c["cx"]) - float(cur["cx"])
		var ddr := float(c["row"]) - float(cur["row"])
		if drow < 0 and ddr >= 0.0: continue
		if drow > 0 and ddr <= 0.0: continue
		if dcol < 0 and ddc >= 0.0: continue
		if dcol > 0 and ddc <= 0.0: continue
		# Left/right never leaves the row. A cell spanning the full width (Menu,
		# Eject) therefore has no horizontal neighbour at all — reach the row below
		# it with down, not by sliding sideways into it.
		if dcol != 0 and not is_zero_approx(ddr):
			continue
		var score := 0.0
		if drow != 0:
			score = absf(ddr) * 10.0 + absf(ddc)   # nearest row, then nearest column
		else:
			score = absf(ddc)
		if score < best_score:
			best_score = score
			best = i
	if best >= 0:
		_selection = best
		_refresh_highlight()


## Desktop: arrow keys move the highlight, Enter activates (left-click is already
## taken by desktop_pickup's drop).
func _unhandled_input(event: InputEvent) -> void:
	if not _desktop_held:
		return
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	if _target == null or not key.pressed:
		return
	match key.physical_keycode:
		KEY_UP:
			_move_grid(0, -1); get_viewport().set_input_as_handled()
		KEY_DOWN:
			_move_grid(0, 1); get_viewport().set_input_as_handled()
		KEY_LEFT:
			_move_grid(-1, 0); get_viewport().set_input_as_handled()
		KEY_RIGHT:
			_move_grid(1, 0); get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			_activate_selected(); get_viewport().set_input_as_handled()


func _activate_selected() -> void:
	if _selection < 0 or _selection >= _cells.size() or not is_instance_valid(_target):
		return
	var cell: Dictionary = _cells[_selection]
	if not bool(cell["enabled"]):
		return
	_activate(str(cell["id"]))

	# Power/mute/play-pause state may have changed — refresh glyphs/tints.
	_refresh_states()


func _activate(id: String) -> void:
	if not is_instance_valid(_target):
		return
	RemoteTarget.activate(_target, id)
	activated.emit(_target)


# ── Menu transform ────────────────────────────────────────────────────────────

## VR only: float above the grip and face the player.
func _update_menu_transform() -> void:
	if _menu == null or not _menu.visible:
		return
	var cam := get_viewport().get_camera_3d()

	_menu.global_position = global_position + Vector3(0, FLOAT_HEIGHT, 0)
	_menu.scale = Vector3.ONE * VR_MENU_SCALE
	if is_instance_valid(cam):
		var to_cam := cam.global_position - _menu.global_position
		to_cam.y = 0.0
		if to_cam.length_squared() > 0.0001:
			_menu.look_at(cam.global_position, Vector3.UP)
			_menu.rotate_object_local(Vector3.UP, PI)
