extends Control
## Paused mass exchange. Selecting a row only previews the change. Spending is explicit.

const PANEL := Vector2(696, 578)
const CLOSE := Rect2(621, 18, 54, 44)
const BUY := Rect2(468, 425, 200, 52)
const GROWTH := Rect2(22, 480, 450, 42)
const MINT := Color("84f6d3")
const HONEY := Color("ffcd71")
const PAPER := Color("e9faf5")
const MUTED := Color("a2c3be")

var _hero: GelatinousHero
var _growth: BlobGrowthController
var _items: Array = BlobGrowthController.UPGRADES.keys()
var _selection := 0
var _pad := false
var _message := ""
var _font: Font


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = ThemeDB.fallback_font
	hide()


func open_for(hero: GelatinousHero) -> void:
	if get_tree().paused or not is_instance_valid(hero):
		return
	_hero = hero
	_growth = hero.growth
	_pad = hero.using_gamepad
	_message = ""
	hero.prepare_for_menu()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	queue_redraw()


func _close() -> void:
	hide()
	get_tree().paused = false


func _exit_tree() -> void:
	if visible and is_inside_tree():
		get_tree().paused = false


func _row(i: int) -> Rect2:
	return Rect2(26, 120 + i * 74, 644, 66)


func _scale_factor() -> float:
	return minf(1.0, minf(size.x / (PANEL.x + 16), size.y / (PANEL.y + 16)))


func _select(i: int) -> void:
	if i != _selection:
		_selection = i
		_message = ""
		queue_redraw()


func _buy_selected() -> void:
	var key: StringName = _items[_selection]
	var cost := _growth.upgrade_cost(key)
	if _growth.purchase(key):
		_message = "%s acquired   •   −%s" % [BlobGrowthController.UPGRADES[key]["name"], _growth.mass_text(cost)]
		_hero.trigger_rumble(0.28, 0.15)
		queue_redraw()


func _toggle_growth() -> void:
	_growth.toggle_passive_growth()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed("open_upgrades") and not get_tree().paused:
			var hero := get_tree().get_first_node_in_group("player") as GelatinousHero
			if hero != null and not hero.victory_open:
				hero.using_gamepad = event is InputEventJoypadButton
				open_for(hero)
				get_viewport().set_input_as_handled()
		return

	get_viewport().set_input_as_handled()
	if event is InputEventJoypadMotion or not event.is_pressed() or event.is_echo():
		return
	_pad = event is InputEventJoypadButton or event is InputEventJoypadMotion
	_hero.using_gamepad = _pad
	queue_redraw()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point := (get_local_mouse_position() - size * 0.5) / _scale_factor() + PANEL * 0.5
		if CLOSE.has_point(point):
			_close()
		elif BUY.has_point(point):
			_buy_selected()
		elif GROWTH.has_point(point):
			_toggle_growth()
		else:
			for i in range(_items.size()):
				if _row(i).has_point(point):
					_select(i)
	elif event.is_action_pressed("ui_cancel") or (not _pad and event.is_action_pressed("open_upgrades")):
		_close()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("move_forward"):
		_select(wrapi(_selection - 1, 0, _items.size()))
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_backward"):
		_select(wrapi(_selection + 1, 0, _items.size()))
	elif event.is_action_pressed("ui_accept"):
		_buy_selected()
	elif event.is_action_pressed("toggle_passive_growth") or (_pad and event.is_action_pressed("morph_tower")):
		_toggle_growth()


func _box(rect: Rect2, color: Color, radius: int, border := Color.TRANSPARENT) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1)
	style.border_color = border
	draw_style_box(style, rect)


func _text(x: float, y: float, content: String, pixels: int, color: Color) -> void:
	draw_string(_font, Vector2(x, y), content, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)


