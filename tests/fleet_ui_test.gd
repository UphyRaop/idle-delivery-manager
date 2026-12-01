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
	game.call("_set_operations_section", "Overview")
	root.size = Vector2i(390, 844)
	game.call("_layout_ui")
	await process_frame
	await process_frame
	var visible_metric_heading := false
	var visible_status_heading := false
	var visible_status_value := false
	for child in (game.get("order_list") as Control).find_children("*", "Label", true, false):
		if child is Label and child.text == "WORKFORCE": visible_metric_heading = child.size.y >= 16
		if child is Label and child.text == "Operational status": visible_status_heading = child.size.y >= 16
		if child is Label and child.text == "Completed deliveries":
			for sibling in child.get_parent().get_children():
				if sibling is Label and sibling.text == "0" and sibling.size.x >= 20: visible_status_value = true
	_check(visible_metric_heading, "KPI captions receive a readable rendered line height in nested cards")
	_check(visible_status_heading, "Management card headings remain visible in the Web layout")
	_check(visible_status_value, "Management card KPI values retain visible width instead of truncating")
	game.call("_set_operations_section", "Performance")
	await process_frame
	var performance_metric_has_room := false
	for child in (game.get("order_list") as Control).find_children("*", "Label", true, false):
		if child is Label and child.text == "ON-TIME RATE":
			var metric_stack := child.get_parent() as Control
			var metric_panel := metric_stack.get_parent() as Control
			performance_metric_has_room = metric_panel.custom_minimum_size.x >= 100
	_check(performance_metric_has_room, "Performance KPI cards retain enough width for readable labels on mobile")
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
	var finance_value_has_room := false
	for child in (game.get("order_list") as Control).find_children("*", "Label", true, false):
		if child is Label and child.text == "Opening cash":
			for sibling in child.get_parent().get_children():
				if sibling is Label and sibling != child and sibling.custom_minimum_size.x >= 44: finance_value_has_room = true
	_check(finance_value_has_room, "Finance statement rows allocate enough width for monetary values")
	var journal_page := service.transaction_history_page(8,0)
	_check(int(journal_page.get("page_count",1)) > 1 and journal_page.get("items",[]).size() == 8,"Finance journal groups and paginates transactions")
	game.call("_change_finance_history_page",1)
	_check(int(game.get("finance_history_page")) == 1,"Finance journal page control advances")
	game.call("_set_tab","Operations")
	game.call("_set_operations_section","Maintenance")
	await process_frame
	var partner_profile_link := false
	for child in (game.get("order_list") as Control).find_children("*","Button",true,false):
		if child is Button and child.text.to_lower().contains("motorcycle") and child.text.contains("80%"): partner_profile_link = true
	_check(partner_profile_link,"Maintenance links partner-owned maintenance to the individual profile")
	var first_partner: Dictionary = service.workers[0]
	var first_partner_cash := service.cash_sen
	game.call("_open_worker_profile",str(first_partner.id))
	await process_frame
	var profile_service_button := false
	for child in (game.get("order_list") as Control).find_children("*","Button",true,false):
		if child is Button and child.text == "Partner-paid routine service": profile_service_button = true
	_check(profile_service_button,"Worker profile contains partner-paid maintenance actions")
	game.call("_partner_vehicle_maintenance",str(first_partner.id),"routine")
	_check(str(first_partner.get("status","")) == "maintenance" and service.cash_sen == first_partner_cash,"Partner maintenance action disables vehicle while leaving platform cash unchanged")
	game.call("_set_operations_section", "Workforce")
	game.set("workforce_view", "directory")
	game.call("_refresh")
	await process_frame
	await process_frame
	var inline_training := false
	for child in (game.get("order_list") as Control).find_children("*", "Button", true, false):
		if child is Button and child.text.begins_with("Safe driving"): inline_training = true
	_check(not inline_training, "Workforce directory keeps training actions out of compact rows")
	game.call("_open_worker_profile", str(first_partner.id))
	await process_frame
	var training_in_profile := false
	for child in (game.get("order_list") as Control).find_children("*", "Button", true, false):
		if child is Button and child.text.begins_with("Safe driving"): training_in_profile = true
	_check(training_in_profile, "Individual profile provides relevant training controls")
	game.set("workforce_view", "recruitment")
	game.call("_refresh")
	await process_frame
	var review_area := false
	for child in (game.get("order_list") as Control).find_children("*", "Label", true, false):
		if child is Label and child.text == "Candidate review": review_area = true
	_check(review_area, "Recruitment centre has a dedicated candidate review area")
	game.set("vehicle_view", "my_fleet")
	game.set("vehicle_detail_id", "")
	game.call("_set_operations_section", "Vehicles")
	await process_frame
	var direct_purchase := false
	for child in (game.get("order_list") as Control).find_children("*", "Button", true, false):
		if child is Button and child.text.begins_with("Buy "): direct_purchase = true
	_check(not direct_purchase, "Fleet list separates browse/detail from purchase actions")
	game.set("vehicle_view", "dealership")
	game.call("_refresh")
	await process_frame
	var review_terms_button := false
	for child in (game.get("order_list") as Control).find_children("*", "Button", true, false):
		if child is Button and child.text == "Review vehicle and terms": review_terms_button = true
	_check(review_terms_button, "Dealership offers a distinct vehicle-terms review")
	var vehicle_count_before_purchase := service.vehicles.size()
	game.call("_confirm_fleet_purchase", "motorcycle", "cash", false)
	_check(is_instance_valid(game.get("fleet_confirmation_dialog")) and service.vehicles.size() == vehicle_count_before_purchase, "Vehicle purchase is confirmed before an asset is acquired")
	(game.get("fleet_confirmation_dialog") as ConfirmationDialog).confirmed.emit()
	_check(service.vehicles.size() == vehicle_count_before_purchase + 1, "Confirmed dealership purchase updates the fleet")
	game.call("_set_operations_section", "Policies")
	await process_frame
	var policy_inputs := (game.get("order_list") as Control).find_children("*", "SpinBox", true, false)
	_check(policy_inputs.size() >= 10, "Policies use grouped numeric fields rather than increment buttons")
	var policy_input_width := false
	for input in policy_inputs:
		if input is SpinBox and input.custom_minimum_size.x >= 110: policy_input_width = true
	_check(policy_input_width, "Policy numeric inputs reserve enough width for RM values and units")
	var original_share := int(service.policies.get("partner_share_bps", 8000))
	var share_input := policy_inputs[0] as SpinBox
	share_input.value = minf(95.0, share_input.value + share_input.step)
	_check(bool(game.get("policy_draft_dirty")) and int(service.policies.get("partner_share_bps", 8000)) == original_share, "Policy input stages changes until Save Changes")
	game.call("_save_policy_draft")
	_check(not bool(game.get("policy_draft_dirty")) and int(service.policies.get("partner_share_bps", 8000)) != original_share, "Save Changes applies valid policy values once")
	var worker_status_before_termination := str(first_partner.get("employment_status", "active"))
	game.call("_worker_action", str(first_partner.id), "terminate")
	_check(is_instance_valid(game.get("fleet_confirmation_dialog")) and str(first_partner.get("employment_status", "active")) == worker_status_before_termination, "Termination waits for explicit confirmation")
	(game.get("fleet_confirmation_dialog") as ConfirmationDialog).confirmed.emit()
	_check(str(first_partner.get("employment_status", "")) == "terminated", "Confirmed worker termination applies the existing workforce action")
	var policy_payload := service.to_save()
	var policy_restore := IDMFleetWorkforceService.new()
	_check(policy_restore.restore_or_migrate(policy_payload, [], float(service.cash_sen) / 100.0, 77) and int(policy_restore.policies.get("partner_share_bps", 0)) == int(service.policies.get("partner_share_bps", -1)), "Saved management policies survive workforce save and restore")
	var empty_worker_service := game.get("fleet_workforce") as IDMFleetWorkforceService
	empty_worker_service.workers.clear()
	empty_worker_service.worker_id_index.clear()
	empty_worker_service.rider_worker_index.clear()
	empty_worker_service.vehicles.clear()
	game.set("workforce_view", "directory")
	game.call("_set_operations_section", "Workforce")
	await process_frame
	var workforce_empty := false
	for child in (game.get("order_list") as Control).find_children("*", "Label", true, false):
		if child is Label and child.text == "No workers match": workforce_empty = true
	_check(workforce_empty, "Workforce displays an intentional empty state")
	game.set("vehicle_view", "my_fleet")
	game.call("_set_operations_section", "Vehicles")
	await process_frame
	var vehicle_empty := false
	for child in (game.get("order_list") as Control).find_children("*", "Label", true, false):
		if child is Label and child.text == "Your fleet is ready for its first vehicle": vehicle_empty = true
	_check(vehicle_empty, "Empty fleet explains how to acquire the first company vehicle")
	game.queue_free()
	print("FLEET UI RESULT: %d passed, %d failed" % [passed,failed])
	quit(1 if failed else 0)
