extends RefCounted
class_name IDMFleetWorkforceService

## Phase 2 workforce, company fleet and operating-accounting authority.
## Monetary values are integer sen. Main-game cash is synchronized through the
## cash delta returned by every posting operation.
const SCHEMA_VERSION := 2
const COMPANY_ID := "idm_operating_company"
const MAX_HISTORY := 2000
const MAX_WORKER_PAGE := 20

var workers: Array[Dictionary] = []
var vehicles: Array[Dictionary] = []
var candidates: Array[Dictionary] = []
var campaigns: Array[Dictionary] = []
var bills: Array[Dictionary] = []
var training_history: Array[Dictionary] = []
var attendance_history: Array[Dictionary] = []
var compensation_history: Array[Dictionary] = []
var performance_history: Array[Dictionary] = []
var events: Array[Dictionary] = []
var rider_worker_index: Dictionary = {}
var worker_id_index: Dictionary = {}
var vehicle_id_index: Dictionary = {}
var ledger := IDMLedgerService.new()
var policies: Dictionary = IDMFleetEconomyConfig.INITIAL_POLICY.duplicate(true)
var cash_sen := 0
var simulation_seconds := 0.0
var next_worker_id := 1
var next_vehicle_id := 1
var next_candidate_id := 1
var next_campaign_id := 1
var next_clock_event_seconds := 3600.0
var next_month_seconds := 2592000.0
var next_year_seconds := 31536000.0
var recruitment_budget_spent_sen := 0
var tax_period_ledger_index := 0
var next_performance_snapshot_seconds := 86400.0
var rng := RandomNumberGenerator.new()

func begin_new_session(active_riders: Array, opening_cash_rm: float, seed_value: int = 0) -> void:
	workers.clear()
	rider_worker_index.clear()
	vehicles.clear()
	worker_id_index.clear()
	vehicle_id_index.clear()
	candidates.clear()
	campaigns.clear()
	bills.clear()
	training_history.clear()
	attendance_history.clear()
	compensation_history.clear()
	performance_history.clear()
	events.clear()
	ledger = IDMLedgerService.new()
	policies = IDMFleetEconomyConfig.INITIAL_POLICY.duplicate(true)
	cash_sen = maxi(0, int(round(opening_cash_rm * 100.0)))
	simulation_seconds = 0.0
	next_worker_id = 1
	next_vehicle_id = 1
	next_candidate_id = 1
	next_campaign_id = 1
	next_clock_event_seconds = 3600.0
	next_month_seconds = float(policies.employee_payroll_interval_seconds)
	next_year_seconds = 31536000.0
	recruitment_budget_spent_sen = 0
	tax_period_ledger_index = 0
	next_performance_snapshot_seconds = 86400.0
	rng.seed = seed_value if seed_value != 0 else 184819
	if cash_sen > 0:
		ledger.post_transaction("opening:phase2", COMPANY_ID, "opening_balance", [
			{"account":"cash", "side":"debit", "amount_sen":cash_sen},
			{"account":"opening_equity", "side":"credit", "amount_sen":cash_sen},
		], simulation_seconds)
	for rider in active_riders:
		_import_existing_rider(rider)

func restore_or_migrate(payload: Dictionary, active_riders: Array, current_cash_rm: float, seed_value: int = 0) -> bool:
	var payload_version := int(payload.get("schema_version", 0))
	if payload_version < 1 or payload_version > SCHEMA_VERSION:
		begin_new_session(active_riders, current_cash_rm, seed_value)
		return false
	workers.assign(payload.get("workers", []))
	rider_worker_index.clear()
	worker_id_index.clear()
	for saved_worker in workers:
		worker_id_index[str(saved_worker.get("id",""))] = saved_worker
		var saved_rider_id := int(saved_worker.get("rider_id", -1))
		if saved_rider_id >= 0: rider_worker_index[saved_rider_id] = str(saved_worker.get("id", ""))
	vehicles.assign(payload.get("vehicles", []))
	vehicle_id_index.clear()
	for saved_vehicle in vehicles: vehicle_id_index[str(saved_vehicle.get("id",""))] = saved_vehicle
	candidates.assign(payload.get("candidates", []))
	campaigns.assign(payload.get("campaigns", []))
	bills.assign(payload.get("bills", []))
	training_history.assign(payload.get("training_history", []))
	attendance_history.assign(payload.get("attendance_history", []))
	compensation_history.assign(payload.get("compensation_history", []))
	performance_history.assign(payload.get("performance_history", []))
	events.assign(payload.get("events", []))
	policies = IDMFleetEconomyConfig.INITIAL_POLICY.duplicate(true)
	var restored_policies: Variant = payload.get("policies", {})
	if restored_policies is Dictionary:
		for key in restored_policies:
			policies[key] = restored_policies[key]
	ledger = IDMLedgerService.new()
	var restored_entries: Variant = payload.get("ledger_entries", [])
	if restored_entries is Array:
		for entry in restored_entries:
			if entry is Dictionary:
				var restored_entry: Dictionary = entry.duplicate(true)
				# Schema 1 did not timestamp journal lines. Keep them as legacy
				# history at game start rather than inventing transaction dates.
				restored_entry["simulation_seconds"] = maxf(0.0, float(restored_entry.get("simulation_seconds", 0.0)))
				ledger.entries.append(restored_entry)
				ledger.transaction_ids[str(entry.get("transaction_id", ""))] = true
	# Schema 1 charged the full recruitment cap as expense at launch. Reclassify
	# the unspent portion of active campaigns as prepaid advertising without
	# changing cash or destroying historical campaign records.
	var migrated_prepaid_sen := 0
	if payload_version < 2:
		for campaign in campaigns:
			var unspent := maxi(0, int(campaign.get("remaining_sen", 0)))
			var migration_id := "migration_recruitment_prepaid_%s" % str(campaign.get("id", ""))
			if str(campaign.get("status", "")) == "active" and unspent > 0 and not ledger.transaction_is_posted(migration_id):
				if ledger.post_transaction(migration_id, COMPANY_ID, "recruitment_migration", [{"account":"prepaid_recruitment_asset", "side":"debit", "amount_sen":unspent}, {"account":"recruitment_advertising_expense", "side":"credit", "amount_sen":unspent}], maxf(0.0, float(payload.get("simulation_seconds", 0.0)))):
					migrated_prepaid_sen += unspent
	if ledger.entries.is_empty():
		cash_sen = maxi(0, int(round(current_cash_rm * 100.0)))
		if cash_sen > 0:
			ledger.post_transaction("opening:migrated", COMPANY_ID, "legacy_save", [
				{"account":"cash", "side":"debit", "amount_sen":cash_sen},
				{"account":"opening_equity", "side":"credit", "amount_sen":cash_sen},
			], simulation_seconds)
	cash_sen = maxi(0, int(round(current_cash_rm * 100.0)))
	next_worker_id = maxi(next_worker_id, int(payload.get("next_worker_id", 1)))
	next_vehicle_id = maxi(next_vehicle_id, int(payload.get("next_vehicle_id", 1)))
	next_candidate_id = maxi(next_candidate_id, int(payload.get("next_candidate_id", 1)))
	next_campaign_id = maxi(next_campaign_id, int(payload.get("next_campaign_id", 1)))
	simulation_seconds = maxf(0.0, float(payload.get("simulation_seconds", 0.0)))
	next_performance_snapshot_seconds = maxf(simulation_seconds + 1.0, float(payload.get("next_performance_snapshot_seconds", floor(simulation_seconds / 86400.0) * 86400.0 + 86400.0)))
	next_clock_event_seconds = maxf(simulation_seconds + 1.0, float(payload.get("next_clock_event_seconds", simulation_seconds + 3600.0)))
	next_month_seconds = maxf(simulation_seconds + 1.0, float(payload.get("next_month_seconds", simulation_seconds + float(policies.employee_payroll_interval_seconds))))
	next_year_seconds = maxf(simulation_seconds + 1.0, float(payload.get("next_year_seconds", simulation_seconds + 31536000.0)))
	recruitment_budget_spent_sen = maxi(0, int(payload.get("recruitment_budget_spent_sen", 0)) - migrated_prepaid_sen)
	tax_period_ledger_index = clampi(int(payload.get("tax_period_ledger_index",0)),0,ledger.entries.size())
	rng.seed = int(payload.get("rng_seed", seed_value if seed_value != 0 else 184819))
	if payload.has("rng_state"): rng.state = int(payload.get("rng_state", rng.state))
	for worker in workers:
		if not worker.has("breakdown_hazard_threshold"): worker["breakdown_hazard_threshold"] = rng.randf()
		if not worker.has("breakdown_hazard"): worker["breakdown_hazard"] = 0.0
	for vehicle in vehicles:
		if not vehicle.has("breakdown_hazard_threshold"): vehicle["breakdown_hazard_threshold"] = rng.randf()
		if not vehicle.has("breakdown_hazard"): vehicle["breakdown_hazard"] = 0.0
	# Idempotent additive migration: old saves get a worker record per current
	# rider, but do not gain fictional company-owned assets or debt.
	for rider in active_riders:
		if _worker_for_rider(int(rider.get("id", -1))).is_empty():
			_import_existing_rider(rider)
	return true

func to_save() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"workers": workers.duplicate(true), "vehicles": vehicles.duplicate(true),
		"candidates": candidates.duplicate(true), "campaigns": campaigns.duplicate(true),
		"bills": bills.duplicate(true), "training_history": training_history.duplicate(true),
		"attendance_history": attendance_history.duplicate(true), "events": events.duplicate(true),
		"compensation_history":compensation_history.duplicate(true), "performance_history":performance_history.duplicate(true),
		"policies": policies.duplicate(true), "ledger_entries": ledger.entries.duplicate(true),
		"cash_sen": cash_sen, "simulation_seconds": simulation_seconds,
		"next_worker_id": next_worker_id, "next_vehicle_id": next_vehicle_id,
		"next_candidate_id": next_candidate_id, "next_campaign_id": next_campaign_id,
		"next_clock_event_seconds": next_clock_event_seconds,
		"next_month_seconds": next_month_seconds, "next_year_seconds": next_year_seconds,
		"recruitment_budget_spent_sen": recruitment_budget_spent_sen, "rng_seed": rng.seed,
		"tax_period_ledger_index":tax_period_ledger_index,
		"next_performance_snapshot_seconds":next_performance_snapshot_seconds, "rng_state":rng.state,
	}

func _import_existing_rider(rider: Dictionary) -> void:
	var rider_id := int(rider.get("id", -1))
	if rider_id < 0 or not _worker_for_rider(rider_id).is_empty():
		return
	var legacy_type := str(rider.get("vehicle_type", "motorcycle"))
	if not IDMFleetEconomyConfig.VEHICLES.has(legacy_type):
		legacy_type = "motorcycle"
	var worker_id := "worker_%06d" % next_worker_id
	next_worker_id += 1
	workers.append({
		"id": worker_id, "rider_id": rider_id, "workforce_type": "independent_partner",
		"name": "Partner %02d" % rider_id, "service_eligibility": rider.get("service_eligibility", []),
		"vehicle_type": legacy_type, "vehicle_owner": "partner", "vehicle_id": "",
		"vehicle_capacity": float(rider.get("capacity", 1.0)), "vehicle_condition": 100.0,
		"vehicle_mileage_km": 0.0, "breakdown_hazard":0.0, "breakdown_hazard_threshold":-log(maxf(0.0001,1.0-rng.randf())), "status": "delivering" if str(rider.get("status", "ready")) == "busy" else "available",
		"online": true, "experience": 1, "completed_jobs": 0, "on_time_jobs": 0,
		"accepted_offers": 0, "offered_jobs": 0, "rating_sum": 0.0, "rating_count": 0,
		"reliability": 75.0, "satisfaction": 75.0, "utilization_seconds": 0.0,
		"gross_earnings_sen": 0, "incentive_earnings_sen": 0, "pending_partner_sen": 0,
		"estimated_fuel_spend_sen": 0, "distance_km": 0.0, "company_contribution_sen": 0,
		"skills": {"efficiency":0, "service":0, "safety":0, "logistics":0},
		"training_end_seconds": 0.0, "next_payout_seconds": simulation_seconds + float(policies.partner_payout_interval_seconds),
		"hire_seconds": simulation_seconds, "shift": {"start_hour":6, "end_hour":14},
		"break_end_seconds": 0.0, "attendance": {"scheduled":0, "worked":0, "missed":0},
		"employment_status": "active",
	})
	worker_id_index[worker_id] = workers.back()
	rider_worker_index[rider_id] = worker_id

func _worker_for_rider(rider_id: int) -> Dictionary:
	var indexed_id := str(rider_worker_index.get(rider_id,""))
	if not indexed_id.is_empty():
		var indexed_worker: Dictionary = worker_id_index.get(indexed_id,{})
		if not indexed_worker.is_empty() and int(indexed_worker.get("rider_id",-1)) == rider_id: return indexed_worker
		rider_worker_index.erase(rider_id)
	for worker in workers:
		if int(worker.get("rider_id", -1)) == rider_id:
			rider_worker_index[rider_id] = str(worker.get("id",""))
			return worker
	return {}

func link_worker_to_rider(worker_id: String, rider_id: int) -> bool:
	var worker := worker_by_id(worker_id)
	if worker.is_empty() or rider_id < 0: return false
	var existing := _worker_for_rider(rider_id)
	if not existing.is_empty() and str(existing.get("id","")) != worker_id: return false
	var previous_id := int(worker.get("rider_id",-1))
	if previous_id >= 0: rider_worker_index.erase(previous_id)
	worker["rider_id"] = rider_id
	rider_worker_index[rider_id] = worker_id
	return true

func worker_by_id(worker_id: String) -> Dictionary:
	return worker_id_index.get(worker_id,{})

