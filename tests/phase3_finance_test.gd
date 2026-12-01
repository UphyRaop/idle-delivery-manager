extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	var fleet := IDMFleetWorkforceService.new()
	var riders: Array[Dictionary] = [{"id":1,"status":"busy","order_id":7,"vehicle_type":"motorcycle","capacity":8.0,"service_eligibility":["parcel_logistics","merchant_delivery"]}]
	fleet.begin_new_session(riders,100000.0,123)
	var booking := {"id":7,"payout":20.0,"service_type":"merchant_delivery","route_distance_km":5.0,"customer_rating":4.7,"delivered_on_time":true}
	var result := fleet.record_completed_booking(booking,riders[0],5.0,5.0,true)
	_check(result.ok and int(result.cash_delta_sen) == 0,"merchant completion recognizes revenue and partner liability without immediate cash")
	_check(fleet.balance_sheet().balanced and fleet.ledger.journal_is_balanced(),"merchant earned revenue maintains balanced accounting")
	var duplicate := fleet.record_completed_booking(booking,riders[0],5.0,5.0,true)
	_check(not duplicate.ok,"replaying a completed booking cannot duplicate revenue or payout")
	var service := IDMServiceManagementService.new()
	service.begin_new_session("parcel_logistics",1)
	var merchant := service.add_merchant("Test Merchant")
	var contract := service.create_contract(str(merchant.merchant.id),"merchant_delivery",2000,0,1,0,86400,3600)
	var due := 3600.0
	var invoice := service.add_receivable({"id":7,"contract_id":contract.contract.id,"merchant_id":merchant.merchant.id,"service_type":"merchant_delivery"},2000,due)
	_check(invoice.ok,"merchant booking creates one outstanding customer receivable")
	fleet.simulation_seconds = due
	var settlement := fleet.settle_merchant_receivable(7,2000,due)
	_check(settlement.ok and int(settlement.cash_delta_sen) == 2000,"due merchant invoice transfers receivable into cash")
	_check(service.record_receivable_settled(7) and not service.record_receivable_settled(7),"receivable settles once only")
	_check(fleet.balance_sheet().balanced and fleet.cash_flow_statement().reconciled,"cash flow and balance sheet reconcile after collection")
	var payload := fleet.to_save()
	var restored := IDMFleetWorkforceService.new()
	_check(restored.restore_or_migrate(payload,riders,float(fleet.cash_sen)/100.0,123),"ledger containing new service events persists across load")
	_check(restored.balance_sheet().balanced and restored.ledger.journal_is_balanced(),"restored service financial records remain balanced")
	print("PHASE 3 FINANCE RESULT: %d passed, %d failed" % [passed,failed])
	quit(1 if failed else 0)

func _check(value: bool, label: String) -> void:
	if value: passed += 1; print("PASS: " + label)
	else: failed += 1; printerr("FAIL: " + label)
