extends RefCounted
class_name IDMServicePricing

## Compatibility facade for older Phase 1/2 callers. Authoritative defaults
## and formulas live in IDMServiceExpansionConfig and
## IDMServiceManagementService. Values are simulated assumptions, not current
## market quotations or real-company rates.
static func service_ids() -> Array[String]:
	var result: Array[String] = []
	for service_id in IDMServiceExpansionConfig.SERVICE_IDS: result.append(str(service_id))
	return result

static func label(service_id: String) -> String:
	return str(IDMServiceExpansionConfig.SERVICES.get(service_id, IDMServiceExpansionConfig.SERVICES["parcel_logistics"]).get("label", "Parcel delivery"))

static func marker(service_id: String) -> String:
	return str(IDMServiceExpansionConfig.SERVICES.get(service_id, IDMServiceExpansionConfig.SERVICES["parcel_logistics"]).get("marker", "P"))

static func short_label(service_id: String) -> String:
	return str({"food_delivery":"FOOD","parcel_logistics":"PARCEL","e_hailing":"PASSENGER","merchant_delivery":"MERCHANT","express_logistics":"EXPRESS"}.get(service_id,"PARCEL"))

static func quote(service_id: String, distance_km: float, travel_seconds: float) -> Dictionary:
	if not IDMServiceExpansionConfig.SERVICES.has(service_id) or not is_finite(distance_km) or not is_finite(travel_seconds) or distance_km < 0.0 or travel_seconds < 0.0:
		return {"ok":false,"error":"Invalid service or route estimate"}
	var pricing := IDMServiceManagementService.new()
	pricing.begin_new_session("parcel_logistics", 1)
	var result := pricing.quote(service_id, distance_km, travel_seconds / 60.0)
	result["assumption"] = "simulated estimate"
	result["base_rm"] = float(result.get("base_fare_sen",0)) / 100.0
	result["distance_rm"] = float(result.get("distance_sen",0)) / 100.0
	result["time_rm"] = float(result.get("duration_sen",0)) / 100.0
	result["total_rm"] = float(result.get("fare_sen",0)) / 100.0
	return result
