extends RefCounted
class_name IDMServiceManagementService

## Authoritative Phase 3 service, merchant, pricing and service analytics state.
## Monetary values are integer sen. It references the existing ledger; it does
## not create a second financial ledger.
const SCHEMA_VERSION := 1
const HISTORY_LIMIT := 5000
var services: Dictionary = {}
var pricing_policy: Dictionary = {}
var permits: Dictionary = {}
var merchants: Array[Dictionary] = []
var restaurants: Array[Dictionary] = []
var contracts: Array[Dictionary] = []
var receivables: Array[Dictionary] = []
var completed_history: Array[Dictionary] = []
var booking_history: Array[Dictionary] = []
var simulation_seconds := 0.0
var weather_day_index := -1
var weather_demand_factor := 1.0
var next_merchant_id := 1
var next_contract_id := 1
var next_receivable_id := 1
var price_elasticity := IDMServiceExpansionConfig.PRICE_ELASTICITY
var rng := RandomNumberGenerator.new()

func begin_new_session(founder_service: String = "parcel_logistics", seed_value: int = 0) -> void:
	services.clear()
	pricing_policy = IDMServiceExpansionConfig.INITIAL_PRICING_POLICY.duplicate(true)
	permits.clear()
	merchants.clear()
	restaurants.clear()
	contracts.clear()
	receivables.clear()
	completed_history.clear()
	booking_history.clear()
	simulation_seconds = 0.0
	weather_day_index = -1
	weather_demand_factor = 1.0
	next_merchant_id = 1
	next_contract_id = 1
	next_receivable_id = 1
	rng.seed = seed_value if seed_value != 0 else 3172026
	for service_id in IDMServiceExpansionConfig.SERVICE_IDS:
		services[service_id] = {"id":service_id,"status":"inactive","activated_seconds":-1.0,"suspended_seconds":-1.0,"activation_paid":false,"bookings_created":0,"bookings_completed":0,"bookings_failed":0,"reputation_score":0.0,"rating_sum":0.0,"rating_count":0,"completed_ontime":0,"permit_id":str(IDMServiceExpansionConfig.SERVICES[service_id].permit),"onboarded":false}
	# Parcel is the core service; retaining a previously selected founding
	# service as active preserves the existing New Game and save experience.
	_set_active_without_fee("parcel_logistics")
	if IDMServiceExpansionConfig.SERVICES.has(founder_service):
		_set_active_without_fee(founder_service)

func _set_active_without_fee(service_id: String) -> void:
	if services.has(service_id):
		services[service_id]["status"] = "active"
		services[service_id]["activation_paid"] = service_id != "parcel_logistics"
		services[service_id]["onboarded"] = true
		# The selected founding service is part of company setup; include its
		# simulated permit so the active service is internally consistent without
		# charging a second setup fee or implying a real-world license.
		if service_id != "parcel_logistics":
			var permit_id := str(IDMServiceExpansionConfig.SERVICES[service_id].get("permit", ""))
			permits[permit_id] = {"service_id":service_id,"status":"valid","issued_seconds":simulation_seconds,"simulated":true,"included_with_founder_setup":true}

func restore_or_migrate(payload: Dictionary, founder_service: String, legacy_orders: Array = [], legacy_elapsed: float = 0.0) -> bool:
	if int(payload.get("schema_version", 0)) > SCHEMA_VERSION or int(payload.get("schema_version", 0)) < 0:
		return false
	if int(payload.get("schema_version", 0)) == SCHEMA_VERSION:
		services = payload.get("services", {}).duplicate(true)
		pricing_policy = IDMServiceExpansionConfig.INITIAL_PRICING_POLICY.duplicate(true)
		var saved_pricing: Variant = payload.get("pricing_policy", {})
		if saved_pricing is Dictionary:
			for key in saved_pricing: if pricing_policy.has(key) and saved_pricing[key] is Dictionary: pricing_policy[key].merge(saved_pricing[key], true)
		permits = payload.get("permits", {}).duplicate(true)
		merchants.assign(payload.get("merchants", []))
		restaurants.assign(payload.get("restaurants", []))
		contracts.assign(payload.get("contracts", []))
		receivables.assign(payload.get("receivables", []))
		completed_history.assign(payload.get("completed_history", []))
		booking_history.assign(payload.get("booking_history", []))
		simulation_seconds = maxf(0.0, float(payload.get("simulation_seconds", legacy_elapsed)))
		weather_day_index = int(payload.get("weather_day_index", floori(simulation_seconds / 86400.0)))
		weather_demand_factor = clampf(float(payload.get("weather_demand_factor", 1.0)), 0.85, 1.15)
		next_merchant_id = maxi(1, int(payload.get("next_merchant_id", 1)))
		next_contract_id = maxi(1, int(payload.get("next_contract_id", 1)))
		next_receivable_id = maxi(1, int(payload.get("next_receivable_id", 1)))
		price_elasticity = clampf(float(payload.get("price_elasticity", IDMServiceExpansionConfig.PRICE_ELASTICITY)), -2.0, -0.1)
		if payload.get("rng_state", null) is int: rng.state = int(payload.rng_state)
		_validate_restored_services()
		return true
	begin_new_session(founder_service, int(round(legacy_elapsed)) + 32026)
	simulation_seconds = maxf(0.0, legacy_elapsed)
	# Existing company service and any service represented by saved bookings are
	# retained; new categories remain inactive and migration never charges fees.
	var legacy_active: Dictionary = {}
	if IDMServiceExpansionConfig.SERVICES.has(founder_service): legacy_active[founder_service] = true
	for value in legacy_orders:
		if value is Dictionary:
			var order: Dictionary = value
			var id := str(order.get("service_type", "parcel_logistics"))
			if IDMServiceExpansionConfig.SERVICES.has(id): legacy_active[id] = true
			var legacy_id := int(order.get("id",-1))
			if legacy_id >= 0:
				record_booking_created(order)
				var history_index := _booking_history_entry(legacy_id)
				if history_index >= 0:
					var legacy_status := str(order.get("status","Waiting")).to_lower()
					booking_history[history_index]["status"] = "completed" if legacy_status == "delivered" else "cancelled" if legacy_status.contains("cancel") else "failed" if legacy_status == "failed" else "waiting"
	for service_id in legacy_active: _set_active_without_fee(str(service_id))
	return true

