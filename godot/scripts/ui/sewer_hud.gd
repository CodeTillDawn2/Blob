class_name SewerHUD
extends CanvasLayer
## Interactive HUD & Victory Overlay for Mote's Sewer Escape proof-of-concept game.
## Shows:
##   - Top-right objective panel: current stage, prey food-chain checklist, required ability hint,
##     and mass progress bar toward the next prey unlock / Street Emergence!
##   - Bottom-center toast banner for live feedback (too small for prey, stage unlocked, power hints).
##   - Center Victory overlay when Mote breaks out of the sewer manhole onto the sunlit street!

signal replay_requested
signal free_roam_requested
signal open_test_gym_requested

@onready var stage_title: Label = $ObjectivePanel/Margin/VBox/StageTitle
@onready var objective_desc: Label = $ObjectivePanel/Margin/VBox/ObjectiveDesc
@onready var ability_tip: Label = $ObjectivePanel/Margin/VBox/AbilityTip
@onready var checklist_label: Label = $ObjectivePanel/Margin/VBox/ChecklistLabel
@onready var unlock_bar: ProgressBar = $ObjectivePanel/Margin/VBox/UnlockBar
@onready var unlock_label: Label = $ObjectivePanel/Margin/VBox/UnlockLabel

@onready var toast_panel: PanelContainer = $ToastPanel
@onready var toast_label: Label = $ToastPanel/Margin/ToastLabel

@onready var victory_overlay: Control = $VictoryOverlay
@onready var victory_stats: Label = $VictoryOverlay/CenterBox/Panel/Margin/VBox/StatsLabel
@onready var btn_replay: Button = $VictoryOverlay/CenterBox/Panel/Margin/VBox/Buttons/ReplayButton
@onready var btn_freeroam: Button = $VictoryOverlay/CenterBox/Panel/Margin/VBox/Buttons/FreeRoamButton
@onready var btn_gym: Button = $VictoryOverlay/CenterBox/Panel/Margin/VBox/Buttons/TestGymButton

@onready var shortcut_hint: Label = $ObjectivePanel/Margin/VBox/ShortcutHint

var _toast_timer: float = 0.0
var _gamepad: bool = false
var _toast_source: String = ""

const PAD_KEYS := {
	"[F / X]": "[X / Square]", "[F/LMB]": "[X / RT]", "[X]": "[LT / L2]",
	"[C]": "[B / Circle]", "[Shift]": "[LB / L1]", "[B]": "[L3]",
	"[V]": "[RB / R1]", "[E]": "[Y / Triangle]", "[F]": "[X / Square]",
	"[LMB]": "[RT / R2]", "[Hold LMB]": "[Hold RT / R2]",
}


func _device_text(source: String) -> String:
	if not _gamepad:
		return source.replace("[F / X]", "[F]")
	# Resolve each keyboard hint once so a controller icon never becomes another hint.
	var result := source
	for key: String in PAD_KEYS:
		result = result.replace(key, PAD_KEYS[key])
	return result


func _ready() -> void:
	if toast_panel != null:
		toast_panel.visible = false
	if victory_overlay != null:
		victory_overlay.visible = false
	if btn_replay != null:
		btn_replay.pressed.connect(func() -> void: replay_requested.emit())
	if btn_freeroam != null:
		btn_freeroam.pressed.connect(_on_free_roam_pressed)
	if btn_gym != null:
		btn_gym.pressed.connect(func() -> void: open_test_gym_requested.emit())


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and toast_panel != null:
			toast_panel.visible = false


func update_mission(data: Dictionary) -> void:
	var pad := bool(data.get("using_gamepad", false))
	if pad != _gamepad:
		_gamepad = pad
		toast_label.text = _device_text(_toast_source)
		shortcut_hint.text = "Back    Reset run      •      Start    Open sandbox" if pad else "Backspace    Reset run      •      F2    Open sandbox"
	if stage_title != null:
		stage_title.text = String(data.get("stage_title", "STAGE 1: THE DRIP BASIN"))
	if objective_desc != null:
		objective_desc.text = _device_text(String(data.get("objective_desc", "")))
	if ability_tip != null:
		ability_tip.text = _device_text(String(data.get("ability_tip", "")))
	if checklist_label != null:
		checklist_label.text = String(data.get("checklist", ""))
	if unlock_bar != null:
		unlock_bar.value = clampf(float(data.get("mass_progress_pct", 0.0)), 0.0, 100.0)
	if unlock_label != null:
		unlock_label.text = String(data.get("unlock_label", ""))


func show_toast(msg: String, duration: float = 3.2) -> void:
	if toast_label == null or toast_panel == null:
		return
	_toast_source = msg
	toast_label.text = _device_text(msg)
	toast_panel.visible = true
	_toast_timer = duration


func show_victory(summary: Dictionary) -> void:
	if victory_overlay == null:
		return
	var hero := get_tree().get_first_node_in_group("player") as GelatinousHero
	if hero != null:
		hero.victory_open = true
		hero.prepare_for_menu()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if victory_stats != null:
		var secs: float = float(summary.get("elapsed_sec", 0.0))
		var mins: int = int(secs / 60.0)
		var rem_s: int = int(fmod(secs, 60.0))
		victory_stats.text = (
			"Mote grew from a 0.008 kg micro-droplet into a sewer monster and burst into the sunlight!\n\n"
			+ "Escape Time: %02d:%02d   |   Final Mass: %.2f kg (%.0fx starting volume!)\n"
			+ "Prey Dissolved: %d Flies  •  %d Roaches  •  %d Giant Beetles  •  %d Sewer Rats\n"
			+ "Stealth Ambushes: %d   |   Combat Hits Taken: %d   |   Non-Organics Left Behind: %d\n\n"
			+ "Every ability mastered: Stealth Puddle Flatten, Slip, Curved Tube Flow, Rigid Bridge,\n"
			+ "Tower Ledge Flow, Counterweight Plate, Tentacle Valve Yank, Jail-Bar Strain & Slingshot Smash!"
		) % [
			mins, rem_s,
			float(summary.get("final_mass", 2.5)),
			float(summary.get("final_mass", 2.5)) / 0.008,
			int(summary.get("flies", 0)),
			int(summary.get("roaches", 0)),
			int(summary.get("beetles", 0)),
			int(summary.get("rats", 0)),
			int(summary.get("ambushes", 0)),
			int(summary.get("hits_taken", 0)),
			int(summary.get("remnants_left", 0)),
		]
	victory_overlay.visible = true


func hide_victory() -> void:
	if victory_overlay != null:
		victory_overlay.visible = false


func _on_free_roam_pressed() -> void:
	hide_victory()
	var hero := get_tree().get_first_node_in_group("player") as GelatinousHero
	if hero != null:
		hero.victory_open = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	free_roam_requested.emit()