func vehicle_by_id(vehicle_id: String) -> Dictionary:
	return vehicle_id_index.get(vehicle_id,{})

func generate_candidate(workforce_type: String, service_ids: Array[String], vehicle_type: String = "motorcycle") -> Dictionary:
	if workforce_type not in ["independent_partner", "employee"] or service_ids.is_empty():
		return {"ok": false, "error": "invalid_candidate_type"}
	if not IDMFleetEconomyConfig.VEHICLES.has(vehicle_type):
		return {"ok": false, "error": "invalid_vehicle_type"}
	var candidate_id := "candidate_%06d" % next_candidate_id
	next_candidate_id += 1
	var first_names: Array[String] = ["Aina", "Farid", "Maya", "Ravi", "Daniel", "Nur", "Arun", "Siti"]
	var last_names: Array[String] = ["Rahman", "Tan", "Kumar", "Lim", "Ismail", "Lee", "Ong", "Hassan"]
	var first: String = first_names[rng.randi_range(0, 7)]
	var last: String = last_names[rng.randi_range(0, 7)]
	var hire_cost := 8000 if workforce_type == "independent_partner" else 45000
	var candidate := {
		"id": candidate_id, "name": "%s %s" % [first, last], "workforce_type": workforce_type,
		"service_eligibility": service_ids.duplicate(), "vehicle_type": vehicle_type,
		"vehicle_owner": "partner" if workforce_type == "independent_partner" else "company_required",
		"experience": rng.randi_range(1, 15), "reliability": rng.randf_range(65.0, 94.0),
		"rating": snappedf(rng.randf_range(3.7, 5.0), 0.1),
		"compensation_expectation_sen": int(policies.employee_base_salary_sen) if workforce_type == "employee" else rng.randi_range(7000, 8500),
		"recruitment_cost_sen": hire_cost, "availability": "available" if workforce_type == "independent_partner" else "vehicle_required",
		"created_seconds": simulation_seconds, "status": "candidate",
	}
	candidates.append(candidate)
	if candidates.size() > MAX_HISTORY:
		var terminal_index := candidates.find_custom(func(item: Dictionary) -> bool: return str(item.get("status", "")) != "candidate")
		if terminal_index >= 0: candidates.remove_at(terminal_index)
	_emit("candidate_created", candidate_id, {"workforce_type": workforce_type})
	return {"ok": true, "candidate": candidate.duplicate(true)}

func launch_recruitment_campaign(workforce_type: String, service_ids: Array[String], advertising_budget_sen: int = 25000, vehicle_type: String = "motorcycle") -> Dictionary:
	if workforce_type not in ["independent_partner", "employee"] or service_ids.is_empty() or not IDMFleetEconomyConfig.VEHICLES.has(vehicle_type):
		return {"ok": false, "error": "invalid_campaign"}
	var budget := maxi(0, advertising_budget_sen)
	if budget <= 0:
		return {"ok": false, "error": "budget_required"}
	var transaction_id := "recruitment_campaign_%06d" % next_campaign_id
	# Reserve the approved cap as a prepaid asset. Actual advertising is expensed
	# in fixed increments as candidates are generated; unused budget is refundable.
	var posted := _post_cash_transaction(transaction_id, "recruitment", [{"account":"prepaid_recruitment_asset", "side":"debit", "amount_sen":budget}, {"account":"cash", "side":"credit", "amount_sen":budget}], -budget)
	if not posted.get("ok", false):
		return posted
	var campaign_id := "campaign_%06d" % next_campaign_id
	next_campaign_id += 1
	campaigns.append({"id":campaign_id, "workforce_type":workforce_type, "service_eligibility":service_ids.duplicate(), "vehicle_type":vehicle_type, "budget_sen":budget, "remaining_sen":budget, "status":"active", "created_seconds":simulation_seconds, "next_candidate_seconds":simulation_seconds + 21600.0, "candidate_count":0})
	return {"ok": true, "campaign_id":campaign_id, "cash_delta_sen":-budget}

func accept_candidate(candidate_id: String, cash_limit_sen: int) -> Dictionary:
	var candidate: Dictionary = candidates.filter(func(item: Dictionary) -> bool: return str(item.get("id", "")) == candidate_id).front() if candidates.any(func(item: Dictionary) -> bool: return str(item.get("id", "")) == candidate_id) else {}
	if candidate.is_empty() or str(candidate.get("status", "")) != "candidate":
		return {"ok": false, "error": "candidate_unavailable"}
	var hire_cost := int(candidate.get("recruitment_cost_sen", 0))
	if hire_cost < 0 or cash_sen < hire_cost or cash_sen > cash_limit_sen:
		return {"ok": false, "error": "insufficient_funds"}
	var worker_id := "worker_%06d" % next_worker_id
	next_worker_id += 1
	var workforce_type := str(candidate["workforce_type"])
	var worker := {
		"id":worker_id, "rider_id":-1, "name":str(candidate["name"]), "workforce_type":workforce_type,
		"service_eligibility":candidate["service_eligibility"].duplicate(), "vehicle_type":str(candidate["vehicle_type"]),
		"vehicle_owner":"partner" if workforce_type == "independent_partner" else "company_required", "vehicle_id":"",
		"vehicle_capacity":float(IDMFleetEconomyConfig.VEHICLES[candidate["vehicle_type"]]["capacity"]),
		"vehicle_condition":100.0, "vehicle_mileage_km":0.0, "breakdown_hazard":0.0, "breakdown_hazard_threshold":-log(maxf(0.0001,1.0-rng.randf())),
		"status":"available" if workforce_type == "independent_partner" else "offline",
		"online":workforce_type == "independent_partner", "experience":int(candidate["experience"]),
		"completed_jobs":0, "on_time_jobs":0, "accepted_offers":0, "offered_jobs":0,
		"rating_sum":float(candidate["rating"]), "rating_count":1,
		"reliability":float(candidate["reliability"]), "satisfaction":75.0, "utilization_seconds":0.0,
		"gross_earnings_sen":0, "incentive_earnings_sen":0, "pending_partner_sen":0,
		"estimated_fuel_spend_sen":0, "distance_km":0.0, "company_contribution_sen":0,
		"skills":{"efficiency":0, "service":0, "safety":0, "logistics":0},
		"training_end_seconds":0.0, "next_payout_seconds":simulation_seconds + float(policies.partner_payout_interval_seconds),
		"hire_seconds":simulation_seconds, "shift":{"start_hour":6, "end_hour":14},
		"break_end_seconds":0.0, "attendance":{"scheduled":0, "worked":0, "missed":0},
		"employment_status":"active", "candidate_source":candidate.get("source", "direct"),
	}
	var transaction_id := "recruitment_hire_%s" % candidate_id
	var posting := _post_cash_transaction(transaction_id, "recruitment", [{"account":"recruitment_expense", "side":"debit", "amount_sen":hire_cost}, {"account":"cash", "side":"credit", "amount_sen":hire_cost}], -hire_cost)
	if not posting.get("ok", false):
		return posting
	workers.append(worker)
	worker_id_index[worker_id] = worker
	var linked_rider_id := int(worker.get("rider_id",-1))
	if linked_rider_id >= 0: rider_worker_index[linked_rider_id] = worker_id
	candidate["status"] = "hired"
	candidate["worker_id"] = worker_id
	_emit("worker_hired", worker_id, {"candidate_id":candidate_id, "workforce_type":workforce_type})
	return {"ok":true, "worker":worker.duplicate(true), "cash_delta_sen":-hire_cost}

func reject_candidate(candidate_id: String) -> bool:
	for candidate in candidates:
		if str(candidate.get("id", "")) == candidate_id and str(candidate.get("status", "")) == "candidate":
			candidate["status"] = "rejected"
			return true
	return false

func cancel_recruitment_campaign(campaign_id: String) -> bool:
	for campaign in campaigns:
		if str(campaign.get("id", "")) == campaign_id and str(campaign.get("status", "")) == "active":
			var refund := maxi(0, int(campaign.get("remaining_sen", 0)))
			if refund > 0:
				var refund_posting := _post_cash_transaction("recruitment_campaign_refund_%s" % campaign_id, "recruitment", [{"account":"cash", "side":"debit", "amount_sen":refund}, {"account":"prepaid_recruitment_asset", "side":"credit", "amount_sen":refund}], refund)
				if not refund_posting.get("ok", false): return false
				campaign["refunded_sen"] = refund
				campaign["remaining_sen"] = 0
			campaign["status"] = "cancelled"
			campaign["cancelled_seconds"] = simulation_seconds
			return true
	return false

func purchase_company_vehicle(vehicle_type: String, method: String, is_used: bool = false, cash_limit_sen: int = -1) -> Dictionary:
	if not IDMFleetEconomyConfig.VEHICLES.has(vehicle_type) or method not in ["cash", "finance", "lease"]:
		return {"ok":false, "error":"invalid_vehicle_purchase"}
	var config: Dictionary = IDMFleetEconomyConfig.VEHICLES[vehicle_type]
	var sticker := int(config["purchase_sen"])
	var purchase := int(round(float(sticker) * (0.72 if is_used else 1.0)))
	var down_payment := purchase if method == "cash" else int(round(float(purchase) * (0.25 if method == "finance" else 0.10)))
	var limit := cash_sen if cash_limit_sen < 0 else mini(cash_limit_sen, cash_sen)
	if down_payment > limit:
		return {"ok":false, "error":"insufficient_funds", "required_sen":down_payment, "available_sen":limit}
	var vehicle_id := "vehicle_%06d" % next_vehicle_id
	var loan_principal := purchase - down_payment if method == "finance" else 0
	var monthly_lease := int(round(float(purchase) * 0.035)) if method == "lease" else 0
	var lines: Array[Dictionary] = []
	if method == "lease":
		lines = [{"account":"lease_deposit_asset", "side":"debit", "amount_sen":down_payment}, {"account":"cash", "side":"credit", "amount_sen":down_payment}]
	else:
		lines = [{"account":"vehicle_asset", "side":"debit", "amount_sen":purchase}, {"account":"cash", "side":"credit", "amount_sen":down_payment}]
		if loan_principal > 0:
			lines.append({"account":"vehicle_loan", "side":"credit", "amount_sen":loan_principal})
	var posting := _post_cash_transaction("vehicle_acquisition_%s" % vehicle_id, "vehicle_acquisition", lines, -down_payment)
	if not posting.get("ok", false):
		return posting
	next_vehicle_id += 1
	var ownership := "leased" if method == "lease" else "company_owned"
	vehicles.append({
		"id":vehicle_id, "category":vehicle_type, "model":("Used " if is_used else "") + str(config["label"]),
		"ownership":ownership, "acquisition_method":method, "purchase_price_sen":purchase,
		"acquisition_seconds":simulation_seconds, "asset_value_sen":purchase if method != "lease" else 0,
		"book_value_sen":purchase if method != "lease" else 0, "fuel_km_l":float(config["fuel_km_l"]),
		"capacity":float(config["capacity"]), "mileage_km":0.0, "condition":100.0,
		"service_interval_km":float(config["service_interval_km"]), "last_service_mileage_km":0.0,
		"assigned_worker_id":"", "status":"available", "loan_principal_sen":loan_principal,
		"loan_original_principal_sen":loan_principal, "annual_interest_bps":1200,
		"monthly_payment_sen":int(round(float(loan_principal) * 0.035)) if loan_principal > 0 else 0,
		"lease_monthly_sen":monthly_lease, "lease_deposit_sen":down_payment if method == "lease" else 0,
		"lease_end_seconds":simulation_seconds + 31536000.0 if method == "lease" else 0.0,
		"maintenance_end_seconds":0.0, "maintenance_kind":"", "maintenance_history":[], "breakdown_hazard":0.0, "breakdown_hazard_threshold":-log(maxf(0.0001,1.0-rng.randf())),
		"scheduled_service_due":false, "wear_per_km":float(config["wear_per_km"]),
	})
	vehicle_id_index[vehicle_id] = vehicles.back()
	return {"ok":true, "vehicle":vehicles.back().duplicate(true), "cash_delta_sen":-down_payment}

func assign_company_vehicle(worker_id: String, vehicle_id: String, rider_id: int) -> Dictionary:
	var worker := worker_by_id(worker_id)
	var vehicle := vehicle_by_id(vehicle_id)
	if worker.is_empty() or vehicle.is_empty() or str(worker.get("workforce_type", "")) != "employee":
		return {"ok":false, "error":"employee_or_vehicle_not_found"}
	if str(worker.get("status", "")) == "delivering": return {"ok":false, "error":"worker_has_active_booking"}
	if str(vehicle.get("status", "")) != "available" or str(vehicle.get("ownership", "")) == "partner_owned":
		return {"ok":false, "error":"vehicle_unavailable"}
	if not worker.get("vehicle_type", "") == vehicle.get("category", ""):
		return {"ok":false, "error":"vehicle_type_mismatch"}
	var old_id := str(worker.get("vehicle_id", ""))
	if not old_id.is_empty():
		var old_vehicle := vehicle_by_id(old_id)
		if not old_vehicle.is_empty():
			old_vehicle["assigned_worker_id"] = ""
			old_vehicle["status"] = "available"
	worker["vehicle_id"] = vehicle_id
	worker["rider_id"] = rider_id
	worker["status"] = "available" if is_worker_on_shift(worker, simulation_seconds) else "offline"
	worker["online"] = str(worker["status"]) == "available"
	vehicle["assigned_worker_id"] = worker_id
	vehicle["status"] = "assigned"
	return {"ok":true, "worker":worker.duplicate(true), "vehicle":vehicle.duplicate(true)}