func _validate_restored_services() -> void:
	for service_id in IDMServiceExpansionConfig.SERVICE_IDS:
		if not services.has(service_id) or not services[service_id] is Dictionary:
			services[service_id] = {"id":service_id,"status":"inactive","activated_seconds":-1.0,"suspended_seconds":-1.0,"activation_paid":false,"bookings_created":0,"bookings_completed":0,"bookings_failed":0,"reputation_score":0.0,"rating_sum":0.0,"rating_count":0,"completed_ontime":0,"permit_id":str(IDMServiceExpansionConfig.SERVICES[service_id].permit),"onboarded":false}
		if str(services[service_id].get("status", "inactive")) not in ["active", "inactive", "suspended"]: services[service_id]["status"] = "inactive"
	if str(services.parcel_logistics.status) == "inactive": _set_active_without_fee("parcel_logistics")
	# Active legacy service profiles predate the simulated permit registry. Keep
	# their existing operations grandfathered rather than showing an active line
	# as blocked or charging them during migration.
	for service_id in IDMServiceExpansionConfig.SERVICE_IDS:
		var definition: Dictionary = IDMServiceExpansionConfig.SERVICES[service_id]
		if str(services[service_id].get("status", "inactive")) == "active" and bool(definition.get("permit_required", false)):
			var permit_id := str(definition.get("permit", ""))
			if str(permits.get(permit_id, {}).get("status", "")) != "valid":
				permits[permit_id] = {"service_id":service_id,"status":"valid","issued_seconds":simulation_seconds,"simulated":true,"legacy_grandfathered":true}
	for merchant in merchants:
		if not merchant.has("id"): merchant["id"] = "merchant_%d" % next_merchant_id

func to_save() -> Dictionary:
	return {"schema_version":SCHEMA_VERSION,"services":services.duplicate(true),"pricing_policy":pricing_policy.duplicate(true),"permits":permits.duplicate(true),"merchants":merchants.duplicate(true),"restaurants":restaurants.duplicate(true),"contracts":contracts.duplicate(true),"receivables":receivables.duplicate(true),"completed_history":completed_history.duplicate(true),"booking_history":booking_history.duplicate(true),"simulation_seconds":simulation_seconds,"weather_day_index":weather_day_index,"weather_demand_factor":weather_demand_factor,"next_merchant_id":next_merchant_id,"next_contract_id":next_contract_id,"next_receivable_id":next_receivable_id,"price_elasticity":price_elasticity,"rng_state":rng.state}

func service_definition(service_id: String) -> Dictionary:
	return IDMServiceExpansionConfig.SERVICES.get(service_id, {}).duplicate(true)

func service_state(service_id: String) -> Dictionary:
	return services.get(service_id, {}).duplicate(true)

func company_reputation_score() -> float:
	if completed_history.is_empty(): return 0.0
	var total := 0.0
	var rated_count := 0
	for entry in completed_history:
		if not entry.has("customer_rating"): continue
		total += clampf(float(entry.get("customer_rating", 0.0)), 1.0, 5.0)
		rated_count += 1
	if rated_count == 0: return 0.0
	# Reputation requires both service quality and a track record. A single
	# positive review cannot unlock every business line at once.
	var quality := clampf((total / float(rated_count) - 3.0) / 2.0, 0.0, 1.0)
	var volume := minf(1.0, float(rated_count) / 50.0)
	return quality * volume * 100.0

func active_service_ids() -> Array[String]:
	var result: Array[String] = []
	for service_id in IDMServiceExpansionConfig.SERVICE_IDS:
		if str(services.get(service_id, {}).get("status", "inactive")) == "active": result.append(service_id)
	return result

