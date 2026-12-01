extends RefCounted
class_name IDMFleetEconomyConfig

## Tunable game assumptions; costs are estimates, not Malaysian market quotes.
const CONFIG_VERSION := 1
const FUEL_PRICE_SEN_PER_LITRE := 220
const VEHICLES := {
	# Arcade balancing prices rather than current real-world quotations.
	"motorcycle": {"label": "Motorcycle", "purchase_sen": 150000, "fuel_km_l": 45.0, "capacity": 1.0, "cargo_weight_kg":15.0,"cargo_volume_l":60.0,"seats":1,"passenger":false,"service_interval_km": 3000.0, "service_cost_sen": 12000, "service_hours": 2.0, "repair_base_sen": 35000, "repair_hours": 6.0, "wear_per_km": 0.0012, "estimated_toll_sen_per_km":0, "estimated_parking_sen_per_stop":0},
	"car": {"label": "Car", "purchase_sen": 1200000, "fuel_km_l": 17.0, "capacity": 4.0,"cargo_weight_kg":100.0,"cargo_volume_l":400.0,"seats":4,"passenger":true,"service_interval_km": 10000.0, "service_cost_sen": 35000, "service_hours": 4.0, "repair_base_sen": 120000, "repair_hours": 12.0, "wear_per_km": 0.00055, "estimated_toll_sen_per_km":8, "estimated_parking_sen_per_stop":150},
	"passenger_mpv": {"label": "Passenger MPV", "purchase_sen": 1800000, "fuel_km_l": 13.0, "capacity": 6.0,"cargo_weight_kg":500.0,"cargo_volume_l":1800.0,"seats":6,"passenger":true,"service_interval_km": 10000.0, "service_cost_sen": 45000, "service_hours": 5.0, "repair_base_sen": 150000, "repair_hours": 14.0, "wear_per_km": 0.0006, "estimated_toll_sen_per_km":9, "estimated_parking_sen_per_stop":200},
	"van": {"label": "Van", "purchase_sen": 2000000, "fuel_km_l": 11.0, "capacity": 12.0,"cargo_weight_kg":800.0,"cargo_volume_l":5000.0,"seats":0,"passenger":false,"service_interval_km": 10000.0, "service_cost_sen": 65000, "service_hours": 6.0, "repair_base_sen": 220000, "repair_hours": 18.0, "wear_per_km": 0.00048, "estimated_toll_sen_per_km":10, "estimated_parking_sen_per_stop":250},
	"truck": {"label": "Truck", "purchase_sen": 4000000, "fuel_km_l": 7.0, "capacity": 40.0,"cargo_weight_kg":3000.0,"cargo_volume_l":15000.0,"seats":0,"passenger":false,"service_interval_km": 15000.0, "service_cost_sen": 120000, "service_hours": 8.0, "repair_base_sen": 450000, "repair_hours": 24.0, "wear_per_km": 0.0004, "estimated_toll_sen_per_km":12, "estimated_parking_sen_per_stop":300},
}
const TRAINING := {
	"delivery_efficiency": {"label": "Delivery efficiency", "cost_sen": 15000, "duration_seconds": 14400.0, "skill": "efficiency"},
	"customer_service": {"label": "Customer service", "cost_sen": 10000, "duration_seconds": 10800.0, "skill": "service"},
	"safe_driving": {"label": "Safe driving", "cost_sen": 20000, "duration_seconds": 21600.0, "skill": "safety"},
	"advanced_logistics": {"label": "Advanced logistics", "cost_sen": 35000, "duration_seconds": 28800.0, "skill": "logistics"},
}
const INITIAL_POLICY := {
	"partner_share_bps": 8000,
	"partner_payout_interval_seconds": 604800.0,
	"employee_payroll_interval_seconds": 2592000.0,
	"employee_base_salary_sen": 230000,
	"employer_contribution_bps": 1200,
	"peak_incentive_sen": 300,
	"performance_bonus_sen": 150,
	"employee_delivery_incentive_sen": 100,
	"fuel_price_sen_per_litre": FUEL_PRICE_SEN_PER_LITRE,
	"marketing_budget_sen": 0,
	"maintenance_threshold": 45.0,
	"maintenance_budget_sen": 500000,
	"workshop_capacity": 3,
	"annual_insurance_sen": 85000,
	"annual_road_tax_sen": 35000,
	"simulated_business_tax_bps": 2400,
	"monthly_office_rent_sen": 220000,
	"monthly_platform_cost_sen": 35000,
	"traffic_fuel_factor": 1.12,
	"poor_condition_fuel_factor": 1.25,
	# Integrated per-kilometre hazard increases sharply as vehicle condition falls.
	"breakdown_hazard_per_km": 0.003,
}
