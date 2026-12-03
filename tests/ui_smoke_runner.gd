extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool,message: String) -> bool:
	if not condition:
		push_error("[UI SMOKE FAILED] "+message)
		quit(1)
		return false
	return true

func _run() -> void:
	print("[UI SMOKE] Launching main scene...")
	var scene: Variant = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	if not _check(scene.content_box == null or scene.title_label != null,"Main scene did not initialize its setup screen or page shell"):
		return
	print("[UI SMOKE] Starting a test career...")
	scene.game.start_career("UI Smoke Manager","inter")
	scene._build_shell()
	var tabs: Array[String] = [
		"Home","Rosa","Tattiche","Mercato","Giovanili","Competizioni",
		"Statistiche","Spogliatoio","Allenamento","Finanze","Posta","Partita"
	]
	for tab in tabs:
		print("[UI SMOKE] Opening "+tab+"...")
		scene._show_tab(tab)
		await process_frame
		if not _check(scene.content_box != null,"Page container disappeared on "+tab):
			return
		if not _check(scene.title_label.text == tab.to_upper(),"Navigation title mismatch on "+tab):
			return
	if not _check(not scene.game.current_match.is_empty(),"Pre-match page did not create the next fixture"):
		return
	if not _check(not scene._kickoff_confirmed,"Pre-match screen should wait for user kickoff confirmation"):
		return
	print("FOOTBALL DYNASTY UI SMOKE PASSED")
	quit(0)