func is_active(service_id: String) -> bool:
	return str(services.get(service_id, {}).get("status", "inactive")) == "active"

func obtain_simulated_permit(service_id: String) -> Dictionary:
	if not services.has(service_id): return {"ok":false,"error":"unknown_service"}
	var permit_id := str(IDMServiceExpansionConfig.SERVICES[service_id].get("permit", ""))
	permits[permit_id] = {"service_id":service_id,"status":"valid","issued_seconds":simulation_seconds,"simulated":true}
	services[service_id]["onboarded"] = true
	return {"ok":true,"permit_id":permit_id}

func activate_service(service_id: String, available_cash_sen: int, company_reputation: float, has_eligible_worker: bool) -> Dictionary:
	if not services.has(service_id): return {"ok":false,"error":"unknown_service"}
	var state: Dictionary = services[service_id]
	var config: Dictionary = IDMServiceExpansionConfig.SERVICES[service_id]
	if str(state.status) == "active": return {"ok":false,"error":"already_active"}
	var cost := int(config.activation_cost_sen) if not bool(state.get("activation_paid", false)) else 0
	if available_cash_sen < cost: return {"ok":false,"error":"insufficient_funds","required_sen":cost}
	if company_reputation < float(config.reputation_required): return {"ok":false,"error":"reputation_required","required":float(config.reputation_required)}
	var permit_id := str(config.permit)
	if bool(config.get("permit_required", false)) and not permits.has(permit_id): return {"ok":false,"error":"permit_required","permit_id":permit_id}
	if service_id == "food_delivery" and restaurants.is_empty(): return {"ok":false,"error":"restaurant_partner_required"}
	if service_id == "merchant_delivery" and merchants.is_empty(): return {"ok":false,"error":"merchant_account_required"}
	if not has_eligible_worker: return {"ok":false,"error":"eligible_worker_required"}
	state["status"] = "active"
	state["activated_seconds"] = simulation_seconds
	state["activation_paid"] = true
	state["onboarded"] = true
	return {"ok":true,"service_id":service_id,"activation_cost_sen":cost}

func suspend_service(service_id: String, has_open_bookings: bool) -> Dictionary:
	if not services.has(service_id) or service_id == "parcel_logistics": return {"ok":false,"error":"core_service_cannot_be_suspended"}
	if not is_active(service_id): return {"ok":false,"error":"service_not_active"}
	services[service_id]["status"] = "suspended"
	services[service_id]["suspended_seconds"] = simulation_seconds
	services[service_id]["open_bookings_at_suspension"] = maxi(0, int(services[service_id].get("open_bookings_at_suspension", 0))) + (1 if has_open_bookings else 0)
	return {"ok":true,"existing_bookings_preserved":has_open_bookings}

func update_pricing(service_id: String, values: Dictionary) -> Dictionary:
	if not pricing_policy.has(service_id): return {"ok":false,"error":"unknown_service"}
	var current: Dictionary = pricing_policy[service_id]
	var proposed := current.duplicate(true)
	for key in ["base_fare_sen", "per_km_sen", "minimum_fare_sen", "manual_adjustment_bps"]:
		if values.has(key):
			var value: Variant = values[key]
			if typeof(value) != TYPE_INT or int(value) < 0: return {"ok":false,"error":"invalid_%s" % key}
			proposed[key] = int(value)
	if int(proposed.minimum_fare_sen) <= 0 or int(proposed.base_fare_sen) > 1000000 or int(proposed.per_km_sen) > 100000: return {"ok":false,"error":"pricing_out_of_range"}
	if int(proposed.manual_adjustment_bps) < 5000 or int(proposed.manual_adjustment_bps) > 20000: return {"ok":false,"error":"adjustment_out_of_range"}
	pricing_policy[service_id] = proposed
	return {"ok":true,"values":proposed.duplicate(true)}

