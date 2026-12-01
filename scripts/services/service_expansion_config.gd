extends RefCounted
class_name IDMServiceExpansionConfig

## Central Phase 3 balancing assumptions. All fares/costs are in integer sen;
## these are simulated values, not current Malaysian market or legal rates.
const CONFIG_VERSION := 1
const SERVICE_IDS := ["parcel_logistics", "food_delivery", "e_hailing", "merchant_delivery", "express_logistics"]
const SERVICES := {
	"parcel_logistics": {"label":"Parcel delivery", "marker":"P", "activation_cost_sen":0, "reputation_required":0.0, "permit":"parcel_operator", "permit_required":false, "base_fare_sen":400, "per_km_sen":85, "minimum_fare_sen":500, "maximum_fare_sen":8500, "weight_sen_per_kg":15, "capacity_required":true, "base_demand":1.0},
	"food_delivery": {"label":"Food delivery", "marker":"F", "activation_cost_sen":150000, "reputation_required":20.0, "permit":"food_courier", "permit_required":true, "base_fare_sen":300, "per_km_sen":90, "minimum_fare_sen":400, "maximum_fare_sen":6500, "weight_sen_per_kg":0, "capacity_required":false, "base_demand":0.9},
	"e_hailing": {"label":"Passenger transport", "marker":"H", "activation_cost_sen":300000, "reputation_required":35.0, "permit":"passenger_transport", "permit_required":true, "base_fare_sen":400, "per_km_sen":110, "minimum_fare_sen":500, "maximum_fare_sen":10000, "weight_sen_per_kg":0, "capacity_required":false, "base_demand":0.75},
	"merchant_delivery": {"label":"Merchant delivery", "marker":"M", "activation_cost_sen":250000, "reputation_required":40.0, "permit":"commercial_delivery", "permit_required":true, "base_fare_sen":400, "per_km_sen":85, "minimum_fare_sen":500, "maximum_fare_sen":8500, "weight_sen_per_kg":15, "capacity_required":true, "base_demand":0.65},
	"express_logistics": {"label":"Express logistics", "marker":"X", "activation_cost_sen":500000, "reputation_required":50.0, "permit":"express_operator", "permit_required":true, "base_fare_sen":600, "per_km_sen":130, "minimum_fare_sen":800, "maximum_fare_sen":12000, "weight_sen_per_kg":0, "capacity_required":false, "base_demand":0.45},
}
const VEHICLE_CARGO := {
	"motorcycle":{"weight_kg":15.0,"volume_l":60.0,"seats":1,"passenger":false},
	"car":{"weight_kg":100.0,"volume_l":400.0,"seats":4,"passenger":true},
	"passenger_mpv":{"weight_kg":500.0,"volume_l":1800.0,"seats":6,"passenger":true},
	"van":{"weight_kg":800.0,"volume_l":5000.0,"seats":0,"passenger":false},
	"truck":{"weight_kg":3000.0,"volume_l":15000.0,"seats":0,"passenger":false},
}
const PARCEL_CATEGORIES := [
	{"id":"documents","label":"Documents","max_weight_kg":0.5,"volume_l":2.0},
	{"id":"small","label":"Small parcel","max_weight_kg":5.0,"volume_l":20.0},
	{"id":"medium","label":"Medium parcel","max_weight_kg":15.0,"volume_l":100.0},
	{"id":"large","label":"Large parcel","max_weight_kg":50.0,"volume_l":500.0},
	{"id":"heavy_cargo","label":"Heavy cargo","max_weight_kg":3000.0,"volume_l":15000.0},
]
const PARCEL_OPTIONS := {
	"economy":{"label":"Economy","multiplier_bps":8000,"commitment_seconds":86400.0},
	"standard":{"label":"Standard","multiplier_bps":10000,"commitment_seconds":14400.0},
	"scheduled":{"label":"Scheduled","multiplier_bps":11000,"commitment_seconds":0.0},
}
const RIDE_CLASSES := {
	"economy":{"label":"Economy","multiplier_bps":10000,"seats":4},
	"comfort":{"label":"Comfort","multiplier_bps":13000,"seats":4},
	"premium":{"label":"Premium","multiplier_bps":18000,"seats":4},
	"six_seater":{"label":"6-Seater","multiplier_bps":15000,"seats":6},
}
const VEHICLE_PRICING_MULTIPLIER_BPS := {"motorcycle":10000,"car":10000,"passenger_mpv":15000,"van":12500,"truck":16000}
const PERMIT_FEES_SEN := {"food_courier":0,"passenger_transport":0,"commercial_delivery":0,"express_operator":0}
const INITIAL_PRICING_POLICY := {
	"parcel_logistics":{"base_fare_sen":400,"per_km_sen":85,"minimum_fare_sen":500,"manual_adjustment_bps":10000},
	"food_delivery":{"base_fare_sen":300,"per_km_sen":90,"minimum_fare_sen":400,"manual_adjustment_bps":10000},
	"e_hailing":{"base_fare_sen":400,"per_km_sen":110,"minimum_fare_sen":500,"manual_adjustment_bps":10000},
	"merchant_delivery":{"base_fare_sen":400,"per_km_sen":85,"minimum_fare_sen":500,"manual_adjustment_bps":10000},
	"express_logistics":{"base_fare_sen":600,"per_km_sen":130,"minimum_fare_sen":800,"manual_adjustment_bps":10000},
}
const PRICE_ELASTICITY := -1.2
const MAX_OPEN_BOOKINGS := 5
const MERCHANT_DEFAULT_SETTLEMENT_DAYS := 30