func resell_company_vehicle(vehicle_id: String, cash_limit_sen: int = -1) -> Dictionary:
	var vehicle := vehicle_by_id(vehicle_id)
	if vehicle.is_empty() or str(vehicle.get("ownership", "")) == "leased":
		return {"ok":false, "error":"vehicle_not_sellable"}
	if not str(vehicle.get("assigned_worker_id", "")).is_empty() or str(vehicle.get("status", "")) in ["maintenance", "breakdown", "delivering"]:
		return {"ok":false, "error":"vehicle_in_use"}
	var proceeds := int(round(float(vehicle.get("book_value_sen", 0)) * clampf(float(vehicle.get("condition", 100.0)) / 100.0, 0.1, 1.0) * 0.75))
	var book := int(vehicle.get("book_value_sen", 0))
	var lines: Array[Dictionary] = [{"account":"cash", "side":"debit", "amount_sen":proceeds}]
	if proceeds < book:
		lines.append({"account":"asset_disposal_loss", "side":"debit", "amount_sen":book - proceeds})
		lines.append({"account":"vehicle_asset", "side":"credit", "amount_sen":book})
	else:
		lines.append({"account":"vehicle_asset", "side":"credit", "amount_sen":book})
		lines.append({"account":"asset_disposal_gain", "side":"credit", "amount_sen":proceeds - book})
	var loan := int(vehicle.get("loan_principal_sen", 0))
	if loan > 0:
		if proceeds < loan:
			return {"ok":false, "error":"sale_proceeds_do_not_clear_financing", "required_sen":loan, "available_sen":proceeds}
		lines.append({"account":"vehicle_loan", "side":"debit", "amount_sen":loan})
		lines.append({"account":"cash", "side":"credit", "amount_sen":loan})
	var posting := _post_cash_transaction("vehicle_disposal_%s" % vehicle_id, "vehicle_disposal", lines, proceeds - loan)
	if posting.get("ok", false):
		vehicle["ownership"] = "disposed"
		vehicle["status"] = "disposed"
	return posting

func start_vehicle_maintenance(vehicle_id: String, kind: String, cash_limit_sen: int = -1) -> Dictionary:
	var vehicle := vehicle_by_id(vehicle_id)
	if vehicle.is_empty() or str(vehicle.get("ownership", "")) not in ["company_owned","leased"]:
		return {"ok":false, "error":"company_vehicle_not_found"}
	var assigned_worker := worker_by_id(str(vehicle.get("assigned_worker_id", "")))
	if not assigned_worker.is_empty() and str(assigned_worker.get("status", "")) == "delivering":
		return {"ok":false, "error":"resolve_active_worker_before_service"}
	if kind not in ["routine", "repair"]:
		return {"ok":false, "error":"unknown_service"}
	var config: Dictionary = IDMFleetEconomyConfig.VEHICLES[vehicle["category"]]
	var condition := float(vehicle.get("condition", 100.0))
	var cost := int(config["service_cost_sen"]) if kind == "routine" else int(round(float(config["repair_base_sen"]) * (1.0 + (100.0 - condition) / 100.0)))
	var available := cash_sen if cash_limit_sen < 0 else mini(cash_sen, cash_limit_sen)
	if available < cost:
		return {"ok":false, "error":"insufficient_funds", "required_sen":cost, "available_sen":available}
	var duration := float(config["service_hours"] if kind == "routine" else config["repair_hours"]) * 3600.0
	var result := _post_cash_transaction("maintenance_%s_%s_%d" % [vehicle_id, kind, int(simulation_seconds)], "maintenance", [{"account":"vehicle_maintenance_expense", "side":"debit", "amount_sen":cost}, {"account":"cash", "side":"credit", "amount_sen":cost}], -cost)
	if not result.get("ok", false):
		return result
	vehicle["status"] = "maintenance"
	if not assigned_worker.is_empty(): assigned_worker["status"] = "maintenance"
	vehicle["maintenance_kind"] = kind
	vehicle["maintenance_end_seconds"] = simulation_seconds + duration
	vehicle["maintenance_restore_condition"] = 100.0 if kind == "repair" else minf(100.0, condition + 15.0)
	vehicle["maintenance_history"].append({"kind":kind, "cost_sen":cost, "started_seconds":simulation_seconds, "duration_seconds":duration})
	if kind == "routine":
		vehicle["last_service_mileage_km"] = float(vehicle.get("mileage_km",0.0))
		vehicle["scheduled_service_due"] = false
	return {"ok":true, "vehicle":vehicle.duplicate(true), "cash_delta_sen":-cost, "cost_sen":cost}

func set_availability(worker_id: String, requested: String, current_riders: Array = []) -> Dictionary:
	var worker := worker_by_id(worker_id)
	if worker.is_empty() or str(worker.get("employment_status", "active")) != "active":
		return {"ok":false, "error":"worker_not_active"}
	if requested not in ["available", "offline", "on_break"]:
		return {"ok":false, "error":"invalid_availability"}
	if str(worker.get("status", "")) in ["delivering", "maintenance", "training", "suspended"]:
		return {"ok":false, "error":"worker_restricted_by_active_state"}
	if requested == "available" and not is_worker_on_shift(worker, simulation_seconds):
		return {"ok":false, "error":"outside_employee_shift"}
	if requested == "on_break":
		worker["resume_after_break"] = bool(worker.get("online", true))
	else:
		worker["participation_preference"] = "online" if requested == "available" else "offline"
	worker["status"] = requested
	worker["online"] = false if requested == "on_break" else requested == "available"
	if requested == "on_break":
		worker["break_end_seconds"] = simulation_seconds + 1800.0
	_append_bounded(attendance_history, {"worker_id":worker_id, "event":requested, "simulation_seconds":simulation_seconds})
	for rider in current_riders:
		if int(rider.get("id", -1)) != int(worker.get("rider_id", -2)) or str(rider.get("status", "")) == "busy":
			continue
		rider["status"] = "ready" if requested == "available" else "offline"
	return {"ok":true, "status":requested}

func set_employee_shift(worker_id: String, start_hour: int, end_hour: int) -> bool:
	var worker := worker_by_id(worker_id)
	if worker.is_empty() or str(worker.get("workforce_type", "")) != "employee" or start_hour < 0 or start_hour > 23 or end_hour < 0 or end_hour > 23 or start_hour == end_hour:
		return false
	worker["shift"] = {"start_hour":start_hour, "end_hour":end_hour}
	return true

static func is_worker_on_shift(worker: Dictionary, seconds: float) -> bool:
	if str(worker.get("workforce_type", "")) != "employee":
		return true
	var shift: Dictionary = worker.get("shift", {"start_hour":6,"end_hour":14})
	var hour := int(floor(fposmod(seconds, 86400.0) / 3600.0))
	var start := int(shift.get("start_hour", 6))
	var finish := int(shift.get("end_hour", 14))
	return hour >= start and hour < finish if start < finish else hour >= start or hour < finish

func is_worker_dispatch_available(rider_id: int) -> bool:
	var worker := _worker_for_rider(rider_id)
	if worker.is_empty():
		return true # preserve legacy runtime behavior until additive migration completes
	if str(worker.get("employment_status", "active")) != "active" or str(worker.get("status", "")) != "available" or not bool(worker.get("online", true)) or float(worker.get("break_end_seconds", 0.0)) > simulation_seconds or float(worker.get("training_end_seconds", 0.0)) > simulation_seconds:
		return false
	if str(worker.get("workforce_type", "")) == "employee":
		var assigned_vehicle := vehicle_by_id(str(worker.get("vehicle_id", "")))
		if assigned_vehicle.is_empty() or str(assigned_vehicle.get("status", "")) != "assigned": return false
	return true

func set_worker_delivering(rider_id: int, delivering: bool) -> void:
	var worker := _worker_for_rider(rider_id)
	if worker.is_empty():
		return
	if delivering:
		worker["status"] = "delivering"
	elif str(worker.get("status","")) not in ["maintenance","suspended","training"]:
		worker["status"] = "available" if bool(worker.get("online", true)) and is_worker_on_shift(worker, simulation_seconds) else "offline"
	if str(worker.get("workforce_type", "")) == "employee":
		var assigned_vehicle := vehicle_by_id(str(worker.get("vehicle_id", "")))
		if not assigned_vehicle.is_empty():
			if delivering: assigned_vehicle["status"] = "delivering"
			elif str(assigned_vehicle.get("status","")) not in ["breakdown","maintenance"]: assigned_vehicle["status"] = "assigned"