func quote(service_id: String, distance_km: float, duration_minutes: float = 0.0, parcel_weight_kg: float = 0.0, parcel_option: String = "standard", ride_class: String = "economy", merchant_discount_bps: int = 0, vehicle_type: String = "") -> Dictionary:
	if not pricing_policy.has(service_id) or not is_finite(distance_km) or not is_finite(duration_minutes) or not is_finite(parcel_weight_kg) or distance_km < 0.0 or duration_minutes < 0.0 or parcel_weight_kg < 0.0:
		return {"ok":false,"error":"invalid_price_input"}
	var policy: Dictionary = pricing_policy[service_id]
	var base := int(policy.base_fare_sen)
	var distance := int(round(distance_km * float(policy.per_km_sen)))
	var weight := 0
	var formula_value := base + distance
	if service_id in ["parcel_logistics", "merchant_delivery"] and parcel_weight_kg > 5.0:
		weight = int(round((parcel_weight_kg - 5.0) * float(IDMServiceExpansionConfig.SERVICES[service_id].weight_sen_per_kg)))
		formula_value += weight
	var duration := 0
	if service_id == "e_hailing":
		duration = int(round(duration_minutes * 15.0))
		formula_value += duration
	var multiplier := 10000
	if service_id == "parcel_logistics":
		multiplier = int(IDMServiceExpansionConfig.PARCEL_OPTIONS.get(parcel_option, IDMServiceExpansionConfig.PARCEL_OPTIONS.standard).multiplier_bps)
	elif service_id == "e_hailing":
		multiplier = int(IDMServiceExpansionConfig.RIDE_CLASSES.get(ride_class, IDMServiceExpansionConfig.RIDE_CLASSES.economy).multiplier_bps)
	# E-hailing uses the configured ride-class multiplier as its vehicle-class
	# price. Applying a second MPV vehicle multiplier here would double-charge
	# the approved 6-Seater class.
	if not vehicle_type.is_empty() and service_id != "e_hailing": multiplier = int(round(float(multiplier) * float(IDMServiceExpansionConfig.VEHICLE_PRICING_MULTIPLIER_BPS.get(vehicle_type, 10000)) / 10000.0))
	formula_value = int(floor(float(formula_value) * float(multiplier) / 10000.0))
	if service_id == "merchant_delivery": formula_value = int(floor(float(maxi(int(policy.minimum_fare_sen), formula_value)) * float(10000 - clampi(merchant_discount_bps, 0, 5000)) / 10000.0))
	var manual := int(policy.manual_adjustment_bps)
	formula_value = int(floor(float(formula_value) * float(manual) / 10000.0))
	var minimum := int(policy.minimum_fare_sen)
	var maximum := int(IDMServiceExpansionConfig.SERVICES[service_id].get("maximum_fare_sen", 100000))
	var fare := clampi(formula_value, 1 if service_id == "merchant_delivery" else minimum, maxi(minimum, maximum))
	return {"ok":true,"service_id":service_id,"currency":"RM","fare_sen":fare,"total_rm":float(fare)/100.0,"base_fare_sen":base,"distance_sen":distance,"duration_sen":duration,"weight_sen":weight,"multiplier_bps":multiplier,"assumption":"simulated market benchmark","pricing_snapshot":{"policy":policy.duplicate(true),"distance_km":distance_km,"duration_minutes":duration_minutes,"parcel_weight_kg":parcel_weight_kg,"parcel_option":parcel_option,"ride_class":ride_class,"merchant_discount_bps":merchant_discount_bps,"vehicle_type":vehicle_type,"final_fare_sen":fare}}

func parcel_category(weight_kg: float, volume_l: float) -> String:
	if not is_finite(weight_kg) or not is_finite(volume_l) or weight_kg < 0.0 or volume_l < 0.0: return ""
	for category in IDMServiceExpansionConfig.PARCEL_CATEGORIES:
		if weight_kg <= float(category.max_weight_kg) and volume_l <= float(category.volume_l): return str(category.id)
	return "heavy_cargo" if weight_kg <= 3000.0 and volume_l <= 15000.0 else ""

func vehicle_compatible(service_id: String, vehicle_type: String, order: Dictionary = {}) -> bool:
	if not IDMServiceExpansionConfig.SERVICES.has(service_id) or not IDMServiceExpansionConfig.VEHICLE_CARGO.has(vehicle_type): return false
	var allowed := false
	match service_id:
		"parcel_logistics": allowed = true
		"food_delivery": allowed = vehicle_type in ["motorcycle", "car", "passenger_mpv"]
		"e_hailing": allowed = vehicle_type in ["car", "passenger_mpv"]
		"merchant_delivery": allowed = true
		"express_logistics": allowed = vehicle_type in ["motorcycle", "car", "passenger_mpv", "van", "truck"]
	if not allowed: return false
	var vehicle: Dictionary = IDMServiceExpansionConfig.VEHICLE_CARGO[vehicle_type]
	var instance: Dictionary = order.get("vehicle_spec", {}) if order.get("vehicle_spec", {}) is Dictionary else {}
	if service_id == "e_hailing":
		if not bool(instance.get("passenger", vehicle.passenger)): return false
		var required := int(order.get("passenger_count", 1))
		var seats := int(instance.get("seats", vehicle.seats))
		return required > 0 and required <= seats and int(order.get("required_seats", required)) <= seats
	if service_id in ["parcel_logistics", "merchant_delivery", "express_logistics"]:
		var weight := float(order.get("parcel_weight_kg", order.get("cargo_weight_kg", 0.0)))
		var volume := float(order.get("parcel_volume_l", order.get("cargo_volume_l", 0.0)))
		return weight <= float(instance.get("cargo_weight_kg",vehicle.weight_kg)) and volume <= float(instance.get("cargo_volume_l",vehicle.volume_l))
	return true

