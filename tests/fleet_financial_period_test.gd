extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	var service := IDMFleetWorkforceService.new()
	service.begin_new_session([{"id":1,"status":"ready","vehicle_type":"motorcycle","capacity":8.0,"service_eligibility":["parcel_logistics"]}],100000.0,19)
	var rider := {"id":1,"vehicle_type":"motorcycle","capacity":8.0}
	service.simulation_seconds = 0.0
	var first := service.record_completed_booking({"id":1,"payout":50.0,"service_type":"parcel_logistics"},rider,10.0)
	service.simulation_seconds = 86401.0
	var second := service.record_completed_booking({"id":2,"payout":100.0,"service_type":"parcel_logistics"},rider,20.0)
	_check(first.ok and second.ok,"bookings post to the timestamped ledger")
	var all_period := service.income_statement_for_period()
	var recent_period := service.income_statement_for_period(86400.0)
	_check(all_period.revenue_sen == 3000 and all_period.gross_booking_value_sen == 15000,"all-history Income Statement includes both bookings and gross value")
	_check(recent_period.revenue_sen == 2000 and recent_period.gross_booking_value_sen == 10000,"rolling Income Statement excludes transactions before its simulation-time window")
	var recent_cash := service.cash_flow_for_period(86400.0)
	_check(recent_cash.reconciled and recent_cash.opening_cash_sen > 0 and recent_cash.net_change_sen == 10000,"period Cash Flow separates opening cash from recent cash movement")
	_check(recent_cash.closing_cash_sen == service.cash_sen,"period Cash Flow closes to authoritative company cash")
	var history := service.transaction_history(10)
	_check(history.size() >= 3 and float(history[0].simulation_seconds) >= float(history[1].simulation_seconds),"transaction history returns recent journal transactions first")
	var v1_payload := service.to_save()
	v1_payload["schema_version"] = 1
	for entry in v1_payload.ledger_entries: entry.erase("simulation_seconds")
	var migrated := IDMFleetWorkforceService.new()
	_check(migrated.restore_or_migrate(v1_payload,[],float(service.cash_sen)/100.0,19),"schema 1 workforce save migrates to timestamp-capable schema 2")
	_check(migrated.income_statement_for_period().revenue_sen == all_period.revenue_sen,"migration preserves legacy journal totals")
	_check(float(migrated.ledger.entries[0].simulation_seconds) == 0.0,"legacy transaction times remain explicitly unknown at simulation start")
	_check(service.balance_sheet().balanced and service.ledger.journal_is_balanced(),"period reports preserve balanced accounting")
	print("FLEET FINANCIAL PERIOD: %d passed, %d failed" % [passed,failed])
	quit(1 if failed else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + label)
	else:
		failed += 1
		printerr("FAIL: " + label)