func record_completed_booking(order: Dictionary, rider: Dictionary, route_distance_km: float = -1.0, partner_distance_km: float = -1.0, defer_customer_cash: bool = false) -> Dictionary:
	var job_id := str(order.get("id", ""))
	var transaction_id := "booking_completion_%s" % job_id
	if job_id.is_empty() or ledger.transaction_is_posted(transaction_id):
		return {"ok":false, "error":"duplicate_or_invalid_job"}
	var worker := _worker_for_rider(int(rider.get("id", -1)))
	if worker.is_empty():
		return {"ok":false, "error":"worker_not_registered"}
	var gross := maxi(0, int(round(float(order.get("payout", 0.0)) * 100.0)))
	if gross <= 0:
		return {"ok":false, "error":"invalid_booking_fare"}
	var distance := maxf(0.0, route_distance_km if route_distance_km >= 0.0 else float(order.get("route_distance_km", 0.0)))
	var partner_distance := maxf(0.0, partner_distance_km if partner_distance_km >= 0.0 else distance)
	var on_time := bool(order.get("delivered_on_time", true))
	var route_service := str(order.get("service_type", "parcel_logistics"))
	var cash_delta := 0
	var company_revenue := 0
	var company_cost := 0
	var partner_earnings := 0
	var partner_fuel_cost := 0
	var partner_toll_cost := 0
	var partner_parking_cost := 0
	var employee_incentive := 0
	var lines: Array[Dictionary] = []
	if str(worker.get("workforce_type", "independent_partner")) == "independent_partner":
		var share_bps := clampi(int(worker.get("partner_share_bps_override", policies.get("partner_share_bps", 8000))), 5000, 9500)
		var partner_share := int(floor(float(gross) * float(share_bps) / 10000.0))
		var peak_incentive := maxi(0, mini(int(policies.get("peak_incentive_sen", 0)), int(order.get("approved_incentive_sen", 0))))
		var performance_bonus := int(policies.get("performance_bonus_sen", 0)) if on_time and float(order.get("customer_rating", 4.5)) >= 4.7 else 0
		var allowance := maxi(0, int(worker.get("partner_allowance_sen", 0)))
		var incentive := peak_incentive + performance_bonus
		# Approved peak incentives are company-funded expenses; ordinary partner
		# fuel/vehicle costs remain outside the company books.
		company_revenue = gross - partner_share
		company_cost = incentive + allowance
		partner_earnings = partner_share + incentive + allowance
		lines.append({"account":"merchant_receivable" if defer_customer_cash else "cash", "side":"debit", "amount_sen":gross})
		if incentive > 0:
			lines.append({"account":"partner_incentive_expense", "side":"debit", "amount_sen":incentive})
		if allowance > 0:
			lines.append({"account":"partner_allowance_expense", "side":"debit", "amount_sen":allowance})
		lines.append({"account":"partner_payable", "side":"credit", "amount_sen":partner_earnings})
		lines.append({"account":"platform_commission_revenue", "side":"credit", "amount_sen":company_revenue})
		cash_delta = 0 if defer_customer_cash else gross
		worker["gross_earnings_sen"] = int(worker.get("gross_earnings_sen", 0)) + partner_share
		worker["incentive_earnings_sen"] = int(worker.get("incentive_earnings_sen", 0)) + incentive
		worker["allowance_earnings_sen"] = int(worker.get("allowance_earnings_sen", 0)) + allowance
		worker["pending_partner_sen"] = int(worker.get("pending_partner_sen", 0)) + partner_earnings
		# The hire/settlement schedule is the payout boundary. New jobs must not
		# keep pushing that boundary forward during continuous work.
		var vehicle_data: Dictionary = IDMFleetEconomyConfig.VEHICLES.get(str(worker.get("vehicle_type", "motorcycle")), IDMFleetEconomyConfig.VEHICLES["motorcycle"])
		partner_toll_cost = maxi(0,int(order.get("toll_cost_sen",round(partner_distance*float(vehicle_data.get("estimated_toll_sen_per_km",0))))))
		partner_parking_cost = maxi(0,int(order.get("parking_cost_sen",int(order.get("stop_count",1))*int(vehicle_data.get("estimated_parking_sen_per_stop",0)))))
		var traffic_factor := clampf(float(order.get("traffic_fuel_factor",policies.get("traffic_fuel_factor",1.12))),1.0,1.5)
		var condition_factor := 1.0 + (1.0-clampf(float(worker.get("vehicle_condition",100.0)),0.0,100.0)/100.0)*(float(policies.get("poor_condition_fuel_factor",1.25))-1.0)
		var partner_efficiency := 1.0 - mini(5, int(worker.get("skills", {}).get("efficiency", 0))) * 0.02
		partner_fuel_cost = int(round(partner_distance / float(vehicle_data["fuel_km_l"]) * float(policies.get("fuel_price_sen_per_litre", IDMFleetEconomyConfig.FUEL_PRICE_SEN_PER_LITRE))*traffic_factor*condition_factor*partner_efficiency))
		worker["estimated_fuel_spend_sen"] = int(worker.get("estimated_fuel_spend_sen", 0)) + partner_fuel_cost
		worker["estimated_toll_spend_sen"] = int(worker.get("estimated_toll_spend_sen",0))+partner_toll_cost
		worker["estimated_parking_spend_sen"] = int(worker.get("estimated_parking_spend_sen",0))+partner_parking_cost
		worker["company_contribution_sen"] = int(worker.get("company_contribution_sen", 0)) + company_revenue - incentive - allowance
	else:
		var company_vehicle := vehicle_by_id(str(worker.get("vehicle_id", "")))
		var category := str(company_vehicle.get("category", worker.get("vehicle_type", "motorcycle")))
		var vehicle_config: Dictionary = IDMFleetEconomyConfig.VEHICLES.get(category, IDMFleetEconomyConfig.VEHICLES["motorcycle"])
		var condition := float(company_vehicle.get("condition", worker.get("vehicle_condition", 100.0)))
		var traffic_factor := clampf(float(order.get("traffic_fuel_factor", policies.get("traffic_fuel_factor", 1.12))), 1.0, 1.5)
		var condition_factor := 1.0 + (1.0 - clampf(condition, 0.0, 100.0) / 100.0) * (float(policies.get("poor_condition_fuel_factor", 1.25)) - 1.0)
		var efficiency_skill := mini(5, int(worker.get("skills", {}).get("efficiency", 0)))
		var litres := distance / float(vehicle_config["fuel_km_l"]) * traffic_factor * condition_factor * (1.0 - efficiency_skill * 0.02)
		var fuel_cost := int(round(litres * float(policies.get("fuel_price_sen_per_litre", IDMFleetEconomyConfig.FUEL_PRICE_SEN_PER_LITRE))))
		var toll_cost := maxi(0,int(order.get("toll_cost_sen",round(distance*float(vehicle_config.get("estimated_toll_sen_per_km",0))))))
		var parking_cost := maxi(0,int(order.get("parking_cost_sen",int(order.get("stop_count",1))*int(vehicle_config.get("estimated_parking_sen_per_stop",0)))))
		company_revenue = gross
		employee_incentive = maxi(0, int(policies.get("employee_delivery_incentive_sen", 0)))
		if on_time and float(order.get("customer_rating", 4.5)) >= 4.7:
			employee_incentive += int(policies.get("performance_bonus_sen", 0))
		var employee_allowance := maxi(0, int(worker.get("employee_allowance_sen", 0)))
		company_cost = fuel_cost + employee_incentive + employee_allowance + toll_cost + parking_cost
		lines = [{"account":"merchant_receivable" if defer_customer_cash else "cash", "side":"debit", "amount_sen":gross}, {"account":"fuel_expense", "side":"debit", "amount_sen":fuel_cost}, {"account":"company_service_revenue", "side":"credit", "amount_sen":gross}, {"account":"cash", "side":"credit", "amount_sen":fuel_cost}]
		if employee_incentive > 0:
			lines.append({"account":"employee_incentive_expense", "side":"debit", "amount_sen":employee_incentive})
			lines.append({"account":"payroll_payable", "side":"credit", "amount_sen":employee_incentive})
		if employee_allowance > 0:
			lines.append({"account":"employee_allowance_expense", "side":"debit", "amount_sen":employee_allowance})
			lines.append({"account":"payroll_payable", "side":"credit", "amount_sen":employee_allowance})
		if toll_cost > 0:
			lines.append({"account":"toll_expense", "side":"debit", "amount_sen":toll_cost})
			lines.append({"account":"cash", "side":"credit", "amount_sen":toll_cost})
		if parking_cost > 0:
			lines.append({"account":"parking_expense", "side":"debit", "amount_sen":parking_cost})
			lines.append({"account":"cash", "side":"credit", "amount_sen":parking_cost})
		cash_delta = (0 if defer_customer_cash else gross) - fuel_cost - toll_cost - parking_cost
		worker["payroll_due_sen"] = int(worker.get("payroll_due_sen", 0)) + employee_incentive + employee_allowance
		worker["incentive_earnings_sen"] = int(worker.get("incentive_earnings_sen", 0)) + employee_incentive
		worker["allowance_earnings_sen"] = int(worker.get("allowance_earnings_sen", 0)) + employee_allowance
		worker["company_contribution_sen"] = int(worker.get("company_contribution_sen", 0)) + gross - fuel_cost - employee_incentive - employee_allowance - toll_cost - parking_cost
	# Both worker categories share the same authoritative job event and metrics.
	var result := _post_cash_transaction(transaction_id, "booking", lines, cash_delta)
	if not result.get("ok", false):
		return result
	var employee_payable := employee_incentive + int(worker.get("employee_allowance_sen", 0)) if str(worker.get("workforce_type", "")) == "employee" else 0
	if employee_payable > 0:
		bills.append({"id":"employee_compensation:%s" % job_id, "source_id":job_id, "worker_id":str(worker.get("id", "")), "account":"payroll", "amount_sen":employee_payable, "due_seconds":next_month_seconds, "status":"due"})
	worker["completed_jobs"] = int(worker.get("completed_jobs", 0)) + 1
	worker["experience"] = int(worker.get("experience", 1)) + 1
	worker["on_time_jobs"] = int(worker.get("on_time_jobs", 0)) + (1 if on_time else 0)
	worker["satisfaction"] = clampf(float(worker.get("satisfaction",75.0)) + (1.0 if on_time else -2.0) + (0.5 if float(order.get("customer_rating",4.5)) >= 4.7 else -1.0 if float(order.get("customer_rating",4.5)) < 3.5 else 0.0),0.0,100.0)
	# Offers are counted by record_offer when dispatch confirms an assignment.
	# Completion must not count the same offer a second time.
	var service_skill := mini(5, int(worker.get("skills", {}).get("service", 0)))
	worker["rating_sum"] = float(worker.get("rating_sum", 0.0)) + clampf(float(order.get("customer_rating", 4.5)) + service_skill * 0.05, 1.0, 5.0)
	worker["rating_count"] = int(worker.get("rating_count", 0)) + 1
	if on_time:
		worker["reliability"] = minf(100.0, float(worker.get("reliability", 75.0)) + 0.1)
	else:
		worker["reliability"] = maxf(0.0, float(worker.get("reliability", 75.0)) - 0.2)
	var vehicle_unavailable := false
	if str(worker.get("workforce_type","")) == "independent_partner":
		vehicle_unavailable = float(worker.get("vehicle_condition",100.0)) <= 0.0 or float(worker.get("vehicle_maintenance_end_seconds",0.0)) > simulation_seconds
	else:
		var completed_vehicle := vehicle_by_id(str(worker.get("vehicle_id","")))
		vehicle_unavailable = not completed_vehicle.is_empty() and str(completed_vehicle.get("status","")) in ["breakdown","maintenance","lease_expired"]
	worker["status"] = "maintenance" if vehicle_unavailable else "available" if bool(worker.get("online", true)) else "offline"
	if vehicle_unavailable: worker["online"] = false
	var partner_net := partner_earnings - partner_fuel_cost - partner_toll_cost - partner_parking_cost if str(worker.get("workforce_type", "")) == "independent_partner" else 0
	_append_bounded(events, {"event_id":transaction_id, "type":"booking_completed", "worker_id":worker.get("id", ""), "service":route_service, "gross_sen":gross, "revenue_sen":company_revenue, "expense_sen":company_cost, "partner_earnings_sen":partner_earnings, "partner_estimated_net_sen":partner_net, "partner_estimated_fuel_sen":partner_fuel_cost, "partner_estimated_toll_sen":partner_toll_cost, "partner_estimated_parking_sen":partner_parking_cost, "distance_km":distance, "on_time":on_time, "simulation_seconds":simulation_seconds})
	return {"ok":true, "cash_delta_sen":cash_delta, "revenue_sen":company_revenue, "expense_sen":company_cost, "partner_earnings_sen":partner_earnings, "partner_net_sen":partner_net, "partner_fuel_sen":partner_fuel_cost, "partner_toll_sen":partner_toll_cost, "partner_parking_sen":partner_parking_cost, "gross_booking_sen":gross, "workforce_type":worker["workforce_type"], "deferred_customer_cash":defer_customer_cash}

func record_offer(rider_id: int, accepted: bool) -> void:
	var worker := _worker_for_rider(rider_id)
	if worker.is_empty():
		return
	worker["offered_jobs"] = int(worker.get("offered_jobs", 0)) + 1
	if accepted:
		worker["accepted_offers"] = int(worker.get("accepted_offers", 0)) + 1
	worker["last_offer_result"] = "accepted" if accepted else "rejected"
	worker["last_offer_seconds"] = simulation_seconds
	_append_bounded(events, {"type":"booking_offer_accepted" if accepted else "booking_offer_rejected", "worker_id":str(worker.get("id", "")), "simulation_seconds":simulation_seconds})

func resolve_booking_offer(rider_id: int, booking_id: int, pickup_distance_km: float) -> Dictionary:
	var worker := _worker_for_rider(rider_id)
	if worker.is_empty() or not is_worker_dispatch_available(rider_id): return {"accepted":false,"reason":"partner_unavailable"}
	var probability := 1.0
	if str(worker.get("workforce_type","")) == "independent_partner":
		probability = clampf(0.90+(float(worker.get("reliability",75.0))-70.0)*0.001+(float(worker.get("satisfaction",75.0))-70.0)*0.001-maxf(0.0,pickup_distance_km)*0.001,0.35,0.98)
	var accepted := rng.randf() < probability
	worker["offered_jobs"] = int(worker.get("offered_jobs",0))+1
	worker["last_offer_result"] = "accepted" if accepted else "rejected"
	worker["last_offer_seconds"] = simulation_seconds
	if accepted: worker["accepted_offers"] = int(worker.get("accepted_offers",0))+1
	_append_bounded(events,{"type":"booking_offer_accepted" if accepted else "booking_offer_rejected","source_id":str(booking_id),"worker_id":str(worker.get("id","")),"pickup_distance_km":pickup_distance_km,"acceptance_probability":probability,"simulation_seconds":simulation_seconds})
	return {"accepted":accepted,"probability":probability,"worker_id":str(worker.get("id",""))}

func set_worker_compensation(worker_id: String, partner_share_bps: int = -1, per_job_allowance_sen: int = -1) -> Dictionary:
	var worker := worker_by_id(worker_id)
	if worker.is_empty() or str(worker.get("employment_status", "active")) != "active":
		return {"ok":false, "error":"worker_not_active"}
	if partner_share_bps >= 0 and (str(worker.get("workforce_type", "")) != "independent_partner" or partner_share_bps < 5000 or partner_share_bps > 9500):
		return {"ok":false, "error":"invalid_partner_share"}
	if per_job_allowance_sen >= 0 and per_job_allowance_sen > 5000:
		return {"ok":false, "error":"invalid_allowance"}
	var record := {"worker_id":worker_id, "effective_seconds":simulation_seconds, "previous_partner_share_bps":int(worker.get("partner_share_bps_override", policies.get("partner_share_bps",8000))), "previous_allowance_sen":int(worker.get("partner_allowance_sen",worker.get("employee_allowance_sen",0)))}
	if partner_share_bps >= 0: worker["partner_share_bps_override"] = partner_share_bps
	if per_job_allowance_sen >= 0:
		if str(worker.get("workforce_type", "")) == "independent_partner": worker["partner_allowance_sen"] = per_job_allowance_sen
		else: worker["employee_allowance_sen"] = per_job_allowance_sen
	worker["compensation_effective_seconds"] = simulation_seconds
	record["partner_share_bps"] = int(worker.get("partner_share_bps_override", policies.get("partner_share_bps",8000)))
	record["allowance_sen"] = int(worker.get("partner_allowance_sen",worker.get("employee_allowance_sen",0)))
	_append_bounded(compensation_history, record)
	_emit("worker_compensation_updated",worker_id,record)
	return {"ok":true,"worker":worker.duplicate(true)}

func estimate_peak_incentive(waiting_bookings: int, available_partners: int) -> int:
	var game_hour := int(floor(fposmod(simulation_seconds, 86400.0) / 3600.0))
	var peak_hour := game_hour in [7, 8, 12, 13, 17, 18, 19]
	var max_incentive := maxi(0, int(policies.get("peak_incentive_sen", 0)))
	if not peak_hour or max_incentive == 0 or waiting_bookings <= maxi(1, available_partners):
		return 0
	var shortage_ratio := float(waiting_bookings - maxi(1, available_partners)) / float(maxi(1, available_partners))
	return int(round(float(max_incentive) * clampf(shortage_ratio, 0.0, 1.0)))

