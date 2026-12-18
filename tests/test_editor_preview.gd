extends SceneTree

const SCENES = [
	"res://game/ui/screens/journey_setup.tscn",
	"res://game/ui/overlays/station_operations.tscn",
	"res://game/ui/screens/menu_screen.tscn",
	"res://game/ui/screens/intro_screen.tscn",
	"res://game/ui/screens/briefing_screen.tscn",
	"res://game/ui/screens/workshop_screen.tscn",
	"res://game/ui/screens/municipal_screen.tscn",
	"res://game/ui/screens/report_screen.tscn",
	"res://game/ui/screens/ending_screen.tscn",
	"res://game/ui/screens/defeat_screen.tscn",
	"res://game/ui/overlays/settings_menu.tscn",
	"res://game/ui/overlays/pause_menu.tscn",
	"res://game/ui/overlays/help_panel.tscn"
]
var failures: int = 0


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	for path in SCENES:
		var scene: PackedScene = load(path)
		var view = scene.instantiate()
		root.add_child(view)
		view.build_preview()
		await process_frame
		await process_frame
		if view.get_child_count() < 3 or view.context == null:
			failures += 1
			push_error("Prévia não foi montada: " + path)
		view.preview_day = 4
		view.preview_difficulty = 2
		view.build_preview()
		await process_frame
		await process_frame
		if view.context.campaign.day != 4 or view.context.campaign.difficulty != "hard":
			failures += 1
			push_error("Troca de jornada não atualizou a prévia: " + path)
		view.queue_free()
		await process_frame
	print("EDITOR PREVIEWS: %d scenes, %d failures" % [SCENES.size(), failures])
	quit(0 if failures == 0 else 1)
