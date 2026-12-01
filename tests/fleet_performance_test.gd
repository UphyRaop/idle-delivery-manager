extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	for size in [10,100,500,1000]:
		var service := IDMFleetWorkforceService.new()
		service.begin_new_session([],1000000.0,77)
		for index in range(size):
			var worker_id := "stress_%04d" % index
			var rider_id := index+1
			var worker := {"id":worker_id,"rider_id":rider_id,"workforce_type":"independent_partner","status":"available","online":true,"employment_status":"active","break_end_seconds":0.0,"training_end_seconds":0.0,"completed_jobs":index%31,"on_time_jobs":index%27,"offered_jobs":index%40,"accepted_offers":index%33,"rating_sum":4.5,"rating_count":1,"distance_km":float(index),"gross_earnings_sen":1000,"incentive_earnings_sen":0,"company_contribution_sen":200,"utilization_seconds":60.0,"satisfaction":75.0,"vehicle_type":"motorcycle","pending_partner_sen":0,"next_payout_seconds":604800.0}
			service.workers.append(worker)
			service.worker_id_index[worker_id]=worker
			service.rider_worker_index[rider_id]=worker_id
		var started := Time.get_ticks_usec()
		var summary := service.workforce_summary()
		var performance := service.performance_summary()
		var lookups := 0
		for index in range(size):
			if service.is_worker_dispatch_available(index+1): lookups += 1
		var saved := service.to_save()
		var elapsed_ms := float(Time.get_ticks_usec()-started)/1000.0
		_check(int(summary.total)==size and int(performance.workers)==size and lookups==size, "%d-worker summary, performance and dispatch indexes are complete" % size)
		print("BENCHMARK %d workers: %.2f ms; save JSON %.1f KB" % [size,elapsed_ms,float(JSON.stringify(saved).length())/1024.0])
		service = null
	print("FLEET PERFORMANCE: %d passed, %d failed" % [passed,failed])
	quit(1 if failed else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		passed+=1
		print("PASS: "+label)
	else:
		failed+=1
		printerr("FAIL: "+label)