func _icon(center: Vector2, index: int, color: Color) -> void:
	# The four silhouettes echo the branch, impact, extension and draw of each move.
	match index:
		0:
			for i in range(-1, 2):
				var tip := center + Vector2(13 * i, -10 + 4 * absi(i))
				draw_line(center + Vector2(0, 10), tip, color, 2.5, true)
				draw_circle(tip, 3.5, color)
		1:
			draw_arc(center, 14, 0.3, PI - 0.3, 24, color, 2.0, true)
			draw_line(center + Vector2(0, -14), center + Vector2(0, 4), color, 3.0, true)
			draw_polyline(PackedVector2Array([center + Vector2(-7, -2), center + Vector2(0, 5), center + Vector2(7, -2)]), color, 2.5, true)
		2:
			draw_circle(center + Vector2(-9, 9), 4, color)
			draw_line(center + Vector2(-9, 9), center + Vector2(10, -10), color, 2.5, true)
			draw_arc(center + Vector2(10, -10), 6, 0, TAU, 20, color, 2.0, true)
		3:
			for x in [-7, 3]:
				draw_polyline(PackedVector2Array([center + Vector2(x - 4, -11), center + Vector2(x + 6, 0), center + Vector2(x - 4, 11)]), color, 3.0, true)


func _draw() -> void:
	if not visible or _growth == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.005, 0.03, 0.045, 0.74))
	var factor := _scale_factor()
	draw_set_transform((size - PANEL * factor) * 0.5, 0.0, Vector2.ONE * factor)
	_box(Rect2(Vector2.ZERO, PANEL), Color("0c2328"), 20, Color("357568"))
	_text(30, 47, "Body upgrades", 29, PAPER)
	_text(30, 75, "Spend mass to evolve. Abilities last for this run.", 15, MUTED)
	_text(457, 45, _growth.mass_text(_growth.current_mass), 22, HONEY)
	_text(457, 73, _growth.body_label(_growth.current_mass), 15, MUTED)
	_text(637, 49, "×", 26, PAPER)
	_text(30, 106, "%d / 5  TENTACLES" % _growth.get_max_tentacles(), 13, MINT)
	_text(458, 106, "RESERVE    " + _growth.mass_text(_growth.reserve_mass()), 13, MUTED)
	for i in range(_items.size()):
		var ability: StringName = _items[i]
		var info: Dictionary = BlobGrowthController.UPGRADES[ability]
		var row := _row(i)
		var selected := i == _selection
		var cost := _growth.upgrade_cost(ability)
		var accent := MINT if selected or cost == 0.0 else MUTED
		_box(row, Color("17463e") if selected else Color("112f34"), 10, MINT if selected else Color.TRANSPARENT)
		var y := row.position.y
		_icon(Vector2(60, y + 32), i, accent)
		_text(92, y + 27, info["name"], 17, PAPER)
		_text(92, y + 49, info["description"], 14, MUTED)
		var price := "Owned" if cost == 0.0 else _growth.mass_text(cost)
		_text(567, y + 39, price, 16, HONEY if _growth.can_purchase(ability) else accent)

	var key: StringName = _items[_selection]
	var can_buy := _growth.can_purchase(key)
	var price := _growth.upgrade_cost(key)
	var preview := "Fully upgraded"
	if can_buy:
		preview = "After purchase    %s    •    %s" % [_growth.mass_text(_growth.current_mass - price), _growth.tier_after(key)]
	elif price > 0.0:
		preview = "Need %s more. Eat prey or enable growth." % _growth.mass_text(price - _growth.available_mass())
	_text(30, 444, preview, 15, HONEY if can_buy else PAPER)
	_text(30, 469, _message if not _message.is_empty() else _growth.spending_hint(), 14, MUTED)
	_box(BUY, MINT if can_buy else Color("1b3a3f"), 10)
	var action := ("Buy    [A / Cross]" if _pad else "Buy    [Enter]") if can_buy else ("Owned" if price == 0.0 else "Keep growing")
	_text(502, 458, action, 16, Color("092b29") if can_buy else MUTED)
	_text(30, 509, "Passive growth    %s     [%s]" % ["On" if _growth.passive_growth_enabled else "Off", "Y / Triangle" if _pad else "T"], 15, MINT)
	draw_line(Vector2(30, 526), Vector2(666, 526), Color("315057"))
	_text(30, 557, "D-pad    Select                  B / Circle    Resume" if _pad else "W / S or arrows    Select                  U / Esc    Resume", 15, MUTED)
