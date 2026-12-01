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
	_check(bool(game.get("road_network_available")), "game loads the bundled road graph")
	game.set("save_path", "user://delivery_ops_session_m3_route_integration_test.json")
	game.call("_new_game")
	game.call("_continue_game")
	var workforce: IDMFleetWorkforceService = game.get("fleet_workforce")
	# New games intentionally use a time-derived seed. Pin it here so offers in
	# this simulation test are repeatable across CI runs and local sessions.
	workforce.rng.seed = 1
	var riders: Array[Dictionary] = game.get("riders")
	if riders.is_empty():
		_check(false, "new game creates starting delivery partners")
		print("INTEGRATION RESULT: %d passed, %d failed" % [passed, failed])
		quit(1)
		return
	# Use a known connected real OSM road segment for deterministic end-to-end
	# verification. The partner begins at the pickup, so the first road leg is
	# a valid zero-distance arrival and the second leg follows mapped geometry.
	var pickup := Vector2(0.0233142857143, 0.6958103348857)
	var destination := Vector2(0.0415285714286, 0.6907106404986)
	var dropoff: Dictionary = game.get("road_router").route_between_uv(pickup, destination)
	if not dropoff.get("ok", false):
		_check(false, "known OSM test route is connected")
		print("INTEGRATION RESULT: %d passed, %d failed" % [passed, failed])
		quit(1)
		return
	riders[0]["position"] = pickup
	riders[0]["status"] = "ready"
	riders[0]["order_id"] = -1
	var first_worker := workforce.worker_by_id(str(workforce.rider_worker_index.get(int(riders[0].get("id", -1)), "")))
	first_worker["reliability"] = 100.0
	first_worker["satisfaction"] = 100.0
	first_worker["vehicle_condition"] = 100.0
	first_worker["breakdown_hazard"] = 0.0
	first_worker["breakdown_hazard_threshold"] = INF
	game.set("riders", riders)
	var order_id := 424242
	var orders: Array[Dictionary] = [{
		"id": order_id, "pickup": pickup, "destination": destination,
		"status": "Waiting", "rider": -1, "payout": 67,
		"route_distance_km": dropoff["distance_km"],
		"route_eta_seconds": dropoff["estimated_time_seconds"],
	}]
	game.set("orders", orders)
	var candidates: Array[Dictionary] = game.call("_eligible_partner_candidates", orders[0])
	_check(not candidates.is_empty() and int(candidates[0].get("rider_id", -1)) == int(riders[0].get("id", -1)), "nearest eligible partner is ranked first by real road distance")
	_check(int(candidates[0].get("pickup_distance_km", 1.0)) == 0 or is_zero_approx(float(candidates[0].get("pickup_distance_km", 1.0))), "partner already at pickup has zero road distance")
	_check(float(riders[0].get("capacity", 0.0)) > 0.0 and str(riders[0].get("vehicle_type", "")) == "motorcycle", "new partners carry persisted vehicle capability and capacity metadata")
	var incompatible_order: Dictionary = orders[0].duplicate(true)
	incompatible_order["service_type"] = "e_hailing"
	_check((game.call("_eligible_partner_candidates", incompatible_order) as Array).is_empty(), "motorcycle-only partners are not recommended for passenger bookings")
	incompatible_order = orders[0].duplicate(true)
	incompatible_order["required_capacity"] = 12.0
	_check((game.call("_eligible_partner_candidates", incompatible_order) as Array).is_empty(), "partners below a booking capacity requirement are excluded")
	var cash_before := float(game.get("cash"))
	var revenue_before := float(game.get("revenue_total"))
	game.call("_dispatch", order_id)
	orders = game.get("orders")
	var order: Dictionary = orders.filter(func(item: Dictionary) -> bool: return int(item["id"]) == order_id)[0]
	_check(str(order["status"]).begins_with("On route"), "manual dispatch assigns a reachable partner")
	var rider_id := int(order.get("rider", -1))
	var rider: Dictionary = game.get("riders").filter(func(item: Dictionary) -> bool: return int(item["id"]) == rider_id)[0]
	var saved_route: Dictionary = rider.get("route_state", {})
	_check(saved_route.get("pickup_route", {}).get("points", []).size() >= 2 and saved_route.get("dropoff_route", {}).get("points", []).size() >= 2, "dispatch stores current-to-pickup and pickup-to-dropoff road geometry")
	var second_order := {"id": order_id + 1, "pickup": pickup, "destination": destination, "status": "Waiting", "rider": -1, "payout": 40.0, "service_type": "parcel_logistics"}
	orders.append(second_order)
	game.set("orders", orders)
	game.call("_dispatch", order_id + 1, rider_id)
	_check(str(game.call("_find_order", order_id + 1).get("status", "")) == "Waiting", "busy partner cannot receive a second active order through dispatch")
	_check(int(game.call("_find_rider", rider_id).get("order_id", -1)) == order_id, "rejected duplicate assignment preserves the active route")
	game.call("_set_speed", 100)
	for _frame in 1000:
		if str(game.call("_find_order", order_id).get("status", "")) == "Delivered":
			break
		game.call("_process", 0.016)
	orders = game.get("orders")
	order = orders.filter(func(item: Dictionary) -> bool: return int(item["id"]) == order_id)[0]
	rider = game.get("riders").filter(func(item: Dictionary) -> bool: return int(item["id"]) == rider_id)[0]
	_check(order.get("status", "") == "Delivered", "integrated simulation reaches pickup and completes delivery")
	_check(rider.get("status", "") == "ready", "partner returns to available after delivery")
	var partner_share := float(floor(float(order["payout"]) * 0.8 * 100.0) / 100.0)
	var platform_share := float(order["payout"]) - partner_share
	_check(is_equal_approx(float(game.get("cash")), cash_before + float(order["payout"])), "agency-style settlement collects booking value immediately while partner earnings remain payable")
	_check(is_equal_approx(float(game.get("revenue_total")), revenue_before + platform_share), "completed route recognizes platform commission rather than gross booking value")
	var completion_entries: Array[Dictionary] = []
	for entry in workforce.ledger.entries:
		if str(entry.get("transaction_id", "")) == "booking_completion_%s" % order_id:
			completion_entries.append(entry)
	var partner_fuel_expensed := false
	var posted_partner_payable := 0
	for entry in completion_entries:
		if str(entry.get("account", "")) == "fuel_expense": partner_fuel_expensed = true
		if str(entry.get("account", "")) == "partner_payable" and str(entry.get("side", "")) == "credit": posted_partner_payable += int(entry.get("amount_sen", 0))
	_check(not partner_fuel_expensed and int(game.get("delivered")) == 1, "partner-paid fuel is excluded from the booking's company expense transaction")
	var service: IDMFleetWorkforceService = workforce
	_check(posted_partner_payable >= int(round(partner_share * 100.0)) and posted_partner_payable > 0, "booking creates the partner payout liability, including any approved incentive")
	game.call("_dispatch", order_id + 1, rider_id)
	_check(str(game.call("_find_order", order_id + 1).get("status", "")).begins_with("On route"), "partner can accept a new booking after simulation confirms delivery")
	var third_order := {"id": order_id + 2, "pickup": pickup, "destination": destination, "status": "Waiting", "rider": -1, "payout": 45.0, "service_type": "parcel_logistics"}
	orders = game.get("orders")
	orders.append(third_order)
	game.set("orders", orders)
	# Keep manual partner selection deterministic even if starting-fleet size or
	# another test's state changes. Add one valid available partner as an explicit
	# alternate instead of assuming a random/new-game roster has multiple choices.
	var available_partners: Array[Dictionary] = game.get("riders")
	var alternate_partner: Dictionary = riders[0].duplicate(true)
	alternate_partner["id"] = int(available_partners.back().get("id", 0)) + 1
	alternate_partner["position"] = pickup
	alternate_partner["status"] = "ready"
	alternate_partner["order_id"] = -1
	available_partners.append(alternate_partner)
	game.set("riders", available_partners)
	var map_candidates: Array[Dictionary] = game.call("_eligible_partner_candidates", third_order)
	_check(map_candidates.size() > 1, "manual map dispatch has multiple eligible partners to choose from")
	var manually_selected_id := int(map_candidates[-1].get("rider_id", -1)) if map_candidates.size() > 1 else -1
	game.set("selected_dispatch_partner_id", manually_selected_id)
	game.call("_dispatch", order_id + 2)
	var manual_offer_worker: Dictionary = service.worker_by_id(str(service.rider_worker_index.get(manually_selected_id,"")))
	var manual_dispatch_order: Dictionary = game.call("_find_order",order_id+2)
	var manual_dispatch_valid := manually_selected_id >= 0 and (int(manual_dispatch_order.get("rider",-1)) == manually_selected_id if str(manual_offer_worker.get("last_offer_result","")) == "accepted" else (str(manual_dispatch_order.get("status","")) == "Waiting" or int(manual_dispatch_order.get("rider",-1)) != manually_selected_id))
	_check(manual_dispatch_valid,"manual partner preference is honored on acceptance and declined offers reassign safely")
	var recovery_candidate := service.generate_candidate("independent_partner",["parcel_logistics"],"motorcycle")
	var recovery_hire := service.accept_candidate(str(recovery_candidate.candidate.id),service.cash_sen)
	var live_riders: Array[Dictionary] = game.get("riders")
	var replacement_id := int(live_riders.back().get("id",0))+1
	service.link_worker_to_rider(str(recovery_hire.worker.id),replacement_id)
	var replacement_rider := {"id":replacement_id,"status":"ready","order_id":-1,"remaining":0.0,"position":pickup,"vehicle_type":"motorcycle","capacity":8.0,"service_eligibility":["parcel_logistics"],"workforce_type":"independent_partner"}
	live_riders.append(replacement_rider)
	var failing_candidate := service.generate_candidate("independent_partner",["parcel_logistics"],"motorcycle")
	var failing_hire := service.accept_candidate(str(failing_candidate.candidate.id),service.cash_sen)
	var failing_rider_id := replacement_id+1
	service.link_worker_to_rider(str(failing_hire.worker.id),failing_rider_id)
	live_riders.append({"id":failing_rider_id,"status":"ready","order_id":-1,"remaining":0.0,"position":pickup,"vehicle_type":"motorcycle","capacity":8.0,"service_eligibility":["parcel_logistics"],"workforce_type":"independent_partner"})
	game.set("riders",live_riders)
	var recovery_order_id := order_id+3
	var recovery_order := {"id":recovery_order_id,"pickup":pickup,"destination":destination,"status":"Waiting","rider":-1,"payout":55.0,"service_type":"parcel_logistics"}
	var live_orders: Array[Dictionary] = game.get("orders")
	live_orders.append(recovery_order)
	game.set("orders",live_orders)
	# Fix the offer outcome independently of candidate generation, which itself
	# consumes random values for profile attributes.
	service.rng.seed = 1
	var failing_worker: Dictionary = service.worker_by_id(str(service.rider_worker_index.get(failing_rider_id,"")))
	game.call("_dispatch",recovery_order_id,failing_rider_id)
	for _frame in 100:
		if str(game.call("_find_order",recovery_order_id).get("status","")) == "On route to delivery": break
		game.call("_process",0.1)
	# The failure must happen after pickup so cargo interruption is exercised.
	# Fix the random offer state so this test deterministically accepts the
	# replacement partner instead of intermittently exercising offer rejection.
	var replacement_worker: Dictionary = service.worker_by_id(str(service.rider_worker_index.get(replacement_id,"")))
	replacement_worker["reliability"] = 100.0
	replacement_worker["satisfaction"] = 100.0
	service.rng.seed = 1
	failing_worker["vehicle_condition"] = 0.0
	failing_worker["breakdown_hazard_threshold"] = 0.0
	for _frame in 100:
		if str(game.call("_find_order",recovery_order_id).get("status","")) == "Interrupted": break
		game.call("_process",0.1)
	var interrupted: Dictionary = game.call("_find_order",recovery_order_id)
	_check(str(interrupted.get("status","")) == "Interrupted" and bool(interrupted.get("cargo_on_board",false)),"post-pickup breakdown preserves an interrupted booking with cargo on board")
	var cargo_location: Vector2 = interrupted.get("interrupted_position",Vector2(-1,-1))
	_check(cargo_location.x >= 0.0 and cargo_location != destination and int(interrupted.get("rider",-1)) == -1,"interrupted cargo remains at the recorded road coordinate without a stale assignment")
	var recovery_save: Dictionary = game.call("_build_save_payload")
	var saved_recovery_order: Dictionary = (recovery_save.get("orders",[]) as Array).filter(func(item: Dictionary) -> bool: return int(item.get("id",-1)) == recovery_order_id)[0]
	_check(str(saved_recovery_order.get("status","")) == "Interrupted" and saved_recovery_order.get("interrupted_position",Vector2.ZERO) == cargo_location,"save payload preserves interrupted cargo coordinates")
	var resumed_candidates: Array = game.call("_eligible_partner_candidates",interrupted)
	var saved_route_package: Dictionary = interrupted.get("interrupted_route_resume", {})
	_check(not resumed_candidates.is_empty() and not saved_route_package.is_empty() and saved_route_package.get("dropoff_route", {}).get("ok", false),"saved road segment provides an eligible replacement route to the interrupted cargo")
	game.call("_dispatch",recovery_order_id)
	var resumed_order: Dictionary = game.call("_find_order",recovery_order_id)
	var resumed_partner_id := int(resumed_order.get("rider",-1))
	_check(str(resumed_order.get("status","")) == "On route to delivery" and resumed_partner_id >= 0,"eligible replacement partner is routed from the cargo location toward its destination")
	for _frame in 1000:
		# Completed orders can be pruned immediately when the waiting-order queue
		# is full. Use the durable settlement record as well as the transient
		# order status so this integration assertion does not depend on render or
		# spawn timing.
		if str(game.call("_find_order",recovery_order_id).get("status","")) == "Delivered" or service.ledger.transaction_is_posted("booking_completion_%d" % recovery_order_id): break
		game.call("_process",0.1)
	var recovery_settled := service.ledger.transaction_is_posted("booking_completion_%d" % recovery_order_id)
	var recovered_order: Dictionary = game.call("_find_order",recovery_order_id)
	_check(recovery_settled and (recovered_order.is_empty() or str(recovered_order.get("status","")) == "Delivered") and str(game.call("_find_rider",resumed_partner_id).get("status","")) == "ready","replacement partner completes and settles the road-routed delivery")
	var recovered_cash_delta := 0
	for journal_line in service.ledger.entries:
		if str(journal_line.get("transaction_id", "")) == "booking_completion_%d" % recovery_order_id and str(journal_line.get("account", "")) == "cash":
			recovered_cash_delta += int(journal_line.get("amount_sen", 0)) * (1 if str(journal_line.get("side", "")) == "debit" else -1)
	_check(recovered_cash_delta == 5500 and service.ledger.transaction_is_posted("booking_completion_%d" % recovery_order_id),"recovered booking posts its customer payment exactly once")
	_check(service.balance_sheet().balanced and service.cash_flow_statement().reconciled,"financial statements remain reconciled after breakdown recovery")
	var test_path := "user://delivery_ops_session_m3_route_integration_test.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	game.queue_free()
	print("GAME ROUTE INTEGRATION: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