func select_service_for_demand(hour_of_day: int, available_worker_counts: Dictionary, day_of_week: int = 0) -> String:
	var weighted: Array[Dictionary] = []
	var total := 0.0
	for service_id in active_service_ids():
		var capacity := maxi(0, int(available_worker_counts.get(service_id, 0)))
		var definition: Dictionary = IDMServiceExpansionConfig.SERVICES[service_id]
		var hour_factor := _hour_factor(service_id, hour_of_day)
		var market := market_reference_price(service_id, 6.0, 20.0)
		var live := quote(service_id, 6.0, 20.0)
		var price_ratio := float(live.get("fare_sen", 1)) / float(maxi(1, int(market.get("fare_sen", 1))))
		var price_factor := clampf(pow(maxf(price_ratio, 0.01), price_elasticity), 0.25, 1.8)
		var state: Dictionary = services[service_id]
		var reputation_factor := clampf(0.6 + float(state.get("reputation_score",0.0)) / 250.0, 0.5, 1.25)
		var weekend_factor := 1.0
		if posmod(day_of_week, 7) >= 5:
			weekend_factor = 1.12 if service_id in ["food_delivery", "e_hailing"] else 0.88 if service_id in ["parcel_logistics", "merchant_delivery"] else 0.95
		var weight := float(definition.base_demand) * hour_factor * price_factor * reputation_factor * weekend_factor * weather_demand_factor
		state["potential_bookings"] = int(state.get("potential_bookings",0)) + 1
		if capacity <= 0 or (service_id == "food_delivery" and restaurants.is_empty()):
			state["unfulfilled_bookings"] = int(state.get("unfulfilled_bookings",0)) + 1
			continue
		weight *= minf(1.0, float(capacity) / 2.0)
		if weight <= 0.0: continue
		weighted.append({"service_id":service_id,"weight":weight})
		total += weight
	if weighted.is_empty(): return ""
	var roll := rng.randf() * total
	for item in weighted:
		roll -= float(item.weight)
		if roll <= 0.0: return str(item.service_id)
	return str(weighted[-1].service_id)

func market_reference_price(service_id: String, distance_km: float, duration_minutes: float = 0.0) -> Dictionary:
	var active: Dictionary = pricing_policy.get(service_id, {})
	if active.is_empty(): return {"ok":false}
	var saved: Dictionary = active.duplicate(true)
	pricing_policy[service_id] = IDMServiceExpansionConfig.INITIAL_PRICING_POLICY[service_id].duplicate(true)
	var result := quote(service_id, distance_km, duration_minutes)
	pricing_policy[service_id] = saved
	result["reference"] = "simulated benchmark"
	return result

func _hour_factor(service_id: String, hour: int) -> float:
	var h := posmod(hour, 24)
	match service_id:
		"food_delivery": return 1.6 if h in [11,12,13,18,19,20] else 0.85
		"e_hailing": return 1.4 if h in [7,8,9,17,18,19,22,23] else 0.8
		"parcel_logistics", "merchant_delivery": return 1.3 if h in [9,10,11,14,15,16] else 0.65
		"express_logistics": return 1.15 if h in [9,10,11,14,15,16,17] else 0.55
	return 0.5

func add_merchant(name: String, segment: String = "SME", location: String = "") -> Dictionary:
	var cleaned := name.strip_edges()
	if cleaned.length() < 2 or cleaned.length() > 60: return {"ok":false,"error":"invalid_merchant_name"}
	for merchant in merchants:
		if str(merchant.get("name", "")).to_lower() == cleaned.to_lower() and str(merchant.get("status", "active")) != "deleted": return {"ok":false,"error":"duplicate_merchant"}
	var item := {"id":"merchant_%d" % next_merchant_id,"name":cleaned,"segment":segment,"location":location,"status":"active","created_seconds":simulation_seconds,"contract_ids":[]}
	next_merchant_id += 1
	merchants.append(item)
	return {"ok":true,"merchant":item.duplicate(true)}

func add_restaurant(name: String, location: String = "") -> Dictionary:
	var cleaned := name.strip_edges()
	if cleaned.length() < 2 or cleaned.length() > 60: return {"ok":false,"error":"invalid_restaurant_name"}
	for item in restaurants:
		if str(item.get("name", "")).to_lower() == cleaned.to_lower(): return {"ok":false,"error":"duplicate_restaurant"}
	var restaurant := {"id":"restaurant_%d" % (restaurants.size()+1),"name":cleaned,"location":location,"status":"active","onboarded_seconds":simulation_seconds,"bookings":0,"completed":0}
	restaurants.append(restaurant)
	return {"ok":true,"restaurant":restaurant.duplicate(true)}

func choose_restaurant() -> Dictionary:
	var active: Array[Dictionary] = []
	for restaurant in restaurants:
		if str(restaurant.get("status", "active")) == "active": active.append(restaurant)
	return active[rng.randi_range(0, active.size()-1)].duplicate(true) if not active.is_empty() else {}