func record_distance(rider_id: int, distance_km: float, active_seconds: float = 0.0) -> bool:
	if distance_km <= 0.0:
		return false
	var worker := _worker_for_rider(rider_id)
	if worker.is_empty():
		return false
	var broke_down := false
	worker["distance_km"] = float(worker.get("distance_km", 0.0)) + distance_km
	worker["utilization_seconds"] = float(worker.get("utilization_seconds", 0.0)) + maxf(0.0, active_seconds)
	if str(worker.get("workforce_type", "")) == "independent_partner":
		var cfg: Dictionary = IDMFleetEconomyConfig.VEHICLES.get(str(worker.get("vehicle_type", "motorcycle")), IDMFleetEconomyConfig.VEHICLES["motorcycle"])
		worker["vehicle_mileage_km"] = float(worker.get("vehicle_mileage_km", 0.0)) + distance_km
		var safety_skill := mini(5, int(worker.get("skills", {}).get("safety", 0)))
		worker["vehicle_condition"] = maxf(0.0, float(worker.get("vehicle_condition", 100.0)) - distance_km * float(cfg["wear_per_km"]) * (1.0 - safety_skill * 0.05))
		var condition_fraction := clampf(float(worker["vehicle_condition"]) / 100.0,0.0,1.0)
		worker["breakdown_hazard"] = float(worker.get("breakdown_hazard",0.0)) + distance_km * float(policies.get("breakdown_hazard_per_km",0.003)) * pow(1.0-condition_fraction,3.0)
		if (float(worker["vehicle_condition"]) <= 0.0 or float(worker["breakdown_hazard"]) >= float(worker.get("breakdown_hazard_threshold", INF))) and str(worker.get("status", "")) == "delivering":
			var repair_hours := float(cfg.get("repair_hours", 6.0))
			var partner_repair_cost := int(round(float(cfg.get("repair_base_sen", 0)) * 2.0))
			worker["resume_after_maintenance"] = bool(worker.get("online", true))
			worker["status"] = "maintenance"
			worker["online"] = false
			worker["vehicle_maintenance_end_seconds"] = simulation_seconds + repair_hours * 3600.0
			worker["vehicle_breakdown_count"] = int(worker.get("vehicle_breakdown_count", 0)) + 1
			worker["partner_personal_maintenance_spend_sen"] = int(worker.get("partner_personal_maintenance_spend_sen", 0)) + partner_repair_cost
			worker["maintenance_history"] = worker.get("maintenance_history", [])
			worker["maintenance_history"].append({"kind":"repair","payer":"partner","cost_sen":partner_repair_cost,"started_seconds":simulation_seconds,"duration_seconds":repair_hours*3600.0,"cause":"condition_breakdown"})
			broke_down = true
			_emit("partner_vehicle_breakdown", str(worker.get("id", "")), {"rider_id":rider_id, "condition":0.0, "repair_hours":repair_hours,"partner_personal_cost_sen":partner_repair_cost})
	else:
		var company_vehicle := vehicle_by_id(str(worker.get("vehicle_id", "")))
		if not company_vehicle.is_empty():
			var safety_skill := mini(5, int(worker.get("skills", {}).get("safety", 0)))
			broke_down = _record_vehicle_distance(company_vehicle, distance_km, 1.0 - safety_skill * 0.05)
			if broke_down:
				worker["status"] = "maintenance"
				worker["online"] = false
	return broke_down

func _record_vehicle_distance(vehicle: Dictionary, distance_km: float, wear_modifier: float = 1.0) -> bool:
	vehicle["mileage_km"] = float(vehicle.get("mileage_km", 0.0)) + distance_km
	vehicle["condition"] = maxf(0.0, float(vehicle.get("condition", 100.0)) - distance_km * float(vehicle.get("wear_per_km", 0.0005)) * clampf(wear_modifier, 0.75, 1.0))
	var condition_fraction := clampf(float(vehicle["condition"]) / 100.0,0.0,1.0)
	vehicle["breakdown_hazard"] = float(vehicle.get("breakdown_hazard",0.0)) + distance_km * float(policies.get("breakdown_hazard_per_km",0.003)) * pow(1.0-condition_fraction,3.0)
	vehicle["scheduled_service_due"] = float(vehicle["mileage_km"]) - float(vehicle.get("last_service_mileage_km", 0.0)) >= float(vehicle.get("service_interval_km", 10000.0))
	if float(vehicle["condition"]) <= 0.0 or float(vehicle["breakdown_hazard"]) >= float(vehicle.get("breakdown_hazard_threshold", INF)):
		vehicle["status"] = "breakdown"
		_emit("vehicle_breakdown", str(vehicle.get("id", "")), {"mileage_km":vehicle.get("mileage_km", 0.0)})
		return true
	return false

func start_partner_vehicle_maintenance(worker_id: String, kind: String) -> Dictionary:
	var worker := worker_by_id(worker_id)
	if worker.is_empty() or str(worker.get("workforce_type", "")) != "independent_partner" or str(worker.get("employment_status", "active")) != "active":
		return {"ok":false, "error":"partner_not_found"}
	if str(worker.get("status", "")) == "delivering": return {"ok":false, "error":"resolve_active_booking_first"}
	if kind not in ["routine", "repair"]: return {"ok":false, "error":"unknown_service"}
	var config: Dictionary = IDMFleetEconomyConfig.VEHICLES.get(str(worker.get("vehicle_type", "motorcycle")), IDMFleetEconomyConfig.VEHICLES["motorcycle"])
	var condition := float(worker.get("vehicle_condition", 100.0))
	if kind == "routine" and condition >= 90.0: return {"ok":false, "error":"service_not_due"}
	var personal_cost := int(config["service_cost_sen"]) if kind == "routine" else int(round(float(config["repair_base_sen"]) * (1.0 + (100.0-condition)/100.0)))
	var duration := float(config["service_hours"] if kind == "routine" else config["repair_hours"]) * 3600.0
	worker["vehicle_condition"] = condition
	worker["partner_personal_maintenance_spend_sen"] = int(worker.get("partner_personal_maintenance_spend_sen", 0)) + personal_cost
	worker["vehicle_maintenance_end_seconds"] = simulation_seconds + duration
	worker["maintenance_history"] = worker.get("maintenance_history", [])
	worker["maintenance_history"].append({"kind":kind,"payer":"partner","cost_sen":personal_cost,"started_seconds":simulation_seconds,"duration_seconds":duration})
	worker["resume_after_maintenance"] = bool(worker.get("online", true))
	worker["status"] = "maintenance"
	worker["online"] = false
	_emit("partner_maintenance_started", worker_id, {"kind":kind,"personal_cost_sen":personal_cost,"end_seconds":worker["vehicle_maintenance_end_seconds"]})
	return {"ok":true,"personal_cost_sen":personal_cost,"end_seconds":worker["vehicle_maintenance_end_seconds"]}

func train_worker(worker_id: String, training_id: String, cash_limit_sen: int = -1) -> Dictionary:
	var worker := worker_by_id(worker_id)
	var config: Dictionary = IDMFleetEconomyConfig.TRAINING.get(training_id, {})
	if worker.is_empty() or config.is_empty() or str(worker.get("employment_status", "active")) != "active":
		return {"ok":false, "error":"invalid_training"}
	if str(worker.get("status", "")) in ["delivering", "maintenance", "training"]:
		return {"ok":false, "error":"worker_busy"}
	var skill := str(config["skill"])
	if int(worker.get("skills", {}).get(skill, 0)) >= 5:
		return {"ok":false, "error":"training_cap_reached"}
	var cost := int(config["cost_sen"])
	if cash_sen < cost or (cash_limit_sen >= 0 and cash_limit_sen < cost):
		return {"ok":false, "error":"insufficient_funds"}
	var posting := _post_cash_transaction("training_%s_%s_%d" % [worker_id, training_id, int(simulation_seconds)], "training", [{"account":"training_expense", "side":"debit", "amount_sen":cost}, {"account":"cash", "side":"credit", "amount_sen":cost}], -cost)
	if not posting.get("ok", false):
		return posting
	worker["status"] = "training"
	worker["training_end_seconds"] = simulation_seconds + float(config["duration_seconds"])
	worker["active_training"] = {"id":training_id, "skill":skill, "started_seconds":simulation_seconds, "finish_seconds":worker["training_end_seconds"], "cost_sen":cost}
	_append_bounded(training_history, {"worker_id":worker_id, "training_id":training_id, "status":"in_progress", "started_seconds":simulation_seconds, "finish_seconds":worker["training_end_seconds"], "cost_sen":cost})
	return {"ok":true, "cash_delta_sen":-cost, "finish_seconds":worker["training_end_seconds"]}

func apply_performance_action(worker_id: String, action: String) -> Dictionary:
	var worker := worker_by_id(worker_id)
	if worker.is_empty() or str(worker.get("employment_status", "active")) != "active":
		return {"ok":false, "error":"worker_not_active"}
	if str(worker.get("status", "")) == "delivering":
		return {"ok":false, "error":"resolve_active_booking_first"}
	if action == "coach":
		worker["satisfaction"] = minf(100.0, float(worker.get("satisfaction", 75.0)) + 3.0)
		worker["reliability"] = minf(100.0, float(worker.get("reliability", 75.0)) + 1.0)
	elif action == "suspend":
		worker["status"] = "suspended"
		worker["online"] = false
	elif action == "reinstate":
		worker["status"] = "available" if is_worker_on_shift(worker, simulation_seconds) else "offline"
		worker["online"] = str(worker["status"]) == "available"
	elif action == "warn":
		worker["warning_count"] = int(worker.get("warning_count",0)) + 1
		worker["last_warning_seconds"] = simulation_seconds
		var warning_history: Array = worker.get("intervention_history", [])
		warning_history.append({"action":"warning", "simulation_seconds":simulation_seconds})
		worker["intervention_history"] = warning_history
	elif action == "improvement_plan":
		worker["improvement_plan"] = {"started_seconds":simulation_seconds,"review_seconds":simulation_seconds+604800.0,"baseline_reliability":float(worker.get("reliability",75.0)),"status":"active"}
		var plan_history: Array = worker.get("intervention_history", [])
		plan_history.append({"action":"improvement_plan", "simulation_seconds":simulation_seconds})
		worker["intervention_history"] = plan_history
	elif action == "terminate":
		worker["employment_status"] = "terminated"
		worker["status"] = "offline"
		worker["online"] = false
		if str(worker.get("workforce_type", "")) == "employee":
			var assigned_vehicle := vehicle_by_id(str(worker.get("vehicle_id", "")))
			if not assigned_vehicle.is_empty() and str(assigned_vehicle.get("assigned_worker_id", "")) == worker_id:
				assigned_vehicle["assigned_worker_id"] = ""
				assigned_vehicle["status"] = "available"
			worker["vehicle_id"] = ""
	else:
		return {"ok":false, "error":"unknown_intervention"}
	_emit("performance_action", worker_id, {"action":action})
	return {"ok":true, "worker":worker.duplicate(true)}

