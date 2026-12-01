extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, label: String) -> void:
	if value: passed += 1; print("PASS: " + label)
	else: failed += 1; printerr("FAIL: " + label)

func _run() -> void:
	var game := Control.new()
	game.set_script(load("res://scripts/game.gd"))
	root.add_child(game)
	await process_frame
	game.call("_new_game", false)
	game.set("main_menu_active", false)
	game.set("game_session_started", true)
	for size in [Vector2i(360,640),Vector2i(390,844),Vector2i(430,932),Vector2i(768,1024),Vector2i(1366,768)]:
		root.size = size
		game.call("_layout_ui")
		game.call("_set_tab","Operations")
		game.call("_set_subtab","Company")
		for section in ["Services","Bookings","Pricing","Analytics","Merchants"]:
			game.set("service_management_section",section)
			game.call("_refresh")
			await process_frame
			_check(str(game.get("service_management_section")) == section,"%s company page is reachable at %dx%d" % [section,size.x,size.y])
			var labels := (game.get("order_list") as Control).find_children("*","Label",true,false)
			_check(not labels.is_empty(),"%s page renders content at %dx%d" % [section,size.x,size.y])
	game.set("service_management_section","Services")
	game.call("_refresh")
	await process_frame
	var detail_actions := (game.get("order_list") as Control).find_children("*","Button",true,false)
	var service_detail_action: Button
	for action in detail_actions:
		if (action as Button).text == "Service details": service_detail_action = action; break
	if is_instance_valid(service_detail_action): service_detail_action.pressed.emit()
	await process_frame
	var has_service_back := false
	for action in (game.get("order_list") as Control).find_children("*","Button",true,false):
		if (action as Button).text == "Back to services": has_service_back = true; break
	_check(str(game.get("selected_service_detail")) == "parcel_logistics" and has_service_back,"service overview opens a dedicated service detail page")
	for action in (game.get("order_list") as Control).find_children("*","Button",true,false):
		if (action as Button).text == "Back to services": (action as Button).pressed.emit(); break
	await process_frame
	_check(str(game.get("selected_service_detail")) == "","service detail returns to the adaptive service overview")
	game.set("geographic_map_available",false); game.set("road_network_available",false); game.set("legacy_map_mode",true)
	var populated: Array[Dictionary] = []
	for index in range(10): populated.append({"id":500+index,"service_type":"express_logistics" if index == 9 else "parcel_logistics","status":"Waiting","rider":-1,"payout":5.0,"created_seconds":float(index),"pickup":Vector2(0.4,0.4),"destination":Vector2(0.5,0.5)})
	game.set("orders",populated)
	game.set("service_management_section","Bookings")
	game.call("_refresh")
	await process_frame
	var next_booking_page: Button
	for action in (game.get("order_list") as Control).find_children("*","Button",true,false):
		if (action as Button).text == "Next": next_booking_page = action; break
	if is_instance_valid(next_booking_page): next_booking_page.pressed.emit()
	await process_frame
	_check(int(game.get("service_booking_page")) == 1,"booking management paginates large booking lists")
	var service_picker: OptionButton
	for control in (game.get("order_list") as Control).find_children("*","OptionButton",true,false):
		if control is OptionButton and (control as OptionButton).item_count == 6: service_picker = control; break
	_check(is_instance_valid(service_picker),"booking management provides an in-page service filter")
	var booking_detail_button: Button
	for action in (game.get("order_list") as Control).find_children("*","Button",true,false):
		if (action as Button).text == "Booking details": booking_detail_button = action; break
	if is_instance_valid(booking_detail_button): booking_detail_button.pressed.emit()
	await process_frame
	_check(int(game.get("selected_booking_detail_id")) >= 500,"booking row opens its dedicated detail view")
	game.call("_set_tab","Operations")
	game.call("_set_subtab","Company")
	game.set("service_management_section","Pricing")
	game.call("_refresh")
	await process_frame
	var price_inputs := (game.get("order_list") as Control).find_children("*","SpinBox",true,false)
	_check(price_inputs.size() >= 20,"pricing page exposes editable rates for all five services")
	if price_inputs.size() >= 20:
		var first_price_input := (game.get("order_list") as Control).find_child("ServicePrice_parcel_logistics_base_fare_sen",true,false) as SpinBox
		var old_base := int(game.get("service_management").pricing_policy.parcel_logistics.base_fare_sen)
		if is_instance_valid(first_price_input):
			first_price_input.value = float(first_price_input.value) + 1.0
			first_price_input.value_changed.emit(first_price_input.value)
		await process_frame
		_check(is_instance_valid(first_price_input) and not game.get("service_price_save_button").disabled,"editing a pricing field enables explicit Save Changes")
		if is_instance_valid(first_price_input): game.call("_save_service_pricing")
		_check(int(game.get("service_management").pricing_policy.parcel_logistics.base_fare_sen) == old_base + 100,"saving pricing applies updated cents to new bookings")
	game.call("_set_tab","Finance")
	await process_frame
	var merchant_row := false
	for node in (game.get("order_list") as Control).find_children("*","Label",true,false):
		if node is Label and node.text == "Merchant receivables": merchant_row = true
	_check(merchant_row,"Finance exposes merchant receivables without duplicating accounting logic")
	var merchant_report: Dictionary = game.get("service_management").call("merchant_reports")
	_check(int(merchant_report.get("merchant_count",-1)) == 0 and int(merchant_report.get("outstanding_receivables_sen",-1)) == 0,"empty merchant state starts with no fabricated accounts or receivables")
	var interrupted_bookings: Array[Dictionary] = [{"id":990,"service_type":"parcel_logistics","status":"Interrupted","rider":-1,"payout":12.0,"created_seconds":1.0,"cargo_on_board":true,"delivery_issue_reason":"Recipient unavailable","pickup":Vector2(0.4,0.4),"destination":Vector2(0.5,0.5),"interrupted_position":Vector2(0.45,0.45)}]
	game.set("selected_tab","Operations"); game.set("selected_subtab","Company"); game.set("service_management_section","Bookings"); game.set("service_booking_status_filter","all"); game.set("service_booking_service_filter","all"); game.set("service_booking_search",""); game.set("service_booking_page",0); game.set("selected_booking_detail_id",-1); game.set("orders",interrupted_bookings); game.call("_refresh"); await process_frame
	var has_retry := false; var has_return := false
	for action in (game.get("order_list") as Control).find_children("*","Button",true,false):
		if (action as Button).text == "Retry delivery": has_retry = true
		if (action as Button).text == "Return to sender": has_return = true
	_check(has_retry and has_return,"interrupted parcel bookings expose retry and return-to-sender actions in the service queue")
	print("PHASE 3 UI RESULT: %d passed, %d failed" % [passed,failed])
	root.remove_child(game)
	game.free()
	await process_frame
	quit(1 if failed else 0)
