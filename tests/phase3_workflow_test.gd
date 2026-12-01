extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game := Control.new()
	game.set_script(load("res://scripts/game.gd"))
	root.add_child(game)
	await process_frame
	game.set("geographic_map_available",false)
	game.set("road_network_available",false)
	game.set("player_company_service","parcel_logistics")
	game.call("_new_game",false)
	game.set("legacy_map_mode",true)
	var management: IDMServiceManagementService = game.get("service_management")
	for service_id in IDMServiceExpansionConfig.SERVICE_IDS: management.services[service_id]["status"] = "active"
	management.add_restaurant("Workflow Restaurant", "Kuala Lumpur")
	var riders: Array = game.get("riders")
	for partner in riders:
		partner["vehicle_type"] = "car"
		partner["capacity"] = 4.0
		partner["service_eligibility"] = IDMServiceExpansionConfig.SERVICE_IDS.duplicate()
		partner["status"] = "ready"
		partner["position"] = Vector2(0.5,0.5)
	for worker in (game.get("fleet_workforce") as IDMFleetWorkforceService).workers:
		worker["reliability"] = 100.0
		worker["satisfaction"] = 100.0
	var orders: Array = game.get("orders")
	var rider_list: Array = game.get("riders")
	orders.assign([{"id":91,"status":"Waiting","service_type":"parcel_logistics","created_seconds":1.0},{"id":92,"status":"Waiting","service_type":"express_logistics","express_priority":1,"created_seconds":10.0}])
	var priority_queue: Array = game.call("_waiting_orders_by_priority")
	_check(int(priority_queue[0].get("id", -1)) == 92, "express booking is prioritized in the shared waiting queue")
	orders.clear()
	for service_id in IDMServiceExpansionConfig.SERVICE_IDS:
		orders.clear()
		var spawned: bool = bool(game.call("_spawn_order",{},str(service_id)))
		_check(spawned,"%s booking is generated" % service_id)
		if orders.is_empty(): continue
		var order: Dictionary = orders.back()
		if str(order.get("service_type", "")) == "parcel_logistics":
			order["parcel_option"] = "scheduled"
			order["scheduled_window_start"] = float(game.get("elapsed")) + 3600.0
			_check(game.call("_eligible_partner_candidates", order).is_empty(), "scheduled parcel cannot dispatch before its collection window")
		order["scheduled_window_start"] = 0.0
		_check(str(order.get("service_type","")) == str(service_id),"%s booking retains its service identity" % service_id)
		var dispatched := false
		for _attempt in range(5):
			game.call("_dispatch",int(order.id))
			if str(order.get("status","")).begins_with("On route"): dispatched = true; break
		_check(dispatched,"%s booking uses the shared eligible-worker dispatch" % service_id)
		if not dispatched: continue
		var rider: Dictionary = rider_list[int(order.get("rider",0))-1]
		game.call("_finish_delivery",rider)
		_check(str(order.get("status","")) == "Delivered","%s booking completes through shared settlement" % service_id)
		var records: Array = management.completed_history
		_check(not records.is_empty() and str(records.back().get("service_id","")) == service_id and int(records.back().get("pricing_snapshot",{}).get("final_fare_sen",0)) == int(order.get("fare_sen",0)), "%s completion preserves its actual pricing snapshot for analytics" % service_id)
	_check((game.get("fleet_workforce") as IDMFleetWorkforceService).ledger.journal_is_balanced(),"five-service booking workflow leaves all ledger journals balanced")
	_check((game.get("fleet_workforce") as IDMFleetWorkforceService).balance_sheet().balanced,"five-service booking workflow leaves balance sheet balanced")
	orders.clear()
	game.call("_spawn_order",{},"parcel_logistics")
	var failed_attempt: Dictionary = orders.back()
	failed_attempt["delivery_failure_roll"] = 0.0
	failed_attempt["delivery_failure_reason_roll"] = 0.0
	game.call("_dispatch",int(failed_attempt.id))
	var failure_rider: Dictionary = rider_list[int(failed_attempt.get("rider",0))-1]
	var before_completed := management.completed_history.size()
	var issue_recorded: bool = game.call("_maybe_handle_delivery_failure",failed_attempt,failure_rider)
	_check(issue_recorded and str(failed_attempt.get("status","")) == "Interrupted" and bool(failed_attempt.get("cargo_on_board",false)), "unavailable recipient interrupts delivery while preserving cargo and its actual location")
	_check(int(failed_attempt.get("rider",-1)) == -1 and int(failure_rider.get("order_id",-1)) == -1 and not management.completed_history.size() > before_completed, "failed attempt releases its worker without posting delivery revenue")
	_check(int(management.booking_history.back().get("failure_attempts",0)) == 1, "delivery failure attempt is retained for historical service analytics")
	orders.clear()
	game.set("elapsed",1000.0); game.set("order_spawn_accumulator",7.95)
	game.call("_advance_simulation_tick")
	_check(float(game.get("elapsed")) > 1000.0 and float(game.get("order_spawn_accumulator")) < 8.0, "game time stays monotonic while the separate order interval accumulator rolls over")
	orders.clear()
	var deterministic_booking_created: bool = game.call("_spawn_order", {}, "parcel_logistics")
	var newly_spawned: Array = game.get("orders")
	var newest_booking: Dictionary = newly_spawned.back()
	_check(deterministic_booking_created and is_equal_approx(float(newest_booking.get("created_seconds",0.0)),1000.1), "scheduled-service timestamps use monotonic game time after a booking interval")
	var clock_payload: Dictionary = game.call("_build_save_payload")
	_check(float(clock_payload.get("simulation_time_seconds", 0.0)) >= 1000.1 and float(clock_payload.get("order_spawn_accumulator", 99.0)) < 8.0, "save payload persists monotonic simulation time and the independent order timer")
	print("PHASE 3 WORKFLOW RESULT: %d passed, %d failed" % [passed,failed])
	root.remove_child(game); game.free()
	await process_frame
	quit(1 if failed else 0)

func _check(value: bool, label: String) -> void:
	if value: passed += 1; print("PASS: " + label)
	else: failed += 1; printerr("FAIL: " + label)