func advance_simulation(delta_seconds: float, current_riders: Array = []) -> Dictionary:
	if delta_seconds <= 0.0:
		return {"cash_delta_sen":0, "expense_sen":0, "events":[]}
	var start := simulation_seconds
	simulation_seconds += delta_seconds
	var cash_delta := 0
	var expenses := 0
	var fired_events: Array[Dictionary] = []
	while next_clock_event_seconds <= simulation_seconds:
		var event_time := next_clock_event_seconds
		next_clock_event_seconds += 3600.0
		for vehicle in vehicles:
			if str(vehicle.get("ownership", "")) == "leased" and str(vehicle.get("status", "")) != "lease_expired" and float(vehicle.get("lease_end_seconds", INF)) > 0.0 and float(vehicle.get("lease_end_seconds", INF)) <= event_time:
				var deposit := maxi(0, int(vehicle.get("lease_deposit_sen", 0)))
				if deposit > 0:
					var refund_posting := _post_cash_transaction("lease_deposit_refund_%s" % str(vehicle.get("id", "")), "vehicle_lease", [{"account":"cash", "side":"debit", "amount_sen":deposit}, {"account":"lease_deposit_asset", "side":"credit", "amount_sen":deposit}], deposit)
					if refund_posting.get("ok", false): vehicle["lease_deposit_sen"] = 0
				vehicle["status"] = "lease_expired"
				vehicle["lease_monthly_sen"] = 0
				var lease_worker := worker_by_id(str(vehicle.get("assigned_worker_id", "")))
				if not lease_worker.is_empty() and str(lease_worker.get("status", "")) != "delivering":
					lease_worker["status"] = "offline"
					lease_worker["online"] = false
				_emit("vehicle_lease_expired", str(vehicle.get("id", "")), {"deposit_refunded_sen":deposit,"simulation_seconds":event_time})
			if str(vehicle.get("status", "")) == "maintenance" and float(vehicle.get("maintenance_end_seconds", 0.0)) <= event_time:
				vehicle["condition"] = float(vehicle.get("maintenance_restore_condition", 100.0))
				if str(vehicle.get("maintenance_kind", "")) == "repair":
					vehicle["breakdown_hazard"] = 0.0
					vehicle["breakdown_hazard_threshold"] = -log(maxf(0.0001,1.0-rng.randf()))
				vehicle["maintenance_end_seconds"] = 0.0
				vehicle["maintenance_kind"] = ""
				vehicle["status"] = "available" if str(vehicle.get("assigned_worker_id", "")).is_empty() else "assigned"
				var assigned_worker := worker_by_id(str(vehicle.get("assigned_worker_id", "")))
				if not assigned_worker.is_empty() and str(assigned_worker.get("status", "")) == "maintenance":
					assigned_worker["status"] = "available" if bool(assigned_worker.get("online", true)) and is_worker_on_shift(assigned_worker,event_time) else "offline"
				_emit("maintenance_completed", str(vehicle.get("id", "")), {"condition":vehicle["condition"]})
		for worker in workers:
			var training_end := float(worker.get("training_end_seconds", 0.0))
			var partner_maintenance_end := float(worker.get("vehicle_maintenance_end_seconds", 0.0))
			if str(worker.get("workforce_type", "")) == "independent_partner" and str(worker.get("status", "")) == "maintenance" and partner_maintenance_end > 0.0 and partner_maintenance_end <= event_time:
				var history: Array = worker.get("maintenance_history", [])
				var last_service: Dictionary = history.back() if not history.is_empty() else {}
				var old_condition := float(worker.get("vehicle_condition", 100.0))
				worker["vehicle_condition"] = 100.0 if str(last_service.get("kind", "")) == "repair" else minf(100.0, old_condition + 15.0)
				if str(last_service.get("kind", "")) == "repair":
					worker["breakdown_hazard"] = 0.0
					worker["breakdown_hazard_threshold"] = -log(maxf(0.0001,1.0-rng.randf()))
				worker["vehicle_maintenance_end_seconds"] = 0.0
				worker["online"] = bool(worker.get("resume_after_maintenance", false))
				worker["status"] = "available" if bool(worker["online"]) else "offline"
				worker.erase("resume_after_maintenance")
				_emit("partner_maintenance_completed", str(worker.get("id", "")), {"condition":worker["vehicle_condition"]})
			elif str(worker.get("status", "")) == "training" and training_end > 0.0 and training_end <= event_time:
				var training: Dictionary = worker.get("active_training", {})
				var skill := str(training.get("skill", ""))
				if not skill.is_empty():
					worker["skills"][skill] = mini(5, int(worker.get("skills", {}).get(skill, 0)) + 1)
				worker["status"] = "available" if bool(worker.get("online", true)) and is_worker_on_shift(worker, event_time) else "offline"
				worker["training_end_seconds"] = 0.0
				worker.erase("active_training")
				for record in training_history:
					if str(record.get("worker_id", "")) == str(worker.get("id", "")) and str(record.get("status", "")) == "in_progress":
						record["status"] = "completed"
						record["completed_seconds"] = event_time
						break
				_emit("training_completed", str(worker.get("id", "")), {"skill":skill})
			elif float(worker.get("break_end_seconds", 0.0)) > 0.0 and float(worker["break_end_seconds"]) <= event_time:
				worker["break_end_seconds"] = 0.0
				if str(worker.get("status", "")) == "on_break":
					worker["online"] = bool(worker.get("resume_after_break", true))
					worker["status"] = "available" if bool(worker["online"]) and is_worker_on_shift(worker, event_time) else "offline"
					worker.erase("resume_after_break")
			elif str(worker.get("workforce_type", "")) == "independent_partner" and str(worker.get("employment_status", "active")) == "active" and str(worker.get("status", "")) not in ["delivering", "on_break", "training", "maintenance", "suspended"]:
				if str(worker.get("participation_preference", "auto")) == "auto":
					var participation_chance := clampf(0.32 + float(worker.get("satisfaction",75.0))*0.005 + float(policies.get("peak_incentive_sen",0))/20000.0,0.4,0.88)
					worker["online"] = rng.randf() <= participation_chance
				worker["status"] = "available" if bool(worker.get("online",true)) else "offline"
			elif str(worker.get("workforce_type", "")) == "employee" and str(worker.get("status", "")) not in ["delivering", "training", "maintenance", "suspended"]:
				var should_work := is_worker_on_shift(worker, event_time)
				var employee_vehicle := vehicle_by_id(str(worker.get("vehicle_id", "")))
				if employee_vehicle.is_empty() or str(employee_vehicle.get("status", "")) in ["lease_expired", "breakdown", "maintenance", "disposed"]: should_work = false
				worker["status"] = "available" if should_work else "offline"
				worker["online"] = should_work
				if should_work:
					worker["attendance"]["scheduled"] = int(worker["attendance"].get("scheduled", 0)) + 1
					worker["attendance"]["worked"] = int(worker["attendance"].get("worked", 0)) + 1
		for campaign in campaigns:
			if str(campaign.get("status", "")) == "active" and int(campaign.get("remaining_sen", 0)) > 0 and float(campaign.get("next_candidate_seconds", 0.0)) <= event_time:
				var candidate_result := generate_candidate(str(campaign["workforce_type"]), campaign["service_eligibility"], str(campaign.get("vehicle_type", "motorcycle")))
				if candidate_result.get("ok", false):
					var ad_spend := mini(5000, maxi(0, int(campaign.get("remaining_sen", 0))))
					if ad_spend > 0 and ledger.post_transaction("recruitment_ad_spend_%s_%d" % [str(campaign.get("id", "")), int(event_time)], COMPANY_ID, "recruitment", [{"account":"recruitment_advertising_expense", "side":"debit", "amount_sen":ad_spend}, {"account":"prepaid_recruitment_asset", "side":"credit", "amount_sen":ad_spend}], event_time):
						campaign["candidate_count"] = int(campaign.get("candidate_count", 0)) + 1
						campaign["remaining_sen"] = maxi(0, int(campaign["remaining_sen"]) - ad_spend)
						recruitment_budget_spent_sen += ad_spend
					var created_candidate_id := str(candidate_result["candidate"].get("id", ""))
					for created_candidate in candidates:
						if str(created_candidate.get("id", "")) == created_candidate_id:
							created_candidate["source"] = campaign["id"]
							break
				campaign["next_candidate_seconds"] = event_time + 21600.0
				if int(campaign["remaining_sen"]) <= 0:
					campaign["status"] = "completed"
		if event_time >= next_month_seconds:
			var monthly := _process_monthly_obligations(event_time)
			var monthly_cash_delta := int(monthly.get("cash_delta_sen", 0))
			cash_delta += monthly_cash_delta
			cash_sen += monthly_cash_delta
			expenses += int(monthly.get("expense_sen", 0))
			next_month_seconds += float(policies.get("employee_payroll_interval_seconds", 2592000.0))
		if event_time >= next_year_seconds:
			var annual := _process_annual_obligations(event_time)
			var annual_cash_delta := int(annual.get("cash_delta_sen", 0))
			cash_delta += annual_cash_delta
			cash_sen += annual_cash_delta
			expenses += int(annual.get("expense_sen", 0))
			next_year_seconds += 31536000.0
		# Calendared work stays bounded at one-hour simulation events rather than
		# scanning large rosters on every 0.1-second fixed gameplay tick.
		var bills_paid := _pay_accounts_payable(event_time)
		cash_delta += bills_paid
		cash_sen += bills_paid
		var payouts := _settle_due_compensation(event_time)
		var payout_cash_delta := int(payouts.get("cash_delta_sen", 0))
		cash_delta += payout_cash_delta
		cash_sen += payout_cash_delta
		if bool(policies.get("auto_maintenance_enabled", false)):
			var automatic := _run_automatic_maintenance(event_time)
			var maintenance_cash_delta := int(automatic.get("cash_delta_sen", 0))
			cash_delta += maintenance_cash_delta
			expenses += int(automatic.get("expense_sen", 0))
		if event_time >= next_performance_snapshot_seconds:
			_process_daily_workforce(event_time)
			next_performance_snapshot_seconds += 86400.0
	var changed_workers := workers
	for worker in changed_workers:
		if str(worker.get("status", "")) == "delivering":
			worker["utilization_seconds"] = float(worker.get("utilization_seconds", 0.0)) + delta_seconds
	for rider in current_riders:
		var worker := _worker_for_rider(int(rider.get("id", -1)))
		if not worker.is_empty() and str(worker.get("status", "")) in ["offline", "on_break", "maintenance", "training", "suspended"] and str(rider.get("status", "")) != "busy":
			rider["status"] = "offline"
		elif not worker.is_empty() and str(worker.get("status", "")) == "available" and str(rider.get("status", "")) == "offline":
			rider["status"] = "ready"
	return {"cash_delta_sen":cash_delta, "expense_sen":expenses, "events":fired_events, "elapsed_start":start, "elapsed_end":simulation_seconds}

func _process_daily_workforce(event_time: float) -> void:
	var active_count := 0
	var completed := 0
	var on_time := 0
	var ratings := 0.0
	var rating_count := 0
	for worker in workers:
		if str(worker.get("employment_status","active")) != "active": continue
		active_count += 1
		completed += int(worker.get("completed_jobs",0))
		on_time += int(worker.get("on_time_jobs",0))
		ratings += float(worker.get("rating_sum",0.0))
		rating_count += int(worker.get("rating_count",0))
		var average_rating := float(worker.get("rating_sum",0.0))/float(maxi(1,int(worker.get("rating_count",0))))
		var worker_snapshot := {"simulation_seconds":event_time,"completed_jobs":int(worker.get("completed_jobs",0)),"on_time_rate":float(worker.get("on_time_jobs",0))/float(maxi(1,int(worker.get("completed_jobs",0)))),"rating":average_rating,"reliability":float(worker.get("reliability",0.0)),"satisfaction":float(worker.get("satisfaction",0.0)),"contribution_sen":int(worker.get("company_contribution_sen",0))}
		var worker_history: Array = worker.get("performance_history",[])
		worker_history.append(worker_snapshot)
		while worker_history.size() > 30: worker_history.pop_front()
		worker["performance_history"] = worker_history
		var satisfaction := float(worker.get("satisfaction",75.0))
		if satisfaction < 40.0 and not bool(worker.get("retention_alert_active",false)):
			worker["retention_alert_active"] = true
			_emit("retention_alert",str(worker.get("id","")),{"satisfaction":satisfaction,"simulation_seconds":event_time})
		elif satisfaction >= 45.0 and bool(worker.get("retention_alert_active",false)):
			worker["retention_alert_active"] = false
			_emit("retention_alert_resolved",str(worker.get("id","")),{"satisfaction":satisfaction,"simulation_seconds":event_time})
		# Low satisfaction creates a small daily attrition probability; workers
		# already on a job are never removed mid-delivery.
		if str(worker.get("status","")) != "delivering":
			var resignation_chance := clampf((45.0-satisfaction)/45.0*float(policies.get("daily_resignation_probability",0.0015)),0.0,0.002)
			if rng.randf() < resignation_chance:
				worker["employment_status"] = "resigned"
				worker["status"] = "offline"
				worker["online"] = false
				if str(worker.get("workforce_type","")) == "employee":
					var assigned_vehicle := vehicle_by_id(str(worker.get("vehicle_id","")))
					if not assigned_vehicle.is_empty():
						assigned_vehicle["assigned_worker_id"] = ""
						assigned_vehicle["status"] = "available"
					worker["vehicle_id"] = ""
				_emit("worker_resigned",str(worker.get("id","")),{"simulation_seconds":event_time})
		var improvement: Dictionary = worker.get("improvement_plan",{})
		if str(improvement.get("status","")) == "active" and float(improvement.get("review_seconds",INF)) <= event_time:
			improvement["status"] = "met" if float(worker.get("reliability",0.0)) >= float(improvement.get("baseline_reliability",100.0)) else "not_met"
			improvement["reviewed_seconds"] = event_time
			worker["improvement_plan"] = improvement
	_append_bounded(performance_history,{"simulation_seconds":event_time,"active_workers":active_count,"completed_jobs":completed,"on_time_rate":float(on_time)/float(completed) if completed > 0 else 0.0,"average_rating":ratings/float(rating_count) if rating_count > 0 else 0.0,"cash_sen":cash_sen})

func _process_monthly_obligations(event_time: float) -> Dictionary:
	var expenses := 0
	var monthly_accounts := [
		["office_rent", int(policies.get("monthly_office_rent_sen", 0))],
		["platform_infrastructure", int(policies.get("monthly_platform_cost_sen", 0))],
	]
	for account in monthly_accounts:
		var amount := int(account[1])
		if amount > 0:
			_accrue_bill("monthly:%s:%d" % [account[0], int(event_time)], str(account[0]), amount, event_time)
			expenses += amount
	for worker in workers:
		if str(worker.get("workforce_type", "")) != "employee" or str(worker.get("employment_status", "active")) != "active":
			continue
		var base := maxi(0, int(worker.get("salary_sen", policies.get("employee_base_salary_sen", 230000))))
		var contribution := int(round(float(base) * float(policies.get("employer_contribution_bps", 1200)) / 10000.0))
		var amount := base + contribution
		worker["payroll_due_sen"] = int(worker.get("payroll_due_sen", 0)) + amount
		_accrue_bill("payroll:%s:%d" % [worker["id"], int(event_time)], "payroll", amount, event_time, str(worker["id"]))
		expenses += amount
		worker["next_payroll_seconds"] = event_time + float(policies.get("employee_payroll_interval_seconds", 2592000.0))
	for vehicle in vehicles:
		if str(vehicle.get("ownership", "")) == "disposed":
			continue
		var loan := int(vehicle.get("loan_principal_sen", 0))
		if loan > 0:
			var interest := int(round(float(loan) * float(vehicle.get("annual_interest_bps", 1200)) / 120000.0))
			var principal_due := mini(loan, maxi(0, int(vehicle.get("monthly_payment_sen", 0)) - interest))
			if interest > 0:
				_accrue_bill("vehicle_interest:%s:%d" % [vehicle["id"], int(event_time)], "financing_interest", interest, event_time)
				expenses += interest
			if principal_due > 0:
				_append_bounded(bills, {"id":"vehicle_principal:%s:%d" % [vehicle["id"],int(event_time)], "source_id":str(vehicle["id"]), "account":"vehicle_loan", "amount_sen":principal_due, "due_seconds":event_time, "status":"due"})
		if int(vehicle.get("lease_monthly_sen", 0)) > 0 and float(vehicle.get("lease_end_seconds", 0.0)) > event_time:
			var lease := int(vehicle["lease_monthly_sen"])
			_accrue_bill("lease:%s:%d" % [vehicle["id"], int(event_time)], "vehicle_lease_expense", lease, event_time)
			expenses += lease
		var depreciation := int(round(float(vehicle.get("book_value_sen", 0)) * 0.02))
		if depreciation > 0:
			vehicle["book_value_sen"] = maxi(0, int(vehicle["book_value_sen"]) - depreciation)
			_accrue_bill("depreciation:%s:%d" % [vehicle["id"], int(event_time)], "vehicle_depreciation", depreciation, event_time, "", true)
			expenses += depreciation
	return {"cash_delta_sen":0, "expense_sen":expenses}

func _process_annual_obligations(event_time: float) -> Dictionary:
	var expenses := 0
	var insurable_vehicle_count := 0
	for vehicle in vehicles:
		if str(vehicle.get("ownership", "")) in ["company_owned", "leased"] and str(vehicle.get("status", "")) != "disposed":
			insurable_vehicle_count += 1
	for account in [["insurance",int(policies.get("annual_insurance_sen",85000))*insurable_vehicle_count],["road_tax",int(policies.get("annual_road_tax_sen",35000))*insurable_vehicle_count]]:
		var amount := int(account[1])
		if amount > 0:
			_accrue_bill("annual:%s:%d" % [account[0],int(event_time)], str(account[0]), amount, event_time)
			expenses += amount
	var taxable_profit := int(_income_statement_from_index(tax_period_ledger_index).get("net_profit_sen",0))
	var tax := int(round(float(maxi(0,taxable_profit))*float(policies.get("simulated_business_tax_bps",2400))/10000.0))
	if tax > 0 and _accrue_bill("annual:simulated_tax:%d" % int(event_time),"income_tax_expense",tax,event_time): expenses += tax
	tax_period_ledger_index = ledger.entries.size()
	return {"cash_delta_sen":0, "expense_sen":expenses}