func create_contract(merchant_id: String, service_id: String, price_sen: int, discount_bps: int, settlement_days: int, start_seconds: float, end_seconds: float, recurrence_seconds: float = 86400.0) -> Dictionary:
	var merchant := merchant_by_id(merchant_id)
	if merchant.is_empty() or service_id not in ["merchant_delivery", "parcel_logistics", "food_delivery", "express_logistics"]: return {"ok":false,"error":"invalid_contract_scope"}
	if price_sen <= 0 or discount_bps < 0 or discount_bps > 5000 or settlement_days < 0 or settlement_days > 365 or end_seconds <= start_seconds: return {"ok":false,"error":"invalid_contract_terms"}
	var recurrence := maxf(3600.0, recurrence_seconds)
	var contract := {"id":"merchant_contract_%d" % next_contract_id,"merchant_id":merchant_id,"service_id":service_id,"agreed_price_sen":price_sen,"discount_bps":discount_bps,"settlement_days":settlement_days,"start_seconds":start_seconds,"end_seconds":end_seconds,"recurrence_seconds":recurrence,"next_booking_seconds":start_seconds + recurrence,"pending_bookings":0,"status":"active","bookings":0,"billed_sen":0,"settled_sen":0}
	next_contract_id += 1
	contracts.append(contract)
	merchant.contract_ids.append(str(contract.id))
	return {"ok":true,"contract":contract.duplicate(true)}

