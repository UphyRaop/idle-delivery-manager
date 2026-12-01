extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + label)
	else:
		failed += 1
		printerr("FAIL: " + label)

func _run() -> void:
	var game := Control.new()
	game.set_script(load("res://scripts/game.gd"))
	root.add_child(game)
	await process_frame
	game.call("_new_game", false)
	game.set("paused", true)
	(game.get("simulation_clock") as Object).call("set_paused", true)
	game.set("main_menu_active", false)
	game.set("game_session_started", true)
	var service: IDMFleetWorkforceService = game.get("fleet_workforce")
	service.begin_new_session(game.get("riders"),100000.0,77)
	game.set("cash",100000.0)
	for worker in service.workers:
		if str(worker.get("workforce_type","")) == "independent_partner": worker["vehicle_condition"] = 80.0
	for index in range(22):
		var generated := service.generate_candidate("independent_partner", ["parcel_logistics"])
		if generated.ok:
			service.accept_candidate(str(generated.candidate.id), service.cash_sen)
	for index in range(22):
		service.purchase_company_vehicle("motorcycle", "cash", false, service.cash_sen)
	for index in range(22):
		service.generate_candidate("independent_partner",["parcel_logistics"])
	_check(service.workers.size() >= 23, "fixture includes enough workers to exercise pagination")
	_check(service.vehicles.size() == 22, "fixture includes enough vehicles to exercise pagination")
	var viewports := [Vector2i(360,640),Vector2i(375,667),Vector2i(390,844),Vector2i(393,852),Vector2i(430,932),Vector2i(768,1024),Vector2i(1024,768),Vector2i(1366,768),Vector2i(1920,1080)]
	for size in viewports:
		root.size = size
		game.call("_layout_ui")
		game.call("_set_tab", "Operations")
		await process_frame
		for section in ["Overview","Bookings","Workforce","Vehicles","Maintenance","Performance","Policies"]:
			game.call("_set_operations_section", section)
			await process_frame
			_check(str(game.get("operations_section")) == section, "%s section opens at %dx%d" % [section,size.x,size.y])
			var sheet := game.get("sheet") as Control
			var viewport: Vector2 = game.get("viewport_size")
			var safe: Vector4 = game.get("safe_insets")
			var rect := sheet.get_global_rect()
			_check(rect.position.x >= safe.x-1.0 and rect.end.x <= viewport.x-safe.z+1.0, "%s panel stays within safe horizontal bounds at %dx%d" % [section,size.x,size.y])
		game.call("_set_operations_section", "Workforce")
		game.call("_change_workforce_page", 1)
		_check(int(game.get("workforce_page")) == 1, "workforce pagination advances at %dx%d" % [size.x,size.y])
		game.call("_change_workforce_page", -1)
		game.call("_change_candidate_page",1)
		_check(int(game.get("candidate_page")) == 1,"candidate pagination advances at %dx%d" % [size.x,size.y])
		game.call("_change_candidate_page",-1)
		game.call("_set_operations_section", "Vehicles")
		game.call("_change_vehicle_page", 1)
		_check(int(game.get("vehicle_page")) == 1, "vehicle pagination advances at %dx%d" % [size.x,size.y])
		game.call("_set_operations_section", "Performance")
		game.call("_change_performance_page", 1)
		_check(int(game.get("performance_page")) == 1, "performance ranking pagination advances at %dx%d" % [size.x,size.y])
	game.call("_set_tab", "Finance")
	game.call("_set_subtab", "Statements")
	await process_frame
	var visible_picker := false
	for child in (game.get("order_list") as Control).find_children("*", "OptionButton", true, false):
		if child is OptionButton and child.item_count == 5: visible_picker = true
	_check(visible_picker, "Finance statements expose five reporting periods")
	game.call("_select_finance_period", 2)
	_check(float(game.get("finance_period_seconds")) == 604800.0, "Finance period selector applies the 7-day reporting window")
	var period_flow := service.cash_flow_for_period(604800.0)
	_check(bool(period_flow.get("reconciled", false)), "Finance statement Cash Flow reconciles for a rolling period")
	var journal_page := service.transaction_history_page(8,0)
	_check(int(journal_page.get("page_count",1)) > 1 and journal_page.get("items",[]).size() == 8,"Finance journal groups and paginates transactions")
	game.call("_change_finance_history_page",1)
	_check(int(game.get("finance_history_page")) == 1,"Finance journal page control advances")
	game.call("_set_tab","Operations")
	game.call("_set_operations_section","Maintenance")
	await process_frame
	var partner_service_button := false
	for child in (game.get("order_list") as Control).find_children("*","Button",true,false):
		if child is Button and child.text == "Partner service": partner_service_button = true
	_check(partner_service_button,"Maintenance view exposes self-paid partner servicing")
	var first_partner: Dictionary = service.workers[0]
	var first_partner_cash := service.cash_sen
	game.call("_partner_vehicle_maintenance",str(first_partner.id),"routine")
	_check(str(first_partner.get("status","")) == "maintenance" and service.cash_sen == first_partner_cash,"Partner maintenance action disables vehicle while leaving platform cash unchanged")
	game.queue_free()
	print("FLEET UI RESULT: %d passed, %d failed" % [passed,failed])
	quit(1 if failed else 0)