func _income_statement_from_index(start_index: int) -> Dictionary:
	var revenue := 0
	var expense := 0
	for index in range(clampi(start_index,0,ledger.entries.size()),ledger.entries.size()):
		var entry: Dictionary = ledger.entries[index]
		var account := str(entry.get("account",""))
		var amount := int(entry.get("amount_sen",0))
		var side := str(entry.get("side",""))
		if account.ends_with("revenue") or account.ends_with("_gain"):
			revenue += amount if side == "credit" else -amount
		elif account.ends_with("expense") or account.ends_with("_loss") or account in ["fuel_expense","office_rent","platform_infrastructure","insurance","road_tax","financing_interest","vehicle_lease_expense","vehicle_depreciation"]:
			expense += amount if side == "debit" else -amount
	return {"revenue_sen":revenue,"expense_sen":expense,"net_profit_sen":revenue-expense}

func _accrue_bill(event_id: String, account: String, amount: int, due_seconds: float, worker_id: String = "", non_cash: bool = false) -> bool:
	if amount <= 0 or ledger.transaction_is_posted(event_id):
		return false
	var expense_account := "payroll_expense" if account == "payroll" else account
	var lines: Array[Dictionary] = [{"account":expense_account, "side":"debit", "amount_sen":amount}, {"account":"payroll_payable" if account == "payroll" else "accounts_payable", "side":"credit", "amount_sen":amount}]
	if non_cash:
		lines[1]["account"] = "accumulated_depreciation"
	if not ledger.post_transaction(event_id, COMPANY_ID, event_id, lines, due_seconds):
		return false
	if not non_cash:
		bills.append({"id":event_id, "source_id":event_id, "worker_id":worker_id, "account":account, "amount_sen":amount, "due_seconds":due_seconds, "status":"due"})
	return true

func _pay_accounts_payable(now_seconds: float) -> int:
	var cash_out := 0
	for bill in bills:
		if str(bill.get("status", "")) != "due" or float(bill.get("due_seconds", 0.0)) > now_seconds or cash_sen - cash_out < int(bill.get("amount_sen", 0)):
			continue
		var amount := int(bill["amount_sen"])
		var bill_account := str(bill.get("account", ""))
		var liability := "payroll_payable" if bill_account == "payroll" else "vehicle_loan" if bill_account == "vehicle_loan" else "accounts_payable"
		var txid := "bill_settlement:%s" % str(bill["id"])
		var lines: Array[Dictionary] = [{"account":liability, "side":"debit", "amount_sen":amount}, {"account":"cash", "side":"credit", "amount_sen":amount}]
		if ledger.post_transaction(txid, COMPANY_ID, str(bill["id"]), lines, now_seconds):
			cash_out += amount
			bill["status"] = "paid"
			bill["paid_seconds"] = now_seconds
			if bill_account == "vehicle_loan":
				var financed_vehicle := vehicle_by_id(str(bill.get("source_id", "")))
				if not financed_vehicle.is_empty(): financed_vehicle["loan_principal_sen"] = maxi(0,int(financed_vehicle.get("loan_principal_sen",0))-amount)
			if not str(bill.get("worker_id", "")).is_empty():
				var worker := worker_by_id(str(bill["worker_id"]))
				if not worker.is_empty(): worker["payroll_due_sen"] = maxi(0, int(worker.get("payroll_due_sen", 0)) - amount)
				var worker_bill := ""
				if not worker.is_empty(): worker_bill = str(worker.get("id", ""))
			if bill["account"] == "payroll":
				_append_bounded(events, {"event_id":txid, "type":"payroll_paid", "worker_id":bill.get("worker_id", ""), "amount_sen":amount, "simulation_seconds":now_seconds})
			var event_type := "vehicle_principal" if bill_account == "vehicle_loan" else "payroll" if bill_account == "payroll" else "bill_settlement"
			_append_bounded(events, {"event_id":txid, "type":event_type, "source_id":bill_account, "cash_delta_sen":-amount, "amount_sen":amount, "simulation_seconds":now_seconds})
	return -cash_out

func _settle_due_compensation(now_seconds: float) -> Dictionary:
	var due := 0
	for worker in workers:
		if str(worker.get("workforce_type", "")) == "independent_partner" and int(worker.get("pending_partner_sen", 0)) > 0 and float(worker.get("next_payout_seconds", now_seconds + 1.0)) <= now_seconds:
			due += int(worker["pending_partner_sen"])
	if due <= 0 or cash_sen < due:
		return {"cash_delta_sen":0}
	var lines: Array[Dictionary] = [{"account":"partner_payable", "side":"debit", "amount_sen":due}, {"account":"cash", "side":"credit", "amount_sen":due}]
	var txid := "partner_settlement_%d" % int(now_seconds)
	if not ledger.post_transaction(txid, COMPANY_ID, "partner_batch", lines, now_seconds):
		return {"cash_delta_sen":0}
	for worker in workers:
		if str(worker.get("workforce_type", "")) == "independent_partner" and int(worker.get("pending_partner_sen", 0)) > 0 and float(worker.get("next_payout_seconds", now_seconds + 1.0)) <= now_seconds:
			worker["pending_partner_sen"] = 0
			worker["next_payout_seconds"] = now_seconds + float(policies.get("partner_payout_interval_seconds", 604800.0))
	_append_bounded(events, {"event_id":txid, "type":"partner_payout", "amount_sen":due, "cash_delta_sen":-due, "simulation_seconds":now_seconds})
	return {"cash_delta_sen":-due, "paid_sen":due}

func _run_automatic_maintenance(now_seconds: float) -> Dictionary:
	var active := 0
	for vehicle in vehicles:
		if vehicle.get("status", "") == "maintenance": active += 1
	var capacity := maxi(0,int(policies.get("workshop_capacity",3)))
	var budget := maxi(0,int(policies.get("maintenance_budget_sen",0)))
	var spent := 0
	for vehicle in vehicles:
		if active >= capacity or vehicle.get("ownership","") not in ["company_owned","leased"] or vehicle.get("status","") in ["delivering","maintenance","disposed"]: continue
		var condition_due := float(vehicle.get("condition",100.0)) <= float(policies.get("maintenance_threshold",45.0))
		var broken := str(vehicle.get("status", "")) == "breakdown"
		if not condition_due and not bool(vehicle.get("scheduled_service_due",false)) and not broken: continue
		var kind := "repair" if broken or (condition_due and float(vehicle.get("condition",100.0)) < 25.0) else "routine"
		var result := start_vehicle_maintenance(str(vehicle.get("id","")),kind,mini(cash_sen,maxi(0,budget-spent)))
		if result.get("ok",false):
			spent += int(result.get("cost_sen",0))
			active += 1
			_emit("automatic_maintenance_started",str(vehicle.get("id","")),{"kind":kind,"cost_sen":result.get("cost_sen",0),"time":now_seconds})
	return {"cash_delta_sen":-spent,"expense_sen":spent}

func _post_cash_transaction(transaction_id: String, source_id: String, lines: Array[Dictionary], cash_delta: int) -> Dictionary:
	if ledger.transaction_is_posted(transaction_id):
		return {"ok":false, "error":"duplicate_transaction"}
	if cash_sen + cash_delta < 0:
		return {"ok":false, "error":"insufficient_funds", "required_sen":-cash_delta, "available_sen":cash_sen}
	if not ledger.post_transaction(transaction_id, COMPANY_ID, source_id, lines, simulation_seconds):
		return {"ok":false, "error":"invalid_or_unbalanced_transaction"}
	cash_sen += cash_delta
	if cash_delta != 0:
		_append_bounded(events, {"event_id":transaction_id, "type":source_id, "cash_delta_sen":cash_delta, "simulation_seconds":simulation_seconds})
	return {"ok":true, "cash_delta_sen":cash_delta}

func update_policy(key: String, value: Variant) -> bool:
	if not policies.has(key):
		return false
	if key == "partner_share_bps":
		policies[key] = clampi(int(value), 5000, 9500)
	elif key == "peak_incentive_sen":
		policies[key] = clampi(int(value), 0, 5000)
	elif key == "performance_bonus_sen" or key == "employee_delivery_incentive_sen":
		policies[key] = clampi(int(value), 0, 2000)
	elif key == "fuel_price_sen_per_litre":
		policies[key] = clampi(int(value), 100, 500)
	elif key == "maintenance_budget_sen" or key == "marketing_budget_sen":
		policies[key] = maxi(0, int(value))
	elif key == "maintenance_threshold":
		policies[key] = clampf(float(value), 20.0, 80.0)
	elif key == "employee_base_salary_sen":
		policies[key] = clampi(int(value), 150000, 1000000)
	elif key == "employer_contribution_bps":
		policies[key] = clampi(int(value), 0, 3000)
	elif key == "partner_payout_interval_seconds":
		var interval := float(value)
		if interval not in [604800.0, 1209600.0]: return false
		policies[key] = interval
	elif key == "employee_payroll_interval_seconds":
		var interval := float(value)
		if interval not in [604800.0, 2592000.0]: return false
		policies[key] = interval
	elif key in ["monthly_office_rent_sen", "monthly_platform_cost_sen", "annual_insurance_sen", "annual_road_tax_sen"]:
		policies[key] = clampi(int(value), 0, 10000000)
	elif key == "workshop_capacity":
		policies[key] = clampi(int(value), 1, 20)
	elif key == "simulated_business_tax_bps":
		policies[key] = clampi(int(value),0,3000)
	else:
		return false
	return true

func workforce_summary() -> Dictionary:
	var partners := 0
	var employees := 0
	var available := 0
	var busy := 0
	var restricted := 0
	for worker in workers:
		if str(worker.get("employment_status", "active")) != "active": continue
		if worker["workforce_type"] == "employee": employees += 1
		else: partners += 1
		if worker["status"] == "available": available += 1
		elif worker["status"] == "delivering": busy += 1
		else: restricted += 1
	var available_vehicles := 0
	var maintenance_vehicles := 0
	for vehicle in vehicles:
		if str(vehicle.get("ownership", "")) in ["company_owned", "leased"] and str(vehicle.get("status", "")) not in ["disposed"]:
			if vehicle["status"] == "maintenance" or vehicle["status"] == "breakdown": maintenance_vehicles += 1
			elif str(vehicle.get("assigned_worker_id", "")).is_empty(): available_vehicles += 1
	return {"partners":partners, "employees":employees, "total":partners+employees, "available":available, "busy":busy, "restricted":restricted, "company_vehicles":vehicles.size(), "available_vehicles":available_vehicles, "maintenance_vehicles":maintenance_vehicles}

func performance_summary(worker_id: String = "") -> Dictionary:
	var selected: Array[Dictionary] = []
	if worker_id.is_empty(): selected = workers.duplicate()
	else:
		var single := worker_by_id(worker_id)
		if not single.is_empty(): selected.append(single)
	var jobs := 0
	var on_time := 0
	var accepted := 0
	var offers := 0
	var rating_total := 0.0
	var rating_count := 0
	var distance := 0.0
	var earnings := 0
	var contribution := 0
	var utilization := 0.0
	var hours_worked := 0.0
	for worker in selected:
		jobs += int(worker.get("completed_jobs", 0))
		on_time += int(worker.get("on_time_jobs", 0))
		accepted += int(worker.get("accepted_offers", 0))
		offers += int(worker.get("offered_jobs", 0))
		rating_total += float(worker.get("rating_sum", 0.0))
		rating_count += int(worker.get("rating_count", 0))
		distance += float(worker.get("distance_km", 0.0))
		earnings += int(worker.get("gross_earnings_sen", 0)) + int(worker.get("incentive_earnings_sen", 0))
		contribution += int(worker.get("company_contribution_sen", 0))
		utilization += float(worker.get("utilization_seconds", 0.0))	
		hours_worked += float(worker.get("utilization_seconds",0.0))/3600.0
	return {"workers":selected.size(), "completed_jobs":jobs, "on_time_rate":float(on_time)/float(jobs) if jobs>0 else 0.0, "acceptance_rate":float(accepted)/float(offers) if offers>0 else 0.0, "average_rating":rating_total/float(rating_count) if rating_count>0 else 0.0, "distance_km":distance, "partner_gross_earnings_sen":earnings, "company_contribution_sen":contribution, "utilization_seconds":utilization, "deliveries_per_working_hour":float(jobs)/hours_worked if hours_worked > 0.0 else 0.0}

func income_statement() -> Dictionary:
	var revenue := 0
	var expense := 0
	for entry in ledger.entries:
		var account := str(entry.get("account", ""))
		var amount := int(entry.get("amount_sen", 0))
		var side := str(entry.get("side", ""))
		if account.ends_with("revenue") or account.ends_with("_gain"):
			revenue += amount if side == "credit" else -amount
		elif account.ends_with("expense") or account.ends_with("_loss") or account in ["fuel_expense", "office_rent", "platform_infrastructure", "insurance", "road_tax", "financing_interest", "vehicle_lease_expense", "vehicle_depreciation"]:
			expense += amount if side == "debit" else -amount
	var gross_booking_value := 0
	for entry in ledger.entries:
		if str(entry.get("source_id", "")) == "booking" and str(entry.get("account", "")) in ["cash", "merchant_receivable"] and str(entry.get("side", "")) == "debit": gross_booking_value += int(entry.get("amount_sen", 0))
	return {"revenue_sen":revenue, "expense_sen":expense, "net_profit_sen":revenue-expense, "gross_booking_value_sen":gross_booking_value, "partner_payout_sen":_account_credit_balance("partner_payable"), "operating_expenses_sen":expense}