func active_contracts(service_id: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for contract in contracts:
		if str(contract.get("status", "inactive")) != "active": continue
		if simulation_seconds >= float(contract.get("end_seconds", 0.0)):
			contract["status"] = "expired"
			continue
		if simulation_seconds < float(contract.get("start_seconds", 0.0)): continue
		if not service_id.is_empty() and str(contract.service_id) != service_id: continue
		if is_active(str(contract.service_id)): result.append(contract)
	return result

func choose_merchant_contract(service_id: String) -> Dictionary:
	var options := active_contracts(service_id)
	if options.is_empty(): return {}
	options.sort_custom(func(a: Dictionary,b: Dictionary): return int(a.id.to_utf8_buffer().size()) < int(b.id.to_utf8_buffer().size()))
	return options[0]

func effective_contract_discount_bps(contract: Dictionary) -> int:
	var base := clampi(int(contract.get("discount_bps",0)),0,5000)
	var shipment_count := maxi(0,int(contract.get("bookings",0)))
	var volume_discount := mini(2000, int(floor(float(shipment_count) / 20.0)) * 250)
	return mini(5000,base+volume_discount)

func record_contract_booking(contract_id: String) -> void:
	var contract := contract_by_id(contract_id)
	if not contract.is_empty(): contract["bookings"] = int(contract.get("bookings",0)) + 1

func advance(seconds: float) -> Array[Dictionary]:
	if not is_finite(seconds) or seconds <= 0.0: return []
	var previous := simulation_seconds
	simulation_seconds += seconds
	var current_day := floori(simulation_seconds / 86400.0)
	if current_day > weather_day_index:
		for _day in range(weather_day_index + 1, mini(current_day + 1, weather_day_index + 367)):
			weather_demand_factor = rng.randf_range(0.92, 1.08)
		weather_day_index = current_day
	var due: Array[Dictionary] = []
	for contract in contracts:
		if str(contract.get("status", "inactive")) != "active": continue
		if simulation_seconds >= float(contract.get("end_seconds", 0.0)): contract["status"] = "expired"; continue
		if not is_active(str(contract.get("service_id", ""))): continue
		var next_at := float(contract.get("next_booking_seconds", contract.get("start_seconds", 0.0)))
		var pending := maxi(0, int(contract.get("pending_bookings", 0)))
		while next_at <= simulation_seconds and next_at < float(contract.get("end_seconds", 0.0)) and next_at <= maxf(previous, float(contract.get("start_seconds", 0.0))) + seconds and due.size() < 5:
			if next_at >= previous:
				pending = mini(5, pending + 1)
			next_at += float(contract.get("recurrence_seconds", 86400.0))
		contract["next_booking_seconds"] = next_at
		contract["pending_bookings"] = pending
		if pending > 0 and due.size() < 5: due.append(contract.duplicate(true))
	return due

func consume_merchant_booking(contract_id: String) -> void:
	var contract := contract_by_id(contract_id)
	if not contract.is_empty(): contract["pending_bookings"] = maxi(0, int(contract.get("pending_bookings", 0)) - 1)

func add_receivable(order: Dictionary, revenue_sen: int, due_seconds: float) -> Dictionary:
	var order_id := int(order.get("id", -1))
	for item in receivables:
		if int(item.get("booking_id", -2)) == order_id: return {"ok":false,"error":"duplicate_receivable"}
	var entry := {"id":"merchant_receivable_%d" % next_receivable_id,"booking_id":order_id,"contract_id":str(order.get("contract_id", "")),"merchant_id":str(order.get("merchant_id", "")),"service_id":str(order.get("service_type", "merchant_delivery")),"amount_sen":maxi(0,revenue_sen),"due_seconds":maxf(simulation_seconds,due_seconds),"status":"outstanding","settlement_transaction_id":"merchant_settlement_%d" % order_id}
	next_receivable_id += 1
	receivables.append(entry)
	var contract := contract_by_id(str(entry.contract_id))
	if not contract.is_empty(): contract["billed_sen"] = int(contract.get("billed_sen", 0)) + revenue_sen
	return {"ok":true,"receivable":entry.duplicate(true)}

func receivable_due_seconds(order: Dictionary) -> float:
	var contract := contract_by_id(str(order.get("contract_id", "")))
	return simulation_seconds + float(contract.get("settlement_days", IDMServiceExpansionConfig.MERCHANT_DEFAULT_SETTLEMENT_DAYS)) * 86400.0

func record_receivable_settled(booking_id: int) -> bool:
	for item in receivables:
		if int(item.get("booking_id", -1)) != booking_id or str(item.get("status", "")) != "outstanding": continue
		item["status"] = "settled"
		item["settled_seconds"] = simulation_seconds
		var contract := contract_by_id(str(item.get("contract_id", "")))
		if not contract.is_empty(): contract["settled_sen"] = int(contract.get("settled_sen", 0)) + int(item.amount_sen)
		return true
	return false

func record_booking_created(order: Dictionary) -> void:
	var id := int(order.get("id",-1))
	if id < 0 or _booking_history_entry(id) != -1: return
	booking_history.append({"booking_id":id,"service_id":str(order.get("service_type","parcel_logistics")),"created_seconds":float(order.get("created_seconds",simulation_seconds)),"status":"waiting","offer_attempts":0,"offer_accepts":0})
	if booking_history.size() > HISTORY_LIMIT * 4: booking_history.pop_front()

func record_dispatch_offer(booking_id: int, accepted: bool) -> void:
	var index := _booking_history_entry(booking_id)
	if index < 0: return
	booking_history[index]["offer_attempts"] = int(booking_history[index].get("offer_attempts",0)) + 1
	if accepted: booking_history[index]["offer_accepts"] = int(booking_history[index].get("offer_accepts",0)) + 1
	booking_history[index]["status"] = "dispatched" if accepted else str(booking_history[index].get("status","waiting"))

func record_cancellation(service_id: String, booking_id: int = -1) -> void:
	if services.has(service_id): services[service_id]["bookings_cancelled"] = int(services[service_id].get("bookings_cancelled",0)) + 1
	var index := _booking_history_entry(booking_id)
	if index >= 0: booking_history[index]["status"] = "cancelled"

func record_failure(service_id: String, booking_id: int) -> void:
	if services.has(service_id): services[service_id]["bookings_failed"] = int(services[service_id].get("bookings_failed",0)) + 1
	var index := _booking_history_entry(booking_id)
	if index >= 0:
		booking_history[index]["failure_attempts"] = int(booking_history[index].get("failure_attempts",0)) + 1
		booking_history[index]["status"] = "failed_attempt"

func _booking_history_entry(booking_id: int) -> int:
	for index in range(booking_history.size() - 1, -1, -1):
		if int(booking_history[index].get("booking_id", -2)) == booking_id: return index
	return -1

func merchant_by_id(id: String) -> Dictionary:
	for merchant in merchants:
		if str(merchant.get("id", "")) == id: return merchant
	return {}

func contract_by_id(id: String) -> Dictionary:
	for contract in contracts:
		if str(contract.get("id", "")) == id: return contract
	return {}

func record_completion(order: Dictionary, settlement: Dictionary, current_elapsed: float) -> void:
	var id := int(order.get("id", -1))
	for entry in completed_history:
		if int(entry.get("booking_id", -2)) == id: return
	var service_id := str(order.get("service_type", "parcel_logistics"))
	var route_seconds := maxf(0.0, float(order.get("route_eta_seconds", 0.0)))
	var record := {"booking_id":id,"service_id":service_id,"completed_seconds":maxf(0.0,current_elapsed),"gross_booking_sen":int(settlement.get("gross_booking_sen",0)),"partner_payout_sen":int(settlement.get("partner_earnings_sen",0)),"recognized_revenue_sen":int(settlement.get("revenue_sen",0)),"attributable_expense_sen":int(settlement.get("expense_sen",0)),"workforce_type":str(settlement.get("workforce_type","")),"vehicle_category":str(order.get("vehicle_category", "")),"distance_km":maxf(0.0,float(order.get("route_distance_km",0.0))),"route_eta_seconds":route_seconds,"pickup_duration_seconds":maxf(0.0,float(order.get("pickup_duration_seconds",0.0))),"total_duration_seconds":maxf(0.0,current_elapsed-float(order.get("created_seconds",current_elapsed))),"on_time":bool(order.get("delivered_on_time",true)),"customer_rating":clampf(float(order.get("customer_rating",4.5)),1.0,5.0),"price_snapshot_sen":int(order.get("fare_sen",round(float(order.get("payout",0.0))*100.0))),"pricing_snapshot":order.get("price_quote",{}).get("pricing_snapshot",{}).duplicate(true),"partner_id":str(order.get("partner_id",order.get("rider",-1))),"contract_id":str(order.get("contract_id","")),"offer_attempts":int(order.get("offer_attempts",0)),"offer_accepts":int(order.get("offer_accepts",0)),"failure_attempts":int(order.get("delivery_attempts",0))}
	completed_history.append(record)
	if completed_history.size() > HISTORY_LIMIT: completed_history.pop_front()
	if services.has(service_id):
		var state: Dictionary = services[service_id]
		state["bookings_completed"] = int(state.get("bookings_completed",0))+1
		if bool(order.get("delivered_on_time",true)): state["completed_ontime"] = int(state.get("completed_ontime",0))+1
		state["rating_sum"] = float(state.get("rating_sum",0.0))+float(record.customer_rating)
		state["rating_count"] = int(state.get("rating_count",0))+1
		var n := float(state.rating_count)
		var quality := clampf((float(state.rating_sum)/maxf(1.0,n)-3.0)/2.0,0.0,1.0)
		state["reputation_score"] = quality * minf(1.0,n/50.0) * 100.0
	var history_index := _booking_history_entry(id)
	if history_index >= 0:
		booking_history[history_index]["status"] = "completed"
		booking_history[history_index]["completed_seconds"] = maxf(0.0,current_elapsed)

func service_analytics(service_id: String, period_seconds: float = 0.0, end_seconds: float = -1.0) -> Dictionary:
	var period_end := simulation_seconds if end_seconds < 0.0 else minf(simulation_seconds,end_seconds)
	var cutoff := 0.0 if period_seconds <= 0.0 else maxf(0.0,period_end-period_seconds)
	var count := 0
	var gross := 0
	var partner := 0
	var revenue := 0
	var expense := 0
	var distance := 0.0
	var duration := 0.0
	var pickup_duration := 0.0
	var offer_attempts := 0
	var offer_accepts := 0
	var ratings := 0.0
	var ontime := 0
	var active_seconds := 0.0
	var workers: Dictionary = {}
	var vehicle_types: Dictionary = {}
	for record in completed_history:
		if str(record.get("service_id","")) != service_id or float(record.get("completed_seconds",0.0)) < cutoff or float(record.get("completed_seconds",0.0)) > period_end: continue
		count += 1
		gross += int(record.get("gross_booking_sen",0))
		partner += int(record.get("partner_payout_sen",0))
		revenue += int(record.get("recognized_revenue_sen",0))
		expense += int(record.get("attributable_expense_sen",0))
		distance += float(record.get("distance_km",0.0))
		duration += float(record.get("total_duration_seconds",0.0))
		pickup_duration += float(record.get("pickup_duration_seconds",0.0))
		ratings += float(record.get("customer_rating",0.0))
		if bool(record.get("on_time",false)): ontime += 1
		var kind := str(record.get("workforce_type","unknown")); workers[kind] = int(workers.get(kind,0))+1
		var vehicle := str(record.get("vehicle_category","unknown")); vehicle_types[vehicle] = int(vehicle_types.get(vehicle,0))+1
	var contribution := revenue-expense
	var created := 0; var cancelled := 0; var failed := 0
	for booking in booking_history:
		if str(booking.get("service_id","")) != service_id or float(booking.get("created_seconds",0.0)) < cutoff or float(booking.get("created_seconds",0.0)) > period_end: continue
		created += 1
		var booking_status := str(booking.get("status",""))
		if booking_status == "cancelled": cancelled += 1
		failed += int(booking.get("failure_attempts", 1 if booking_status == "failed" else 0))
		offer_attempts += int(booking.get("offer_attempts",0)); offer_accepts += int(booking.get("offer_accepts",0))
	return {"service_id":service_id,"period_seconds":period_seconds,"period_end_seconds":period_end,"completed_bookings":count,"gross_booking_sen":gross,"partner_payout_sen":partner,"recognized_revenue_sen":revenue,"attributable_expense_sen":expense,"operating_contribution_sen":contribution,"contribution_margin":float(contribution)/float(revenue) if revenue>0 else null,"average_rating":ratings/float(count) if count>0 else null,"on_time_rate":float(ontime)/float(count) if count>0 else null,"average_duration_seconds":duration/float(count) if count>0 else null,"average_pickup_duration_seconds":pickup_duration/float(count) if count>0 else null,"total_distance_km":distance,"revenue_per_km_sen":float(revenue)/distance if distance>0.0 else null,"contribution_per_booking_sen":float(contribution)/float(count) if count>0 else null,"acceptance_rate":float(offer_accepts)/float(offer_attempts) if offer_attempts>0 else null,"completion_rate":float(count)/float(maxi(1,created)) if created>0 else null,"cancellations":cancelled,"failures":failed,"workforce_breakdown":workers,"vehicle_breakdown":vehicle_types,"metric_available":count>0}

func merchant_reports() -> Dictionary:
	var outstanding := 0
	var overdue := 0
	for item in receivables:
		if str(item.get("status","")) != "outstanding": continue
		outstanding += int(item.get("amount_sen",0))
		if float(item.get("due_seconds",0.0)) < simulation_seconds: overdue += int(item.get("amount_sen",0))
	return {"merchant_count":merchants.size(),"active_contracts":active_contracts().size(),"outstanding_receivables_sen":outstanding,"overdue_receivables_sen":overdue}
