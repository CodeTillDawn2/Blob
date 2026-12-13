class_name HeroHUD
extends CanvasLayer
## Live HUD displaying Mote's mass, exact volume conservation (W x H x D == V),
## growth tier / stealth state, active morph mode, stomach digestion, and controls.

@onready var title_label: Label = $TopLeftPanel/Margin/VBox/TitleLabel
@onready var tier_label: Label = $TopLeftPanel/Margin/VBox/TierLabel
@onready var mass_label: Label = $TopLeftPanel/Margin/VBox/MassLabel
@onready var volume_label: Label = $TopLeftPanel/Margin/VBox/VolumeLabel
@onready var dims_label: Label = $TopLeftPanel/Margin/VBox/DimsLabel
@onready var morph_label: Label = $TopLeftPanel/Margin/VBox/MorphLabel
@onready var status_label: Label = $TopLeftPanel/Margin/VBox/StatusLabel
@onready var threat_bar: ProgressBar = $TopLeftPanel/Margin/VBox/ThreatBar
@onready var controls_label: Label = $BottomRightControls/Margin/ControlsText

var _details := false

const KB_CONTROLS := """WASD    Move     RMB    Orbit     Wheel    Zoom
Space    Hop / hold to jump / wall kick
Shift    Slip      C / Ctrl    Flatten      E    Tower
V / Alt    Wall stick      B    Bridge      R    Relax
F    Tentacle      Hold LMB / H    Aim and launch
Tab / 1 / MMB    Grab     X    Drop / hold to hurl
Q / Z    Sculpt       T    Growth       F3    Details
Backspace    Reset     F2    Switch level"""

const PAD_CONTROLS := """Left stick    Move     Right stick    Look     R3    Zoom
A / Cross    Hop / hold to jump / wall kick
LB / L1    Slip      B / Circle    Flatten
Y / Triangle    Tower       RB / R1    Wall stick
L3    Toggle bridge       D-pad left    Relax
X / Square    Tentacle      RT / R2    Aim and launch
D-pad down    Grab     LT / L2    Drop / hold to hurl
Back    Reset      Start    Switch level"""


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_details = not _details


func update_telemetry(t: Dictionary) -> void:
	var pad := bool(t["using_gamepad"])
	var visible_pct := roundi(float(t["stealth_visibility"]) * 100.0)
	var stealth := "In cover" if t["in_stealth_cover"] else "Hidden"
	if not t["is_stealthed"]:
		stealth = "Exposed"
	title_label.text = "%s    /    %.3f kg" % [String(t["tier_name"]).to_upper(), t["mass"]]
	tier_label.text = "%s    •    %d%% visible    •    %d tentacle%s" % [
		stealth, visible_pct, t["max_tentacles"], "" if t["max_tentacles"] == 1 else "s"]
	threat_bar.value = visible_pct
	var shortcut := "D-pad up" if pad else "U"
	mass_label.text = "[%s]  Body upgrades     %s" % [shortcut, "•   Available" if t["upgrade_available"] else ""]
	mass_label.modulate = Color("87f8d5") if t["upgrade_available"] else Color("bdd9d4")
	morph_label.text = _action_hint(t, pad)
	var cargo: PackedStringArray = t["carried_names"]
	status_label.visible = _details or t["engulfed_count"] > 0 or not cargo.is_empty()
	status_label.text = "Digesting %d    •    Cargo %d" % [t["engulfed_count"], cargo.size()]
	if not cargo.is_empty():
		status_label.text += "    •    " + cargo[-1]
	volume_label.visible = _details
	dims_label.visible = _details
	if _details:
		var dims: Vector3 = t["dimensions"]
		volume_label.text = "Volume %.4f / %.4f m³    •    %s growth" % [
			t["volume_actual"], t["volume_expected"], "Passive" if t["passive_growth"] else "No passive"]
		dims_label.text = "%.2f × %.2f × %.2f m    •    Digested %d    •    Shed %d" % [
			dims.x, dims.y, dims.z, t["digested_total"], t["remnants_left_behind"]]
		var lod: Dictionary = t["scale_lod"]
		if not lod.is_empty():
			dims_label.text += "\nLOD    %d full    %d mid    %d speck    %d hidden" % [
				lod["lod0_full"], lod["lod1_mid"], lod["lod2_speck"], lod["lod3_culled"]]
	var legend := PAD_CONTROLS if pad else KB_CONTROLS
	if t["splash_unlocked"]:
		legend += "\n%s    Splashdown in midair" % ("B / Circle" if pad else "C / Ctrl")
	controls_label.text = legend


func _action_hint(t: Dictionary, pad: bool) -> String:
	var cancel := "D-pad left" if pad else "R"
	if t["eject_charge_pct"] > 0:
		return "Hurl %d%%    •    Release or cancel [%s]" % [t["eject_charge_pct"], cancel]
	match t["special_state"]:
		GelatinousHero.SpecialMoveState.BAR_STRAINING:
			return "Through bars    %d%%" % t["bar_strain_pct"]
		GelatinousHero.SpecialMoveState.TUBE_FLOWING:
			return "Pipe flow    %d%%" % t["tube_flow_pct"]
		GelatinousHero.SpecialMoveState.WALL_STICKING:
			return "Wall grip    •    Crawl, jump or launch"
		GelatinousHero.SpecialMoveState.SLINGSHOT_CHARGING:
			return "Launch %d%%    •    Release or cancel [%s]" % [t["slingshot_pct"], cancel]
		GelatinousHero.SpecialMoveState.SLINGSHOT_FLYING:
			return "In flight    •    Tap [%s] to cling" % ("RB / R1" if pad else "V")
		GelatinousHero.SpecialMoveState.SPLASHDOWN:
			return "Splashdown"
	if t["is_rigid"]:
		return "Bridge supported" if t["rigid_supported"] else "Bridge unsupported"
	if t["ledge_state"] != GelatinousHero.LedgeClimbState.NONE:
		return "Over the ledge    %d%%" % roundi(100.0 * float(t["ledge_pour_progress"]))
	if t["ledge_too_tall"]:
		return "Reach higher    •    Tower [%s]" % ("Y / Triangle" if pad else "E")
	if t["can_splash"]:
		return "[%s]   Splashdown" % ("B / Circle" if pad else "C")
	if t["splash_cooldown"] > 0.0:
		return "Splashdown ready in %.1f s" % t["splash_cooldown"]
	return String(t["morph_mode"]) + ("    •    Tight fit" if t["constrained"] else "")