func income_statement_for_period(period_seconds: float = 0.0) -> Dictionary:
	var cutoff := maxf(0.0, simulation_seconds - period_seconds) if period_seconds > 0.0 else 0.0
	var revenue := 0
	var expenses := 0
	var gross_booking_value := 0
	for entry in ledger.entries:
		if float(entry.get("simulation_seconds", 0.0)) < cutoff: continue
		var account := str(entry.get("account", ""))
		var amount := int(entry.get("amount_sen", 0))
		var side := str(entry.get("side", ""))
		if account.ends_with("revenue") or account.ends_with("_gain"):
			revenue += amount if side == "credit" else -amount
		elif account.ends_with("expense") or account.ends_with("_loss") or account in ["fuel_expense", "office_rent", "platform_infrastructure", "insurance", "road_tax", "financing_interest", "vehicle_lease_expense", "vehicle_depreciation"]:
			expenses += amount if side == "debit" else -amount
		if str(entry.get("source_id", "")) == "booking" and account in ["cash", "merchant_receivable"] and side == "debit": gross_booking_value += amount
	return {"period_start_seconds":cutoff, "period_end_seconds":simulation_seconds, "revenue_sen":revenue, "expense_sen":expenses, "net_profit_sen":revenue-expenses, "gross_booking_value_sen":gross_booking_value}

func settle_merchant_receivable(booking_id: int, amount_sen: int, due_seconds: float, cash_limit_sen: int = -1) -> Dictionary:
	var transaction_id := "merchant_settlement_%d" % booking_id
	if booking_id < 0 or amount_sen <= 0 or ledger.transaction_is_posted(transaction_id):
		return {"ok":false,"error":"duplicate_or_invalid_settlement"}
	if simulation_seconds + 0.0001 < due_seconds:
		return {"ok":false,"error":"not_yet_due","due_seconds":due_seconds}
	return _post_cash_transaction(transaction_id,"merchant_receivable_settlement",[
		{"account":"cash","side":"debit","amount_sen":amount_sen},
		{"account":"merchant_receivable","side":"credit","amount_sen":amount_sen},
	],amount_sen)

func pay_service_activation(service_id: String, amount_sen: int, cash_limit_sen: int = -1) -> Dictionary:
	if service_id.is_empty() or amount_sen < 0: return {"ok":false,"error":"invalid_service_activation"}
	if amount_sen == 0: return {"ok":true,"cash_delta_sen":0}
	var available := cash_sen if cash_limit_sen < 0 else mini(cash_sen, cash_limit_sen)
	if available < amount_sen: return {"ok":false,"error":"insufficient_funds","required_sen":amount_sen,"available_sen":available}
	return _post_cash_transaction("service_activation_%s" % service_id,"service_activation",[
		{"account":"service_activation_expense","side":"debit","amount_sen":amount_sen},
		{"account":"cash","side":"credit","amount_sen":amount_sen},
	],-amount_sen)

func transaction_history(limit: int = 20, before_index: int = -1) -> Array[Dictionary]:
	var end_index := ledger.entries.size() if before_index < 0 else clampi(before_index, 0, ledger.entries.size())
	var grouped: Dictionary = {}
	var order: Array[String] = []
	for index in range(end_index - 1, -1, -1):
		var entry: Dictionary = ledger.entries[index]
		var transaction_id := str(entry.get("transaction_id", ""))
		if not grouped.has(transaction_id):
			grouped[transaction_id] = {"transaction_id":transaction_id, "source_id":str(entry.get("source_id", "")), "simulation_seconds":float(entry.get("simulation_seconds", 0.0)), "debits_sen":0, "credits_sen":0, "lines":[]}
			order.append(transaction_id)
		var tx: Dictionary = grouped[transaction_id]
		var amount := int(entry.get("amount_sen", 0))
		if str(entry.get("side", "")) == "debit": tx["debits_sen"] = int(tx["debits_sen"]) + amount
		else: tx["credits_sen"] = int(tx["credits_sen"]) + amount
		tx["lines"].append(entry.duplicate(true))
	var result: Array[Dictionary] = []
	for transaction_id in order:
		result.append(grouped[transaction_id])
		if result.size() >= maxi(1, limit): break
	return result

func transaction_history_page(limit: int = 8, page: int = 0) -> Dictionary:
	var page_size := maxi(1,limit)
	var page_index := maxi(0,page)
	var grouped: Dictionary = {}
	var transactions: Array[Dictionary] = []
	var seen: Dictionary = {}
	for index in range(ledger.entries.size()-1,-1,-1):
		var entry: Dictionary = ledger.entries[index]
		var transaction_id := str(entry.get("transaction_id",""))
		if not seen.has(transaction_id):
			seen[transaction_id] = true
			grouped[transaction_id] = {"transaction_id":transaction_id,"source_id":str(entry.get("source_id","")),"simulation_seconds":float(entry.get("simulation_seconds",0.0)),"debits_sen":0,"credits_sen":0,"lines":[]}
		var transaction: Dictionary = grouped[transaction_id]
		var amount := int(entry.get("amount_sen",0))
		if str(entry.get("side","")) == "debit": transaction["debits_sen"] = int(transaction["debits_sen"])+amount
		else: transaction["credits_sen"] = int(transaction["credits_sen"])+amount
		transaction["lines"].append(entry.duplicate(true))
	var offset := page_index*page_size
	var transaction_number := 0
	for index in range(ledger.entries.size()-1,-1,-1):
		var transaction_id := str(ledger.entries[index].get("transaction_id",""))
		if not grouped.has(transaction_id): continue
		if transaction_number >= offset and transactions.size() < page_size:
			transactions.append(grouped[transaction_id])
		grouped.erase(transaction_id)
		transaction_number += 1
	return {"items":transactions,"page":page_index,"page_size":page_size,"transaction_count":seen.size(),"page_count":maxi(1,int(ceil(float(seen.size())/float(page_size))))}

func balance_sheet() -> Dictionary:
	var assets := max_i(0, ledger.account_balance_sen("cash")) + max_i(0, ledger.account_balance_sen("prepaid_recruitment_asset")) + _account_debit_balance("merchant_receivable")
	var vehicle_assets := 0
	for vehicle in vehicles:
		if str(vehicle.get("ownership", "")) in ["company_owned", "disposed"]:
			var book_value := int(vehicle.get("book_value_sen", 0)) if vehicle.get("ownership") == "company_owned" else 0
			assets += book_value
			vehicle_assets += book_value
		if str(vehicle.get("ownership", "")) == "leased":
			var deposit := int(vehicle.get("lease_deposit_sen", 0))
			assets += deposit
			vehicle_assets += deposit
	var liabilities := _account_credit_balance("partner_payable") + _account_credit_balance("payroll_payable") + _account_credit_balance("accounts_payable") + _account_credit_balance("vehicle_loan")
	var equity := _account_credit_balance("opening_equity") + int(income_statement().get("net_profit_sen",0))
	return {"assets_sen":assets, "liabilities_sen":liabilities, "equity_sen":equity, "balanced":assets == liabilities + equity, "cash_sen":max_i(0, ledger.account_balance_sen("cash")), "vehicles_sen":vehicle_assets, "prepaid_recruitment_sen":max_i(0,ledger.account_balance_sen("prepaid_recruitment_asset")), "liabilities_due_sen":_bills_due_total()}

func cash_flow_statement() -> Dictionary:
	# Derive cash movement from the complete journal, not the bounded UI event
	# list, so a long-running save remains reconciled after old events roll off.
	var transaction_cash: Dictionary = {}
	var transaction_accounts: Dictionary = {}
	var transaction_sources: Dictionary = {}
	for entry in ledger.entries:
		var transaction_id := str(entry.get("transaction_id", ""))
		if not transaction_cash.has(transaction_id):
			transaction_cash[transaction_id] = 0
			transaction_accounts[transaction_id] = []
			transaction_sources[transaction_id] = str(entry.get("source_id", ""))
		var account := str(entry.get("account", ""))
		if account == "cash":
			var amount := int(entry.get("amount_sen", 0))
			transaction_cash[transaction_id] += amount if str(entry.get("side", "")) == "debit" else -amount
		if account not in transaction_accounts[transaction_id]:
			transaction_accounts[transaction_id].append(account)
	var net_cash := 0
	var opening := 0
	var operating := 0
	var investing := 0
	var financing := 0
	for transaction_id in transaction_cash:
		var delta := int(transaction_cash[transaction_id])
		net_cash += delta
		var source := str(transaction_sources[transaction_id])
		if source in ["opening_balance", "legacy_save"]:
			opening += delta
		elif source in ["vehicle_acquisition", "vehicle_disposal"]:
			investing += delta
		elif "vehicle_loan" in transaction_accounts[transaction_id]:
			financing += delta
		else: operating += delta
	var closing := maxi(0, int(ledger.account_balance_sen("cash")))
	var classified_net := operating + investing + financing
	return {"opening_cash_sen":opening, "operating_sen":operating, "investing_sen":investing, "financing_sen":financing, "net_change_sen":classified_net, "closing_cash_sen":closing, "reconciled":opening+classified_net==closing and net_cash==opening+classified_net}

func cash_flow_for_period(period_seconds: float = 0.0) -> Dictionary:
	var cutoff := maxf(0.0, simulation_seconds - period_seconds) if period_seconds > 0.0 else 0.0
	var cash_by_tx: Dictionary = {}
	var accounts_by_tx: Dictionary = {}
	var sources_by_tx: Dictionary = {}
	var times_by_tx: Dictionary = {}
	for entry in ledger.entries:
		var transaction_id := str(entry.get("transaction_id", ""))
		if not cash_by_tx.has(transaction_id):
			cash_by_tx[transaction_id] = 0
			accounts_by_tx[transaction_id] = []
			sources_by_tx[transaction_id] = str(entry.get("source_id", ""))
			times_by_tx[transaction_id] = float(entry.get("simulation_seconds", 0.0))
		var account := str(entry.get("account", ""))
		if account == "cash":
			var amount := int(entry.get("amount_sen", 0))
			cash_by_tx[transaction_id] += amount if str(entry.get("side", "")) == "debit" else -amount
		if account not in accounts_by_tx[transaction_id]: accounts_by_tx[transaction_id].append(account)
	var opening := 0
	var operating := 0
	var investing := 0
	var financing := 0
	for transaction_id in cash_by_tx:
		var change := int(cash_by_tx[transaction_id])
		var timestamp := float(times_by_tx[transaction_id])
		if timestamp < cutoff:
			opening += change
			continue
		var source := str(sources_by_tx[transaction_id])
		if source in ["vehicle_acquisition", "vehicle_disposal"]: investing += change
		elif "vehicle_loan" in accounts_by_tx[transaction_id]: financing += change
		else: operating += change
	var movement := operating + investing + financing
	var closing := opening + movement
	return {"period_start_seconds":cutoff, "period_end_seconds":simulation_seconds, "opening_cash_sen":opening, "operating_sen":operating, "investing_sen":investing, "financing_sen":financing, "net_change_sen":movement, "closing_cash_sen":closing, "reconciled":opening + movement == closing and closing == int(ledger.account_balance_sen("cash"))}

func upcoming_expenses() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for bill in bills:
		if str(bill.get("status", "")) == "due": result.append(bill.duplicate(true))
	for vehicle in vehicles:
		if int(vehicle.get("loan_principal_sen", 0)) > 0:
			result.append({"id":"forecast:loan:%s" % vehicle["id"], "account":"vehicle_loan", "amount_sen":int(vehicle.get("monthly_payment_sen", 0)), "due_seconds":next_month_seconds, "status":"forecast"})
		elif int(vehicle.get("lease_monthly_sen", 0)) > 0 and float(vehicle.get("lease_end_seconds", 0.0)) > simulation_seconds:
			result.append({"id":"forecast:lease:%s" % vehicle["id"], "account":"vehicle_lease_expense", "amount_sen":int(vehicle["lease_monthly_sen"]), "due_seconds":next_month_seconds, "status":"forecast"})
	return result

func _account_debit_balance(account: String) -> int:
	var amount := 0
	for entry in ledger.entries:
		if str(entry.get("account", "")) != account: continue
		amount += int(entry.get("amount_sen", 0)) if str(entry.get("side", "")) == "debit" else -int(entry.get("amount_sen", 0))
	return maxi(0, amount)

func _account_credit_balance(account: String) -> int:
	var amount := 0
	for entry in ledger.entries:
		if str(entry.get("account", "")) != account: continue
		amount += int(entry.get("amount_sen", 0)) if str(entry.get("side", "")) == "credit" else -int(entry.get("amount_sen", 0))
	return maxi(0, amount)

func _bills_due_total() -> int:
	var total := 0
	for bill in bills:
		if str(bill.get("status", "")) == "due": total += int(bill.get("amount_sen", 0))
	return total

func _event_total(key: String) -> int:
	var total := 0
	for event in events: total += int(event.get(key, 0))
	return total

func _emit(event_type: String, source_id: String, details: Dictionary) -> void:
	var id := "%s:%s:%d" % [event_type, source_id, int(simulation_seconds)]
	if events.any(func(item: Dictionary) -> bool: return str(item.get("event_id", "")) == id): return
	var entry := {"event_id":id, "type":event_type, "source_id":source_id, "simulation_seconds":simulation_seconds}
	for key in details: entry[key] = details[key]
	_append_bounded(events, entry)

func _append_bounded(target: Array, entry: Dictionary) -> void:
	target.append(entry)
	if target.size() > MAX_HISTORY:
		target.pop_front()

func max_i(a: int, b: int) -> int:
	return maxi(a,b)
