extends Control

const LEGACY_SAVE_PATH := "user://delivery_ops_save.json"
const ACTIVE_SAVE_MARKER := "user://idm_active_save.json"
const WEB_SAVE_MIRROR_KEY := "idm_active_save_v1"
const WEB_SAVE_PATH_KEY := "idm_active_save_path"
const WEB_SAVE_CATALOG_KEY := "idm_save_catalog_v1"
const SAVE_CATALOG_PATH := "user://idm_save_catalog.json"
const SAVE_SESSION_PREFIX := "user://delivery_ops_session_"
const MANUAL_SLOT_PREFIX := "user://delivery_ops_manual_slot_"
const MANUAL_SLOT_STORAGE_PREFIX := "idm_manual_slot_"
const MANUAL_SLOT_COUNT := 3
var save_path := LEGACY_SAVE_PATH
var save_profiles: Array[Dictionary] = []
var save_recovery_required := false
var recovery_overlay: ColorRect
var save_overlay: ColorRect
var overwrite_confirmation_overlay: ColorRect
var fleet_confirmation_dialog: ConfirmationDialog
var new_game_confirmation: ColorRect
var company_name_input: LineEdit
var company_service_option: OptionButton
var company_difficulty_option: OptionButton
var company_location_option: OptionButton
var company_setup_error: Label
var company_setup_center: CenterContainer
var company_setup_card: PanelContainer
var menu_overlay: ColorRect
var return_menu_confirmation: ColorRect
var menu_settings_open := false
var main_menu_active := true
var game_session_started := false
const STARTING_CASH := 500.0
const STARTING_RIDERS := 3
const DEFAULT_COMPANY_NAME := "My Logistics Sdn. Bhd."
const LEGACY_COMPANY_NAME := "Legacy Delivery Company"
const STARTING_LOCATION_NAMES := ["Kuala Lumpur", "Petaling Jaya", "Subang Jaya", "Kajang", "Ampang Jaya", "Selayang", "Puchong", "Kampung Pandan"]
const ORDER_INTERVAL := 8.0
const TRAVEL_SECONDS := 12.0

var cash := STARTING_CASH
var revenue_total := 0.0
var cost_total := 0.0
var delivered := 0
var riders: Array[Dictionary] = []
var orders: Array[Dictionary] = []
var paused := false
var speed := 1
var player_company_name := DEFAULT_COMPANY_NAME
var player_company_service := ""
var player_difficulty := "standard"
var player_starting_location := "Kuala Lumpur"
var elapsed := 0.0
var order_spawn_accumulator := 0.0
var autosave_elapsed := 0.0
var next_order_id := 1
var next_rider_id := 1
var selected_order := -1
var selected_rider_id := -1
var selected_dispatch_partner_id := -1
var map_view: Control
var order_list: VBoxContainer
var rider_summary: Label
var finance_summary: Label
var status_label: Label
var cash_label: Label
var active_jobs_label: Label
var pending_jobs_label: Label
var brand_label: Label
var available_label: Label
var geographic_service := IDMGeographicService.new()
var road_router := IDMRoadRouter.new()
var simulation_clock := IDMSimulationClock.new()
var fleet_workforce := IDMFleetWorkforceService.new()
var service_management := IDMServiceManagementService.new()
var route_simulations: Dictionary = {}
var geographic_map_available := false
var road_network_available := false
var legacy_map_mode := false
var map_texture: Texture2D
var pause_button: Button
var pause_visual_label: Label
var speed_visual_labels: Dictionary = {}
var speed_buttons: Dictionary = {}
var sheet: PanelContainer
var sheet_content: VBoxContainer
var sheet_body: ScrollContainer
var sheet_toggle_button: Button
var sheet_header_label: Label
var map_controls: GridContainer
var map_control_icons: Dictionary = {}
var map_legend_button: Button
var map_city_world_button: Button
var map_legend_panel: PanelContainer
var map_legend_open := false
var bookings_button: Button
var bookings_visual_label: Label
var waiting_bookings_page: PanelContainer
var waiting_bookings_page_margin: MarginContainer
var waiting_bookings_page_list: VBoxContainer
var waiting_bookings_page_open := false
var waiting_bookings_refresh_queued := false
var sheet_handle_row: Control
var sheet_header_row: Control
var sheet_subtabs: HBoxContainer
var fit_route_button: Button
var follow_rider_button: Button
var bottom_nav: Control
var nav_backplate: PanelContainer
var nav_buttons: Dictionary = {}
var nav_labels: Dictionary = {}
var nav_icons: Dictionary = {}
var hud: PanelContainer
var sim_controls: PanelContainer
var selected_tab := "Map"
var selected_subtab := "City"
var operations_section := "Overview"
var workforce_search_text := ""
var workforce_filter := "all"
var workforce_page := 0
var workforce_sort := "name"
var candidate_page := 0
var booking_operations_filter := "active"
var vehicle_page := 0
var performance_page := 0
var performance_period_index := 0
var service_management_section := "Services"
var service_price_draft: Dictionary = {}
var service_price_dirty := false
var service_price_save_button: Button
var merchant_name_input: LineEdit
var restaurant_name_input: LineEdit
var merchant_contract_price_input: SpinBox
var merchant_contract_discount_input: SpinBox
var merchant_contract_days_input: SpinBox
var selected_service_detail := ""
var service_booking_search := ""
var service_booking_search_draft := ""
var service_booking_service_filter := "all"
var service_booking_status_filter := "all"
var service_booking_page := 0
var selected_booking_detail_id := -1
var performance_sort := "contribution"
var worker_profile_id := ""
var workforce_view := "directory"
var recruitment_type := "independent_partner"
var vehicle_view := "my_fleet"
var vehicle_detail_id := ""
var catalog_vehicle_type := ""
var vehicle_search_text := ""
var policy_draft: Dictionary = {}
var policy_draft_dirty := false
var policy_save_button: Button
var finance_history_page := 0
var finance_period_seconds := 0.0
var sheet_expanded := false
var last_tap_msec := 0
var last_touch_input_msec := -1000
var map_mode := "City"
var map_camera := IDMMapCamera.new()
var followed_rider_id := -1
var gesture_start := Vector2.ZERO
var gesture_pan := Vector2.ZERO
var pinch_distance := 0.0
var touch_points: Dictionary = {}
var pinch_active := false
var suppress_tap := false
var zoom_label: Label
var world_map := false
var viewport_size := Vector2(390, 844)
var safe_insets := Vector4.ZERO
var safe_insets_css := Vector4.ZERO
var canvas_css_size := Vector2(390, 844)
var canvas_css_origin := Vector2.ZERO
var css_to_ui := Vector2.ONE
var browser_viewport_metrics: Dictionary = {}
var ui_scale := 1.0
var ui_layout_scale := 1.0
var maplibre_initialized := false
var browser_map_state: Dictionary = {}
var pending_map_camera: Dictionary = {}
var last_city_camera: Dictionary = {}
var follow_update_elapsed := 0.0
var map_camera_sync_elapsed := 0.0
var safe_area_refresh_elapsed := 0.0
var browser_block_rects_dirty := false
var browser_block_rects: Array[Dictionary] = []
var geographic_static_overlay_signature := ""
var pending_tap := false
var pending_tap_generation := 0
var pending_tap_point := Vector2.ZERO

const DEFAULT_CITY_CENTER := Vector2(101.69, 3.14)
const DEFAULT_CITY_ZOOM := 10.7

func _ready() -> void:
	# Headless gameplay suites that explicitly disable geography can skip the
	# expensive regional graph build. Production and map/routing tests always use
	# the bundled OSM graph unless this test-only environment flag is set.
	var skip_osm_initialization := OS.get_environment("IDM_SKIP_OSM_INIT") == "1"
	geographic_map_available = geographic_service.load_data()
	road_network_available = false if skip_osm_initialization else road_router.load_network()
	_load_map_texture()
	_load_save_catalog()
	_load_active_save_path()
	_load_game()
	if not save_recovery_required and _save_payload_for_path(save_path).size() > 0:
		_register_current_save_profile()
	_build_ui()
	ThemeService.theme_changed.connect(_on_theme_changed)
	get_viewport().size_changed.connect(_layout_ui)
	browser_viewport_metrics = _query_browser_viewport_metrics()
	safe_insets_css = _query_safe_insets()
	safe_insets = safe_insets_css
	_layout_ui()
	_refresh()
	_show_main_menu()

func _load_active_save_path() -> void:
	var stored_path: Variant = _web_storage_get(WEB_SAVE_PATH_KEY)
	var candidate := ""
	if stored_path != null:
		candidate = str(stored_path)
		if candidate in ["", "Null", "<null>"]:
			candidate = ""
	if candidate == "" and FileAccess.file_exists(ACTIVE_SAVE_MARKER):
		var marker := FileAccess.open(ACTIVE_SAVE_MARKER, FileAccess.READ)
		if marker != null:
			var parsed := JSON.new()
			if parsed.parse(marker.get_as_text()) == OK and typeof(parsed.data) == TYPE_DICTIONARY:
				candidate = str(parsed.data.get("path", ""))
	if _is_valid_save_path(candidate):
		save_path = candidate

func _is_valid_save_path(path: String) -> bool:
	return path == LEGACY_SAVE_PATH or (path.begins_with(SAVE_SESSION_PREFIX) and path.ends_with(".json"))

func _manual_slot_path(slot: int) -> String:
	return "%s%d.json" % [MANUAL_SLOT_PREFIX, slot]

func _manual_slot_id_for_path(path: String) -> int:
	if not path.begins_with(MANUAL_SLOT_PREFIX) or not path.ends_with(".json"):
		return 0
	var suffix := path.trim_prefix(MANUAL_SLOT_PREFIX).trim_suffix(".json")
	return int(suffix) if suffix.is_valid_int() and int(suffix) >= 1 and int(suffix) <= MANUAL_SLOT_COUNT else 0

func _is_manual_slot_path(path: String) -> bool:
	return _manual_slot_id_for_path(path) > 0

func _save_mirror_key(path: String) -> String:
	return "idm_save_" + path.sha256_text()

func _load_save_catalog() -> void:
	var catalog_text: Variant = _web_storage_get(WEB_SAVE_CATALOG_KEY)
	if not catalog_text is String or catalog_text.is_empty():
		if FileAccess.file_exists(SAVE_CATALOG_PATH):
			var catalog_file := FileAccess.open(SAVE_CATALOG_PATH, FileAccess.READ)
			if catalog_file != null:
				catalog_text = catalog_file.get_as_text()
	if not catalog_text is String or catalog_text.is_empty():
		return
	var parsed := JSON.new()
	if parsed.parse(catalog_text) != OK or typeof(parsed.data) != TYPE_ARRAY:
		return
	for item in parsed.data:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var profile: Dictionary = item
		var path := str(profile.get("path", ""))
		if not _is_valid_save_path(path):
			continue
		if save_profiles.any(func(existing: Dictionary) -> bool: return str(existing.get("path", "")) == path):
			continue
		profile["path"] = path
		save_profiles.append(profile)

func _persist_save_catalog() -> void:
	var serialized := JSON.stringify(save_profiles)
	var catalog_file := FileAccess.open(SAVE_CATALOG_PATH, FileAccess.WRITE)
	if catalog_file != null:
		catalog_file.store_string(serialized)
		catalog_file.flush()
		catalog_file.close()
	_web_storage_set(WEB_SAVE_CATALOG_KEY, serialized)

func _register_current_save_profile() -> void:
	if not _is_valid_save_path(save_path):
		return
	var display_name := "Legacy save · fictional map" if legacy_map_mode else "%s · %s" % [player_company_name, player_starting_location]
	var found := false
	for index in save_profiles.size():
		if str(save_profiles[index].get("path", "")) == save_path:
			save_profiles[index]["title"] = display_name
			save_profiles[index]["map_space"] = "legacy_normalized" if legacy_map_mode else "kl_selangor_web_mercator_uv"
			found = true
			break
	if not found:
		save_profiles.append({
			"path": save_path,
			"title": display_name,
			"map_space": "legacy_normalized" if legacy_map_mode else "kl_selangor_web_mercator_uv",
			"created_at": int(Time.get_unix_time_from_system()),
		})
	var active_payload := _save_payload_for_path(save_path)
	if not active_payload.is_empty():
		for index in save_profiles.size():
			if str(save_profiles[index].get("path", "")) == save_path:
				save_profiles[index]["saved_at"] = int(active_payload.get("saved_at", 0))
				save_profiles[index]["company_name"] = str(active_payload.get("company", {}).get("name", player_company_name))
				save_profiles[index]["location"] = str(active_payload.get("company", {}).get("starting_location", player_starting_location))
				break
	_persist_save_catalog()

func _load_map_texture() -> void:
	if not geographic_map_available:
		map_texture = null
		return
	var texture_path := "res://data/kl_selangor_%s.png" % ThemeService.mode
	map_texture = load(texture_path) as Texture2D

func _set_active_save_path(path: String) -> void:
	var marker := FileAccess.open(ACTIVE_SAVE_MARKER, FileAccess.WRITE)
	if marker != null:
		marker.store_string(JSON.stringify({"path": path}))
		marker.close()
	_web_storage_set(WEB_SAVE_PATH_KEY, path)

func _process(delta: float) -> void:
	if save_recovery_required:
		return
	_update_safe_area(delta)
	if main_menu_active:
		return
	_update_browser_map(delta)
	_flush_map_input_blockers()
	simulation_clock.set_speed(speed)
	simulation_clock.set_paused(paused)
	var simulation_ticks := simulation_clock.advance(delta)
	for _tick in range(simulation_ticks):
		_advance_simulation_tick()
	if map_camera.follow_enabled and followed_rider_id >= 0:
		var followed_rider := _find_rider(followed_rider_id)
		if followed_rider.is_empty():
			map_camera.follow_enabled = false
			followed_rider_id = -1
		elif not _maplibre_active():
			map_camera.update_follow(delta, followed_rider["position"], _map_content_rect(map_view.size), map_view.size)
	if not paused:
		autosave_elapsed += delta
		if autosave_elapsed >= 1.0:
			autosave_elapsed = 0.0
			_save_game()
	_sync_geographic_overlays()
	_refresh_map()

func _advance_simulation_tick() -> void:
	const STEP := IDMSimulationClock.FIXED_STEP_SECONDS
	var workforce_result := fleet_workforce.advance_simulation(STEP, riders)
	cash += float(workforce_result.get("cash_delta_sen", 0)) / 100.0
	cost_total += float(workforce_result.get("expense_sen", 0)) / 100.0
	# Preserve excess elapsed time at high speeds instead of dropping it after a
	# long frame or creating only one booking when several intervals passed.
	elapsed += STEP
	order_spawn_accumulator += STEP
	var due_contract_bookings := service_management.advance(STEP)
	for due_contract in due_contract_bookings:
		if _spawn_order(due_contract): service_management.consume_merchant_booking(str(due_contract.get("id", "")))
	for service_order in orders:
		if str(service_order.get("status", "")) == "Waiting restaurant preparation" and elapsed >= float(service_order.get("restaurant_ready_seconds", INF)):
			service_order["status"] = "On route to delivery"
			service_order["restaurant_pickup_seconds"] = elapsed
	for receivable in service_management.receivables:
		if str(receivable.get("status", "")) == "outstanding" and elapsed >= float(receivable.get("due_seconds", INF)):
			var settlement := fleet_workforce.settle_merchant_receivable(int(receivable.get("booking_id", -1)), int(receivable.get("amount_sen", 0)), float(receivable.get("due_seconds", 0.0)))
			if settlement.get("ok", false):
				service_management.record_receivable_settled(int(receivable.get("booking_id", -1)))
				cash += float(settlement.get("cash_delta_sen", 0)) / 100.0
	while order_spawn_accumulator >= ORDER_INTERVAL:
		order_spawn_accumulator -= ORDER_INTERVAL
		_spawn_order()
	for rider in riders:
		if rider.get("status", "") != "busy":
			continue
		var rider_id := int(rider.get("id", -1))
		if route_simulations.has(rider_id):
			var simulation: IDMRouteSimulation = route_simulations[rider_id]
			var current_leg_order: Dictionary = _find_order(int(rider.get("order_id", -1)))
			if not current_leg_order.is_empty() and (str(current_leg_order.get("status", "")).begins_with("Waiting") or str(current_leg_order.get("status", "")) == "Passenger waiting · confirm pickup"):
				continue
			var distance_before := simulation.travelled_distance_km()
			var events := simulation.advance(STEP, 1.0)
			var distance_delta := maxf(0.0, simulation.travelled_distance_km() - distance_before)
			var breakdown := fleet_workforce.record_distance(rider_id, distance_delta, STEP)
			var active_order_for_distance := _find_order(int(rider.get("order_id",-1)))
			if not active_order_for_distance.is_empty(): active_order_for_distance["current_partner_distance_km"] = float(active_order_for_distance.get("current_partner_distance_km",0.0)) + distance_delta
			rider["position"] = simulation.current_uv
			rider["remaining"] = simulation.estimated_remaining_seconds(1.0)
			rider["route_state"] = simulation.to_save()
			if geographic_map_available and not legacy_map_mode:
				var current_geo := geographic_service.uv_to_geo(rider["position"])
				rider["latitude"] = current_geo.y
				rider["longitude"] = current_geo.x
			if breakdown and not events.has("delivered"):
				_interrupt_booking_for_breakdown(rider, simulation)
				continue
			for route_event in events:
				var active_order := _find_order(int(rider.get("order_id", -1)))
				if route_event == "reached_pickup" and not active_order.is_empty():
					var service_id := str(active_order.get("service_type", "parcel_logistics"))
					active_order["pickup_confirmed_seconds"] = elapsed
					if service_id == "food_delivery" and elapsed < float(active_order.get("restaurant_ready_seconds", 0.0)):
						active_order["status"] = "Waiting restaurant preparation"
					else:
						active_order["status"] = "On route to delivery"
						active_order["passenger_picked_up"] = service_id == "e_hailing"
					status_label.text = "Partner %02d confirmed pickup" % rider_id
				elif route_event == "delivered":
					var delivered_order := _find_order(int(rider.get("order_id", -1)))
					if not breakdown and not delivered_order.is_empty() and _maybe_handle_delivery_failure(delivered_order, rider):
						continue
					_finish_delivery(rider)
					if breakdown:
						rider["status"] = "offline"
						var completed_worker := fleet_workforce.worker_by_id(str(fleet_workforce.rider_worker_index.get(rider_id,"")))
						if not completed_worker.is_empty() and str(completed_worker.get("status","")) != "maintenance":
							completed_worker["status"] = "maintenance"
							completed_worker["online"] = false
		elif legacy_map_mode:
			# Retain progress for pre-geography saves in their original fictional coordinate space.
			rider["remaining"] = float(rider.get("remaining", TRAVEL_SECONDS)) - STEP
			if rider["remaining"] <= 0.0:
				_finish_delivery(rider)

func _show_main_menu() -> void:
	main_menu_active = true
	menu_settings_open = false
	map_legend_open = false
	if is_instance_valid(map_legend_button):
		map_legend_button.tooltip_text = "Show the map marker legend"
		_set_button_variant(map_legend_button, "quiet")
	_update_map_legend_visibility()
	paused = true
	simulation_clock.set_paused(true)
	_close_save_overlay()
	_close_new_game_confirmation()
	if is_instance_valid(return_menu_confirmation):
		return_menu_confirmation.queue_free()
	return_menu_confirmation = null
	map_view.visible = false
	hud.visible = false
	sim_controls.visible = false
	map_controls.visible = false
	sheet.visible = false
	bottom_nav.visible = false
	bookings_button.visible = false
	waiting_bookings_page_open = false
	waiting_bookings_page.visible = false
	_set_map_dom_visible(false)
	_render_main_menu()

func _render_main_menu() -> void:
	if is_instance_valid(menu_overlay):
		menu_overlay.queue_free()
	menu_overlay = ColorRect.new()
	menu_overlay.name = "IDMMainMenu"
	menu_overlay.color = ThemeService.color("map_background")
	menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(menu_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = (safe_insets.x + 18) * ui_layout_scale
	center.offset_right = -(safe_insets.z + 18) * ui_layout_scale
	center.offset_top = (safe_insets.y + 16) * ui_layout_scale
	center.offset_bottom = -(safe_insets.w + 16) * ui_layout_scale
	menu_overlay.add_child(center)
	var column := VBoxContainer.new()
	column.name = "MainMenuContent"
	var menu_width := minf(480.0, maxf(0.0, viewport_size.x - safe_insets.x - safe_insets.z - 40.0 * ui_layout_scale))
	column.custom_minimum_size.x = menu_width
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var compact := viewport_size.y <= 440.0
	column.add_theme_constant_override("separation", int(round((ThemeService.dense_space("sm") if compact else ThemeService.dense_space("md")) * ui_layout_scale)))
	center.add_child(column)
	if menu_settings_open:
		column.add_child(_label("SETTINGS", 19, "#f1f6fa"))
		var settings_hint := _label("Change the interface appearance before starting or resuming a company.", 13, "#a8bac8")
		settings_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(settings_hint)
		var theme_button := _button("Switch to light theme" if ThemeService.mode == "dark" else "Switch to dark theme", _toggle_menu_theme)
		theme_button.custom_minimum_size.y = 48
		column.add_child(theme_button)
		var back := _button("Back to Main Menu", _back_to_menu_home)
		back.custom_minimum_size.y = 48
		_set_button_variant(back, "action")
		column.add_child(back)
		return
	if viewport_size.x < 600.0:
		var identity := HBoxContainer.new()
		identity.add_theme_constant_override("separation", int(round(ThemeService.dense_space("md") * ui_layout_scale)))
		identity.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_child(identity)
		var mark := TextureRect.new()
		mark.name = "IDMBrandIcon"
		mark.texture = load("res://assets/branding/idm-app-icon.svg") as Texture2D
		mark.custom_minimum_size = Vector2(56, 56) * ui_layout_scale
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		identity.add_child(mark)
		var brand_text := VBoxContainer.new()
		brand_text.add_theme_constant_override("separation", 1)
		brand_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		identity.add_child(brand_text)
		var title := _label("IDLE DELIVERY MANAGER", 19 if compact else 22, "#f1f6fa")
		title.name = "IDMMenuTitle"
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		brand_text.add_child(title)
		var tagline := _label("Build Your Logistics Empire", 12 if compact else 14, "#45d9ec")
		tagline.name = "IDMMenuTagline"
		brand_text.add_child(tagline)
	else:
		var logo := TextureRect.new()
		logo.name = "IDMFullLogo"
		logo.texture = load("res://assets/branding/idm-logo.svg") as Texture2D
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.tooltip_text = "IDLE DELIVERY MANAGER — Build Your Logistics Empire"
		var logo_width := minf(menu_width, maxf(220.0, menu_width - 20.0 * ui_layout_scale))
		logo.custom_minimum_size = Vector2(logo_width, logo_width * 192.0 / 920.0)
		column.add_child(logo)
	var continue_path := _latest_valid_save_path()
	var latest_payload: Dictionary = {}
	if not continue_path.is_empty():
		var latest_slot := _manual_slot_id_for_path(continue_path)
		latest_payload = _manual_slot_payload(latest_slot) if latest_slot > 0 else _save_payload_for_path(continue_path)
	if not latest_payload.is_empty():
		column.add_child(_last_session_dashboard(latest_payload))
	column.add_child(_menu_button("New Game", _confirm_new_game, true))
	var continue_button := _menu_button("Continue", _continue_game, false)
	continue_button.disabled = continue_path.is_empty()
	continue_button.tooltip_text = "Continue the most recently saved valid game" if not continue_path.is_empty() else "No valid saved game is available"
	column.add_child(continue_button)
	column.add_child(_menu_button("Load Game", _show_load_game, false))
	column.add_child(_menu_button("Settings", _open_menu_settings, false))
	var footer := VBoxContainer.new()
	footer.name = "MainMenuCredits"
	footer.add_theme_constant_override("separation", 1)
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(footer)
	var creator := _label("Created by UphyRaop", 11, "#8199aa")
	creator.name = "MainMenuCreatorCredit"
	creator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(creator)
	var copyright := _label("© 2026 UR Trade Network. All rights reserved.", 10, "#8199aa")
	copyright.name = "MainMenuCopyright"
	copyright.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	copyright.custom_minimum_size.y = 16.0 * ui_layout_scale
	copyright.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(copyright)

func _last_session_dashboard(payload: Dictionary) -> Control:
	var dashboard := PanelContainer.new()
	dashboard.name = "LastSessionDashboard"
	dashboard.add_theme_stylebox_override("panel", _panel_style(ThemeService.color("panel").to_html(), 16))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", ThemeService.dense_space("xs"))
	dashboard.add_child(content)
	var availability := _label("LAST SESSION · VALID SAVE", 11, "#45d9ec")
	availability.name = "LastSessionStatus"
	content.add_child(availability)
	var company_data: Dictionary = payload.get("company", {})
	var company_name := str(company_data.get("name", "")).strip_edges()
	var saved_company := _label(company_name if not company_name.is_empty() else "Company name unavailable", 15, "#f1f6fa")
	saved_company.name = "LastSessionCompany"
	saved_company.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	content.add_child(saved_company)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", ThemeService.dense_space("md"))
	content.add_child(stats)
	var cash_text := _format_rm(float(payload.get("cash", 0.0))) if payload.has("cash") else "Cash unavailable"
	var day_text := _game_date_text(float(payload.get("elapsed", 0.0))) if payload.has("elapsed") else "Date unavailable"
	var saved_cash := _label(cash_text, 12, "#53d5ba")
	saved_cash.name = "LastSessionCash"
	saved_cash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	saved_cash.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stats.add_child(saved_cash)
	var saved_date := _label(day_text, 11, "#a8bac8")
	saved_date.name = "LastSessionDate"
	saved_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	saved_date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	saved_date.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stats.add_child(saved_date)
	return dashboard

func _menu_button(text: String, callback: Callable, primary: bool) -> Button:
	var button := _button(text, callback)
	button.custom_minimum_size = Vector2(0, (44 if viewport_size.y <= 440.0 else 48) * ui_layout_scale)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_button_variant(button, "action" if primary else "quiet")
	return button

func _open_menu_settings() -> void:
	menu_settings_open = true
	_render_main_menu()

func _back_to_menu_home() -> void:
	menu_settings_open = false
	_render_main_menu()

func _toggle_menu_theme() -> void:
	_toggle_theme()
	_render_main_menu()

func _set_map_dom_visible(visible: bool) -> void:
	if not Engine.has_singleton("JavaScriptBridge"):
		return
	var bridge: Object = Engine.get_singleton("JavaScriptBridge")
	if bridge != null:
		var visibility := "visible" if visible else "hidden"
		bridge.call("eval", "(()=>{window.IDM_MAP_VISIBLE=%s;const e=document.getElementById('idm-map-root');if(e)e.style.visibility=%s;const a=document.getElementById('idm-map-attribution');if(a)a.style.visibility=%s;})()" % [JSON.stringify(visible), JSON.stringify(visibility), JSON.stringify(visibility)], true)

func _latest_valid_save_path() -> String:
	var candidates: Array[String] = []
	for profile in save_profiles:
		var path := str(profile.get("path", ""))
		if _is_valid_save_path(path) and path not in candidates:
			candidates.append(path)
	if _is_valid_save_path(save_path) and save_path not in candidates:
		candidates.append(save_path)
	var best_path := ""
	var best_timestamp := -1
	for path in candidates:
		var payload := _save_payload_for_path(path)
		if payload.is_empty():
			continue
		var timestamp := int(payload.get("saved_at", 0))
		if timestamp <= 0:
			for profile in save_profiles:
				if str(profile.get("path", "")) == path:
					timestamp = int(profile.get("created_at", 0))
					break
		if timestamp >= best_timestamp:
			best_timestamp = timestamp
			best_path = path
	for slot in range(1, MANUAL_SLOT_COUNT + 1):
		var manual_payload := _manual_slot_payload(slot)
		if manual_payload.is_empty():
			continue
		var manual_timestamp := int(manual_payload.get("saved_at", 0))
		if manual_timestamp >= best_timestamp:
			best_timestamp = manual_timestamp
			best_path = _manual_slot_path(slot)
	return best_path

func _save_payload_for_path(path: String) -> Dictionary:
	if not _is_valid_save_path(path):
		return {}
	var raw: Variant = _web_storage_get(_save_mirror_key(path))
	var data: Dictionary = {}
	if raw is String and not raw.is_empty():
		var parsed_mirror := JSON.new()
		if parsed_mirror.parse(raw) == OK and parsed_mirror.data is Dictionary:
			var envelope: Dictionary = parsed_mirror.data
			if str(envelope.get("path", "")) == path and envelope.get("data", {}) is Dictionary:
				data = envelope["data"]
	if data.is_empty() and path == LEGACY_SAVE_PATH:
		raw = _web_storage_get(WEB_SAVE_MIRROR_KEY)
		if raw is String and not raw.is_empty():
			var parsed_legacy := JSON.new()
			if parsed_legacy.parse(raw) == OK and parsed_legacy.data is Dictionary:
				var legacy_envelope: Dictionary = parsed_legacy.data
				if str(legacy_envelope.get("path", "")) == path and legacy_envelope.get("data", {}) is Dictionary:
					data = legacy_envelope["data"]
	if data.is_empty() and FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			var parsed_file := JSON.new()
			if parsed_file.parse(file.get_as_text()) == OK and parsed_file.data is Dictionary:
				data = parsed_file.data
	if int(data.get("version", 0)) != 1 or not data.get("riders", []) is Array or (data.get("riders", []) as Array).is_empty() or not data.get("orders", []) is Array:
		return {}
	return data

func _return_to_main_menu() -> void:
	if is_instance_valid(return_menu_confirmation):
		return_menu_confirmation.queue_free()
	return_menu_confirmation = ColorRect.new()
	return_menu_confirmation.color = Color(0.008, 0.025, 0.04, 0.84)
	return_menu_confirmation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return_menu_confirmation.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(return_menu_confirmation)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return_menu_confirmation.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(minf(350.0, viewport_size.x - 32.0), 0)
	card.add_theme_stylebox_override("panel", _panel_style("#102433", 20))
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ThemeService.dense_space("md"))
	card.add_child(column)
	column.add_child(_label("RETURN TO MAIN MENU?", 17, "#f1f6fa"))
	var hint := _label("Your current progress will be saved before returning. The simulation will pause and can be continued later.", 13, "#a8bac8")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	column.add_child(actions)
	var cancel := _button("Cancel", func(): return_menu_confirmation.queue_free())
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.custom_minimum_size.y = 48
	actions.add_child(cancel)
	var confirm := _button("Save and Return", _confirm_return_to_menu)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.custom_minimum_size.y = 48
	_set_button_variant(confirm, "action")
	actions.add_child(confirm)

func _confirm_return_to_menu() -> void:
	if game_session_started:
		_save_game()
		_register_current_save_profile()
	if is_instance_valid(return_menu_confirmation):
		return_menu_confirmation.queue_free()
	return_menu_confirmation = null
	_show_main_menu()

func _build_ui() -> void:
	map_view = Control.new()
	map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_view.mouse_filter = Control.MOUSE_FILTER_STOP
	map_view.draw.connect(_draw_map)
	map_view.gui_input.connect(_on_map_input)
	add_child(map_view)

	hud = PanelContainer.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	# The approved HUD keeps its original spacing and dimensions; dense page
	# tokens below apply to all other panels and dialogs.
	hud.add_theme_stylebox_override("panel", _panel_style("#101e2b", 18, true))
	add_child(hud)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", ThemeService.space("xs"))
	hud.add_child(top_row)
	brand_label = Label.new()
	brand_label.text = player_company_name
	brand_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_label.add_theme_color_override("font_color", Color("#45d9ec"))
	brand_label.add_theme_font_size_override("font_size", ThemeService.font_size("section"))
	top_row.add_child(brand_label)
	var activity := VBoxContainer.new()
	activity.add_theme_constant_override("separation", 1)
	activity.custom_minimum_size.x = 66
	top_row.add_child(activity)
	active_jobs_label = Label.new()
	active_jobs_label.add_theme_font_size_override("font_size", ThemeService.font_size("caption"))
	active_jobs_label.add_theme_color_override("font_color", ThemeService.color("text"))
	activity.add_child(active_jobs_label)
	pending_jobs_label = Label.new()
	pending_jobs_label.add_theme_font_size_override("font_size", ThemeService.font_size("caption"))
	pending_jobs_label.add_theme_color_override("font_color", ThemeService.color("muted"))
	activity.add_child(pending_jobs_label)
	var balance := VBoxContainer.new()
	balance.custom_minimum_size.x = 76
	balance.add_theme_constant_override("separation", 0)
	top_row.add_child(balance)
	cash_label = Label.new()
	cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash_label.add_theme_font_size_override("font_size", ThemeService.font_size("body"))
	cash_label.add_theme_color_override("font_color", Color("#f3f7fb"))
	balance.add_child(cash_label)
	available_label = Label.new()
	available_label.text = "1× · RUNNING"
	available_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	available_label.add_theme_font_size_override("font_size", ThemeService.font_size("caption"))
	available_label.add_theme_color_override("font_color", Color("#91a8ba"))
	balance.add_child(available_label)

	sim_controls = PanelContainer.new()
	sim_controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	var speed_panel_style := StyleBoxFlat.new()
	speed_panel_style.bg_color = Color("#071722", 0.78)
	speed_panel_style.set_corner_radius_all(8)
	speed_panel_style.content_margin_left = 5
	speed_panel_style.content_margin_right = 5
	speed_panel_style.content_margin_top = 0
	speed_panel_style.content_margin_bottom = 0
	sim_controls.add_theme_stylebox_override("panel", speed_panel_style)
	add_child(sim_controls)
	var sim_row := HBoxContainer.new()
	sim_row.add_theme_constant_override("separation", 2)
	sim_controls.add_child(sim_row)
	pause_button = _button("Pause", _toggle_pause)
	pause_button.custom_minimum_size = Vector2(ThemeService.control_width("pause"), ThemeService.control_height("compact"))
	pause_button.tooltip_text = "Pause or resume the simulation"
	var pause_visual := _create_compact_button_visual(pause_button, Vector2(52, ThemeService.map_ui_size("speed_strip")), "speed")
	pause_visual_label = _compact_visual_label(pause_visual, "Pause")
	sim_row.add_child(pause_button)
	for multiplier in [1, 5, 10, 50, 100]:
		var factor: int = multiplier
		var speed_button := _button(str(factor) + "×", func(): _set_speed(factor))
		speed_button.custom_minimum_size = Vector2(ThemeService.control_width("speed"), ThemeService.control_height("compact"))
		speed_button.add_theme_font_size_override("font_size", ThemeService.font_size("caption"))
		speed_button.tooltip_text = "Set simulation speed to %d times" % factor
		var speed_visual := _create_compact_button_visual(speed_button, Vector2(38, ThemeService.map_ui_size("speed_strip")), "speed")
		speed_visual_labels[factor] = _compact_visual_label(speed_visual, str(factor) + "×")
		speed_buttons[factor] = speed_button
		sim_row.add_child(speed_button)

	map_controls = GridContainer.new()
	map_controls.columns = 1
	map_controls.add_theme_constant_override("h_separation", 0)
	map_controls.add_theme_constant_override("v_separation", 0)
	add_child(map_controls)
	map_controls.add_theme_constant_override("h_separation", 0)
	map_control_icons.clear()
	_add_map_control("ZoomIn", "zoom_in", "Zoom in", func(): _zoom_map(1.25))
	_add_map_control("ZoomOut", "zoom_out", "Zoom out", func(): _zoom_map(0.8))
	_add_map_control("Center", "center", "Center map", _recenter_map)
	fit_route_button = _add_map_control("FitRoute", "fit", "Fit selected booking or active route", _fit_selected_booking)
	follow_rider_button = _add_map_control("FollowRider", "follow", "Follow selected delivery partner", _follow_selected_rider)
	map_legend_button = _add_map_control("Legend", "legend", "Show the map marker legend", _toggle_map_legend)
	map_city_world_button = _add_map_control("CityWorld", "city_world", "Switch to World view", _toggle_world)
	_build_map_legend()

	sheet = PanelContainer.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sheet.add_theme_stylebox_override("panel", _panel_style("#102433", 22))
	add_child(sheet)
	sheet_content = VBoxContainer.new()
	sheet_content.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	sheet.add_child(sheet_content)

	sheet_handle_row = CenterContainer.new()
	sheet_handle_row.custom_minimum_size.y = 10
	sheet_content.add_child(sheet_handle_row)
	var sheet_grabber := ColorRect.new()
	sheet_grabber.color = Color("#547184")
	sheet_grabber.custom_minimum_size = Vector2(38, 4)
	sheet_handle_row.add_child(sheet_grabber)

	sheet_header_row = HBoxContainer.new()
	sheet_header_row.add_theme_constant_override("separation", ThemeService.dense_space("md"))
	sheet_content.add_child(sheet_header_row)
	sheet_header_label = _label("INCOMING BOOKINGS", 12, "#91a8ba")
	sheet_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_header_row.add_child(sheet_header_label)
	sheet_toggle_button = _button("Expand", _toggle_sheet)
	sheet_toggle_button.custom_minimum_size = Vector2(76, 44)
	sheet_header_row.add_child(sheet_toggle_button)
	sheet_subtabs = HBoxContainer.new()
	sheet_subtabs.add_theme_constant_override("separation", ThemeService.dense_space("xs"))
	sheet_subtabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_subtabs.name = "Subtabs"
	sheet_content.add_child(sheet_subtabs)
	sheet_body = ScrollContainer.new()
	sheet_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet_body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_body.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sheet_body.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet_content.add_child(sheet_body)
	order_list = VBoxContainer.new()
	order_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	order_list.custom_minimum_size.y = 24
	order_list.add_theme_constant_override("separation", 3)
	sheet_body.add_child(order_list)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Color("#53d5ba"))
	sheet_content.add_child(status_label)

	bottom_nav = Control.new()
	bottom_nav.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_nav.name = "BottomNavigation"
	add_child(bottom_nav)
	nav_backplate = PanelContainer.new()
	nav_backplate.name = "NavigationBackplate"
	nav_backplate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nav_backplate.offset_top = (ThemeService.map_ui_size("touch_target") - ThemeService.map_ui_size("bottom_nav")) * 0.5
	nav_backplate.offset_bottom = -nav_backplate.offset_top
	nav_backplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nav_backplate_style := StyleBoxFlat.new()
	nav_backplate_style.bg_color = Color("#0d1e2a", 0.96)
	nav_backplate_style.set_corner_radius_all(10)
	nav_backplate_style.content_margin_left = 0
	nav_backplate_style.content_margin_right = 0
	nav_backplate_style.content_margin_top = 0
	nav_backplate_style.content_margin_bottom = 0
	nav_backplate.add_theme_stylebox_override("panel", nav_backplate_style)
	bottom_nav.add_child(nav_backplate)
	var nav_row := HBoxContainer.new()
	nav_row.name = "NavigationTouchRow"
	nav_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nav_row.add_theme_constant_override("separation", 0)
	nav_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_nav.add_child(nav_row)
	for name in ["Map", "Operations", "Finance", "Settings"]:
		var internal_tab: String = name
		var button := _button("", func(): _set_tab(internal_tab))
		button.tooltip_text = name
		button.accessibility_name = name
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, ThemeService.map_ui_size("touch_target"))
		button.flat = true
		var nav_content := CenterContainer.new()
		nav_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		nav_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(nav_content)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(ThemeService.map_ui_size("nav_icon"), ThemeService.map_ui_size("nav_icon"))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.draw.connect(func(): _draw_nav_icon(icon, internal_tab, button))
		nav_content.add_child(icon)
		var nav_label := Label.new()
		nav_label.text = internal_tab
		nav_label.visible = false
		nav_buttons[internal_tab] = button
		nav_labels[internal_tab] = nav_label
		nav_icons[internal_tab] = icon
		nav_row.add_child(button)

	bookings_button = _button("Bookings (0)", _open_waiting_bookings_page)
	bookings_button.name = "WaitingBookingsButton"
	bookings_button.accessibility_name = "Open waiting bookings"
	bookings_button.tooltip_text = "Open the waiting bookings list"
	bookings_button.custom_minimum_size = Vector2(148, ThemeService.map_ui_size("touch_target"))
	_set_button_variant(bookings_button, "action")
	var booking_visual := _create_compact_button_visual(bookings_button, Vector2(148, ThemeService.map_ui_size("booking_action")), "action")
	var booking_row := HBoxContainer.new()
	booking_row.name = "BookingsVisualRow"
	booking_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	booking_row.alignment = BoxContainer.ALIGNMENT_CENTER
	booking_row.add_theme_constant_override("separation", 5)
	booking_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	booking_visual.add_child(booking_row)
	var booking_icon := Control.new()
	booking_icon.custom_minimum_size = Vector2(ThemeService.map_ui_size("attribution_icon"), ThemeService.map_ui_size("attribution_icon"))
	booking_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	booking_icon.draw.connect(func(): _draw_map_control_icon(booking_icon, "bookings"))
	booking_row.add_child(booking_icon)
	bookings_visual_label = Label.new()
	bookings_visual_label.name = "BookingsVisualLabel"
	bookings_visual_label.add_theme_font_size_override("font_size", 11)
	bookings_visual_label.add_theme_color_override("font_color", Color("#04252d"))
	bookings_visual_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	booking_row.add_child(bookings_visual_label)
	add_child(bookings_button)
	_build_waiting_bookings_page()

func _build_waiting_bookings_page() -> void:
	waiting_bookings_page = PanelContainer.new()
	waiting_bookings_page.name = "WaitingBookingsPage"
	waiting_bookings_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page_style := StyleBoxFlat.new()
	page_style.bg_color = Color("#07151f")
	page_style.set_corner_radius_all(0)
	page_style.content_margin_left = 0
	page_style.content_margin_right = 0
	page_style.content_margin_top = 0
	page_style.content_margin_bottom = 0
	waiting_bookings_page.add_theme_stylebox_override("panel", page_style)
	waiting_bookings_page.mouse_filter = Control.MOUSE_FILTER_STOP
	waiting_bookings_page.visible = false
	add_child(waiting_bookings_page)
	waiting_bookings_page_margin = MarginContainer.new()
	waiting_bookings_page.add_child(waiting_bookings_page_margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ThemeService.dense_space("md"))
	waiting_bookings_page_margin.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := _label("WAITING BOOKINGS", 18, "#45d9ec")
	title.add_theme_font_size_override("font_size", 14)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back_button := _button("Map", _close_waiting_bookings_page)
	back_button.name = "WaitingBookingsBackButton"
	back_button.custom_minimum_size = Vector2(76, 48)
	back_button.accessibility_name = "Back to Map"
	header.add_child(back_button)
	var summary := _label("Review a booking, then return to its map marker.", 12, "#a8bac8")
	column.add_child(summary)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	waiting_bookings_page_list = VBoxContainer.new()
	waiting_bookings_page_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	waiting_bookings_page_list.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	scroll.add_child(waiting_bookings_page_list)

func _refresh_waiting_bookings_page() -> void:
	if not is_instance_valid(waiting_bookings_page_list):
		return
	for child in waiting_bookings_page_list.get_children():
		waiting_bookings_page_list.remove_child(child)
		child.queue_free()
	var waiting_orders := _waiting_orders_by_priority()
	if waiting_orders.is_empty():
		waiting_bookings_page_list.add_child(_label("No waiting bookings right now.", 14, "#a8bac8"))
		return
	for order in waiting_orders:
		var order_id := int(order.get("id", -1))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style("#102433", 12))
		waiting_bookings_page_list.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
		card.add_child(column)
		var details := VBoxContainer.new()
		column.add_child(details)
		var service := IDMServicePricing.short_label(str(order.get("service_type", "parcel_logistics")))
		details.add_child(_label("BOOKING %03d  ·  %s" % [order_id, service], 13, "#f1f6fa"))
		var eta := int(ceil(float(order.get("route_eta_seconds", 0.0)) / 60.0))
		var distance := float(order.get("route_distance_km", 0.0))
		details.add_child(_label("Waiting  ·  %s  ·  %.1f km  ·  ~%d min" % [_format_rm(float(order.get("payout", 0.0))), distance, eta], 11, "#a8bac8"))
		var pickup_uv: Vector2 = _as_vector2(order.get("pickup", ""), Vector2.ZERO)
		var destination_uv: Vector2 = _as_vector2(order.get("destination", ""), Vector2.ZERO)
		if geographic_map_available and not legacy_map_mode:
			var pickup_geo := geographic_service.uv_to_geo(pickup_uv)
			var destination_geo := geographic_service.uv_to_geo(destination_uv)
			var locations := _label("Pickup %.4f, %.4f  →  Drop-off %.4f, %.4f" % [pickup_geo.y, pickup_geo.x, destination_geo.y, destination_geo.x], 10, "#91a8ba")
			locations.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			details.add_child(locations)
		var candidates := _eligible_partner_candidates(order)
		var partner_picker := OptionButton.new()
		partner_picker.name = "PartnerPicker%d" % order_id
		partner_picker.custom_minimum_size = Vector2(0, 48)
		partner_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		partner_picker.fit_to_longest_item = false
		partner_picker.add_theme_font_size_override("font_size", int(round(12.0 * ui_scale)))
		partner_picker.accessibility_name = "Choose an eligible partner for booking %03d" % order_id
		for candidate in candidates:
			var rider_id := int(candidate.get("rider_id", -1))
			var label := "Recommended · Partner %02d" % rider_id if partner_picker.item_count == 0 else "Partner %02d" % rider_id
			if geographic_map_available and not legacy_map_mode:
				label += " · %.1f km to pickup" % float(candidate.get("pickup_distance_km", 0.0))
			partner_picker.add_item(label, rider_id)
		if partner_picker.item_count == 0:
			partner_picker.add_item("No eligible available partner", -1)
			partner_picker.disabled = true
		elif selected_dispatch_partner_id >= 0:
			for item_index in partner_picker.item_count:
				if partner_picker.get_item_id(item_index) == selected_dispatch_partner_id:
					partner_picker.select(item_index)
					break
		column.add_child(partner_picker)
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
		column.add_child(actions)
		var review := _button("Map", func(): _review_booking_on_map(order_id))
		review.name = "ReviewBooking%d" % order_id
		review.custom_minimum_size = Vector2(82, 48)
		review.accessibility_name = "Review booking %03d on map" % order_id
		actions.add_child(review)
		var dispatch := _button("Dispatch", func(): _dispatch(order_id, partner_picker.get_selected_id()))
		dispatch.name = "DispatchBooking%d" % order_id
		dispatch.custom_minimum_size = Vector2(0, 48)
		dispatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dispatch.accessibility_name = "Dispatch booking %03d to selected eligible partner" % order_id
		dispatch.disabled = candidates.is_empty()
		_set_button_variant(dispatch, "action")
		actions.add_child(dispatch)

func _schedule_waiting_bookings_refresh() -> void:
	if waiting_bookings_refresh_queued or not waiting_bookings_page_open:
		return
	waiting_bookings_refresh_queued = true
	call_deferred("_refresh_waiting_bookings_page_deferred")

func _refresh_waiting_bookings_page_deferred() -> void:
	waiting_bookings_refresh_queued = false
	if waiting_bookings_page_open:
		_refresh_waiting_bookings_page()

func _waiting_orders_by_priority() -> Array[Dictionary]:
	var waiting_orders: Array[Dictionary] = []
	for order in orders:
		if str(order.get("status", "")) == "Waiting": waiting_orders.append(order)
	waiting_orders.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var priority_a := int(a.get("express_priority", 0))
		var priority_b := int(b.get("express_priority", 0))
		if priority_a != priority_b: return priority_a > priority_b
		return float(a.get("created_seconds", 0.0)) < float(b.get("created_seconds", 0.0))
	)
	return waiting_orders

func _open_waiting_bookings_page() -> void:
	if not is_instance_valid(waiting_bookings_page):
		return
	waiting_bookings_page_open = true
	_refresh_waiting_bookings_page()
	waiting_bookings_page.visible = true
	_layout_ui()
	waiting_bookings_page.move_to_front()

func _close_waiting_bookings_page() -> void:
	waiting_bookings_page_open = false
	waiting_bookings_page.visible = false
	sheet_expanded = false
	status_label.text = ""
	_refresh()
	_layout_ui()

func _review_booking_on_map(order_id: int) -> void:
	waiting_bookings_page_open = false
	waiting_bookings_page.visible = false
	selected_tab = "Map"
	selected_order = order_id
	selected_rider_id = -1
	sheet_expanded = true
	status_label.text = ""
	_refresh()
	_layout_ui()

func _panel_style(color: String, radius: int, preserve_existing_spacing: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = ThemeService.color("panel")
	style.set_corner_radius_all(radius)
	style.content_margin_left = ThemeService.space("md") if preserve_existing_spacing else ThemeService.dense_space("md")
	style.content_margin_right = ThemeService.space("md") if preserve_existing_spacing else ThemeService.dense_space("md")
	style.content_margin_top = ThemeService.panel_padding("compact") if preserve_existing_spacing else ThemeService.dense_panel_padding("compact")
	style.content_margin_bottom = ThemeService.panel_padding("compact") if preserve_existing_spacing else ThemeService.dense_panel_padding("compact")
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = ThemeService.color("panel_border")
	return style

func _add_map_control(control_name: String, icon_name: String, accessible_label: String, callback: Callable) -> Button:
	var button := _button("", callback)
	button.name = control_name
	button.tooltip_text = accessible_label
	button.accessibility_name = accessible_label
	button.set_meta("accessible_label", accessible_label)
	button.set_meta("icon_name", icon_name)
	button.custom_minimum_size = Vector2.ONE * ThemeService.map_ui_size("touch_target")
	_set_button_variant(button, "quiet")
	var visual := _create_compact_button_visual(button, Vector2.ONE * ThemeService.map_ui_size("map_control"), "map")
	var icon := Control.new()
	icon.name = "MapControlIcon"
	icon.custom_minimum_size = Vector2.ONE * ThemeService.map_ui_size("map_icon")
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func(): _draw_map_control_icon(icon, icon_name))
	var icon_center := CenterContainer.new()
	icon_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.add_child(icon_center)
	icon_center.add_child(icon)
	map_controls.add_child(button)
	map_control_icons[icon_name] = icon
	return button

func _resize_compact_visual(button: Button, visual_size: Vector2) -> void:
	var visual := button.get_node_or_null("CompactVisual") as PanelContainer
	if not is_instance_valid(visual):
		return
	visual.custom_minimum_size = visual_size
	visual.offset_left = -visual_size.x * 0.5
	visual.offset_top = -visual_size.y * 0.5
	visual.offset_right = visual_size.x * 0.5
	visual.offset_bottom = visual_size.y * 0.5

func _create_compact_button_visual(button: Button, visual_size: Vector2, variant: String) -> PanelContainer:
	button.flat = true
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	var visual := PanelContainer.new()
	visual.name = "CompactVisual"
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.custom_minimum_size = visual_size
	visual.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	visual.offset_left = -visual_size.x * 0.5
	visual.offset_top = -visual_size.y * 0.5
	visual.offset_right = visual_size.x * 0.5
	visual.offset_bottom = visual_size.y * 0.5
	button.add_child(visual)
	_set_compact_visual_variant(visual, variant)
	return visual

func _compact_visual_label(visual: PanelContainer, text_value: String) -> Label:
	var label := Label.new()
	label.name = "CompactVisualLabel"
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", ThemeService.color("button_text"))
	visual.add_child(label)
	return label

func _set_compact_visual_variant(visual: PanelContainer, variant: String) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#102633", 0.82)
	if variant in ["action", "speed_selected"]:
		style.bg_color = Color("#40D4E5")
	elif variant == "speed":
		style.bg_color = Color("#122a37", 0.76)
	style.set_corner_radius_all(6 if variant == "map" else 7)
	style.content_margin_left = 2
	style.content_margin_right = 2
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	visual.add_theme_stylebox_override("panel", style)

func _map_control_layout_for(size: Vector2, insets: Vector4, layout_scale: float) -> Dictionary:
	var landscape := size.x > size.y
	# Keep the approved vertical stack whenever there is room for it. A compact
	# 3×3 fallback is only used below 500 CSS px high; phone landscape is covered
	# by the portrait-orientation screen, but this avoids a clipped test/layout.
	var compact_landscape := landscape and size.y / maxf(layout_scale, 0.001) < 500.0
	var columns := 3 if compact_landscape else 1
	var rows := 3 if compact_landscape else 7
	var side := float(ThemeService.map_ui_size("touch_target")) * layout_scale
	var gap := 0.0
	var width := float(columns) * side + float(columns - 1) * gap
	var height := float(rows) * side + float(rows - 1) * gap
	var top := 116.0 if landscape else 142.0
	# In landscape the booking sheet is a right-side card. Align the controls
	# with the exposed map edge just to its left; portrait uses the right edge.
	var right_inset := insets.z + 12.0 * layout_scale
	if landscape:
		right_inset += (352.0 + 12.0) * layout_scale
	return {
		"columns": columns,
		"left": -(right_inset + width),
		"right": -right_inset,
		"top": insets.y + top * layout_scale,
		"bottom": insets.y + top * layout_scale + height,
		"width": width,
		"height": height,
		"button_size": side,
		"gap": gap,
		"visible_button_size": float(ThemeService.map_ui_size("map_control")) * layout_scale,
	}

func _draw_map_control_icon(icon: Control, icon_name: String) -> void:
	var side := minf(icon.size.x, icon.size.y)
	if side <= 0.0:
		return
	var center := icon.size * 0.5
	var scale_factor := side / 24.0
	var stroke := 1.8 * scale_factor
	var color := ThemeService.color("button_text")
	var line := func(from: Vector2, to: Vector2) -> void: icon.draw_line(from, to, color, stroke, true)
	match icon_name:
		"zoom_in", "zoom_out":
			var radius := side * 0.27
			icon.draw_arc(center - Vector2(side * 0.04, side * 0.04), radius, 0.0, TAU, 28, color, stroke, true)
			line.call(center + Vector2(side * 0.16, side * 0.16), center + Vector2(side * 0.37, side * 0.37))
			line.call(center + Vector2(-side * 0.16, -side * 0.04), center + Vector2(side * 0.08, -side * 0.04))
			if icon_name == "zoom_in":
				line.call(center + Vector2(-side * 0.04, -side * 0.16), center + Vector2(-side * 0.04, side * 0.08))
		"center":
			icon.draw_arc(center, side * 0.20, 0.0, TAU, 24, color, stroke, true)
			icon.draw_circle(center, side * 0.055, color)
			line.call(center + Vector2(0, -side * 0.40), center + Vector2(0, -side * 0.27))
			line.call(center + Vector2(0, side * 0.27), center + Vector2(0, side * 0.40))
			line.call(center + Vector2(-side * 0.40, 0), center + Vector2(-side * 0.27, 0))
			line.call(center + Vector2(side * 0.27, 0), center + Vector2(side * 0.40, 0))
		"fit":
			var low := side * 0.20
			var high := side * 0.43
			for corner_value in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var corner: Vector2 = corner_value
				var origin := center + corner * low
				line.call(origin, center + Vector2(corner.x * high, corner.y * low))
				line.call(origin, center + Vector2(corner.x * low, corner.y * high))
		"follow":
			icon.draw_arc(center, side * 0.31, deg_to_rad(35.0), deg_to_rad(325.0), 28, color, stroke, true)
			icon.draw_circle(center, side * 0.085, color)
			line.call(center + Vector2(side * 0.18, -side * 0.24), center + Vector2(side * 0.36, -side * 0.39))
			line.call(center + Vector2(side * 0.36, -side * 0.39), center + Vector2(side * 0.33, -side * 0.22))
			line.call(center + Vector2(side * 0.36, -side * 0.39), center + Vector2(side * 0.20, -side * 0.37))
		"legend":
			for row in range(3):
				var y := center.y + (float(row) - 1.0) * side * 0.24
				icon.draw_circle(Vector2(center.x - side * 0.23, y), side * 0.055, color)
				line.call(Vector2(center.x - side * 0.08, y), Vector2(center.x + side * 0.36, y))
		"city_world":
			if world_map:
				icon.draw_rect(Rect2(center.x - side * 0.32, center.y - side * 0.34, side * 0.64, side * 0.68), color, false, stroke, true)
				line.call(center + Vector2(-side * 0.32, -side * 0.06), center + Vector2(side * 0.32, -side * 0.06))
				line.call(center + Vector2(-side * 0.1, -side * 0.34), center + Vector2(-side * 0.1, side * 0.34))
				line.call(center + Vector2(side * 0.12, -side * 0.34), center + Vector2(side * 0.12, side * 0.34))
			else:
				icon.draw_arc(center, side * 0.34, 0.0, TAU, 28, color, stroke, true)
				icon.draw_arc(center, side * 0.34, deg_to_rad(65.0), deg_to_rad(115.0), 14, color, stroke, true)
				icon.draw_arc(center, side * 0.34, deg_to_rad(245.0), deg_to_rad(295.0), 14, color, stroke, true)
				line.call(center + Vector2(-side * 0.34, 0), center + Vector2(side * 0.34, 0))
		"bookings":
			icon.draw_rect(Rect2(center.x - side * 0.32, center.y - side * 0.36, side * 0.64, side * 0.72), color, false, stroke, true)
			line.call(center + Vector2(-side * 0.18, -side * 0.12), center + Vector2(side * 0.18, -side * 0.12))
			line.call(center + Vector2(-side * 0.18, side * 0.08), center + Vector2(side * 0.18, side * 0.08))

func _build_map_legend() -> void:
	map_legend_panel = PanelContainer.new()
	map_legend_panel.name = "MapMarkerLegend"
	map_legend_panel.add_theme_stylebox_override("panel", _panel_style("#102433", 16))
	map_legend_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	map_legend_panel.visible = false
	add_child(map_legend_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	map_legend_panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := _label("MAP KEY", 12, "#45d9ec")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := _button("Close", _toggle_map_legend)
	close_button.custom_minimum_size = Vector2(56, 44)
	header.add_child(close_button)
	var entries := GridContainer.new()
	entries.columns = 2
	entries.add_theme_constant_override("h_separation", 8)
	entries.add_theme_constant_override("v_separation", 4)
	column.add_child(entries)
	for entry in [
		"Bicycle · rider partner", "Car · e-hailing driver",
		"Person · passenger", "Utensils · restaurant",
		"Store · merchant", "Parcel · logistics booking",
		"Pin · pickup", "Flag · drop-off",
		"Warehouse · hub", "Truck · express booking",
	]:
		var label := _label(entry, 10, "#d7e3e9")
		label.custom_minimum_size = Vector2(108, 34)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entries.add_child(label)
	_layout_map_legend()

func _toggle_map_legend() -> void:
	map_legend_open = not map_legend_open
	if is_instance_valid(map_legend_button):
		map_legend_button.tooltip_text = "Hide map marker legend" if map_legend_open else "Show the map marker legend"
		map_legend_button.accessibility_name = map_legend_button.tooltip_text
		map_legend_button.set_meta("accessible_label", map_legend_button.tooltip_text)
		_set_button_variant(map_legend_button, "action" if map_legend_open else "quiet")
	_update_map_legend_visibility()
	_layout_map_legend()

func _update_map_legend_visibility() -> void:
	if is_instance_valid(map_legend_panel):
		map_legend_panel.visible = map_legend_open and game_session_started and not main_menu_active and selected_tab == "Map"

func _layout_map_legend() -> void:
	if not is_instance_valid(map_legend_panel):
		return
	var panel_width := minf(252.0, maxf(176.0, viewport_size.x - safe_insets.x - safe_insets.z - 24.0))
	var panel_height := minf(246.0, maxf(188.0, viewport_size.y - safe_insets.y - safe_insets.w - 32.0))
	var x := safe_insets.x + 12.0
	if x + panel_width > viewport_size.x - safe_insets.z - 8.0:
		x = viewport_size.x - safe_insets.z - panel_width - 8.0
	var y := maxf(safe_insets.y + 12.0, (viewport_size.y - panel_height) * 0.5)
	map_legend_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	map_legend_panel.offset_left = x
	map_legend_panel.offset_top = y
	map_legend_panel.offset_right = x + panel_width
	map_legend_panel.offset_bottom = y + panel_height

func _label(text: String, size: int, color: String) -> Label:
	var label := Label.new()
	label.text = text
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var dense_size := ThemeService.dense_font_size("caption")
	if size >= 19:
		dense_size = ThemeService.dense_font_size("title")
	elif size >= 16:
		dense_size = ThemeService.dense_font_size("section")
	elif size >= 13:
		dense_size = ThemeService.dense_font_size("body")
	label.add_theme_font_size_override("font_size", maxi(ThemeService.dense_font_size("caption"), int(round(float(dense_size) * ui_scale))))
	label.add_theme_color_override("font_color", ThemeService.resolve_existing_text(Color(color)))
	return label

func _layout_ui() -> void:
	if not is_instance_valid(map_view) or not is_instance_valid(sheet) or not is_instance_valid(bottom_nav):
		return
	var previous_viewport := viewport_size
	var previous_map_rect := _map_content_rect(previous_viewport)
	var window := get_window()
	var window_size := Vector2(window.size)
	# Use the actual Godot UI coordinate space, not the browser's CSS canvas
	# dimensions. With canvas_items stretch those may differ on non-baseline
	# phones; mixing them makes centered cards exceed the visible viewport.
	viewport_size = get_viewport_rect().size
	if viewport_size.x <= 0 or viewport_size.y <= 0:
		viewport_size = window_size
	var viewport_changed := previous_viewport != viewport_size
	if viewport_changed:
		map_camera.viewport_changed(previous_viewport, viewport_size, previous_map_rect, _map_content_rect(viewport_size))
	var is_landscape := viewport_size.x > viewport_size.y
	var is_desktop := viewport_size.x >= 1024.0 and viewport_size.y >= 600.0
	var responsive_scale := minf(viewport_size.x / 390.0, viewport_size.y / 844.0)
	# Keep portrait component geometry in the viewport's native responsive space;
	# Godot's expanded canvas already adapts anchors. Only typography scales down
	# on narrow phones so we do not compound viewport scaling and clip cards.
	ui_layout_scale = 1.0
	ui_scale = clampf(responsive_scale, 0.9, 1.0)
	if is_landscape and not is_desktop:
		# Godot's portrait canvas scale is based on the short landscape height.
		# Compensate UI geometry and offsets so touch targets stay CSS-sized.
		ui_layout_scale = clampf(844.0 / viewport_size.y, 1.0, 2.2)
		ui_scale = ui_layout_scale
	elif is_desktop:
		ui_layout_scale = 1.0
		ui_scale = 1.0
	browser_viewport_metrics = _query_browser_viewport_metrics()
	if not browser_viewport_metrics.is_empty():
		var browser_safe: Dictionary = browser_viewport_metrics.get("safeAreaCss", {})
		safe_insets_css = Vector4(float(browser_safe.get("left", 0.0)), float(browser_safe.get("top", 0.0)), float(browser_safe.get("right", 0.0)), float(browser_safe.get("bottom", 0.0)))
	var canvas_rect: Dictionary = browser_viewport_metrics.get("canvasRect", {})
	var measured_canvas_size := Vector2(float(canvas_rect.get("width", 0.0)), float(canvas_rect.get("height", 0.0)))
	if measured_canvas_size.x > 0.0 and measured_canvas_size.y > 0.0:
		canvas_css_size = measured_canvas_size
		canvas_css_origin = Vector2(float(canvas_rect.get("x", 0.0)), float(canvas_rect.get("y", 0.0)))
	else:
		canvas_css_size = viewport_size
		canvas_css_origin = Vector2.ZERO
	var css_to_ui_x := viewport_size.x / canvas_css_size.x if canvas_css_size.x > 0.0 else 1.0
	var css_to_ui_y := viewport_size.y / canvas_css_size.y if canvas_css_size.y > 0.0 else 1.0
	css_to_ui = Vector2(css_to_ui_x, css_to_ui_y)
	safe_insets = _safe_insets_to_godot(safe_insets_css, viewport_size, canvas_css_size)
	if is_instance_valid(save_overlay) and save_overlay.name == "ManualSaveOverlay":
		var modal_center := save_overlay.get_child(0) as CenterContainer if save_overlay.get_child_count() > 0 else null
		if is_instance_valid(modal_center):
			modal_center.offset_left = safe_insets.x + 12.0
			modal_center.offset_right = -(safe_insets.z + 12.0)
			modal_center.offset_top = safe_insets.y + 12.0
			modal_center.offset_bottom = -(safe_insets.w + 12.0)
		var modal_card := save_overlay.find_child("ManualSaveCard", true, false) as PanelContainer
		if is_instance_valid(modal_card):
			modal_card.custom_minimum_size.x = minf(520.0, viewport_size.x - safe_insets.x - safe_insets.z - 32.0)
		var slot_scroll := save_overlay.find_child("ManualSaveSlotsScroll", true, false) as ScrollContainer
		if is_instance_valid(slot_scroll):
			slot_scroll.custom_minimum_size.x = maxf(0.0, modal_card.custom_minimum_size.x - 40.0) if is_instance_valid(modal_card) else 0.0
			slot_scroll.custom_minimum_size.y = minf(270.0, maxf(180.0, viewport_size.y - safe_insets.y - safe_insets.w - 360.0))
	for speed_button in speed_buttons.values():
		speed_button.add_theme_font_size_override("font_size", maxi(1, int(round(11.0 * css_to_ui.y))))
	if is_instance_valid(follow_rider_button):
		follow_rider_button.tooltip_text = "Exit rider follow mode" if map_camera.follow_enabled else "Follow selected delivery partner"
		follow_rider_button.accessibility_name = follow_rider_button.tooltip_text
		follow_rider_button.set_meta("accessible_label", follow_rider_button.tooltip_text)
		_set_button_variant(follow_rider_button, "action" if map_camera.follow_enabled else "quiet")
	for nav_button in nav_buttons.values():
		nav_button.add_theme_font_size_override("font_size", int(round(12.0 * ui_scale)))
	for tab in nav_labels:
		var nav_label: Label = nav_labels[tab]
		nav_label.text = "Ops" if tab == "Operations" and viewport_size.x < 520.0 and not is_landscape else tab
		nav_label.add_theme_font_size_override("font_size", int(round(12.0 * ui_scale)))
	brand_label.add_theme_font_size_override("font_size", int(round(ThemeService.font_size("section") * ui_scale)))
	active_jobs_label.add_theme_font_size_override("font_size", int(round(ThemeService.font_size("caption") * ui_scale)))
	pending_jobs_label.add_theme_font_size_override("font_size", int(round(ThemeService.font_size("caption") * ui_scale)))
	cash_label.add_theme_font_size_override("font_size", int(round(16.0 * ui_scale)))
	available_label.add_theme_font_size_override("font_size", int(round(ThemeService.font_size("caption") * ui_scale)))
	status_label.add_theme_font_size_override("font_size", int(round(13.0 * ui_scale)))
	pause_button.add_theme_font_size_override("font_size", int(round(11.0 * ui_scale)))
	if is_instance_valid(pause_visual_label): pause_visual_label.add_theme_font_size_override("font_size", maxi(1, int(round(11.0 * css_to_ui.y))))
	_update_sim_controls()
	var sim_row := sim_controls.get_child(0) as HBoxContainer
	if sim_row != null:
		sim_row.add_theme_constant_override("separation", int(round(2.0 * css_to_ui.x)))
	var speed_style := sim_controls.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	speed_style.content_margin_left = 5.0 * css_to_ui.x
	speed_style.content_margin_right = 5.0 * css_to_ui.x
	sim_controls.add_theme_stylebox_override("panel", speed_style)
	var nav_row := bottom_nav.get_node_or_null("NavigationTouchRow") as HBoxContainer
	if nav_row != null:
		nav_row.add_theme_constant_override("separation", 0)
	if is_instance_valid(map_city_world_button):
		map_city_world_button.accessibility_name = "Return to City view" if world_map else "Switch to World view"
		map_city_world_button.tooltip_text = map_city_world_button.accessibility_name
		map_city_world_button.set_meta("accessible_label", map_city_world_button.accessibility_name)
		var city_world_icon := map_control_icons.get("city_world") as Control
		if is_instance_valid(city_world_icon): city_world_icon.queue_redraw()
	var selected := _find_order(selected_order)
	var order_detail_open: bool = selected_tab == "Map" and not selected.is_empty() and (selected["status"] == "Waiting" or str(selected["status"]).begins_with("On route"))
	var map_collapsed := selected_tab == "Map" and not sheet_expanded
	var full_page_tab := game_session_started and selected_tab != "Map" and not waiting_bookings_page_open and not main_menu_active
	var nav_height := float(ThemeService.map_ui_size("touch_target")) * css_to_ui.y
	var sheet_height: int = 260 if sheet_expanded else 104
	if is_landscape:
		sheet_height = 210 if sheet_expanded else 100
	if is_desktop:
		sheet_height = 260 if sheet_expanded else 104
	if selected_tab == "Settings" and sheet_expanded and not is_landscape:
		sheet_height = 368
	if selected_tab == "Map" and sheet_expanded:
		if selected.is_empty():
			sheet_height = 206 if not is_landscape else 184
		elif str(selected.get("status", "")).begins_with("On route"):
			sheet_height = 204 if not is_landscape else 176
	if map_collapsed:
		sheet_height = 62
	var safe_left := safe_insets.x
	var safe_top := safe_insets.y
	var safe_right := safe_insets.z
	var safe_bottom := safe_insets.w

	hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud.offset_left = safe_left + 12 * ui_layout_scale
	hud.offset_top = safe_top + 8 * ui_layout_scale
	hud.offset_right = -safe_right - 12 * ui_layout_scale
	hud.offset_bottom = safe_top + 64 * ui_layout_scale
	sim_controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	sim_controls.offset_left = safe_left + 12 * css_to_ui.x
	sim_controls.offset_top = safe_top + 64 * ui_layout_scale
	var sim_available_width := maxf(0.0, viewport_size.x - safe_left - safe_right - 24.0 * css_to_ui.x)
	var sim_width := minf(344.0 * css_to_ui.x, sim_available_width)
	sim_controls.offset_right = sim_controls.offset_left + sim_width
	sim_controls.offset_bottom = sim_controls.offset_top + ThemeService.map_ui_size("touch_target") * css_to_ui.y
	var segment_width := floorf(maxf(30.0 * css_to_ui.x, (sim_width - 20.0 * css_to_ui.x) / 6.0))
	pause_button.custom_minimum_size = Vector2(segment_width, ThemeService.map_ui_size("touch_target") * css_to_ui.y)
	_resize_compact_visual(pause_button, Vector2(maxf(24.0 * css_to_ui.x, segment_width - 6.0 * css_to_ui.x), ThemeService.map_ui_size("speed_strip") * css_to_ui.y))
	for speed_button in speed_buttons.values():
		speed_button.custom_minimum_size = Vector2(segment_width, ThemeService.map_ui_size("touch_target") * css_to_ui.y)
		speed_button.add_theme_font_size_override("font_size", maxi(1, int(round(11.0 * css_to_ui.y))))
		_resize_compact_visual(speed_button, Vector2(maxf(24.0 * css_to_ui.x, segment_width - 6.0 * css_to_ui.x), ThemeService.map_ui_size("speed_strip") * css_to_ui.y))

	# Keep the seven actions in a vertical stack except on very short landscape
	# viewports, where a compact grid avoids clipping under the rotate prompt.
	var control_scale := css_to_ui.x
	var control_layout := _map_control_layout_for(viewport_size, safe_insets, control_scale)
	map_controls.columns = int(control_layout["columns"])
	map_controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	map_controls.offset_left = float(control_layout["left"])
	map_controls.offset_right = float(control_layout["right"])
	map_controls.offset_top = float(control_layout["top"])
	map_controls.offset_bottom = float(control_layout["bottom"])
	for map_control in map_controls.get_children():
		var map_button := map_control as Button
		map_button.custom_minimum_size = Vector2.ONE * float(control_layout["button_size"])
		var map_icon := map_button.find_child("MapControlIcon", true, false) as Control
		if is_instance_valid(map_icon): map_icon.custom_minimum_size = Vector2.ONE * ThemeService.map_ui_size("map_icon") * control_scale
	map_controls.queue_sort()
	_layout_map_legend()
	_update_map_legend_visibility()

	bottom_nav.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	if is_desktop:
		var nav_width := 296.0 * css_to_ui.x
		bottom_nav.offset_left = maxf(safe_left + 12 * css_to_ui.x, (viewport_size.x - nav_width) * 0.5)
		bottom_nav.offset_right = -maxf(safe_right + 12 * css_to_ui.x, (viewport_size.x - nav_width) * 0.5)
	else:
		bottom_nav.offset_left = safe_left + 8 * css_to_ui.x
		bottom_nav.offset_right = -safe_right - 8 * css_to_ui.x
	bottom_nav.offset_top = -safe_bottom - nav_height
	bottom_nav.offset_bottom = -safe_bottom
	nav_backplate.offset_top = (ThemeService.map_ui_size("touch_target") - ThemeService.map_ui_size("bottom_nav")) * 0.5 * css_to_ui.y
	nav_backplate.offset_bottom = -nav_backplate.offset_top
	var nav_backplate_style := nav_backplate.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	nav_backplate_style.set_corner_radius_all(int(round(10.0 * minf(css_to_ui.x, css_to_ui.y))))
	nav_backplate.add_theme_stylebox_override("panel", nav_backplate_style)
	for nav_button in nav_buttons.values():
		nav_button.custom_minimum_size.y = ThemeService.map_ui_size("touch_target") * css_to_ui.y
		var nav_icon := nav_icons.get(str(nav_button.tooltip_text)) as Control
		if is_instance_valid(nav_icon): nav_icon.custom_minimum_size = Vector2.ONE * ThemeService.map_ui_size("nav_icon") * css_to_ui.y
	bottom_nav.custom_minimum_size.y = nav_height
	var booking_row_node := bookings_button.find_child("BookingsVisualRow", true, false) as HBoxContainer
	if is_instance_valid(booking_row_node):
		booking_row_node.add_theme_constant_override("separation", int(round(5.0 * css_to_ui.x)))

	bookings_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bookings_button.offset_left = safe_left + 12.0 * css_to_ui.x
	bookings_button.offset_right = safe_left + 160.0 * css_to_ui.x
	bookings_button.offset_top = -(safe_bottom + nav_height + (8 + ThemeService.map_ui_size("touch_target")) * css_to_ui.y)
	bookings_button.offset_bottom = -(safe_bottom + nav_height + 8.0 * css_to_ui.y)
	bookings_button.custom_minimum_size = Vector2(148.0 * css_to_ui.x, ThemeService.map_ui_size("touch_target") * css_to_ui.y)
	_resize_compact_visual(bookings_button, Vector2(148.0 * css_to_ui.x, ThemeService.map_ui_size("booking_action") * css_to_ui.y))
	bookings_button.add_theme_font_size_override("font_size", maxi(1, int(round(11.0 * css_to_ui.y))))
	if is_instance_valid(bookings_visual_label): bookings_visual_label.add_theme_font_size_override("font_size", maxi(1, int(round(11.0 * css_to_ui.y))))
	bookings_button.visible = game_session_started and selected_tab == "Map" and not main_menu_active and not waiting_bookings_page_open and not sheet_expanded
	if full_page_tab:
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sheet.offset_left = (safe_left + 12.0) * ui_layout_scale
		sheet.offset_right = -(safe_right + 12.0) * ui_layout_scale
		sheet.offset_top = (safe_top + 12.0) * ui_layout_scale
		sheet.offset_bottom = -(safe_bottom + (nav_height + 8.0) * ui_layout_scale)
		sheet.add_theme_stylebox_override("panel", _panel_style("#07151f", 18))
	elif map_collapsed:
		sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		sheet.offset_left = -(safe_right + 176.0 * ui_layout_scale)
		sheet.offset_right = -(safe_right + 12.0 * ui_layout_scale)
		sheet.offset_top = -(safe_bottom + (nav_height + 8 + sheet_height) * ui_layout_scale)
		sheet.offset_bottom = -(safe_bottom + (nav_height + 8) * ui_layout_scale)
		var compact_style := _panel_style("#102433", 16)
		compact_style.content_margin_left = ThemeService.dense_space("sm") * ui_layout_scale
		compact_style.content_margin_right = ThemeService.dense_space("sm") * ui_layout_scale
		compact_style.content_margin_top = ThemeService.dense_panel_padding("compact") * ui_layout_scale
		compact_style.content_margin_bottom = ThemeService.dense_panel_padding("compact") * ui_layout_scale
		sheet.add_theme_stylebox_override("panel", compact_style)
	elif is_desktop or is_landscape:
		sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		sheet.offset_left = -352 * ui_layout_scale
		sheet.offset_right = -safe_right - 12 * ui_layout_scale
		sheet.offset_top = -safe_bottom - (nav_height + 8 + sheet_height) * ui_layout_scale
		sheet.offset_bottom = -safe_bottom - (nav_height + 8) * ui_layout_scale
		sheet.add_theme_stylebox_override("panel", _panel_style("#102433", 22))
	else:
		sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		sheet.offset_left = safe_left + 10 * ui_layout_scale
		sheet.offset_right = -safe_right - 10 * ui_layout_scale
		sheet.offset_top = -safe_bottom - (nav_height + 8 + sheet_height) * ui_layout_scale
		sheet.offset_bottom = -safe_bottom - (nav_height + 8) * ui_layout_scale
		sheet.add_theme_stylebox_override("panel", _panel_style("#102433", 22))
	sheet_handle_row.visible = not map_collapsed and not full_page_tab
	sheet_header_row.visible = not map_collapsed
	sheet_content.add_theme_constant_override("separation", 0 if map_collapsed else (ThemeService.dense_space("xs") if is_landscape and sheet_expanded else ThemeService.dense_space("sm")))

	if is_instance_valid(sheet_toggle_button):
		sheet_toggle_button.visible = selected_tab == "Map"
		sheet_toggle_button.text = "Hide" if sheet_expanded else "Expand"
		sheet_toggle_button.add_theme_font_size_override("font_size", int(round(15.0 * ui_scale)))
	if is_instance_valid(sheet_header_label):
		sheet_header_label.text = _sheet_title()
	if is_instance_valid(sheet_handle_row):
		sheet_handle_row.custom_minimum_size.y = (8 if is_landscape and sheet_expanded else 10) * ui_layout_scale
	if is_instance_valid(sheet_toggle_button):
		sheet_toggle_button.custom_minimum_size = Vector2(76, 40 if is_landscape and sheet_expanded else 44) * ui_layout_scale
	if is_instance_valid(order_list):
		order_list.add_theme_constant_override("separation", 3 if sheet_expanded else 0)
		if is_instance_valid(sheet_subtabs):
			# Map scale is now a dedicated floating control; only secondary pages
			# expose subnavigation inside the content sheet.
			sheet_subtabs.visible = selected_tab != "Map" and (sheet_expanded or map_collapsed)
			for subtab in sheet_subtabs.get_children():
				subtab.custom_minimum_size.y = (40 if is_landscape and sheet_expanded else 46) * ui_layout_scale
		sheet_body.visible = not map_collapsed and (sheet_expanded or selected_tab == "Map")
		order_list.visible = true
		if not sheet_expanded and selected_tab == "Map":
			for child in order_list.get_children():
				child.visible = false
			if order_list.get_child_count() > 0:
				order_list.get_child(0).visible = true
	if is_instance_valid(status_label):
		var active_map_order: bool = selected_tab == "Map" and not selected.is_empty() and (selected["status"] == "Waiting" or str(selected["status"]).begins_with("On route"))
		status_label.visible = not map_collapsed and status_label.text != "" and (sheet_expanded or selected_tab == "Map") and not active_map_order
	if is_instance_valid(company_setup_center) and is_instance_valid(company_setup_card):
		company_setup_center.offset_left = (safe_left + 12.0) * ui_layout_scale
		company_setup_center.offset_right = -(safe_right + 12.0) * ui_layout_scale
		company_setup_center.offset_top = (safe_top + 12.0) * ui_layout_scale
		company_setup_center.offset_bottom = -(safe_bottom + 12.0) * ui_layout_scale
		company_setup_card.custom_minimum_size.x = maxf(0.0, minf(366.0, viewport_size.x - safe_left - safe_right - 24.0 * ui_layout_scale))
	if is_instance_valid(waiting_bookings_page_margin):
		waiting_bookings_page_margin.add_theme_constant_override("margin_left", int(round((safe_left + 12.0) * ui_layout_scale)))
		waiting_bookings_page_margin.add_theme_constant_override("margin_right", int(round((safe_right + 12.0) * ui_layout_scale)))
		waiting_bookings_page_margin.add_theme_constant_override("margin_top", int(round((safe_top + 12.0) * ui_layout_scale)))
		waiting_bookings_page_margin.add_theme_constant_override("margin_bottom", int(round((safe_bottom + 12.0) * ui_layout_scale)))
	if not main_menu_active:
		bottom_nav.visible = game_session_started and not waiting_bookings_page_open
		waiting_bookings_page.visible = waiting_bookings_page_open and game_session_started
		var map_page_active := game_session_started and selected_tab == "Map" and not waiting_bookings_page_open
		map_view.visible = map_page_active
		hud.visible = map_page_active
		sim_controls.visible = map_page_active
		map_controls.visible = map_page_active
		bookings_button.visible = map_page_active and not sheet_expanded
		sheet.visible = game_session_started and (full_page_tab or selected_tab == "Map" and sheet_expanded)
		_set_map_dom_visible(map_page_active)
	for tab in nav_buttons:
		var nav_button: Button = nav_buttons[tab]
		var selected_button: bool = tab == selected_tab
		_set_button_variant(nav_button, "selected" if selected_button else "nav")
	map_view.queue_redraw()
	_sync_map_input_blockers()
	_publish_layout_diagnostics()
	# Keep the persistent navigation above a tall or expanded sheet. The sheet
	# is deliberately allowed to grow for readable booking details, but must not
	# make the four primary destinations visually or physically inaccessible.
	if waiting_bookings_page_open and waiting_bookings_page.visible:
		waiting_bookings_page.move_to_front()
	elif not main_menu_active and not is_instance_valid(save_overlay) and not is_instance_valid(new_game_confirmation) and not is_instance_valid(return_menu_confirmation):
		bottom_nav.move_to_front()
		if map_legend_panel.visible:
			map_legend_panel.move_to_front()
			bottom_nav.move_to_front()
	if viewport_changed:
		call_deferred("_refresh")
		if main_menu_active and not is_instance_valid(new_game_confirmation) and not is_instance_valid(save_overlay):
			call_deferred("_render_main_menu")

func _ui_size(value: float) -> float:
	return value * ui_layout_scale

func _read_safe_insets() -> Vector4:
	return safe_insets

func _query_safe_insets() -> Vector4:
	var metrics := _query_browser_viewport_metrics()
	var safe: Dictionary = metrics.get("safeAreaCss", {})
	return Vector4(float(safe.get("left", 0.0)), float(safe.get("top", 0.0)), float(safe.get("right", 0.0)), float(safe.get("bottom", 0.0)))

func _query_browser_viewport_metrics() -> Dictionary:
	if not Engine.has_singleton("JavaScriptBridge"):
		return {}
	var bridge: Object = Engine.get_singleton("JavaScriptBridge")
	if bridge == null:
		return {}
	var raw: Variant = bridge.call("eval", "JSON.stringify(window.IDMViewportMetrics ? window.IDMViewportMetrics() : {})", true)
	if raw == null:
		return {}
	var parsed: Variant = JSON.parse_string(str(raw))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

func _safe_insets_to_godot(css_insets: Vector4, godot_viewport: Vector2, css_canvas_size: Vector2) -> Vector4:
	var scale_x := godot_viewport.x / css_canvas_size.x if css_canvas_size.x > 0.0 else 1.0
	var scale_y := godot_viewport.y / css_canvas_size.y if css_canvas_size.y > 0.0 else 1.0
	return Vector4(css_insets.x * scale_x, css_insets.y * scale_y, css_insets.z * scale_x, css_insets.w * scale_y)

func _update_safe_area(delta: float) -> void:
	if not Engine.has_singleton("JavaScriptBridge"):
		return
	safe_area_refresh_elapsed += delta
	if safe_area_refresh_elapsed < 0.5:
		return
	safe_area_refresh_elapsed = 0.0
	var metrics := _query_browser_viewport_metrics()
	var queried := _query_safe_insets()
	var canvas_rect: Dictionary = metrics.get("canvasRect", {})
	var size := Vector2(float(canvas_rect.get("width", 0.0)), float(canvas_rect.get("height", 0.0)))
	if queried != safe_insets_css or size.x > 0.0 and size.y > 0.0 and size != canvas_css_size:
		safe_insets_css = queried
		browser_viewport_metrics = metrics
		call_deferred("_layout_ui")

func _maplibre_call(expression: String) -> Variant:
	if not Engine.has_singleton("JavaScriptBridge"):
		return null
	var bridge: Object = Engine.get_singleton("JavaScriptBridge")
	if bridge == null:
		return null
	return bridge.call("eval", expression, true)

func _maplibre_ready() -> bool:
	return _javascript_truth(_maplibre_call("Boolean(window.IDMMap && window.IDMMap.isReady())"))

func _javascript_truth(value: Variant) -> bool:
	if typeof(value) == TYPE_BOOL:
		return value
	return str(value).to_lower() in ["true", "1"]

func _maplibre_active() -> bool:
	return geographic_map_available and not legacy_map_mode and maplibre_initialized

func _browser_camera_snapshot() -> Dictionary:
	var raw: Variant = _maplibre_call("window.IDMMap ? JSON.stringify(window.IDMMap.getCamera()) : ''")
	if not raw is String or raw.is_empty():
		return {}
	var parsed := JSON.new()
	if parsed.parse(raw) != OK or typeof(parsed.data) != TYPE_DICTIONARY:
		return {}
	return parsed.data

func _update_browser_map(delta: float) -> void:
	if not Engine.has_singleton("JavaScriptBridge"):
		return
	if selected_tab != "Map" or waiting_bookings_page_open:
		_maplibre_call("window.IDMMap.setVisible(false)")
		return
	var ready := _maplibre_ready()
	if not ready:
		return
	if not maplibre_initialized:
		_maplibre_call("window.IDMMap.setTheme(%s)" % JSON.stringify(ThemeService.mode))
		if geographic_map_available and not legacy_map_mode:
			var center := _starting_location_center()
			var target_zoom := DEFAULT_CITY_ZOOM
			if pending_map_camera.has("center") and pending_map_camera["center"] is Array and pending_map_camera["center"].size() >= 2:
				center = pending_map_camera["center"]
				target_zoom = float(pending_map_camera.get("zoom", DEFAULT_CITY_ZOOM))
			elif not last_city_camera.is_empty():
				center = last_city_camera.get("center", center)
				target_zoom = float(last_city_camera.get("zoom", target_zoom))
			_maplibre_call("window.IDMMap.setVisible(true)")
			_maplibre_call("window.IDMMap.setView(%s, %s, 0)" % [JSON.stringify(center), JSON.stringify(target_zoom)])
		else:
			_maplibre_call("window.IDMMap.setVisible(false)")
		maplibre_initialized = true
		pending_map_camera.clear()
	if not geographic_map_available or legacy_map_mode:
		_maplibre_call("window.IDMMap.setVisible(false)")
		return
	_maplibre_call("window.IDMMap.setVisible(true)")
	map_camera_sync_elapsed += delta
	if map_camera_sync_elapsed < 0.10 and not map_camera.follow_enabled:
		return
	map_camera_sync_elapsed = 0.0
	if map_camera.follow_enabled and followed_rider_id >= 0:
		var camera := _browser_camera_snapshot()
		if not camera.is_empty():
			browser_map_state = camera
			map_camera.follow_enabled = _javascript_truth(_maplibre_call("Boolean(window.IDMMap.isFollowing())"))
			if not map_camera.follow_enabled:
				followed_rider_id = -1
				_update_follow_button()
	else:
		browser_map_state = _browser_camera_snapshot()
		if not browser_map_state.is_empty():
			last_city_camera = browser_map_state.duplicate(true)
	map_view.queue_redraw()

func _screen_for_uv(uv: Vector2) -> Vector2:
	return map_camera.world_to_screen(uv, _map_content_rect(map_view.size))

## Push simulation-owned geographic coordinates to MapLibre. MapLibre owns
## projection and camera transforms; Godot never paints map-world overlays in
## screen coordinates while the geographic map is active.
func _sync_geographic_overlays() -> void:
	if not _maplibre_active() or not _maplibre_ready():
		return
	if not _javascript_truth(_maplibre_call("Boolean(window.IDMMap && window.IDMMap.setGameplayOverlays && window.IDMMap.setRiderPositions)")):
		return
	var selected := _find_order(selected_order)
	var signature_data: Array = [selected_order, selected_rider_id]
	for order in orders:
		signature_data.append([
			int(order.get("id", -1)), str(order.get("status", "")),
			str(order.get("service_type", "parcel_logistics")),
			Vector2(order.get("pickup", Vector2.ZERO)), Vector2(order.get("destination", Vector2.ZERO)),
		])
	for rider in riders:
		var rider_id := int(rider.get("id", -1))
		var active_sim: IDMRouteSimulation = route_simulations.get(rider_id)
		if active_sim != null and active_sim.is_active():
			# Include routed geometry so a legitimate reroute refreshes its GeoJSON
			# without sending route data through the per-frame position bridge.
			signature_data.append(["rider-route", rider_id, active_sim.phase, int(rider.get("order_id", -1)), active_sim.current_route_points().hash()])
	var static_signature := JSON.stringify(signature_data)
	var rider_features: Array[Dictionary] = []
	for rider in riders:
		var rider_uv: Vector2 = rider.get("position", Vector2.ZERO)
		var rider_geo := geographic_service.uv_to_geo(rider_uv)
		var rider_id := int(rider.get("id", -1))
		var rider_busy := str(rider.get("status", "ready")) == "busy"
		var assigned_order := _find_order(int(rider.get("order_id", -1))) if rider_busy else {}
		var assigned_service := str(assigned_order.get("service_type", ""))
		var rider_feature := {
			"id": "rider-%d" % rider_id,
			"kind": _partner_map_marker_kind(rider_busy, assigned_service),
			"service": assigned_service,
			"accessibleLabel": "%s partner %02d" % ["Active" if rider_busy else "Available", rider_id],
			"status": str(rider.get("status", "ready")),
			"selected": rider_id == selected_rider_id or (not selected.is_empty() and int(selected.get("rider", -1)) == rider_id),
			"coordinates": [rider_geo.x, rider_geo.y],
		}
		var active_route_sim: IDMRouteSimulation = route_simulations.get(rider_id)
		if active_route_sim != null and active_route_sim.is_active():
			rider_feature["routePhase"] = active_route_sim.phase
			rider_feature["routeProgress"] = active_route_sim.time_on_leg_seconds
			rider_feature["routeActive"] = true
		rider_features.append(rider_feature)
	var followed_marker_id := "rider-%d" % followed_rider_id if map_camera.follow_enabled and followed_rider_id >= 0 else ""
	if static_signature == geographic_static_overlay_signature:
		# One per-frame bridge payload carries both the marker and follow sample;
		# MapLibre interpolates both from the same road-segment progress.
		_maplibre_call("window.IDMMap.setRiderPositions(%s, %s)" % [JSON.stringify(rider_features), JSON.stringify(followed_marker_id)])
		return
	var route_features: Array[Dictionary] = []
	var rider_route_features: Array[Dictionary] = []
	var marker_features: Array[Dictionary] = []
	var selected_id := int(selected.get("id", -1)) if not selected.is_empty() else -1
	var selected_sim: IDMRouteSimulation
	if not selected.is_empty():
		selected_sim = route_simulations.get(int(selected.get("rider", -1)))
	for rider in riders:
		var route_rider_id := int(rider.get("id", -1))
		var route_sim: IDMRouteSimulation = route_simulations.get(route_rider_id)
		if route_sim == null or not route_sim.is_active():
			continue
		var assigned_order := _find_order(int(rider.get("order_id", -1)))
		var assigned_service := str(assigned_order.get("service_type", ""))
		var partner_kind := _partner_map_marker_kind(true, assigned_service)
		var assigned_order_id := int(assigned_order.get("id", -1))
		var route_phase := "pickup" if route_sim.phase == IDMRouteSimulation.PHASE_PICKUP else "delivery"
		var route_coordinates: Array = []
		for point_value in route_sim.current_route_points():
			var point_geo := geographic_service.uv_to_geo(Vector2(point_value))
			route_coordinates.append([point_geo.x, point_geo.y])
		var segment_times := route_sim.current_route_segment_times()
		if route_coordinates.size() >= 2 and segment_times.size() == route_coordinates.size() - 1:
			route_features.append({
				"id": "rider-%d-%s" % [route_rider_id, route_phase],
				"phase": route_phase,
				"service": assigned_service,
				"partnerKind": partner_kind,
				"selected": assigned_order_id == selected_id,
				"coordinates": route_coordinates,
			})
			rider_route_features.append({
				"id": "rider-%d" % route_rider_id,
				"phase": route_sim.phase,
				"coordinates": route_coordinates,
				"segmentTimes": segment_times,
			})
	if selected_sim != null and selected_sim.is_active():
		# Keep both legs visible for the selected booking, matching the existing
		# selection behavior while all other deliveries show their active leg.
		var selected_rider := _find_rider(int(selected.get("rider", -1)))
		var selected_service := str(selected.get("service_type", ""))
		var selected_partner_kind := _partner_map_marker_kind(true, selected_service)
		var companion_phase := "delivery" if selected_sim.phase == IDMRouteSimulation.PHASE_PICKUP else "pickup"
		var companion_route: Dictionary = selected_sim.dropoff_route if companion_phase == "delivery" else selected_sim.pickup_route
		var companion_coordinates: Array = []
		for point_value in companion_route.get("points", []):
			var point_geo := geographic_service.uv_to_geo(Vector2(point_value))
			companion_coordinates.append([point_geo.x, point_geo.y])
		if companion_coordinates.size() >= 2:
			route_features.append({
				"id": "rider-%d-%s" % [int(selected_rider.get("id", -1)), companion_phase],
				"phase": companion_phase,
				"service": selected_service,
				"partnerKind": selected_partner_kind,
				"selected": true,
				"coordinates": companion_coordinates,
			})
	for order in orders:
		if str(order.get("status", "")) in ["Delivered", "Cancelled"]:
			continue
		var order_id := int(order.get("id", -1))
		var is_selected := order_id == selected_id
		var destination_uv: Vector2 = order.get("destination", Vector2.ZERO)
		var destination := geographic_service.uv_to_geo(destination_uv)
		var active := str(order.get("status", "")).begins_with("On route")
		marker_features.append({
			"id": "booking-%d-destination" % order_id,
			"kind": "destination" if active else _booking_marker_kind(str(order.get("service_type", "parcel_logistics"))),
			"accessibleLabel": "Drop-off for booking %03d" % order_id if active else "%s booking %03d" % [IDMServicePricing.short_label(str(order.get("service_type", "parcel_logistics"))), order_id],
			"service": str(order.get("service_type", "parcel_logistics")),
			"status": str(order.get("status", "Waiting")),
			"selected": is_selected,
			"bookingId": order_id,
			"coordinates": [destination.x, destination.y],
		})
		if is_selected:
			var pickup_uv: Vector2 = order.get("pickup", destination_uv)
			var pickup := geographic_service.uv_to_geo(pickup_uv)
			marker_features.append({
				"id": "booking-%d-pickup" % order_id,
				"kind": "pickup",
				"accessibleLabel": "Pickup for booking %03d" % order_id,
				"status": str(order.get("status", "Waiting")),
				"selected": true,
				"bookingId": order_id,
				"coordinates": [pickup.x, pickup.y],
			})
	marker_features.append_array(rider_features)
	var payload := {"routes": route_features, "markers": marker_features, "riderRoutes": rider_route_features}
	_maplibre_call("window.IDMMap.setGameplayOverlays(%s)" % JSON.stringify(payload))
	geographic_static_overlay_signature = static_signature
	_maplibre_call("window.IDMMap.setRiderPositions(%s, %s)" % [JSON.stringify(rider_features), JSON.stringify(followed_marker_id)])

func _booking_marker_kind(service_id: String) -> String:
	match service_id:
		"food_delivery": return "booking_food"
		"parcel_logistics": return "booking_parcel"
		"e_hailing": return "booking_passenger"
		"express_logistics": return "booking_express"
		_: return "booking_parcel"

func _partner_map_marker_kind(is_busy: bool, service_id: String) -> String:
	if not is_busy:
		return "rider_available"
	match service_id:
		"e_hailing": return "driver_car"
		"express_logistics": return "express_truck"
		_: return "rider_active"

func _sync_map_input_blockers() -> void:
	browser_block_rects.clear()
	for node in get_children():
		if node is Control and node != map_view and node.visible:
			var rect: Rect2 = node.get_global_rect()
			if rect.size.x > 0.0 and rect.size.y > 0.0:
				browser_block_rects.append({
					"x": canvas_css_origin.x + rect.position.x / maxf(css_to_ui.x, 0.001),
					"y": canvas_css_origin.y + rect.position.y / maxf(css_to_ui.y, 0.001),
					"width": rect.size.x / maxf(css_to_ui.x, 0.001),
					"height": rect.size.y / maxf(css_to_ui.y, 0.001),
				})
	browser_block_rects_dirty = true

func _flush_map_input_blockers() -> void:
	if not browser_block_rects_dirty or not Engine.has_singleton("JavaScriptBridge"):
		return
	_maplibre_call("window.IDMMap && window.IDMMap.setBlockRects(%s)" % JSON.stringify(browser_block_rects))
	browser_block_rects_dirty = false

func _safe_value(bridge: Object, side: String) -> float:
	var value: Variant = bridge.call("eval", "parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--idm-safe-" + side + "')) || 0", true)
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return clampf(float(value), 0.0, 80.0)
	return 0.0

func _control_bounds(control: Control) -> Dictionary:
	if not is_instance_valid(control):
		return {}
	var bounds := control.get_global_rect()
	return {"x": bounds.position.x, "y": bounds.position.y, "width": bounds.size.x, "height": bounds.size.y}

func _publish_layout_diagnostics() -> void:
	if not Engine.has_singleton("JavaScriptBridge"):
		return
	var payload := {
		"godotViewport": {"width": viewport_size.x, "height": viewport_size.y},
		"rootBounds": _control_bounds(self),
		"hudBounds": _control_bounds(hud),
		"bottomNavigationBounds": _control_bounds(bottom_nav),
		"speedControlsBounds": _control_bounds(sim_controls),
		"mapControlsBounds": _control_bounds(map_controls),
		"bookingsButtonBounds": _control_bounds(bookings_button),
		"mapLibreBoundsCss": browser_viewport_metrics.get("mapLibreRect", {}),
		"canvasBoundsCss": browser_viewport_metrics.get("canvasRect", {}),
		"safeAreaCss": browser_viewport_metrics.get("safeAreaCss", {}),
		"safeAreaGodot": {"left": safe_insets.x, "top": safe_insets.y, "right": safe_insets.z, "bottom": safe_insets.w},
		"cssToGodotScale": {"x": css_to_ui.x, "y": css_to_ui.y},
		"canvasCssOrigin": {"x": canvas_css_origin.x, "y": canvas_css_origin.y},
	}
	_maplibre_call("window.IDMGameLayoutMetrics=%s" % JSON.stringify(payload))

func _sheet_title() -> String:
	match selected_tab:
		"Map":
			var selected := _find_order(selected_order)
			if not selected.is_empty():
				var service := IDMServicePricing.short_label(str(selected.get("service_type", "parcel_logistics")))
				var state := str(selected.get("status", "Waiting")).to_upper()
				return "%s  ·  BOOKING %03d  ·  %s" % [service, int(selected.get("id", 0)), state]
			if sheet_expanded:
				return "KL + SELANGOR  ·  OPENSTREETMAP" if geographic_map_available and not legacy_map_mode else "PARCELS  ·  FICTIONAL CITY MAP"
			return "%d BOOKINGS WAITING  ·  TAP A PIN" % _waiting_count()
		"Operations": return "OPERATIONS  ·  " + selected_subtab.to_upper()
		"Finance": return "COMPANY FINANCES"
		_: return "SETTINGS  ·  " + selected_subtab.to_upper()

func _zoom_map(factor: float, screen_point: Vector2 = Vector2(-1.0, -1.0)) -> void:
	if not is_instance_valid(map_view):
		return
	if _maplibre_active():
		var anchor := map_view.size * 0.5 if screen_point.x < 0.0 or screen_point.y < 0.0 else screen_point
		_maplibre_call("window.IDMMap.zoomBy(%s, [%s, %s], 200)" % [JSON.stringify(factor), JSON.stringify(anchor.x), JSON.stringify(anchor.y)])
		return
	var anchor := map_view.size * 0.5 if screen_point.x < 0.0 or screen_point.y < 0.0 else screen_point
	map_camera.zoom_at(factor, anchor, map_view.size)
	map_view.queue_redraw()

func _clamp_map_pan() -> void:
	map_camera.clamp_pan(map_view.size)

func _recenter_map() -> void:
	if _maplibre_active():
		_maplibre_call("window.IDMMap.setView(%s, %s, 350)" % [JSON.stringify([DEFAULT_CITY_CENTER.x, DEFAULT_CITY_CENTER.y]), JSON.stringify(DEFAULT_CITY_ZOOM)])
		map_camera.follow_enabled = false
		followed_rider_id = -1
		return
	map_camera.recenter()
	followed_rider_id = -1
	map_view.queue_redraw()

func _restore_city_camera() -> void:
	if _maplibre_active() and not last_city_camera.is_empty():
		var center: Array = last_city_camera.get("center", [DEFAULT_CITY_CENTER.x, DEFAULT_CITY_CENTER.y])
		_maplibre_call("window.IDMMap.setView(%s, %s, 450)" % [JSON.stringify(center), JSON.stringify(last_city_camera.get("zoom", DEFAULT_CITY_ZOOM))])
	else:
		_recenter_map()

func _toggle_follow(rider_id: int) -> void:
	if followed_rider_id == rider_id and map_camera.follow_enabled:
		map_camera.follow_enabled = false
		followed_rider_id = -1
		_maplibre_call("window.IDMMap.stopFollow()")
		status_label.text = "Follow camera off"
		_refresh()
		return
	var rider := _find_rider(rider_id)
	if rider.is_empty():
		return
	followed_rider_id = rider_id
	map_camera.set_follow(true, rider["position"], _map_content_rect(map_view.size), map_view.size)
	if _maplibre_active():
		_maplibre_call("window.IDMMap.setFollowRider(%s)" % JSON.stringify("rider-%d" % rider_id))
	status_label.text = "Following partner %02d · pan map to stop" % rider_id
	map_view.queue_redraw()
	_refresh()

func _find_rider(rider_id: int) -> Dictionary:
	for rider in riders:
		if int(rider.get("id", -1)) == rider_id:
			return rider
	return {}

func _toggle_world() -> void:
	world_map = not world_map
	selected_subtab = "World" if world_map else "City"
	map_mode = selected_subtab
	map_camera.zoom = 0.7 if world_map else 1.0
	map_camera.pan = Vector2.ZERO
	if _maplibre_active():
		if world_map:
			_maplibre_call("window.IDMMap.setView([102, 20], 2.5, 500)")
		else:
			_restore_city_camera()
	map_camera.follow_enabled = false
	followed_rider_id = -1
	status_label.text = "World overview" if world_map else "City map"
	_refresh()
	_layout_ui()

func _set_subtab(name: String) -> void:
	selected_subtab = name
	sheet_expanded = true
	if selected_tab == "Map":
		map_mode = name
		world_map = name == "World"
		map_camera.zoom = 0.7 if world_map else 1.0
		map_camera.pan = Vector2.ZERO
		if _maplibre_active():
			if world_map:
				_maplibre_call("window.IDMMap.setView([102, 20], 2.5, 500)")
			else:
				_restore_city_camera()
		map_camera.follow_enabled = false
		followed_rider_id = -1
		map_view.queue_redraw()
		status_label.text = name + " map"
	else:
		status_label.text = name + " selected"
	_refresh()

func _set_tab(name: String) -> void:
	selected_tab = name
	sheet_expanded = name != "Map"
	if name == "Map":
		selected_subtab = "World" if world_map else "City"
	else:
		selected_subtab = {"Operations":"Fleet", "Finance":"Overview", "Settings":"Game"}.get(name, "City")
	status_label.text = ""
	_refresh()

func _toggle_sheet() -> void:
	sheet_expanded = not sheet_expanded
	_layout_ui()

func _on_map_input(event: InputEvent) -> void:
	if _maplibre_active():
		if event is InputEventScreenTouch:
			# Web browsers synthesize compatibility mouse events after touch. Do
			# not let one finger tap be interpreted a second time as a double-tap.
			last_touch_input_msec = Time.get_ticks_msec()
			if event.pressed:
				touch_points[event.index] = event.position
				if touch_points.size() == 1:
					gesture_start = event.position
					suppress_tap = false
				else:
					suppress_tap = true
					_stop_follow_for_manual_gesture()
			else:
				touch_points.erase(event.index)
				if touch_points.is_empty() and not suppress_tap and event.position.distance_to(gesture_start) < 12.0:
					_queue_map_tap(event.position)
				if touch_points.is_empty():
					suppress_tap = false
			if event.pressed and event.position.distance_to(gesture_start) > 12.0:
				suppress_tap = true
				_stop_follow_for_manual_gesture()
		elif event is InputEventScreenDrag:
			if event.position.distance_to(gesture_start) > 12.0:
				suppress_tap = true
				_stop_follow_for_manual_gesture()
		elif event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT and Time.get_ticks_msec() - last_touch_input_msec < 700:
				return
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
				pending_tap = false
				pending_tap_generation += 1
				last_tap_msec = 0
				suppress_tap = true # Browser native dblclick is forwarded by the JS bridge.
			elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				gesture_start = event.position
				suppress_tap = false
			elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and not suppress_tap and event.position.distance_to(gesture_start) < 12.0:
				_queue_map_tap(event.position)
			elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
				_stop_follow_for_manual_gesture()
		elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			if event.position.distance_to(gesture_start) > 12.0:
				suppress_tap = true
				_stop_follow_for_manual_gesture()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
			if touch_points.size() == 1:
				gesture_start = event.position
				gesture_pan = map_camera.pan
				suppress_tap = false
			elif touch_points.size() == 2:
				var points: Array = touch_points.values()
				pinch_distance = Vector2(points[0]).distance_to(Vector2(points[1]))
				pinch_active = true
				suppress_tap = true
				_stop_follow_for_manual_gesture()
		else:
			touch_points.erase(event.index)
			if pinch_active:
				pinch_active = false
				pinch_distance = 0.0
				suppress_tap = true
			elif touch_points.is_empty() and not suppress_tap:
				var now := Time.get_ticks_msec()
				if now - last_tap_msec < 320:
					_zoom_map(1.4, event.position)
				else:
					_select_marker(event.position)
				last_tap_msec = now
			if touch_points.size() == 1:
				var remaining_point: Vector2 = touch_points.values()[0]
				gesture_start = remaining_point
				gesture_pan = map_camera.pan
				suppress_tap = true
	elif event is InputEventScreenDrag:
		if touch_points.has(event.index):
			touch_points[event.index] = event.position
		if touch_points.size() >= 2:
			var points: Array = touch_points.values()
			var new_distance := Vector2(points[0]).distance_to(Vector2(points[1]))
			var pinch_center := (Vector2(points[0]) + Vector2(points[1])) * 0.5
			if pinch_distance > 0.0 and new_distance > 0.0:
				_zoom_map(new_distance / pinch_distance, pinch_center)
			pinch_distance = new_distance
			pinch_active = true
			suppress_tap = true
		elif event.position.distance_to(gesture_start) > 8.0:
			suppress_tap = true
			_stop_follow_for_manual_gesture()
			map_camera.pan = gesture_pan + event.position - gesture_start
			_clamp_map_pan()
			map_view.queue_redraw()

func _queue_map_tap(point: Vector2) -> void:
	# Mobile Safari does not reliably synthesize dblclick for canvas touches.
	# The MapLibre bridge recognizes two stationary native touch taps and zooms
	# at their anchor; consume that result here to avoid selecting an order or
	# applying a second zoom on the second tap.
	if _javascript_truth(_maplibre_call("Boolean(window.IDMMap && window.IDMMap.consumeTouchDoubleTap())")):
		pending_tap = false
		pending_tap_generation += 1
		last_tap_msec = 0
		return
	var now := Time.get_ticks_msec()
	if now - last_tap_msec < 320:
		pending_tap = false
		pending_tap_generation += 1
		last_tap_msec = 0
		_maplibre_call("window.IDMMap.zoomBy(1.5, [%s, %s], 200)" % [JSON.stringify(point.x), JSON.stringify(point.y)])
		return
	last_tap_msec = now
	pending_tap = true
	pending_tap_point = point
	pending_tap_generation += 1
	var generation := pending_tap_generation
	get_tree().create_timer(0.32).timeout.connect(func():
		if pending_tap and generation == pending_tap_generation:
			pending_tap = false
			_select_marker(point)
	)

func _forward_map_input(event: InputEvent) -> void:
	var payload: Dictionary = {}
	if event is InputEventScreenTouch:
		payload = {"type": "screen_touch", "pressed": event.pressed, "index": event.index, "positionX": event.position.x, "positionY": event.position.y, "pointerType": "touch"}
	elif event is InputEventScreenDrag:
		payload = {"type": "screen_drag", "index": event.index, "positionX": event.position.x, "positionY": event.position.y, "pointerType": "touch"}
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			payload = {"type": "wheel", "clientX": event.position.x, "clientY": event.position.y, "deltaY": -120.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 120.0}
		elif event.button_index == MOUSE_BUTTON_LEFT:
			payload = {"type": "pointerdown" if event.pressed else "pointerup", "pointerId": 1, "pointerType": "mouse", "clientX": event.position.x, "clientY": event.position.y, "button": 0, "buttons": 1 if event.pressed else 0}
	elif event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			payload = {"type": "pointermove", "pointerId": 1, "pointerType": "mouse", "clientX": event.position.x, "clientY": event.position.y, "button": 0, "buttons": 1}
	if not payload.is_empty():
		_maplibre_call("window.IDMMap.forwardPointerEvent(%s)" % JSON.stringify(payload))
	elif event is InputEventMagnifyGesture:
		_zoom_map(event.factor, event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
			_zoom_map(1.4, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_map(1.15, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_map(0.87, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				gesture_start = event.position
				gesture_pan = map_camera.pan
				suppress_tap = false
			elif not suppress_tap:
				_select_marker(event.position)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if event.position.distance_to(gesture_start) > 8.0:
			suppress_tap = true
			_stop_follow_for_manual_gesture()
			map_camera.pan = gesture_pan + event.position - gesture_start
			_clamp_map_pan()
			map_view.queue_redraw()

func _stop_follow_for_manual_gesture() -> void:
	if map_camera.follow_enabled:
		map_camera.follow_enabled = false
		followed_rider_id = -1
		_maplibre_call("window.IDMMap && window.IDMMap.stopFollow()")
		_update_follow_button()

func _update_follow_button() -> void:
	if not is_instance_valid(follow_rider_button):
		return
	follow_rider_button.tooltip_text = "Exit rider follow mode" if map_camera.follow_enabled else "Follow selected delivery partner"
	follow_rider_button.accessibility_name = follow_rider_button.tooltip_text
	follow_rider_button.set_meta("accessible_label", follow_rider_button.tooltip_text)
	_set_button_variant(follow_rider_button, "action" if map_camera.follow_enabled else "quiet")

func _select_marker(point: Vector2) -> void:
	if _maplibre_active():
		var raw: Variant = _maplibre_call("JSON.stringify(window.IDMMap.pickBookingAt(%s, %s) || null)" % [JSON.stringify(point.x), JSON.stringify(point.y)])
		if not raw is String or raw in ["", "null", "<null>"]:
			return
		var parsed := JSON.new()
		if parsed.parse(raw) != OK or typeof(parsed.data) != TYPE_DICTIONARY:
			return
		if str(parsed.data.get("kind", "")) == "rider":
			var rider_id := int(parsed.data.get("riderId", -1))
			var rider := _find_rider(rider_id)
			if rider.is_empty():
				return
			selected_rider_id = rider_id
			if _partner_is_available(rider):
				selected_dispatch_partner_id = rider_id
			var active_order := _find_order(int(rider.get("order_id", -1))) if str(rider.get("status", "ready")) == "busy" else {}
			if not active_order.is_empty() and str(active_order.get("status", "")) not in ["Delivered", "Cancelled"]:
				selected_order = int(active_order.get("id", -1))
				sheet_expanded = true
				status_label.text = "Active partner %02d · booking %03d" % [rider_id, selected_order]
			else:
				var current_order := _find_order(selected_order)
				if not current_order.is_empty() and str(current_order.get("status", "")) == "Waiting" and _partner_is_eligible_for_order(rider, current_order):
					sheet_expanded = true
					status_label.text = "Partner %02d selected for booking %03d" % [rider_id, int(current_order.get("id", -1))]
				else:
					selected_order = -1
					sheet_expanded = false
					status_label.text = "Available partner %02d · ready for a booking" % rider_id
			_refresh()
			return
		var booking_id := int(parsed.data.get("bookingId", -1))
		var booking := _find_order(booking_id)
		if booking.is_empty() or str(booking.get("status", "")) in ["Delivered", "Cancelled"]:
			return
		selected_order = booking_id
		if str(booking.get("status", "")).begins_with("On route"):
			selected_rider_id = int(booking.get("rider", -1))
			selected_dispatch_partner_id = selected_rider_id
		elif not _partner_is_available(_find_rider(selected_dispatch_partner_id)) or not _partner_is_eligible_for_order(_find_rider(selected_dispatch_partner_id), booking):
			selected_dispatch_partner_id = -1
		sheet_expanded = true
		status_label.text = ""
		_refresh()
		return
	var map_rect := _map_content_rect(map_view.size)
	for order in orders:
		if order["status"] == "Waiting":
			var screen_destination := _screen_for_uv(order["destination"])
			if point.distance_to(screen_destination) < 30:
				selected_order = order["id"]
				sheet_expanded = true
				_refresh()
				return

func _button(label: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.set_meta("ui_variant", "default")
	button.custom_minimum_size.y = maxf(44.0, _ui_size(ThemeService.control_height("compact")))
	button.pressed.connect(callback)
	button.add_theme_font_size_override("font_size", int(round(ThemeService.dense_font_size("body") * ui_scale)))
	button.add_theme_color_override("font_color", ThemeService.color("button_text"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = ThemeService.color("button")
	normal.set_corner_radius_all(ThemeService.corner_radius("control"))
	normal.content_margin_left = ThemeService.dense_space("sm")
	normal.content_margin_right = ThemeService.dense_space("sm")
	normal.content_margin_top = 3
	normal.content_margin_bottom = 3
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = ThemeService.color("button_hover")
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate()
	pressed.bg_color = ThemeService.color("accent_fill")
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate()
	disabled.bg_color = ThemeService.color("panel_border")
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_disabled_color", ThemeService.color("muted"))
	return button

func _set_button_variant(button: Button, variant: String) -> void:
	if not is_instance_valid(button):
		return
	button.set_meta("ui_variant", variant)
	var normal := StyleBoxFlat.new()
	match variant:
		"speed_selected": normal.bg_color = ThemeService.color("accent_fill")
		"speed": normal.bg_color = Color("#153140", 0.58)
		"selected": normal.bg_color = ThemeService.color("selected")
		"action": normal.bg_color = ThemeService.color("accent_fill")
		"quiet": normal.bg_color = ThemeService.color("panel")
		_: normal.bg_color = ThemeService.color("button")
	normal.set_corner_radius_all(9 if variant in ["speed", "speed_selected"] else ThemeService.corner_radius("control"))
	normal.content_margin_left = ThemeService.dense_space("sm")
	normal.content_margin_right = ThemeService.dense_space("sm")
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = ThemeService.color("button_hover")
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = ThemeService.color("accent_fill")
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color("#04252d") if variant in ["action", "speed_selected"] else ThemeService.color("button_text"))
	var compact_visual := button.get_node_or_null("CompactVisual") as PanelContainer
	if is_instance_valid(compact_visual):
		_set_compact_visual_variant(compact_visual, variant)
		var compact_label := compact_visual.get_node_or_null("CompactVisualLabel") as Label
		if is_instance_valid(compact_label):
			compact_label.add_theme_color_override("font_color", Color("#04252d") if variant in ["action", "speed_selected"] else ThemeService.color("button_text"))
	for icon in nav_icons.values():
		if is_instance_valid(icon):
			icon.queue_redraw()
	for icon in map_control_icons.values():
		if is_instance_valid(icon):
			icon.queue_redraw()

func _draw_nav_icon(icon: Control, kind: String, button: Button) -> void:
	var variant := str(button.get_meta("ui_variant", "default"))
	var color := ThemeService.color("accent") if variant == "selected" else ThemeService.color("muted")
	var icon_scale := minf(icon.size.x, icon.size.y) / 20.0 * 1.5
	icon.draw_set_transform(Vector2.ZERO, 0.0, Vector2(icon_scale, icon_scale))
	var points: PackedVector2Array
	match kind:
		"Map":
			points = PackedVector2Array([Vector2(2, 3), Vector2(6, 2), Vector2(10, 4), Vector2(14, 2), Vector2(14, 13), Vector2(10, 15), Vector2(6, 13), Vector2(2, 15), Vector2(2, 3)])
			icon.draw_polyline(points, color, 1.6, true)
			icon.draw_line(Vector2(6, 2), Vector2(6, 13), color, 1.2, true)
			icon.draw_line(Vector2(10, 4), Vector2(10, 15), color, 1.2, true)
		"Operations":
			icon.draw_rect(Rect2(2, 3, 12, 11), color, false, 1.5)
			icon.draw_line(Vector2(2, 7), Vector2(14, 7), color, 1.4, true)
			icon.draw_line(Vector2(6, 1.5), Vector2(6, 4), color, 1.4, true)
			icon.draw_line(Vector2(10, 1.5), Vector2(10, 4), color, 1.4, true)
		"Finance":
			icon.draw_line(Vector2(2, 14), Vector2(14, 14), color, 1.4, true)
			icon.draw_rect(Rect2(3, 8, 2.5, 6), color, true)
			icon.draw_rect(Rect2(7.5, 5, 2.5, 9), color, true)
			icon.draw_rect(Rect2(12, 2, 2.5, 12), color, true)
		"Settings":
			icon.draw_circle(Vector2(8, 8), 5.2, color, false, 1.5, true)
			icon.draw_circle(Vector2(8, 8), 1.8, color, false, 1.4, true)
			for angle in range(0, 360, 45):
				var direction := Vector2.RIGHT.rotated(deg_to_rad(float(angle)))
				icon.draw_line(Vector2(8, 8) + direction * 6.0, Vector2(8, 8) + direction * 7.5, color, 1.5, true)

func _on_theme_changed(_mode: String) -> void:
	_load_map_texture()
	_maplibre_call("window.IDMMap && window.IDMMap.setTheme(%s)" % JSON.stringify(ThemeService.mode))
	_apply_theme_to_ui()
	if is_instance_valid(map_view):
		map_view.queue_redraw()

func _apply_theme_to_ui() -> void:
	for node in find_children("*", "PanelContainer", true, false):
		var style: StyleBoxFlat = node.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		style.bg_color = ThemeService.color("panel")
		style.border_color = ThemeService.color("panel_border")
		node.add_theme_stylebox_override("panel", style)
	for node in find_children("*", "Button", true, false):
		var button: Button = node
		var variant := str(button.get_meta("ui_variant", "default"))
		_set_button_variant(button, variant)
	for node in find_children("*", "Label", true, false):
		var label: Label = node
		label.add_theme_color_override("font_color", ThemeService.resolve_existing_text(label.get_theme_color("font_color")))

func _spawn_order(contract: Dictionary = {}, forced_service_id: String = "") -> bool:
	if service_management.services.is_empty():
		service_management.begin_new_session(player_company_service if not player_company_service.is_empty() else "parcel_logistics")
	if orders.size() >= 5:
		for index in orders.size():
			if orders[index]["status"] == "Delivered":
				orders.remove_at(index)
				break
		if orders.size() >= 5:
			return false
	var service_id := ""
	if not forced_service_id.is_empty():
		service_id = forced_service_id
	elif not contract.is_empty():
		service_id = str(contract.get("service_id", "merchant_delivery"))
	else:
		var available_counts: Dictionary = {}
		for active_service in service_management.active_service_ids():
			var eligible_count := 0
			if active_service == "food_delivery" and service_management.restaurants.is_empty():
				available_counts[active_service] = 0
				continue
			for candidate_partner in riders:
				if _partner_is_eligible_for_order(candidate_partner, {"status":"Waiting", "service_type":active_service}): eligible_count += 1
			available_counts[active_service] = eligible_count
		var game_hour := int(floor(elapsed / 3600.0)) % 24
		var founder_service := player_company_service if IDMServiceExpansionConfig.SERVICE_IDS.has(player_company_service) else "parcel_logistics"
		# Honour the selected founding service for its first generated booking;
		# after that, active services share the market-demand selection.
		if service_management.is_active(founder_service) and int(service_management.services[founder_service].get("bookings_created", 0)) == 0:
			service_id = founder_service
		else:
			service_id = service_management.select_service_for_demand(game_hour, available_counts, int(floor(elapsed / 86400.0)) % 7)
		if service_id.is_empty():
			return false
	if not service_management.is_active(service_id):
		return false
	if service_id == "food_delivery" and service_management.restaurants.is_empty(): return false
	var viewport_size := get_viewport_rect().size
	var min_x := 0.12
	var max_x := 0.60
	var min_y := 0.35
	var max_y := 0.62
	if viewport_size.x > viewport_size.y:
		max_x = 0.52
		min_y = 0.34
		max_y = 0.74
	var pickup := Vector2.ZERO
	var destination := Vector2.ZERO
	var dropoff_route: Dictionary = {}
	if geographic_map_available and not legacy_map_mode:
		if not road_network_available:
			status_label.text = road_router.last_error if road_router.last_error != "" else "Road routing data is unavailable"
			return false
		for attempt in 20:
			pickup = road_router.random_location_for_view(viewport_size)
			destination = _random_order_location(viewport_size)
			if destination.x < 0.0:
				continue
			if pickup.distance_to(destination) < 0.025:
				continue
			dropoff_route = road_router.route_between_uv(pickup, destination)
			if dropoff_route.get("ok", false) and _has_reachable_partner(pickup, service_id):
				break
		if not dropoff_route.get("ok", false) or not _has_reachable_partner(pickup, service_id):
			status_label.text = "No connected road job is available in this area yet"
			return false
	else:
		pickup = Vector2(randf_range(min_x, max_x), randf_range(min_y, max_y))
		destination = Vector2(randf_range(min_x, max_x), randf_range(min_y, max_y))
	var duplicate_point := false
	for existing in orders:
		if existing["status"] != "Delivered" and destination.distance_to(existing["destination"]) < 0.06:
			duplicate_point = true
			break
	if duplicate_point and geographic_map_available and not legacy_map_mode:
		for attempt in 20:
			pickup = road_router.random_location_for_view(viewport_size)
			destination = _random_order_location(viewport_size)
			if destination.x < 0.0:
				continue
			if pickup.distance_to(destination) >= 0.025:
				dropoff_route = road_router.route_between_uv(pickup, destination)
				if dropoff_route.get("ok", false) and _has_reachable_partner(pickup, service_id):
					duplicate_point = false
					for existing in orders:
						if existing["status"] != "Delivered" and destination.distance_to(existing["destination"]) < 0.06:
							duplicate_point = true
							break
					if not duplicate_point:
						break
	if duplicate_point:
		return false
	var route_distance_km := float(dropoff_route.get("distance_km", 0.0))
	var route_eta_seconds := float(dropoff_route.get("estimated_time_seconds", 0.0))
	var max_cargo_weight := 15.0
	var max_cargo_volume := 60.0
	for candidate_partner in riders:
		var candidate_vehicle := str(candidate_partner.get("vehicle_type", "motorcycle"))
		if service_management.vehicle_compatible(service_id, candidate_vehicle, {"parcel_weight_kg":0.0,"parcel_volume_l":0.0}):
			var vehicle_capacity: Dictionary = IDMServiceExpansionConfig.VEHICLE_CARGO.get(candidate_vehicle, {})
			max_cargo_weight = maxf(max_cargo_weight, float(vehicle_capacity.get("weight_kg", 15.0)))
			max_cargo_volume = maxf(max_cargo_volume, float(vehicle_capacity.get("volume_l", 60.0)))
	var parcel_weight := randf_range(0.1, max_cargo_weight) if service_id in ["parcel_logistics", "merchant_delivery"] else 0.0
	var parcel_volume := minf(max_cargo_volume, maxf(1.0, parcel_weight * randf_range(1.0, 3.0))) if parcel_weight > 0.0 else 0.0
	var parcel_option: String = ["economy", "standard", "scheduled"][randi_range(0, 2)] if service_id == "parcel_logistics" else "standard"
	var has_six_seater := false
	for candidate_partner in riders:
		if str(candidate_partner.get("vehicle_type", "")) == "passenger_mpv": has_six_seater = true; break
	var ride_class: String = ["economy", "comfort", "premium"][randi_range(0, 2)] if service_id == "e_hailing" else "economy"
	var passenger_count := randi_range(5, 6) if service_id == "e_hailing" and has_six_seater and randi_range(0, 9) == 0 else randi_range(1, 4) if service_id == "e_hailing" else 0
	if service_id == "e_hailing":
		ride_class = "six_seater" if passenger_count > 4 else ride_class
	var contract_discount := int(contract.get("discount_bps", 0))
	if not contract.is_empty(): contract_discount = service_management.effective_contract_discount_bps(contract)
	var price_quote := service_management.quote(service_id, route_distance_km, route_eta_seconds / 60.0, parcel_weight, parcel_option, ride_class, contract_discount)
	var estimated_fare_sen := int(price_quote.get("fare_sen", 0))
	if not contract.is_empty() and int(contract.get("agreed_price_sen", 0)) > 0:
		estimated_fare_sen = int(floor(float(contract.get("agreed_price_sen", estimated_fare_sen)) * float(10000 - contract_discount) / 10000.0))
		price_quote["fare_sen"] = estimated_fare_sen
		price_quote["total_rm"] = float(estimated_fare_sen) / 100.0
		var contract_price_snapshot: Dictionary = price_quote.get("pricing_snapshot", {}).duplicate(true)
		contract_price_snapshot["contract_id"] = str(contract.get("id", ""))
		contract_price_snapshot["agreed_price_sen"] = int(contract.get("agreed_price_sen", estimated_fare_sen))
		contract_price_snapshot["merchant_discount_bps"] = contract_discount
		contract_price_snapshot["final_fare_sen"] = estimated_fare_sen
		price_quote["pricing_snapshot"] = contract_price_snapshot
	var estimated_fare := float(estimated_fare_sen) / 100.0
	var order := {
		"id": next_order_id,
		"service_type": service_id,
		"price_quote": price_quote,
		"fare_sen": estimated_fare_sen,
		"created_seconds": elapsed,
		"parcel_weight_kg": parcel_weight,
		"parcel_volume_l": parcel_volume,
		"parcel_category": service_management.parcel_category(parcel_weight, parcel_volume) if parcel_weight > 0.0 else "",
		"parcel_option": parcel_option,
		"passenger_count": passenger_count,
		"required_seats": passenger_count,
		"ride_class": ride_class,
		"pickup": pickup,
		"destination": destination,
		"pickup_latitude": geographic_service.uv_to_geo(pickup).y if geographic_map_available and not legacy_map_mode else null,
		"pickup_longitude": geographic_service.uv_to_geo(pickup).x if geographic_map_available and not legacy_map_mode else null,
		"destination_latitude": geographic_service.uv_to_geo(destination).y if geographic_map_available and not legacy_map_mode else null,
		"destination_longitude": geographic_service.uv_to_geo(destination).x if geographic_map_available and not legacy_map_mode else null,
		"coordinate_reference": "EPSG:4326" if geographic_map_available and not legacy_map_mode else "legacy_normalized",
		"payout": estimated_fare,
		"status": "Waiting",
		"rider": -1,
		"route_distance_km": route_distance_km,
		"route_eta_seconds": route_eta_seconds,
	}
	if service_id == "parcel_logistics" and parcel_option == "scheduled":
		order["scheduled_window_start"] = elapsed + randf_range(3600.0, 21600.0)
		order["scheduled_window_end"] = float(order.scheduled_window_start) + 7200.0
		order["deadline_seconds"] = float(order.scheduled_window_end)
	elif service_id == "parcel_logistics":
		order["deadline_seconds"] = elapsed + float(IDMServiceExpansionConfig.PARCEL_OPTIONS[parcel_option].commitment_seconds)
	else:
		order["deadline_seconds"] = elapsed + 14400.0
	if service_id == "food_delivery":
		var restaurant := service_management.choose_restaurant()
		if restaurant.is_empty(): return false
		order["restaurant_name"] = str(restaurant.get("name", "Restaurant"))
		order["restaurant_id"] = str(restaurant.get("id", ""))
		order["restaurant_ready_seconds"] = elapsed + randf_range(180.0, 600.0)
		order["food_reference"] = "FD-%05d" % next_order_id
		restaurant["bookings"] = int(restaurant.get("bookings", 0)) + 1
	if service_id == "express_logistics": order["express_priority"] = 1
	if service_id in ["parcel_logistics", "food_delivery", "merchant_delivery", "express_logistics"]:
		order["delivery_failure_roll"] = service_management.rng.randf()
		order["delivery_failure_reason_roll"] = service_management.rng.randf()
	if not contract.is_empty():
		order["merchant_id"] = str(contract.get("merchant_id", ""))
		order["contract_id"] = str(contract.get("id", ""))
		order["merchant_contract_id"] = str(contract.get("id", ""))
		order["contract_settlement_days"] = int(contract.get("settlement_days", IDMServiceExpansionConfig.MERCHANT_DEFAULT_SETTLEMENT_DAYS))
		order["defer_customer_cash"] = true
	service_management.services[service_id]["bookings_created"] = int(service_management.services[service_id].get("bookings_created", 0)) + 1
	if not contract.is_empty(): service_management.record_contract_booking(str(contract.get("id", "")))
	service_management.record_booking_created(order)
	orders.append(order)
	next_order_id += 1
	_save_game()
	_refresh()
	return true

func _random_order_location(view_size: Vector2) -> Vector2:
	# Keep new booking pins clear of the HUD, simulation buttons, compact map
	# panels, map controls, and bottom navigation. In landscape the panel is at
	# the right, so jobs remain visible and tappable on the map's left side.
	for _attempt in 128:
		var candidate := road_router.random_location_for_view(view_size)
		if candidate.x < 0.0:
			return candidate
		var point := map_camera.world_to_screen(candidate, _map_content_rect(view_size))
		if point.x < 24.0 or point.x > view_size.x - 24.0 or point.y < 72.0 or point.y > view_size.y - 84.0:
			continue
		if point.y < 144.0 and point.x < 320.0:
			continue
		if view_size.x > view_size.y:
			if point.x < 104.0 and point.y >= 144.0 and point.y <= 312.0:
				continue
			var sheet_top := 84.0 if sheet_expanded else view_size.y - 256.0
			if point.x >= view_size.x - 378.0 and point.y >= sheet_top:
				continue
		else:
			if point.x >= view_size.x - 96.0 and point.y >= 136.0 and point.y <= 304.0:
				continue
			var portrait_sheet_height := 354.0 if sheet_expanded else 244.0
			if point.y >= view_size.y - portrait_sheet_height:
				continue
		return candidate
	return Vector2(-1.0, -1.0)

func _partner_is_available(partner: Dictionary) -> bool:
	if partner.is_empty() or str(partner.get("status", "ready")) != "ready":
		return false
	if int(partner.get("order_id", -1)) >= 0:
		return false
	var partner_id := int(partner.get("id", -1))
	if route_simulations.has(partner_id):
		var simulation: IDMRouteSimulation = route_simulations.get(partner_id)
		if simulation != null and simulation.is_active():
			return false
	for active_order in orders:
		if int(active_order.get("rider", -1)) == partner_id and str(active_order.get("status", "")) not in ["Delivered", "Cancelled", "Failed", "Returned"]:
			return false
	return true

func _partner_is_eligible_for_order(partner: Dictionary, order: Dictionary) -> bool:
	if not _partner_is_available(partner) or order.is_empty() or not fleet_workforce.is_worker_dispatch_available(int(partner.get("id", -1))):
		return false
	var service := str(order.get("service_type", "parcel_logistics"))
	if not service_management.services.is_empty() and not service_management.is_active(service) and not bool(order.get("continue_after_service_suspension",false)): return false
	var partner_id := int(partner.get("id", -1))
	var worker_id := str(fleet_workforce.rider_worker_index.get(partner_id, ""))
	var worker := fleet_workforce.worker_by_id(worker_id)
	var vehicle := str(partner.get("vehicle_type", worker.get("vehicle_type", "")))
	var vehicle_instance: Dictionary = {}
	if str(worker.get("workforce_type", "")) == "employee":
		var company_vehicle := fleet_workforce.vehicle_by_id(str(worker.get("vehicle_id", "")))
		if not company_vehicle.is_empty():
			vehicle = str(company_vehicle.get("category", vehicle))
			vehicle_instance = company_vehicle
	var eligibility: Array = partner.get("service_eligibility", [])
	# Old saves do not carry capability metadata; keep those partners usable.
	if not eligibility.is_empty() and not eligibility.has(service):
		return false
	var compatibility_order := order.duplicate(true)
	var vehicle_spec: Dictionary = IDMFleetEconomyConfig.VEHICLES.get(vehicle, {}).duplicate(true)
	for key in ["cargo_weight_kg", "cargo_volume_l", "seats", "passenger"]:
		if vehicle_instance.has(key): vehicle_spec[key] = vehicle_instance[key]
	compatibility_order["vehicle_spec"] = vehicle_spec
	if not service_management.vehicle_compatible(service, vehicle, compatibility_order): return false
	var required_capacity := float(order.get("required_capacity", 0.0))
	if required_capacity > 0.0 and float(partner.get("capacity", 0.0)) < required_capacity:
		return false
	return true

func _partner_vehicle_for_service(service_id: String) -> String:
	match service_id:
		"e_hailing": return "car"
		"express_logistics": return "van"
		_: return "motorcycle"

func _partner_capacity_for_vehicle(vehicle_type: String) -> float:
	match vehicle_type:
		"motorcycle": return 8.0
		"car": return 4.0
		"van": return 24.0
		"truck": return 60.0
		_: return 0.0

func _partner_service_capabilities(vehicle_type: String, preferred_service: String) -> Array[String]:
	var capabilities: Array[String] = []
	for service in IDMServiceExpansionConfig.SERVICE_IDS:
		if vehicle_type == "motorcycle" and service in ["food_delivery", "parcel_logistics", "merchant_delivery", "express_logistics"]:
			capabilities.append(service)
		elif vehicle_type == "car" and service in ["food_delivery", "parcel_logistics", "e_hailing", "merchant_delivery", "express_logistics"]:
			capabilities.append(service)
		elif vehicle_type == "passenger_mpv" and service in ["food_delivery", "parcel_logistics", "e_hailing", "merchant_delivery", "express_logistics"]:
			capabilities.append(service)
		elif vehicle_type in ["van", "truck"] and service in ["parcel_logistics", "merchant_delivery", "express_logistics"]:
			capabilities.append(service)
	return capabilities

func _combine_road_route_legs(first_route: Dictionary, second_route: Dictionary) -> Dictionary:
	if not first_route.get("ok", false) or not second_route.get("ok", false):
		return {"ok":false,"error":"A road route leg is unavailable"}
	var first_points: Array = first_route.get("points", [])
	var second_points: Array = second_route.get("points", [])
	if first_points.size() < 2 or second_points.size() < 2 or Vector2(first_points[-1]).distance_to(Vector2(second_points[0])) > 0.00001:
		return {"ok":false,"error":"Road route legs do not meet at the saved cargo anchor"}
	var points: Array[Vector2] = [Vector2(first_points[0])]
	var lengths: Array[float] = []
	var times: Array[float] = []
	for route in [first_route, second_route]:
		var route_points: Array = route.get("points", [])
		var route_lengths: Array = route.get("segment_lengths_km", [])
		var route_times: Array = route.get("segment_times_seconds", [])
		if route_lengths.size() != route_points.size() - 1 or route_times.size() != route_lengths.size():
			return {"ok":false,"error":"Road route leg geometry is inconsistent"}
		for index in route_lengths.size():
			points.append(Vector2(route_points[index + 1]))
			lengths.append(float(route_lengths[index]))
			times.append(float(route_times[index]))
	if lengths.is_empty():
		return {"ok":true,"points":[points[0],points[0]],"segment_lengths_km":[],"segment_times_seconds":[],"distance_km":0.0,"estimated_time_seconds":0.0}
	var distance := 0.0
	var duration := 0.0
	for value in lengths: distance += value
	for value in times: duration += value
	return {"ok":true,"points":points,"segment_lengths_km":lengths,"segment_times_seconds":times,"distance_km":distance,"estimated_time_seconds":duration}

func _eligible_partner_candidates(order: Dictionary) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var interrupted := str(order.get("status", "")) == "Interrupted" and bool(order.get("cargo_on_board", false))
	if order.is_empty() or (str(order.get("status", "")) != "Waiting" and not interrupted):
		return candidates
	if float(order.get("scheduled_window_start", 0.0)) > elapsed: return candidates
	var pickup_uv: Vector2 = _as_vector2(order.get("interrupted_position", ""), order.get("destination", Vector2.ZERO)) if interrupted else _as_vector2(order.get("pickup", ""), order.get("destination", Vector2.ZERO))
	var resume_data: Dictionary = order.get("interrupted_route_resume", {}) if interrupted else {}
	var approach_anchor: Vector2 = _as_vector2(resume_data.get("anchor", ""), pickup_uv) if not resume_data.is_empty() else pickup_uv
	var destination_uv: Vector2 = _as_vector2(order.get("destination", ""), Vector2.ZERO)
	var dropoff_route: Dictionary = {}
	if geographic_map_available and not legacy_map_mode:
		if not road_network_available:
			return candidates
		dropoff_route = resume_data.get("dropoff_route", {}) if not resume_data.is_empty() else road_router.route_between_uv(pickup_uv, destination_uv)
		if not dropoff_route.get("ok", false):
			return candidates
	for partner in riders:
		if not _partner_is_eligible_for_order(partner, order):
			continue
		var candidate := {"rider_id": int(partner.get("id", -1)), "pickup_distance_km": 0.0, "simulation": null}
		if geographic_map_available and not legacy_map_mode:
			var pickup_route := road_router.route_between_uv(_as_vector2(partner.get("position", ""), Vector2.ZERO), approach_anchor)
			if not pickup_route.get("ok", false):
				continue
			if not resume_data.is_empty():
				pickup_route = _combine_road_route_legs(pickup_route, resume_data.get("approach_route", {}))
				if not pickup_route.get("ok", false):
					continue
			var simulation := IDMRouteSimulation.new()
			if not simulation.initialize(pickup_route, dropoff_route, 25.0):
				continue
			candidate["pickup_distance_km"] = float(pickup_route.get("distance_km", 0.0))
			candidate["simulation"] = simulation
		else:
			candidate["pickup_distance_km"] = Vector2(_as_vector2(partner.get("position", ""), Vector2.ZERO)).distance_to(pickup_uv)
		candidates.append(candidate)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var distance_a := float(a.get("pickup_distance_km", 0.0))
		var distance_b := float(b.get("pickup_distance_km", 0.0))
		if is_equal_approx(distance_a, distance_b):
			return int(a.get("rider_id", -1)) < int(b.get("rider_id", -1))
		return distance_a < distance_b
	)
	return candidates

func _has_reachable_partner(pickup_uv: Vector2, service_id: String = "") -> bool:
	var service := service_id if service_id in IDMServicePricing.service_ids() else player_company_service
	var eligibility_order := {"status": "Waiting", "service_type": service if service in IDMServicePricing.service_ids() else "parcel_logistics"}
	for partner in riders:
		if not _partner_is_eligible_for_order(partner, eligibility_order):
			continue
		var candidate := road_router.route_between_uv(partner["position"], pickup_uv)
		if candidate.get("ok", false):
			return true
	return false

func _dispatch(order_id: int, requested_partner_id: int = -1) -> void:
	var order := _find_order(order_id)
	var resuming_interrupted := not order.is_empty() and str(order.get("status", "")) == "Interrupted" and bool(order.get("cargo_on_board", false))
	if order.is_empty() or (order.get("status", "") != "Waiting" and not resuming_interrupted):
		return
	var candidates := _eligible_partner_candidates(order)
	if candidates.is_empty():
		status_label.text = "No eligible available partner can reach this booking."
		return
	if requested_partner_id < 0 and selected_dispatch_partner_id >= 0:
		var selection_is_eligible := false
		for candidate in candidates:
			if int(candidate.get("rider_id", -1)) == selected_dispatch_partner_id:
				selection_is_eligible = true
				break
		# Generic Operations/recovery dispatch should not get stuck on a stale
		# map selection; only explicit row selections are treated as strict.
		requested_partner_id = selected_dispatch_partner_id if selection_is_eligible else -1
		if not selection_is_eligible: selected_dispatch_partner_id = -1
	var ordered_candidates: Array[Dictionary] = []
	if requested_partner_id >= 0:
		var found := false
		for candidate in candidates:
			if int(candidate.get("rider_id", -1)) == requested_partner_id:
				ordered_candidates.append(candidate)
				found = true
		if not found:
			status_label.text = "Selected partner is no longer eligible or available."
			_schedule_waiting_bookings_refresh()
			return
	for candidate in candidates:
		if int(candidate.get("rider_id",-1)) != requested_partner_id: ordered_candidates.append(candidate)
	var selected_candidate: Dictionary = {}
	var declined_count := 0
	for candidate in ordered_candidates:
		var offered_rider_id := int(candidate.get("rider_id",-1))
		var offer_result := fleet_workforce.resolve_booking_offer(offered_rider_id,order_id,float(candidate.get("pickup_distance_km",0.0)))
		service_management.record_dispatch_offer(order_id, bool(offer_result.get("accepted",false)))
		order["offer_attempts"] = int(order.get("offer_attempts",0)) + 1
		if bool(offer_result.get("accepted",false)):
			order["offer_accepts"] = int(order.get("offer_accepts",0)) + 1
			selected_candidate = candidate
			break
		declined_count += 1
	if selected_candidate.is_empty():
		status_label.text = "%d partner offer(s) declined · booking remains waiting" % declined_count
		_save_game()
		_refresh()
		return
	var available := -1
	for index in riders.size():
		if int(riders[index].get("id", -1)) == int(selected_candidate.get("rider_id", -1)):
			available = index
			break
	if available < 0:
		status_label.text = "Selected partner is no longer available."
		return
	var rider: Dictionary = riders[available]
	if not _partner_is_eligible_for_order(rider, order):
		status_label.text = "Selected partner is no longer eligible or available."
		return
	var simulation: IDMRouteSimulation = selected_candidate.get("simulation")
	var rider_id := int(rider["id"])
	var worker_id := str(fleet_workforce.rider_worker_index.get(rider_id, ""))
	var worker := fleet_workforce.worker_by_id(worker_id)
	if str(worker.get("workforce_type", "")) == "independent_partner":
		order["approved_incentive_sen"] = fleet_workforce.estimate_peak_incentive(_waiting_count(), _ready_count())
	if simulation != null:
		route_simulations[rider_id] = simulation
		rider["route_state"] = simulation.to_save()
		rider["position"] = simulation.current_uv
		rider["remaining"] = simulation.estimated_remaining_seconds(float(speed))
		order["route_distance_km"] = float(order.get("prior_route_distance_km", 0.0)) + simulation.total_distance_km()
		order["route_eta_seconds"] = simulation.estimated_remaining_seconds(float(speed))
		order["status"] = "On route to delivery" if resuming_interrupted else "On route to pickup"
		if resuming_interrupted:
			order.erase("interrupted_position")
			order.erase("interrupted_route_resume")
		var incentive_sen := int(order.get("approved_incentive_sen", 0))
		status_label.text = "Partner %02d dispatched · %.1f km road route%s" % [rider_id, simulation.total_distance_km(), " · RM%.2f peak incentive" % (float(incentive_sen)/100.0) if incentive_sen > 0 else ""]
	else:
		# Preserve old prototype trips only inside legacy saves and their fictional coordinate space.
		rider["remaining"] = TRAVEL_SECONDS
		order["origin"] = rider["position"]
		order["status"] = "On route"
		status_label.text = "Rider %02d dispatched on legacy route" % rider_id
	rider["status"] = "busy"
	rider["order_id"] = order_id
	order["current_partner_distance_km"] = 0.0
	order["dispatched_seconds"] = elapsed
	order["partner_id"] = str(fleet_workforce.rider_worker_index.get(rider_id, ""))
	fleet_workforce.set_worker_delivering(rider_id, true)
	order["rider"] = rider_id
	selected_order = order_id
	_save_game()
	_refresh()

func _interrupt_booking_for_breakdown(rider: Dictionary, simulation: IDMRouteSimulation) -> void:
	var rider_id := int(rider.get("id", -1))
	var order := _find_order(int(rider.get("order_id", -1)))
	if order.is_empty() or str(order.get("status", "")) in ["Delivered", "Cancelled", "Failed", "Returned"]:
		return
	var active_leg_distance := float(order.get("current_partner_distance_km",simulation.travelled_distance_km()))
	var worker_id := str(fleet_workforce.rider_worker_index.get(rider_id,""))
	var broken_worker := fleet_workforce.worker_by_id(worker_id)
	if str(broken_worker.get("workforce_type","")) == "independent_partner" and active_leg_distance > 0.0:
		var vehicle_config: Dictionary = IDMFleetEconomyConfig.VEHICLES.get(str(broken_worker.get("vehicle_type","motorcycle")),IDMFleetEconomyConfig.VEHICLES["motorcycle"])
		var condition_factor := 1.0+(1.0-clampf(float(broken_worker.get("vehicle_condition",100.0))/100.0,0.0,1.0))*(float(fleet_workforce.policies.get("poor_condition_fuel_factor",1.25))-1.0)
		var personal_fuel := int(round(active_leg_distance/float(vehicle_config.get("fuel_km_l",45.0))*float(fleet_workforce.policies.get("fuel_price_sen_per_litre",IDMFleetEconomyConfig.FUEL_PRICE_SEN_PER_LITRE))*float(fleet_workforce.policies.get("traffic_fuel_factor",1.12))*condition_factor))
		broken_worker["estimated_fuel_spend_sen"] = int(broken_worker.get("estimated_fuel_spend_sen",0))+personal_fuel
	order["prior_partner_distance_km"] = float(order.get("prior_partner_distance_km",0.0))+active_leg_distance
	order["current_partner_distance_km"] = 0.0
	if simulation.phase == IDMRouteSimulation.PHASE_PICKUP:
		# The partner failed before pickup, so cargo remains with its merchant and
		# the booking safely returns to the waiting queue.
		order["status"] = "Waiting"
		order["rider"] = -1
		order["prior_route_distance_km"] = float(order.get("prior_route_distance_km", 0.0)) + simulation.travelled_distance_km()
		order.erase("cargo_on_board")
		order.erase("interrupted_position")
		status_label.text = "Partner vehicle breakdown before pickup · booking returned to queue"
	else:
		# Cargo remains at the exact current route coordinate. A replacement must
		# route to this point before continuing to the original destination.
		order["status"] = "Interrupted"
		order["cargo_on_board"] = true
		order["interrupted_position"] = rider.get("position", Vector2.ZERO)
		var resume_package := simulation.interruption_resume_package()
		if not resume_package.is_empty(): order["interrupted_route_resume"] = resume_package
		order["interrupted_rider_id"] = rider_id
		order["prior_route_distance_km"] = float(order.get("prior_route_distance_km", 0.0)) + simulation.travelled_distance_km()
		order["rider"] = -1
		status_label.text = "Vehicle breakdown · cargo secured · assign a replacement partner"
	rider["status"] = "offline"
	rider["order_id"] = -1
	rider.erase("route_state")
	rider["remaining"] = 0.0
	route_simulations.erase(rider_id)
	if followed_rider_id == rider_id:
		map_camera.follow_enabled = false
		followed_rider_id = -1
	_save_game()
	_refresh()

func _maybe_handle_delivery_failure(order: Dictionary, rider: Dictionary) -> bool:
	if str(order.get("service_type", "parcel_logistics")) == "e_hailing": return false
	if int(order.get("delivery_attempts",0)) > 0 or float(order.get("delivery_failure_roll",1.0)) >= 0.025:
		return false
	var reason := "Recipient unavailable" if float(order.get("delivery_failure_reason_roll",0.0)) < 0.5 else "Incorrect delivery address"
	var rider_id := int(rider.get("id",-1))
	var route_simulation: IDMRouteSimulation = route_simulations.get(rider_id)
	var current := _as_vector2(rider.get("position", ""), Vector2.ZERO)
	if route_simulation != null:
		order["prior_route_distance_km"] = float(order.get("prior_route_distance_km",0.0)) + route_simulation.total_distance_km()
	order["prior_partner_distance_km"] = float(order.get("prior_partner_distance_km",0.0)) + float(order.get("current_partner_distance_km",0.0))
	order["current_partner_distance_km"] = 0.0
	order["cargo_on_board"] = true
	order["interrupted_position"] = current
	order["delivery_issue_reason"] = reason
	order["delivery_attempts"] = 1
	order["return_to_sender"] = false
	order["status"] = "Interrupted"
	order["rider"] = -1
	rider["status"] = "ready"
	rider["order_id"] = -1
	rider.erase("route_state")
	route_simulations.erase(rider_id)
	fleet_workforce.set_worker_delivering(rider_id,false)
	service_management.record_failure(str(order.get("service_type","parcel_logistics")),int(order.get("id",-1)))
	status_label.text = "Delivery attempt failed · %s · retry or return to sender" % reason
	_save_game()
	_refresh()
	return true

func _continue_delivery_after_issue(order_id: int, return_to_sender: bool) -> void:
	var order := _find_order(order_id)
	if order.is_empty() or str(order.get("status","")) != "Interrupted" or not bool(order.get("cargo_on_board",false)): return
	var anchor := _as_vector2(order.get("interrupted_position",""),Vector2.ZERO)
	var target := _as_vector2(order.get("pickup",""),Vector2.ZERO) if return_to_sender else _as_vector2(order.get("destination",""),Vector2.ZERO)
	if not geographic_map_available or legacy_map_mode:
		status_label.text = "Road routing is required to retry or return this delivery"; _refresh(); return
	var dropoff := road_router.route_between_uv(anchor,target)
	if not dropoff.get("ok",false):
		status_label.text = "No connected road route is available; cargo remains at the recorded location"; _refresh(); return
	var stationary := {"ok":true,"points":[anchor,anchor],"segment_lengths_km":[],"segment_times_seconds":[],"distance_km":0.0,"estimated_time_seconds":0.0}
	order["interrupted_route_resume"] = {"anchor":anchor,"approach_route":stationary,"dropoff_route":dropoff}
	order["return_to_sender"] = return_to_sender
	_dispatch(order_id)

func _finish_delivery(rider: Dictionary) -> void:
	var order := _find_order(rider["order_id"])
	if order.is_empty() or str(order.get("status", "")) == "Delivered":
		return
	if not str(order.get("status", "")).begins_with("On route") or int(order.get("rider", -1)) != int(rider.get("id", -2)):
		return
	if bool(order.get("return_to_sender", false)):
		order["status"] = "Returned"
		order["returned_at"] = Time.get_unix_time_from_system()
		order.erase("cargo_on_board")
		order.erase("interrupted_position")
		rider["status"] = "ready"
		fleet_workforce.set_worker_delivering(int(rider.get("id", -1)), false)
		rider["order_id"] = -1
		rider.erase("route_state")
		rider["position"] = order.get("pickup", rider.get("position", Vector2.ZERO))
		route_simulations.erase(int(rider.get("id", -1)))
		status_label.text = "Booking returned to sender · no delivery revenue posted"
		_save_game()
		_refresh()
		return
	var route_distance := float(order.get("route_distance_km", 0.0))
	var route_simulation: IDMRouteSimulation = route_simulations.get(int(rider.get("id", -1)))
	if route_simulation != null:
		route_distance = float(order.get("prior_route_distance_km", 0.0)) + route_simulation.total_distance_km()
	var defer_cash := bool(order.get("defer_customer_cash", false))
	order["delivered_on_time"] = elapsed <= float(order.get("deadline_seconds", float(order.get("created_seconds", elapsed)) + 14400.0))
	order["vehicle_category"] = str(rider.get("vehicle_type", ""))
	var quality_rating := 4.7 if bool(order.get("delivered_on_time", false)) else 3.8
	if float(order.get("prior_route_distance_km", 0.0)) > 0.0: quality_rating -= 0.4
	order["customer_rating"] = clampf(quality_rating, 1.0, 5.0)
	order["proof_of_delivery"] = "POD-%06d" % int(order.get("id", 0))
	order["pickup_duration_seconds"] = maxf(0.0, float(order.get("pickup_confirmed_seconds", elapsed)) - float(order.get("dispatched_seconds", elapsed)))
	var settlement := fleet_workforce.record_completed_booking(order, rider, route_distance,float(order.get("current_partner_distance_km",route_distance)),defer_cash)
	if not settlement.get("ok", false):
		status_label.text = "Delivery recorded, but settlement needs review: %s" % str(settlement.get("error", "unknown"))
		return
	var payout := float(settlement.get("gross_booking_sen", 0)) / 100.0
	var company_revenue := float(settlement.get("revenue_sen", 0)) / 100.0
	var operating_cost := float(settlement.get("expense_sen", 0)) / 100.0
	cash += float(settlement.get("cash_delta_sen", 0)) / 100.0
	revenue_total += company_revenue
	cost_total += operating_cost
	delivered += 1
	order["status"] = "Delivered"
	order["delivered_at"] = Time.get_unix_time_from_system()
	service_management.record_completion(order, settlement, elapsed)
	if str(order.get("service_type", "")) == "food_delivery":
		for restaurant in service_management.restaurants:
			if str(restaurant.get("id", "")) == str(order.get("restaurant_id", "")):
				restaurant["completed"] = int(restaurant.get("completed", 0)) + 1
				break
	if defer_cash:
		var receivable_result := service_management.add_receivable(order, int(settlement.get("gross_booking_sen", 0)), service_management.receivable_due_seconds(order))
		if not receivable_result.get("ok", false): status_label.text = "Merchant receivable needs review: %s" % str(receivable_result.get("error", "unknown"))
	rider["status"] = "ready"
	fleet_workforce.set_worker_delivering(int(rider.get("id", -1)), false)
	rider["order_id"] = -1
	rider.erase("route_state")
	rider["position"] = order["destination"]
	route_simulations.erase(int(rider.get("id", -1)))
	status_label.text = "Delivered · booking %s · company share RM%.2f" % [_format_rm(payout), company_revenue]
	# Return control to the map after a completed stop; keep the outcome visible in the compact sheet.
	sheet_expanded = false
	_save_game()
	_refresh()

func _hire_rider() -> void:
	var service_profile := player_company_service if player_company_service in IDMServicePricing.service_ids() else "parcel_logistics"
	var new_position := road_router.random_location_for_view(get_viewport_rect().size) if geographic_map_available and not legacy_map_mode and road_network_available else Vector2(0.5, 0.5)
	if geographic_map_available and not legacy_map_mode and (not road_network_available or new_position.x < 0.0):
		status_label.text = "No connected road recruitment location is available"
		return
	var candidate_result := fleet_workforce.generate_candidate("independent_partner", _partner_service_capabilities(_partner_vehicle_for_service(service_profile), service_profile), _partner_vehicle_for_service(service_profile))
	if not candidate_result.get("ok", false): return
	var hire_result := fleet_workforce.accept_candidate(str(candidate_result.candidate.id), int(round(cash * 100.0)))
	if not hire_result.get("ok", false):
		status_label.text = "Partner recruitment failed: %s" % str(hire_result.get("error", "unknown"))
		return
	cash += float(hire_result.get("cash_delta_sen", 0)) / 100.0
	var vehicle_type := _partner_vehicle_for_service(service_profile)
	var new_rider_id := next_rider_id
	riders.append({"id": new_rider_id, "status": "ready", "order_id": -1, "remaining": 0.0, "position": new_position, "vehicle_type": vehicle_type, "capacity": _partner_capacity_for_vehicle(vehicle_type), "service_eligibility": _partner_service_capabilities(vehicle_type, service_profile)})
	fleet_workforce.link_worker_to_rider(str(hire_result.worker.id),new_rider_id)
	next_rider_id += 1
	status_label.text = "Rider hired and ready"
	_save_game()
	_refresh()

func _toggle_pause() -> void:
	paused = not paused
	simulation_clock.set_paused(paused)
	status_label.text = "Simulation paused" if paused else "Operations resumed"
	_update_sim_controls()
	_save_game()

func _set_speed(value: int) -> void:
	if not simulation_clock.set_speed(value):
		return
	speed = value
	status_label.text = "Simulation speed: %d×" % speed
	_update_sim_controls()
	_save_game()

func _update_sim_controls() -> void:
	if is_instance_valid(available_label):
		available_label.text = "%d×  ·  %s" % [speed, "PAUSED" if paused else "LIVE"]
	if is_instance_valid(pause_button):
		pause_button.text = "Play" if paused else "Pause"
		if is_instance_valid(pause_visual_label): pause_visual_label.text = pause_button.text
		pause_button.tooltip_text = "Resume simulation" if paused else "Pause simulation"
		_set_button_variant(pause_button, "speed")
	for factor in speed_buttons:
		var button: Button = speed_buttons[factor]
		_set_button_variant(button, "speed_selected" if int(factor) == speed else "speed")
		var visual_label := speed_visual_labels.get(int(factor)) as Label
		if is_instance_valid(visual_label): visual_label.add_theme_color_override("font_color", Color("#04252d") if int(factor) == speed else ThemeService.color("button_text"))
		button.tooltip_text = "Current speed %d times" % int(factor) if int(factor) == speed else "Set simulation speed to %d times" % int(factor)

func _find_order(order_id: int) -> Dictionary:
	for order in orders:
		if order["id"] == order_id:
			return order
	return {}

func _fit_selected_booking() -> void:
	if not _maplibre_active():
		status_label.text = "Route fitting is available on the geographic map."
		return
	var selected := _find_order(selected_order)
	if selected.is_empty():
		status_label.text = "Select a booking to fit its route."
		_refresh()
		return
	var route_points: Array = []
	var simulation: IDMRouteSimulation = route_simulations.get(int(selected.get("rider", -1)))
	if simulation != null and simulation.is_active():
		for route in [simulation.pickup_route, simulation.dropoff_route]:
			for uv_value in route.get("points", []):
				var geo := geographic_service.uv_to_geo(Vector2(uv_value))
				route_points.append([geo.x, geo.y])
	else:
		var pickup: Vector2 = selected.get("pickup", Vector2.ZERO)
		var destination: Vector2 = selected.get("destination", Vector2.ZERO)
		var route := road_router.route_between_uv(pickup, destination)
		if route.get("ok", false):
			for uv_value in route.get("points", []):
				var geo := geographic_service.uv_to_geo(Vector2(uv_value))
				route_points.append([geo.x, geo.y])
	if route_points.size() >= 2:
		_maplibre_call("window.IDMMap.fitRoute(%s, 500)" % JSON.stringify(route_points))
	else:
		status_label.text = "No connected road route is available for this booking."
		_refresh()

func _follow_selected_rider() -> void:
	if map_camera.follow_enabled and followed_rider_id >= 0:
		_toggle_follow(followed_rider_id)
		return
	var selected := _find_order(selected_order)
	if selected.is_empty() or not str(selected.get("status", "")).begins_with("On route"):
		status_label.text = "Select an active delivery to follow its partner."
		_refresh()
		return
	_toggle_follow(int(selected.get("rider", -1)))

func _refresh() -> void:
	if not is_instance_valid(order_list):
		return
	_update_map_legend_visibility()
	if is_instance_valid(brand_label):
		brand_label.text = player_company_name
		brand_label.tooltip_text = player_company_name
		brand_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cash_label.text = _format_rm(cash)
	active_jobs_label.text = "ACTIVE  %d" % _busy_count()
	pending_jobs_label.text = "ORDERS  %d" % _waiting_count()
	if is_instance_valid(bookings_button):
		bookings_button.text = "Bookings (%d)" % _waiting_count()
		if is_instance_valid(bookings_visual_label):
			bookings_visual_label.text = "Bookings  %d" % _waiting_count()
		bookings_button.accessibility_name = "Open waiting bookings, %d waiting" % _waiting_count()
	_update_sim_controls()
	if selected_tab == "Map" and status_label.text == "" and _find_order(selected_order).is_empty():
		status_label.text = "Tap a booking pin or Bookings to review deliveries."
	for child in order_list.get_children():
		child.queue_free()
	_sync_geographic_overlays()
	var subtabs: HBoxContainer = sheet_content.find_child("Subtabs", true, false)
	if is_instance_valid(subtabs):
		for child in subtabs.get_children():
			child.queue_free()
		var options: Array[String] = []
		match selected_tab:
			"Map": options = []
			"Operations": options = ["Fleet", "Company"]
			"Finance": options = ["Overview", "Statements"]
			_: options = ["Game", "Preferences"]
		for option in options:
			var subtab := _button(option, func(): _set_subtab(option))
			subtab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			subtab.custom_minimum_size = Vector2(0, _ui_size(46))
			_set_button_variant(subtab, "selected" if option == selected_subtab else "quiet")
			subtabs.add_child(subtab)
	match selected_tab:
		"Map":
			var selected := _find_order(selected_order)
			if not selected.is_empty() and selected["status"] == "Waiting":
				var eta_minutes := int(ceil(float(selected.get("route_eta_seconds", 0.0)) / 60.0))
				var service_name := IDMServicePricing.short_label(str(selected.get("service_type", "parcel_logistics")))
				var compact_eta := "  ·  ~%d min" % eta_minutes if eta_minutes > 0 else ""
				order_list.add_child(_label("%s  ·  WAITING  ·  %s%s" % [service_name, _format_rm(float(selected.get("payout", 0.0))), compact_eta], 11, "#a8bac8"))
				if sheet_expanded:
					_add_service_booking_details(selected, order_list)
					var pickup_uv: Vector2 = selected.get("pickup", Vector2.ZERO)
					var destination_uv: Vector2 = selected.get("destination", Vector2.ZERO)
					var pickup_geo := geographic_service.uv_to_geo(pickup_uv)
					var destination_geo := geographic_service.uv_to_geo(destination_uv)
					order_list.add_child(_label("Pickup  %.5f, %.5f" % [pickup_geo.y, pickup_geo.x], 10, "#a8bac8"))
					order_list.add_child(_label("Drop-off  %.5f, %.5f" % [destination_geo.y, destination_geo.x], 10, "#a8bac8"))
					if float(selected.get("route_distance_km", 0.0)) > 0.0:
						order_list.add_child(_label("Road  %.1f km  ·  ETA  ~%d min" % [float(selected["route_distance_km"]), eta_minutes], 10, "#a8bac8"))
				var quote: Dictionary = selected.get("price_quote", {})
				if sheet_expanded and not quote.is_empty():
					order_list.add_child(_label("Fare  %s" % _format_rm(float(selected["payout"])), 13, "#f1f6fa"))
					var fare_breakdown := _label("Base %s   Distance %s   Time %s" % [_format_rm(float(quote.get("base_rm", 0.0))), _format_rm(float(quote.get("distance_rm", 0.0))), _format_rm(float(quote.get("time_rm", 0.0)))], 10, "#c4d3dd")
					fare_breakdown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					order_list.add_child(fare_breakdown)
				elif sheet_expanded:
					order_list.add_child(_label("Estimated fare  %s" % _format_rm(float(selected["payout"])), 12, "#c4d3dd"))
				var eligible_partners := _eligible_partner_candidates(selected)
				var dispatch_partner_id := selected_dispatch_partner_id
				if dispatch_partner_id < 0 and not eligible_partners.is_empty():
					dispatch_partner_id = int(eligible_partners[0].get("rider_id", -1))
				var partner_feedback := "No eligible available partner" if eligible_partners.is_empty() else "Partner %02d selected" % dispatch_partner_id if selected_dispatch_partner_id >= 0 else "Nearest eligible · Partner %02d" % dispatch_partner_id
				order_list.add_child(_label(partner_feedback, 11, "#45d9ec" if not eligible_partners.is_empty() else "#f0ad68"))
				var dispatch := _button("Dispatch rider", func(): _dispatch(int(selected["id"]), selected_dispatch_partner_id))
				dispatch.custom_minimum_size.y = _ui_size(46)
				_set_button_variant(dispatch, "action")
				order_list.add_child(dispatch)
			elif not selected.is_empty() and str(selected["status"]).begins_with("On route"):
				var route_service := IDMServicePricing.short_label(str(selected.get("service_type", "parcel_logistics")))
				var route_state := str(selected["status"]).to_upper()
				order_list.add_child(_label("%s  ·  %s" % [route_service, route_state], 12, "#a8bac8"))
				var route_rider_id := int(selected.get("rider", -1))
				var route_sim: IDMRouteSimulation = route_simulations.get(route_rider_id)
				if route_sim != null and route_sim.is_active():
					var eta := route_sim.estimated_remaining_seconds(float(speed))
					var eta_text := "ETA paused" if paused or eta < 0.0 else "ETA %d min" % int(ceil(eta / 60.0))
					order_list.add_child(_label("%.1f km  ·  %.1f km remaining  ·  %s" % [route_sim.total_distance_km(), route_sim.remaining_distance_km(), eta_text], 11, "#a8bac8"))
				else:
					order_list.add_child(_label("The road route is being restored.", 13, "#a8bac8"))
			else:
				var waiting_count := _waiting_count()
				var hint := _label("%d waiting  ·  tap a pin" % waiting_count if waiting_count > 0 else "Tap a booking pin to review", 12, "#f1f6fa")
				order_list.add_child(hint)
				if sheet_expanded:
					var map_caption := "WORLD VIEW DATA UNAVAILABLE" if world_map else "OSM STREET MAP · KL/SELANGOR CORE" if geographic_map_available and not legacy_map_mode else "FICTIONAL CITY MAP · LEGACY SAVE"
					order_list.add_child(_label(map_caption, 12, "#91a8ba"))
		"Operations":
			if selected_subtab == "Fleet":
				_render_fleet_operations(order_list)
			else:
				_render_operations_company(order_list)
		"Finance":
			var company_finance_label := _label("%s  ·  %s" % [player_company_name, player_starting_location], 11, "#91a8ba")
			company_finance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			order_list.add_child(company_finance_label)
			if selected_subtab == "Statements":
				order_list.add_child(_label("FINANCIAL SUMMARY  ·  ALL AMOUNTS IN RM", 11, "#91a8ba"))
			var metrics_row := HBoxContainer.new()
			metrics_row.add_theme_constant_override("separation", ThemeService.dense_space("card"))
			order_list.add_child(metrics_row)
			metrics_row.add_child(_metric_card("AVAILABLE CASH", _format_rm(cash)))
			metrics_row.add_child(_metric_card("TOTAL REVENUE", _format_rm(revenue_total)))
			var totals_row := HBoxContainer.new()
			totals_row.add_theme_constant_override("separation", ThemeService.dense_space("card"))
			order_list.add_child(totals_row)
			totals_row.add_child(_metric_card("OPERATING COST", _format_rm(cost_total)))
			totals_row.add_child(_metric_card("COMPLETED JOBS", str(delivered)))
			order_list.add_child(_label("Revenue and costs reflect completed deliveries in this save.", 11, "#91a8ba"))
			_render_workforce_finance(order_list)
			var merchant_finance := service_management.merchant_reports()
			var merchant_card := _management_card("Merchant receivables", "Contract revenue recorded as earned; collection settles separately")
			_card_add(merchant_card, _management_line("Outstanding", _format_rm(float(merchant_finance.get("outstanding_receivables_sen", 0)) / 100.0)))
			_card_add(merchant_card, _management_line("Overdue", _format_rm(float(merchant_finance.get("overdue_receivables_sen", 0)) / 100.0)))
			order_list.add_child(merchant_card)
		"Settings":
			if selected_subtab == "Preferences":
				order_list.add_child(_label("APPEARANCE", 11, "#91a8ba"))
				order_list.add_child(_label("Choose a map and panel theme.", 13, "#a8bac8"))
				var theme_button := _button("Switch to light theme" if ThemeService.mode == "dark" else "Switch to dark theme", _toggle_theme)
				theme_button.custom_minimum_size.y = _ui_size(ThemeService.control_height("standard"))
				order_list.add_child(theme_button)
			else:
				var main_menu_button := _button("Main Menu", _return_to_main_menu)
				main_menu_button.custom_minimum_size.y = _ui_size(ThemeService.control_height("standard"))
				order_list.add_child(main_menu_button)
				var current_payload := _save_payload_for_path(save_path)
				order_list.add_child(_label("AUTOSAVE · CURRENT GAME", 11, "#91a8ba"))
				var profile_label := _label("%s · %s" % [player_company_name, "Legacy fictional map" if legacy_map_mode else player_starting_location], 14, "#f1f6fa")
				profile_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				order_list.add_child(profile_label)
				var current_metadata := _label(_save_metadata_text(current_payload), 11, "#a8bac8")
				current_metadata.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				order_list.add_child(current_metadata)
				var manual_save_button := _button("Save Game", _show_manual_save_slots)
				manual_save_button.custom_minimum_size.y = _ui_size(ThemeService.control_height("standard"))
				_set_button_variant(manual_save_button, "action")
				order_list.add_child(manual_save_button)
				var continue_button := _button("Continue Game", _continue_game)
				continue_button.custom_minimum_size.y = _ui_size(ThemeService.control_height("standard"))
				_set_button_variant(continue_button, "action")
				order_list.add_child(continue_button)
				var save_actions := HBoxContainer.new()
				save_actions.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
				order_list.add_child(save_actions)
				var load_button := _button("Load Game", _show_load_game)
				load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				load_button.custom_minimum_size.y = _ui_size(ThemeService.control_height("standard"))
				save_actions.add_child(load_button)
				var new_game_button := _button("New Game", _confirm_new_game)
				new_game_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				new_game_button.custom_minimum_size.y = _ui_size(ThemeService.control_height("standard"))
				save_actions.add_child(new_game_button)
	rider_summary = null
	finance_summary = null
	if waiting_bookings_page_open:
		_schedule_waiting_bookings_refresh()
	if is_instance_valid(sheet_header_label):
		sheet_header_label.text = _sheet_title()
	if is_instance_valid(map_view):
		map_view.queue_redraw()
	_layout_ui()

func _render_fleet_operations(target: VBoxContainer) -> void:
	var sections := ["Overview", "Bookings", "Workforce", "Vehicles", "Maintenance", "Performance", "Policies"]
	var nav := HBoxContainer.new()
	nav.add_child(_label("OPERATIONS", 10, "#91a8ba"))
	var section_picker := OptionButton.new()
	section_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for index in range(sections.size()): section_picker.add_item(sections[index], index)
	section_picker.select(maxi(0, sections.find(operations_section)))
	section_picker.item_selected.connect(func(index: int): _set_operations_section(sections[index]))
	nav.add_child(section_picker)
	target.add_child(nav)
	target.add_child(_label("Company operations  ·  %s" % player_company_name, 12, "#c4d3dd"))
	var summary := fleet_workforce.workforce_summary()
	match operations_section:
		"Overview": _render_operations_overview(target, summary)
		"Bookings": _render_operations_bookings(target)
		"Workforce": _render_operations_workforce(target)
		"Vehicles": _render_operations_vehicles(target)
		"Maintenance": _render_operations_maintenance(target)
		"Performance": _render_operations_performance(target)
		"Policies": _render_operations_policies(target)

func _render_operations_overview(target: VBoxContainer, summary: Dictionary) -> void:
	var metrics := HFlowContainer.new()
	for pair in [["WORKFORCE",str(summary.total)],["AVAILABLE",str(summary.available)],["ACTIVE JOBS",str(summary.busy)],["WAITING",str(_waiting_count())],["COMPANY VEHICLES",str(summary.company_vehicles)],["MAINTENANCE",str(summary.maintenance_vehicles)]]:
		var metric := _metric_card(pair[0], pair[1])
		metric.custom_minimum_size.x = _ui_size(132)
		metrics.add_child(metric)
	target.add_child(metrics)
	var alerts := _management_card("Operational status", "Live counts from the current company")
	_card_add(alerts, _management_line("Completed deliveries", str(delivered)))
	_card_add(alerts, _management_line("Eligible partners", str(summary.available)))
	_card_add(alerts, _management_line("Company vehicles awaiting service", str(summary.maintenance_vehicles), "#f0ad68" if int(summary.maintenance_vehicles) > 0 else "#c4d3dd"))
	target.add_child(alerts)
	var quick := _management_card("Quick access", "Manage the areas that need attention")
	var jumps := HFlowContainer.new()
	for item in [["Bookings", "Bookings"], ["Workforce", "Workforce"], ["Recruitment centre", "Workforce"], ["Vehicle fleet", "Vehicles"], ["Upcoming costs", "Policies"]]:
		var item_name := str(item[0])
		var item_section := str(item[1])
		jumps.add_child(_button(item_name, func():
			workforce_view = "recruitment" if item_name == "Recruitment centre" else workforce_view
			_set_operations_section(item_section)
		))
	_card_add(quick, jumps)
	target.add_child(quick)

func _render_operations_bookings(target: VBoxContainer) -> void:
	var metrics := HFlowContainer.new()
	for pair in [["WAITING",str(_waiting_count())],["ACTIVE",str(_busy_count())],["COMPLETED",str(delivered)]]: metrics.add_child(_metric_card(pair[0], pair[1]))
	target.add_child(metrics)
	var booking_panel := _management_card("Booking operations", "Dispatch from the map or waiting list")
	var open_waiting := _button("Open waiting bookings", _open_waiting_bookings_page)
	_set_button_variant(open_waiting, "action")
	_card_add(booking_panel, open_waiting)
	var filters := HBoxContainer.new()
	filters.add_child(_label("Show", 11, "#a8bac8"))
	var status_picker := OptionButton.new()
	for entry in [["Active", "active"], ["Waiting", "waiting"], ["Completed", "completed"], ["Cancelled", "cancelled"], ["All", "all"]]: status_picker.add_item(str(entry[0]))
	var filter_index := ["active", "waiting", "completed", "cancelled", "all"].find(booking_operations_filter)
	status_picker.select(maxi(0, filter_index))
	status_picker.item_selected.connect(func(index: int): booking_operations_filter = ["active", "waiting", "completed", "cancelled", "all"][index]; _refresh())
	filters.add_child(status_picker)
	_card_add(booking_panel, filters)
	var visible := 0
	for order in orders:
		var state := str(order.get("status", ""))
		var category := "waiting" if state == "Waiting" else "active" if state == "Interrupted" or state.begins_with("On route") else "completed" if state.to_lower().contains("completed") or state.to_lower() == "delivered" else "cancelled" if state.to_lower().contains("cancel") else "other"
		if booking_operations_filter == "active" and category != "active": continue
		if booking_operations_filter != "all" and booking_operations_filter != "active" and category != booking_operations_filter: continue
		if category == "other": continue
		visible += 1
		var booking_id := int(order.get("id", -1))
		var card := _management_card("Booking %s  ·  %s" % [str(booking_id), IDMServicePricing.short_label(str(order.get("service_type", "parcel_logistics")))], "%s  ·  %s" % [state, _format_rm(float(order.get("payout", 0.0)))])
		_card_add(card, _management_line("Assigned partner", "Partner %02d" % int(order.get("rider", -1)) if int(order.get("rider", -1)) >= 0 else "Unassigned"))
		if state == "Interrupted":
			if order.has("delivery_issue_reason"):
				_card_add(card, _label("%s · cargo remains at recorded location." % str(order.get("delivery_issue_reason", "Delivery issue")), 11, "#f0ad68"))
				_card_add(card, _button("Retry delivery", func(): _continue_delivery_after_issue(booking_id, false)))
				_card_add(card, _button("Return to sender", func(): _continue_delivery_after_issue(booking_id, true)))
			else:
				_card_add(card, _label("Cargo remains at the breakdown location.", 11, "#f0ad68"))
				_card_add(card, _button("Assign eligible replacement", func(): _dispatch(booking_id)))
		else:
			_card_add(card, _button("Review on map", func(): _open_order_on_map(booking_id)))
		_card_add(booking_panel, card)
	if visible == 0: _card_add(booking_panel, _empty_state("No %s bookings" % (booking_operations_filter if booking_operations_filter != "all" else "recorded"), "Bookings appear as service demand develops."))
	target.add_child(booking_panel)

func _render_operations_workforce(target: VBoxContainer) -> void:
	if workforce_view == "profile" and not worker_profile_id.is_empty():
		_render_worker_profile(target, worker_profile_id)
		return
	if workforce_view == "recruitment":
		_render_recruitment_centre(target)
		return
	var top := HBoxContainer.new()
	top.add_child(_label("Workforce", 18, "#f1f6fa"))
	var recruit := _button("Recruitment centre", func(): workforce_view = "recruitment"; _refresh())
	_set_button_variant(recruit, "action")
	top.add_child(recruit)
	target.add_child(top)
	var filters := VBoxContainer.new()
	var search := LineEdit.new()
	search.placeholder_text = "Search by name"
	search.text = workforce_search_text
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_submitted.connect(_apply_workforce_search)
	search.text_submitted.connect(func(_value: String): search.release_focus())
	filters.add_child(search)
	var selectors := HBoxContainer.new()
	var type_picker := OptionButton.new()
	type_picker.add_item("All types", 0)
	type_picker.add_item("Partners", 1)
	type_picker.add_item("Employees", 2)
	type_picker.select(1 if workforce_filter == "independent_partner" else 2 if workforce_filter == "employee" else 0)
	type_picker.item_selected.connect(_apply_workforce_filter)
	type_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selectors.add_child(type_picker)
	var sort_picker := OptionButton.new()
	sort_picker.add_item("Name A–Z", 0)
	sort_picker.add_item("Level", 1)
	sort_picker.add_item("Status", 2)
	sort_picker.select(1 if workforce_sort == "level" else 2 if workforce_sort == "status" else 0)
	sort_picker.item_selected.connect(_set_workforce_sort)
	sort_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selectors.add_child(sort_picker)
	filters.add_child(selectors)
	target.add_child(filters)
	var filtered: Array[Dictionary] = []
	for worker in fleet_workforce.workers:
		if workforce_filter != "all" and str(worker.get("workforce_type", "")) != workforce_filter: continue
		if not workforce_search_text.is_empty() and not str(worker.get("name", "")).to_lower().contains(workforce_search_text.to_lower()): continue
		filtered.append(worker)
	filtered.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
			if workforce_sort == "level": return int(left.get("experience",1)) > int(right.get("experience",1))
			if workforce_sort == "status": return str(left.get("status","")) < str(right.get("status",""))
			return str(left.get("name","" )).to_lower() < str(right.get("name","" )).to_lower()
	)
	var pages := maxi(1, int(ceil(float(filtered.size()) / float(IDMFleetWorkforceService.MAX_WORKER_PAGE))))
	workforce_page = clampi(workforce_page, 0, pages - 1)
	var first := workforce_page * IDMFleetWorkforceService.MAX_WORKER_PAGE
	var last := mini(filtered.size(), first + IDMFleetWorkforceService.MAX_WORKER_PAGE)
	if filtered.is_empty(): target.add_child(_empty_state("No workers match", "Try another name or workforce filter."))
	for index in range(first, last):
		var worker: Dictionary = filtered[index]
		var vehicle_name := "Own %s" % str(worker.get("vehicle_type", "vehicle")).capitalize() if str(worker.get("workforce_type", "")) == "independent_partner" else str(fleet_workforce.vehicle_by_id(str(worker.get("vehicle_id", ""))).get("model", "Vehicle unassigned"))
		var worker_card := _management_card(str(worker.get("name", "Worker")), "%s  ·  %s  ·  Level %d" % ["Independent partner" if str(worker.get("workforce_type", "")) == "independent_partner" else "Company employee", vehicle_name, int(worker.get("experience", 1))])
		var profile_button := _button("Open profile  ·  %s" % str(worker.get("status", "offline")).replace("_", " ").capitalize(), func(): _open_worker_profile(str(worker.get("id", ""))))
		profile_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_card_add(worker_card, profile_button)
		target.add_child(worker_card)
	target.add_child(_pager(first, last, filtered.size(), workforce_page, pages, "_change_workforce_page"))

func _render_worker_profile(target: VBoxContainer, worker_id: String) -> void:
	var worker := fleet_workforce.worker_by_id(worker_id)
	if worker.is_empty():
		workforce_view = "directory"
		worker_profile_id = ""
		_render_operations_workforce(target)
		return
	var back := _button("‹ Workforce", func(): workforce_view = "directory"; worker_profile_id = ""; _refresh())
	target.add_child(back)
	var kind := "Independent partner" if str(worker.get("workforce_type", "")) == "independent_partner" else "Company employee"
	var assigned_vehicle := fleet_workforce.vehicle_by_id(str(worker.get("vehicle_id", "")))
	var vehicle_text := "Partner-owned %s" % str(worker.get("vehicle_type", "vehicle")) if str(worker.get("workforce_type", "")) == "independent_partner" else str(assigned_vehicle.get("model", "No company vehicle assigned"))
	var profile := _management_card(str(worker.get("name", "Worker")), "%s  ·  %s  ·  Level %d" % [kind, str(worker.get("status", "offline")).replace("_", " ").capitalize(), int(worker.get("experience", 1))])
	_card_add(profile, _management_line("Vehicle", vehicle_text))
	_card_add(profile, _management_line("Service eligibility", ", ".join(PackedStringArray(worker.get("service_eligibility", [])))))
	_card_add(profile, _management_line("Completed jobs", str(int(worker.get("completed_jobs", 0)))))
	_card_add(profile, _management_line("Gross earnings", _format_rm(float(worker.get("gross_earnings_sen", 0)) / 100.0)))
	_card_add(profile, _management_line("Company contribution", _format_rm(float(worker.get("company_contribution_sen", 0)) / 100.0)))
	target.add_child(profile)
	var availability := _management_card("Availability", "Current shift and booking eligibility")
	var controls := HFlowContainer.new()
	if str(worker.get("status", "")) not in ["delivering", "training", "maintenance", "suspended"]:
		controls.add_child(_button("Set online" if not bool(worker.get("online", false)) else "Set offline", func(): _toggle_worker_online(worker_id)))
		if str(worker.get("workforce_type", "")) == "independent_partner":
			controls.add_child(_button("Start a break", func(): _set_worker_availability(worker_id, "on_break")))
		else:
			controls.add_child(_button("Morning 06–14", func(): _apply_employee_shift(worker_id, 6, 14)))
			controls.add_child(_button("Evening 14–22", func(): _apply_employee_shift(worker_id, 14, 22)))
			controls.add_child(_button("Night 22–06", func(): _apply_employee_shift(worker_id, 22, 6)))
	_card_add(availability, controls)
	if str(worker.get("workforce_type", "")) == "independent_partner" and str(worker.get("status", "")) not in ["delivering", "training", "suspended"]:
		_card_add(availability, _button("Partner-paid routine service", func(): _partner_vehicle_maintenance(worker_id, "routine")))
		_card_add(availability, _button("Partner-paid repair", func(): _partner_vehicle_maintenance(worker_id, "repair")))
	target.add_child(availability)
	var compensation := _management_card("Compensation", "Individual terms; policy changes do not rewrite past earnings")
	var allowance := int(worker.get("partner_allowance_sen", worker.get("employee_allowance_sen", 0)))
	_card_add(compensation, _management_line("Allowance per job", _format_rm(float(allowance) / 100.0)))
	var amount_row := HBoxContainer.new()
	var allowance_input := SpinBox.new()
	allowance_input.min_value = 0
	allowance_input.max_value = 100
	allowance_input.step = 0.5
	allowance_input.prefix = "RM "
	allowance_input.value = float(allowance) / 100.0
	amount_row.add_child(allowance_input)
	amount_row.add_child(_button("Save allowance", func(): _change_worker_allowance(worker_id, int(round(allowance_input.value * 100.0)))))
	if str(worker.get("workforce_type", "")) == "independent_partner":
		var share := int(worker.get("partner_share_bps_override", fleet_workforce.policies.get("partner_share_bps", 8000)))
		_card_add(compensation, _management_line("Partner share", "%.0f%%" % (float(share) / 100.0)))
		var share_slider := HSlider.new()
		share_slider.min_value = 50
		share_slider.max_value = 95
		share_slider.step = 1
		share_slider.value = float(share) / 100.0
		_card_add(compensation, share_slider)
		_card_add(compensation, _button("Save partner share", func(): _change_worker_compensation(worker_id, int(round(share_slider.value * 100.0)))))
	_card_add(compensation, amount_row)
	target.add_child(compensation)
	var training := _management_card("Training", "Training temporarily makes this worker unavailable")
	var training_rows := HFlowContainer.new()
	for training_id in IDMFleetEconomyConfig.TRAINING:
		var config: Dictionary = IDMFleetEconomyConfig.TRAINING[training_id]
		var skill_name := str(config.get("skill", ""))
		var skill_level := int(worker.get("skills", {}).get(skill_name, 0))
		training_rows.add_child(_button("%s · %d/5 · %s" % [str(config.get("label", training_id)), skill_level, _format_rm(float(config.get("cost_sen", 0)) / 100.0)], func(): _train_worker(worker_id, str(training_id))))
	_card_add(training, training_rows)
	target.add_child(training)
	var actions := _management_card("Performance actions", "Destructive actions always require confirmation")
	var action_row := HFlowContainer.new()
	action_row.add_child(_button("Coach", func(): _worker_action(worker_id, "coach")))
	action_row.add_child(_button("Warn", func(): _worker_action(worker_id, "warn")))
	action_row.add_child(_button("Improvement plan", func(): _worker_action(worker_id, "improvement_plan")))
	if str(worker.get("employment_status", "active")) == "active":
		action_row.add_child(_button("Suspend", func(): _worker_action(worker_id, "suspend")))
		action_row.add_child(_button("Terminate", func(): _worker_action(worker_id, "terminate")))
	else:
		action_row.add_child(_button("Reinstate", func(): _worker_action(worker_id, "reinstate")))
	_card_add(actions, action_row)
	target.add_child(actions)

func _render_recruitment_centre(target: VBoxContainer) -> void:
	target.add_child(_button("‹ Workforce directory", func(): workforce_view = "directory"; _refresh()))
	target.add_child(_label("Recruitment centre", 18, "#f1f6fa"))
	target.add_child(_label("Screen candidates and control campaign spend before growing the network.", 12, "#91a8ba"))
	var type_row := HBoxContainer.new()
	for pair in [["Independent partners", "independent_partner"], ["Company employees", "employee"]]:
		var type_name := str(pair[0])
		var type_id := str(pair[1])
		var type_button := _button(type_name, func(): recruitment_type = type_id; candidate_page = 0; _refresh())
		_set_button_variant(type_button, "selected" if recruitment_type == type_id else "quiet")
		type_row.add_child(type_button)
	target.add_child(type_row)
	var campaign := _management_card("%s recruitment" % ("Partner" if recruitment_type == "independent_partner" else "Employee"), "Campaign advertising is expensed as candidates arrive.")
	var create_row := HFlowContainer.new()
	create_row.add_child(_button("Generate individual candidate", func(): _create_recruitment_candidate(recruitment_type)))
	create_row.add_child(_button("Launch RM250 campaign", func(): _launch_recruitment(recruitment_type)))
	_card_add(campaign, create_row)
	for active_campaign in fleet_workforce.campaigns:
		if str(active_campaign.get("status", "")) != "active" or str(active_campaign.get("workforce_type", "")) != recruitment_type: continue
		var campaign_card := _management_card("Campaign %s" % str(active_campaign.get("id", "")), "Remaining budget %s" % _format_rm(float(active_campaign.get("remaining_sen", 0)) / 100.0))
		_card_add(campaign_card, _button("Cancel campaign and refund unused balance", func(): _cancel_recruitment_campaign(str(active_campaign.get("id", "")))))
		_card_add(campaign, campaign_card)
	target.add_child(campaign)
	var pending: Array[Dictionary] = []
	for candidate in fleet_workforce.candidates:
		if str(candidate.get("status", "")) == "candidate" and str(candidate.get("workforce_type", "")) == recruitment_type: pending.append(candidate)
	pending.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return str(left.get("name", "")) < str(right.get("name", "")))
	var page_count := maxi(1, int(ceil(float(pending.size()) / float(IDMFleetWorkforceService.MAX_WORKER_PAGE))))
	candidate_page = clampi(candidate_page, 0, page_count - 1)
	var first := candidate_page * IDMFleetWorkforceService.MAX_WORKER_PAGE
	var last := mini(pending.size(), first + IDMFleetWorkforceService.MAX_WORKER_PAGE)
	var heading := _management_card("Candidate review", "%d awaiting a decision" % pending.size())
	if pending.is_empty(): _card_add(heading, _empty_state("No candidates yet", "Generate an individual candidate or launch a recruitment campaign."))
	for index in range(first, last):
		var candidate: Dictionary = pending[index]
		var candidate_card := _management_card(str(candidate.get("name", "Candidate")), "%s  ·  %s  ·  Reliability %.0f%%" % [str(candidate.get("vehicle_type", "Vehicle")).capitalize(), ", ".join(PackedStringArray(candidate.get("service_eligibility", []))), float(candidate.get("reliability", 0.0))])
		var decisions := HBoxContainer.new()
		decisions.add_child(_button("Accept candidate", func(): _accept_recruitment_candidate(str(candidate.get("id", "")))))
		decisions.add_child(_button("Reject", func(): _reject_recruitment_candidate(str(candidate.get("id", "")))))
		_card_add(candidate_card, decisions)
		_card_add(heading, candidate_card)
	target.add_child(heading)
	target.add_child(_pager(first, last, pending.size(), candidate_page, page_count, "_change_candidate_page"))

func _render_operations_vehicles(target: VBoxContainer) -> void:
	var modes := HBoxContainer.new()
	for mode_pair in [["My Fleet", "my_fleet"], ["Dealership", "dealership"], ["Used Vehicles", "used"]]:
		var mode_label := str(mode_pair[0])
		var mode_value := str(mode_pair[1])
		var mode_button := _button(mode_label, func(): vehicle_view = mode_value; vehicle_detail_id = ""; catalog_vehicle_type = ""; _refresh())
		_set_button_variant(mode_button, "selected" if vehicle_view == mode_value else "quiet")
		mode_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		modes.add_child(mode_button)
	target.add_child(modes)
	if not vehicle_detail_id.is_empty():
		_render_vehicle_detail(target, fleet_workforce.vehicle_by_id(vehicle_detail_id))
		return
	if vehicle_view == "my_fleet":
		var fleet: Array[Dictionary] = []
		for vehicle in fleet_workforce.vehicles:
			if str(vehicle.get("ownership", "")) != "disposed" and str(vehicle.get("ownership", "")) != "partner_owned": fleet.append(vehicle)
		var search := LineEdit.new()
		search.placeholder_text = "Search model or status"
		search.text = vehicle_search_text
		search.text_submitted.connect(_apply_vehicle_search)
		target.add_child(search)
		var filtered: Array[Dictionary] = []
		for vehicle in fleet:
			if vehicle_search_text.is_empty() or str(vehicle.get("model", "")).to_lower().contains(vehicle_search_text.to_lower()) or str(vehicle.get("status", "")).to_lower().contains(vehicle_search_text.to_lower()): filtered.append(vehicle)
		var pages := maxi(1, int(ceil(float(filtered.size()) / float(IDMFleetWorkforceService.MAX_WORKER_PAGE))))
		vehicle_page = clampi(vehicle_page, 0, pages - 1)
		var first := vehicle_page * IDMFleetWorkforceService.MAX_WORKER_PAGE
		var last := mini(filtered.size(), first + IDMFleetWorkforceService.MAX_WORKER_PAGE)
		if filtered.is_empty(): target.add_child(_empty_state("Your fleet is ready for its first vehicle" if fleet.is_empty() else "No vehicles match", "Browse the dealership or used marketplace to acquire company vehicles."))
		for index in range(first, last):
			var vehicle: Dictionary = filtered[index]
			var assigned := fleet_workforce.worker_by_id(str(vehicle.get("assigned_worker_id", "")))
			var card := _management_card(str(vehicle.get("model", "Vehicle")), "%s  ·  %s  ·  %.0f%% condition" % [str(vehicle.get("ownership", "company_owned")).replace("_", " ").capitalize(), str(vehicle.get("status", "available")).capitalize(), float(vehicle.get("condition", 100.0))])
			_card_add(card, _management_line("Assigned to", str(assigned.get("name", "Unassigned"))))
			_card_add(card, _button("Open vehicle details", func(): vehicle_detail_id = str(vehicle.get("id", "")); _refresh()))
			target.add_child(card)
		target.add_child(_pager(first, last, filtered.size(), vehicle_page, pages, "_change_vehicle_page"))
	else:
		target.add_child(_label("Choose a vehicle to review full acquisition terms before committing.", 12, "#91a8ba"))
		var vehicle_types: Array[String] = ["motorcycle", "car", "van", "truck"]
		for vehicle_type in vehicle_types:
			var config: Dictionary = IDMFleetEconomyConfig.VEHICLES[vehicle_type]
			var base_price := int(round(float(config.get("purchase_sen", 0)) * (0.72 if vehicle_view == "used" else 1.0)))
			var card := _management_card(str(config.get("label", vehicle_type)), "%s marketplace  ·  %s asking price" % ["Used" if vehicle_view == "used" else "New", _format_rm(float(base_price) / 100.0)])
			_card_add(card, _management_line("Capacity", str(config.get("capacity", 0))))
			_card_add(card, _button("Review vehicle and terms", func(): catalog_vehicle_type = vehicle_type; _refresh()))
			target.add_child(card)
		if not catalog_vehicle_type.is_empty(): _render_catalog_vehicle_detail(target, catalog_vehicle_type)

func _render_catalog_vehicle_detail(target: VBoxContainer, vehicle_type: String) -> void:
	var config: Dictionary = IDMFleetEconomyConfig.VEHICLES.get(vehicle_type, {})
	if config.is_empty(): return
	var price := int(round(float(config.get("purchase_sen", 0)) * (0.72 if vehicle_view == "used" else 1.0)))
	var detail := _management_card("Acquisition terms · %s" % str(config.get("label", vehicle_type)), "All purchase prices are gameplay estimates.")
	_card_add(detail, _management_line("Cash purchase", _format_rm(float(price) / 100.0)))
	_card_add(detail, _management_line("Finance deposit (25%)", _format_rm(float(round(float(price) * 0.25)) / 100.0)))
	var finance_principal := float(price) * 0.75
	_card_add(detail, _management_line("Estimated finance payment / month", _format_rm(round(finance_principal * 0.035) / 100.0)))
	_card_add(detail, _management_line("Finance interest assumption", "12% annual"))
	_card_add(detail, _management_line("Lease deposit (10%)", _format_rm(float(round(float(price) * 0.10)) / 100.0)))
	_card_add(detail, _management_line("Estimated lease / month · 12 months", _format_rm(round(float(price) * 0.035) / 100.0)))
	_card_add(detail, _management_line("Fuel efficiency", "%.1f km/L" % float(config.get("fuel_km_l", 0))))
	var actions := HFlowContainer.new()
	for option in [["Cash purchase", "cash"], ["Finance", "finance"], ["Lease", "lease"]]:
		var method_label := str(option[0])
		var method := str(option[1])
		_card_add(actions, _button(method_label, func(): _confirm_fleet_purchase(vehicle_type, method, vehicle_view == "used")))
	_card_add(detail, actions)
	target.add_child(detail)

func _render_vehicle_detail(target: VBoxContainer, vehicle: Dictionary) -> void:
	target.add_child(_button("‹ Vehicle catalogue", func(): vehicle_detail_id = ""; _refresh()))
	if vehicle.is_empty(): return
	var detail := _management_card(str(vehicle.get("model", "Vehicle")), "%s  ·  %s" % [str(vehicle.get("ownership", "")).replace("_", " ").capitalize(), str(vehicle.get("status", "")).capitalize()])
	_card_add(detail, _management_line("Condition", "%.0f%%" % float(vehicle.get("condition", 100.0))))
	_card_add(detail, _management_line("Mileage", "%.1f km" % float(vehicle.get("mileage_km", 0.0))))
	_card_add(detail, _management_line("Assigned partner/employee", str(fleet_workforce.worker_by_id(str(vehicle.get("assigned_worker_id", ""))).get("name", "Unassigned"))))
	_card_add(detail, _management_line("Finance balance", _format_rm(float(vehicle.get("finance_balance_sen", 0)) / 100.0)))
	for worker in fleet_workforce.workers:
		if str(worker.get("workforce_type", "")) == "employee" and str(worker.get("vehicle_id", "")) == "" and str(worker.get("vehicle_type", "")) == str(vehicle.get("category", "")):
			_card_add(detail, _button("Assign to %s" % str(worker.get("name", "Employee")), func(): _assign_vehicle(str(worker.get("id", "")), str(vehicle.get("id", "")), int(worker.get("rider_id", -1)))))
	if str(vehicle.get("ownership", "")) == "company_owned" and str(vehicle.get("assigned_worker_id", "")) == "":
		_card_add(detail, _button("Sell vehicle", func(): _confirm_vehicle_sale(str(vehicle.get("id", "")))))
	if str(vehicle.get("status", "")) not in ["delivering", "maintenance", "disposed"]:
		_card_add(detail, _button("Routine service", func(): _maintain_vehicle(str(vehicle.get("id", "")), "routine")))
		_card_add(detail, _button("Full repair", func(): _maintain_vehicle(str(vehicle.get("id", "")), "repair")))
	target.add_child(detail)

func _render_operations_maintenance(target: VBoxContainer) -> void:
	var policy := _management_card("Maintenance policy", "Company vehicles use simulated external workshops")
	_card_add(policy, _management_line("Automatic service", "On" if bool(fleet_workforce.policies.get("auto_maintenance_enabled", false)) else "Off"))
	_card_add(policy, _management_line("Service threshold", "%.0f%%" % float(fleet_workforce.policies.get("maintenance_threshold", 45.0))))
	_card_add(policy, _button("Toggle automatic maintenance", _toggle_automatic_maintenance))
	var vehicle_panel := _management_card("Company vehicles", "Service and repair affect cash and vehicle availability")
	var count := 0
	for vehicle in fleet_workforce.vehicles:
		if str(vehicle.get("ownership", "")) not in ["company_owned", "leased"]: continue
		if str(vehicle.get("ownership", "")) == "disposed": continue
		count += 1
		var row := _management_card(str(vehicle.get("model", "Vehicle")), "%s  ·  %.0f%%  ·  %s km to service" % [str(vehicle.get("status", "")).capitalize(), float(vehicle.get("condition", 100.0)), str(maxf(0.0, float(vehicle.get("service_interval_km", 0.0)) - (float(vehicle.get("mileage_km", 0.0)) - float(vehicle.get("last_service_mileage_km", 0.0)))) )])
		var actions := HFlowContainer.new()
		if str(vehicle.get("status", "")) not in ["delivering", "maintenance", "disposed"]:
			_card_add(actions, _button("Routine service", func(): _maintain_vehicle(str(vehicle.get("id", "")), "routine")))
			_card_add(actions, _button("Full repair", func(): _maintain_vehicle(str(vehicle.get("id", "")), "repair")))
		_card_add(row, actions)
		_card_add(vehicle_panel, row)
	if count == 0: _card_add(vehicle_panel, _empty_state("No company vehicles", "Acquire a vehicle from Vehicles when your operation needs one."))
	target.add_child(policy)
	target.add_child(vehicle_panel)
	var partner_panel := _management_card("Partner-owned vehicles", "Independent partners normally fund their own servicing")
	var partner_count := 0
	for worker in fleet_workforce.workers:
		if str(worker.get("workforce_type", "")) != "independent_partner": continue
		var condition := float(worker.get("vehicle_condition", 100.0))
		if condition >= 90.0 and str(worker.get("status", "")) != "maintenance": continue
		partner_count += 1
		_card_add(partner_panel, _button("%s  ·  %s  ·  %.0f%%  ·  %s" % [str(worker.get("name", "Partner")), str(worker.get("vehicle_type", "vehicle")).capitalize(), condition, str(worker.get("status", "offline")).capitalize()], func(): workforce_view = "profile"; worker_profile_id = str(worker.get("id", "")); _set_operations_section("Workforce")))
	if partner_count == 0: _card_add(partner_panel, _empty_state("No partner vehicles need attention", "Partner-owned service costs remain separate from company expenses."))
	target.add_child(partner_panel)

func _render_operations_performance(target: VBoxContainer) -> void:
	var performance := fleet_workforce.performance_summary()
	var period_row := HBoxContainer.new()
	period_row.add_child(_label("Reporting period", 11, "#a8bac8"))
	var period := OptionButton.new()
	for name in ["All history", "Last 7 days", "Last 30 days", "Last 365 days"]: period.add_item(name)
	period.select(clampi(performance_period_index, 0, 3))
	period.item_selected.connect(func(index: int): performance_period_index = index; _refresh())
	period_row.add_child(period)
	target.add_child(period_row)
	var rating_text := "N/A" if int(performance.get("completed_jobs", 0)) == 0 else "%.1f / 5" % float(performance.get("average_rating", 0.0))
	var on_time_text := "N/A" if int(performance.get("completed_jobs", 0)) == 0 else "%.1f%%" % (float(performance.get("on_time_rate", 0.0)) * 100.0)
	var acceptance_text := "N/A" if int(performance.get("workers", 0)) == 0 or int(performance.get("completed_jobs", 0)) == 0 else "%.1f%%" % (float(performance.get("acceptance_rate", 0.0)) * 100.0)
	var cards := HFlowContainer.new()
	for pair in [["COMPLETED JOBS", str(performance.get("completed_jobs", 0))], ["ON-TIME RATE", on_time_text], ["ACCEPTANCE", acceptance_text], ["CUSTOMER RATING", rating_text], ["DELIVERIES / HOUR", "N/A" if float(performance.get("utilization_seconds", 0.0)) <= 0.0 else "%.2f" % float(performance.get("deliveries_per_working_hour", 0.0))]]:
		var metric := _metric_card(pair[0], pair[1])
		metric.custom_minimum_size.x = _ui_size(104)
		cards.add_child(metric)
	target.add_child(cards)
	target.add_child(_label("KPIs are all-time; the period selector filters history.", 10, "#91a8ba"))
	var history := _management_card("Historical performance", "Completed-day snapshots · selected: %s" % [ ["All history", "7 days", "30 days", "365 days"][clampi(performance_period_index, 0, 3)] ])
	var snapshots: Array = fleet_workforce.performance_history
	var visible_count: int = [snapshots.size(), 7, 30, 365][clampi(performance_period_index, 0, 3)]
	var first := maxi(0, snapshots.size() - mini(visible_count, 12))
	if snapshots.is_empty(): _card_add(history, _empty_state("History will appear after the first reporting snapshot", "No historical metrics are fabricated for a new company."))
	else:
		var bars := HBoxContainer.new()
		bars.custom_minimum_size.y = _ui_size(74)
		for snapshot in snapshots.slice(first):
			var column := VBoxContainer.new()
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			column.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
			bar.value = clampf(float(snapshot.get("on_time_rate", 0.0)) * 100.0, 0.0, 100.0)
			column.add_child(bar)
			column.add_child(_label("%d" % int(snapshot.get("completed_jobs", 0)), 9, "#91a8ba"))
			bars.add_child(column)
		_card_add(history, _label("Bars show on-time rate; the number below shows completed jobs.", 10, "#91a8ba"))
		_card_add(history, bars)
	target.add_child(history)
	var ranking := _management_card("Worker rankings", "Ranked by company contribution")
	var ranked: Array[Dictionary] = fleet_workforce.workers.duplicate()
	ranked.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return int(left.get("company_contribution_sen", 0)) > int(right.get("company_contribution_sen", 0)))
	var pages := maxi(1, int(ceil(float(ranked.size()) / float(IDMFleetWorkforceService.MAX_WORKER_PAGE))))
	performance_page = clampi(performance_page, 0, pages - 1)
	var start := performance_page * IDMFleetWorkforceService.MAX_WORKER_PAGE
	var end := mini(ranked.size(), start + IDMFleetWorkforceService.MAX_WORKER_PAGE)
	for index in range(start, end):
		var worker: Dictionary = ranked[index]
		var detail := fleet_workforce.performance_summary(str(worker.get("id", "")))
		var row := _management_card("%d  ·  %s" % [index + 1, str(worker.get("name", "Worker"))], "%d jobs  ·  %s contribution  ·  %s on time" % [int(detail.get("completed_jobs", 0)), _format_rm(float(detail.get("company_contribution_sen", 0)) / 100.0), "N/A" if int(detail.get("completed_jobs", 0)) == 0 else "%.0f%%" % (float(detail.get("on_time_rate", 0.0)) * 100.0)])
		_card_add(row, _button("Open worker profile", func(): _open_worker_profile(str(worker.get("id", "")))))
		_card_add(ranking, row)
	if ranked.is_empty(): _card_add(ranking, _empty_state("No workforce rankings yet", "Rankings appear once workers are active."))
	target.add_child(ranking)
	target.add_child(_pager(start, end, ranked.size(), performance_page, pages, "_change_performance_page"))

func _render_operations_policies(target: VBoxContainer) -> void:
	if policy_draft.is_empty(): policy_draft = fleet_workforce.policies.duplicate(true)
	var summary := _management_card("Policy changes", "Draft values are not applied until you save them.")
	var comp := _management_card("Compensation", "Rates for newly earned compensation")
	_add_policy_spinbox(comp, "Independent partner share", "partner_share_bps", 50, 95, 1, 100, "%")
	_add_policy_spinbox(comp, "Peak-hour incentive cap", "peak_incentive_sen", 0, 50, 0.5, 100, "RM ")
	_add_policy_spinbox(comp, "Performance bonus", "performance_bonus_sen", 0, 20, 0.5, 100, "RM ")
	_add_policy_spinbox(comp, "Employee delivery incentive", "employee_delivery_incentive_sen", 0, 20, 0.5, 100, "RM ")
	_add_policy_spinbox(comp, "Employee base salary / month", "employee_base_salary_sen", 1500, 10000, 50, 100, "RM ")
	_add_policy_spinbox(comp, "Employer contribution", "employer_contribution_bps", 0, 30, 0.5, 100, "%")
	target.add_child(comp)
	var settlement := _management_card("Settlement", "Choose payment cycles for future obligations")
	_add_policy_schedule(settlement, "Partner payouts", "partner_payout_interval_seconds", [604800.0, 1209600.0], ["Weekly", "Fortnightly"])
	_add_policy_schedule(settlement, "Employee payroll", "employee_payroll_interval_seconds", [604800.0, 2592000.0], ["Weekly", "Monthly"])
	target.add_child(settlement)
	var operating := _management_card("Operating costs", "Configure game estimates; these are not live market quotes")
	_add_policy_spinbox(operating, "Fuel price / litre", "fuel_price_sen_per_litre", 1, 5, 0.05, 100, "RM ")
	_add_policy_spinbox(operating, "Office rent / month", "monthly_office_rent_sen", 0, 10000, 50, 100, "RM ")
	_add_policy_spinbox(operating, "Platform cost / month", "monthly_platform_cost_sen", 0, 2000, 25, 100, "RM ")
	_add_policy_spinbox(operating, "Annual insurance", "annual_insurance_sen", 0, 5000, 25, 100, "RM ")
	_add_policy_spinbox(operating, "Annual road tax", "annual_road_tax_sen", 0, 5000, 25, 100, "RM ")
	_add_policy_spinbox(operating, "Simulated business tax", "simulated_business_tax_bps", 0, 30, 0.5, 100, "%")
	target.add_child(operating)
	var maintenance := _management_card("Maintenance", "Partner-owned servicing remains a partner expense")
	_add_policy_spinbox(maintenance, "Automatic service threshold", "maintenance_threshold", 20, 80, 5, 1, "%")
	_add_policy_spinbox(maintenance, "Monthly maintenance budget", "maintenance_budget_sen", 0, 25000, 100, 100, "RM ")
	_add_policy_spinbox(maintenance, "Workshop capacity", "workshop_capacity", 1, 20, 1, 1, " bays")
	var auto_toggle := CheckButton.new()
	auto_toggle.text = "Automatic maintenance"
	auto_toggle.button_pressed = bool(policy_draft.get("auto_maintenance_enabled", false))
	auto_toggle.toggled.connect(func(value: bool): _set_policy_draft_raw("auto_maintenance_enabled", value))
	_card_add(maintenance, auto_toggle)
	target.add_child(maintenance)
	var obligations := 0
	for bill in fleet_workforce.upcoming_expenses(): obligations += int(bill.get("amount_sen", 0))
	_card_add(summary, _management_line("Upcoming scheduled obligations", _format_rm(float(obligations) / 100.0)))
	_card_add(summary, _label("Tax values are configurable simulation assumptions, not statutory tax advice.", 10, "#91a8ba"))
	var actions := HBoxContainer.new()
	_card_add(actions, _button("Discard changes", func(): policy_draft = fleet_workforce.policies.duplicate(true); policy_draft_dirty = false; _refresh()))
	var save := _button("Save changes", _save_policy_draft)
	_set_button_variant(save, "action")
	save.disabled = not policy_draft_dirty
	policy_save_button = save
	_card_add(actions, save)
	_card_add(summary, actions)
	target.add_child(summary)

func _add_policy_spinbox(card: Control, label_text: String, key: String, minimum: float, maximum: float, increment: float, divisor: float, suffix: String) -> void:
	var row := HBoxContainer.new()
	var label := _label(label_text, 11, "#c4d3dd")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var input := SpinBox.new()
	input.custom_minimum_size.x = _ui_size(120)
	input.min_value = minimum
	input.max_value = maximum
	input.step = increment
	input.suffix = suffix
	input.value = float(policy_draft.get(key, fleet_workforce.policies.get(key, 0))) / divisor
	input.value_changed.connect(func(value: float): _set_policy_draft_value(key, value, divisor))
	row.add_child(input)
	_card_add(card, row)

func _add_policy_schedule(card: Control, label_text: String, key: String, values: Array, labels: Array) -> void:
	var row := HBoxContainer.new()
	var label := _label(label_text, 11, "#c4d3dd")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var picker := OptionButton.new()
	for index in range(labels.size()): picker.add_item(str(labels[index]), index)
	var current := float(policy_draft.get(key, fleet_workforce.policies.get(key, values[0])))
	picker.select(0 if is_equal_approx(current, float(values[0])) else 1)
	picker.item_selected.connect(func(index: int): _set_policy_draft_raw(key, values[index]))
	row.add_child(picker)
	_card_add(card, row)

func _set_policy_draft_value(key: String, value: float, divisor: float) -> void:
	policy_draft[key] = int(round(value * divisor)) if divisor != 1.0 else value
	policy_draft_dirty = true
	if is_instance_valid(policy_save_button): policy_save_button.disabled = false

func _set_policy_draft_raw(key: String, value: Variant) -> void:
	policy_draft[key] = value
	policy_draft_dirty = true
	if is_instance_valid(policy_save_button): policy_save_button.disabled = false

func _save_policy_draft() -> void:
	if not policy_draft_dirty: return
	var editable_keys := ["partner_share_bps", "peak_incentive_sen", "performance_bonus_sen", "employee_delivery_incentive_sen", "employee_base_salary_sen", "employer_contribution_bps", "partner_payout_interval_seconds", "employee_payroll_interval_seconds", "fuel_price_sen_per_litre", "monthly_office_rent_sen", "monthly_platform_cost_sen", "annual_insurance_sen", "annual_road_tax_sen", "simulated_business_tax_bps", "maintenance_threshold", "maintenance_budget_sen", "workshop_capacity"]
	for key in editable_keys:
		if not fleet_workforce.update_policy(str(key), policy_draft[key]):
			status_label.text = "Policy value is invalid or unsupported: %s" % str(key)
			return
	fleet_workforce.policies["auto_maintenance_enabled"] = bool(policy_draft.get("auto_maintenance_enabled", fleet_workforce.policies.get("auto_maintenance_enabled", false)))
	policy_draft = fleet_workforce.policies.duplicate(true)
	policy_draft_dirty = false
	status_label.text = "Company policies saved"
	_save_game()
	_refresh()

func _render_operations_company(target: VBoxContainer) -> void:
	target.add_child(_label("Company management", 18, "#f1f6fa"))
	var section_row := HBoxContainer.new()
	section_row.add_theme_constant_override("separation", ThemeService.dense_space("xs"))
	target.add_child(section_row)
	for section in ["Services", "Bookings", "Pricing", "Analytics", "Merchants"]:
		var tab := _button(section, func(): service_management_section = section; _refresh())
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = _ui_size(42)
		_set_button_variant(tab, "selected" if service_management_section == section else "quiet")
		section_row.add_child(tab)
	match service_management_section:
		"Bookings": _render_service_bookings(target)
		"Pricing": _render_service_pricing(target)
		"Analytics": _render_service_analytics(target)
		"Merchants": _render_merchants(target)
		_: _render_service_detail(target) if not selected_service_detail.is_empty() else _render_services(target)

func _render_services(target: VBoxContainer) -> void:
	var overview := _management_card(player_company_name, "%s  ·  %s  ·  %s" % [IDMServicePricing.label(player_company_service) if player_company_service in IDMServicePricing.service_ids() else "Existing service network", player_starting_location, player_difficulty.capitalize()])
	var summary := fleet_workforce.workforce_summary()
	for pair in [["Partners", str(summary.partners)], ["Employees", str(summary.employees)], ["Available", str(summary.available)], ["Active deliveries", str(_busy_count())], ["Waiting bookings", str(_waiting_count())], ["Completed deliveries", str(delivered)], ["Company fleet", str(summary.company_vehicles)]]: _card_add(overview, _management_line(str(pair[0]), str(pair[1])))
	target.add_child(overview)
	for service_id in IDMServiceExpansionConfig.SERVICE_IDS:
		var definition: Dictionary = service_management.service_definition(str(service_id))
		var state: Dictionary = service_management.service_state(str(service_id))
		var active := service_management.is_active(str(service_id))
		var status := str(state.get("status", "inactive")).capitalize()
		var card := _management_card(str(definition.get("label", service_id)), "%s · %s" % [status, "Bookings %d / completed %d" % [int(state.get("bookings_created", 0)), int(state.get("bookings_completed", 0))]])
		_card_add(card, _management_line("Activation investment", "RM%.2f" % (float(definition.get("activation_cost_sen", 0)) / 100.0)))
		_card_add(card, _management_line("Reputation", "%.0f / %.0f" % [service_management.company_reputation_score(), float(definition.get("reputation_required", 0))]))
		var permit_id := str(definition.get("permit", ""))
		var permit: Dictionary = service_management.permits.get(permit_id, {})
		var permit_ready := not bool(definition.get("permit_required", false)) or str(permit.get("status", "")) == "valid"
		var permit_label := "Valid (existing save)" if bool(permit.get("legacy_grandfathered", false)) else "Valid" if permit_ready else "Required"
		_card_add(card, _management_line("Simulated operating permit", permit_label, "#45d9ec" if permit_ready else "#f0ad68"))
		var action_title := "Suspend" if active and str(service_id) != "parcel_logistics" else "Core service" if active else "Activate service" if permit_ready else "Apply for permit"
		var action := _button(action_title, func():
			if active and str(service_id) != "parcel_logistics":
				_confirm_fleet_action("Suspend service", "Stop new %s bookings? Accepted bookings will continue." % str(definition.get("label", service_id)), func(): _suspend_phase3_service(str(service_id)))
			elif not active:
				if permit_ready: _activate_phase3_service(str(service_id))
				else:
					service_management.obtain_simulated_permit(str(service_id))
					status_label.text = "Simulated operating permit recorded · review activation requirements"
					_save_game(); _refresh()
		)
		action.custom_minimum_size.y = _ui_size(44)
		_set_button_variant(action, "action" if not active else "quiet")
		_card_add(card, action)
		_card_add(card, _button("Service details", func(): selected_service_detail = str(service_id); _refresh()))
		target.add_child(card)

func _render_service_detail(target: VBoxContainer) -> void:
	var service_id := selected_service_detail
	var definition := service_management.service_definition(service_id)
	if definition.is_empty():
		selected_service_detail = ""
		_render_services(target)
		return
	var state := service_management.service_state(service_id)
	var card := _management_card(str(definition.get("label", service_id)), "%s · %d completed bookings" % [str(state.get("status", "inactive")).capitalize(), int(state.get("bookings_completed", 0))])
	_card_add(card, _button("Back to services", func(): selected_service_detail = ""; _refresh()))
	_card_add(card, _management_line("Activation cost", _format_rm(float(definition.get("activation_cost_sen",0))/100.0)))
	_card_add(card, _management_line("Company reputation required", "%.0f / %.0f" % [service_management.company_reputation_score(), float(definition.get("reputation_required",0))]))
	var permit_id := str(definition.get("permit", ""))
	var permit_status := str(service_management.permits.get(permit_id, {}).get("status", "not recorded"))
	_card_add(card, _management_line("Simulated permit", permit_status.capitalize()))
	var price: Dictionary = service_management.pricing_policy.get(service_id, {})
	_card_add(card, _management_line("Base / distance", "%s · RM%.2f/km" % [_format_rm(float(price.get("base_fare_sen",0))/100.0), float(price.get("per_km_sen",0))/100.0]))
	_card_add(card, _management_line("Minimum fare", _format_rm(float(price.get("minimum_fare_sen",0))/100.0)))
	_card_add(card, _management_line("Bookings / completed / failed", "%d / %d / %d" % [int(state.get("bookings_created",0)),int(state.get("bookings_completed",0)),int(state.get("bookings_failed",0))]))
	if service_id == "food_delivery": _card_add(card, _management_line("Restaurant partners", str(service_management.restaurants.size())))
	if service_id == "merchant_delivery":
		var report := service_management.merchant_reports()
		_card_add(card, _management_line("Active contracts / receivables", "%d · %s" % [int(report.active_contracts), _format_rm(float(report.outstanding_receivables_sen)/100.0)]))
	if service_id == "parcel_logistics": _card_add(card, _management_line("Available parcel classes", "Documents · Small · Medium · Large · Heavy cargo"))
	if service_id == "e_hailing": _card_add(card, _management_line("Ride classes", "Economy · Comfort · Premium · 6-Seater"))
	if service_id == "express_logistics": _card_add(card, _management_line("Queue policy", "Priority in waiting queue · current deliveries finish normally"))
	target.add_child(card)

func _activate_phase3_service(service_id: String) -> void:
	var eligible := false
	for partner in riders:
		var vehicle := str(partner.get("vehicle_type", "motorcycle"))
		if service_management.vehicle_compatible(service_id, vehicle, {}): eligible = true; break
	var state_before := service_management.service_state(service_id)
	var definition := service_management.service_definition(service_id)
	var activation_cost := int(definition.get("activation_cost_sen", 0)) if not bool(state_before.get("activation_paid", false)) else 0
	if activation_cost > int(round(cash * 100.0)):
		status_label.text = "Activation requires RM%.2f available cash" % (float(activation_cost) / 100.0); _refresh(); return
	if service_management.company_reputation_score() < float(definition.get("reputation_required", 0.0)):
		status_label.text = "Service reputation requirement not met"; _refresh(); return
	var result := service_management.activate_service(service_id, int(round(cash * 100.0)), service_management.company_reputation_score(), eligible)
	if not result.get("ok", false):
		service_management.services[service_id] = state_before
		status_label.text = "Service activation blocked: %s" % str(result.get("error", "unknown")); _refresh(); return
	if activation_cost > 0:
		var expense := fleet_workforce.pay_service_activation(service_id, activation_cost, int(round(cash * 100.0)))
		if not expense.get("ok", false):
			service_management.services[service_id] = state_before
			status_label.text = "Service activation payment failed"; _refresh(); return
		cash += float(expense.get("cash_delta_sen", 0)) / 100.0
		cost_total += float(activation_cost) / 100.0
	status_label.text = "%s activated" % str(definition.get("label", service_id))
	_save_game(); _refresh()

func _suspend_phase3_service(service_id: String) -> void:
	var has_open := false
	for booking in orders:
		if str(booking.get("service_type", "")) == service_id and str(booking.get("status", "")) not in ["Delivered", "Cancelled", "Failed", "Returned"]:
			has_open = true
			if int(booking.get("rider", -1)) >= 0 or str(booking.get("status", "")) == "Interrupted": booking["continue_after_service_suspension"] = true
	service_management.suspend_service(service_id, has_open)
	status_label.text = "Service suspended · accepted bookings remain active"
	_save_game(); _refresh()

func _render_service_bookings(target: VBoxContainer) -> void:
	target.add_child(_label("Unified booking queue · shared with map dispatch", 11, "#91a8ba"))
	if selected_booking_detail_id >= 0:
		var selected_booking: Dictionary = _phase3_booking_record(selected_booking_detail_id)
		if not selected_booking.is_empty():
			_render_service_booking_detail(target, selected_booking)
			return
		selected_booking_detail_id = -1
	var search_row := HBoxContainer.new(); search_row.add_theme_constant_override("separation", ThemeService.dense_space("xs"))
	var search_input := LineEdit.new(); search_input.placeholder_text = "Search booking ID or service"; search_input.text = service_booking_search_draft; search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL; search_input.custom_minimum_size.y = _ui_size(44); search_row.add_child(search_input)
	var search_button := _button("Search", func(): service_booking_search = service_booking_search_draft.strip_edges().to_lower(); service_booking_page = 0; _refresh())
	search_button.custom_minimum_size = Vector2(_ui_size(68), _ui_size(44)); search_row.add_child(search_button); target.add_child(search_row)
	search_input.text_changed.connect(func(value: String): service_booking_search_draft = value)
	var filter_row := HBoxContainer.new(); filter_row.add_theme_constant_override("separation", ThemeService.dense_space("xs"))
	var service_filter := OptionButton.new(); service_filter.custom_minimum_size.y = _ui_size(40); service_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	service_filter.add_item("All services", 0)
	for service_index in IDMServiceExpansionConfig.SERVICE_IDS.size(): service_filter.add_item(IDMServicePricing.short_label(IDMServiceExpansionConfig.SERVICE_IDS[service_index]), service_index+1)
	var selected_service_index := IDMServiceExpansionConfig.SERVICE_IDS.find(service_booking_service_filter) + 1 if service_booking_service_filter != "all" else 0
	service_filter.select(maxi(0, selected_service_index)); service_filter.item_selected.connect(func(index: int): service_booking_service_filter = "all" if index == 0 else str(IDMServiceExpansionConfig.SERVICE_IDS[index-1]); service_booking_page = 0; _refresh())
	filter_row.add_child(service_filter)
	var statuses := ["All statuses", "Waiting", "On route", "Delivered", "Cancelled", "Failed", "Returned", "Expired"]
	var status_filter := OptionButton.new(); status_filter.custom_minimum_size.y = _ui_size(40); status_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for index in statuses.size(): status_filter.add_item(statuses[index], index)
	var selected_status_index := statuses.find(service_booking_status_filter.capitalize()) if service_booking_status_filter != "all" else 0
	status_filter.select(maxi(0, selected_status_index)); status_filter.item_selected.connect(func(index: int): service_booking_status_filter = "all" if index == 0 else statuses[index].to_lower(); service_booking_page = 0; _refresh())
	filter_row.add_child(status_filter); target.add_child(filter_row)
	var by_id: Dictionary = {}
	for booking in orders: by_id[int(booking.get("id", -1))] = booking.duplicate(true)
	for completed in service_management.completed_history:
		var completed_id := int(completed.get("booking_id", -1))
		if completed_id < 0 or by_id.has(completed_id): continue
		var archived := completed.duplicate(true)
		archived["id"] = completed_id; archived["status"] = "Delivered"; archived["payout"] = float(completed.get("gross_booking_sen",0))/100.0
		archived["route_distance_km"] = float(completed.get("distance_km",0.0)); archived["created_seconds"] = float(completed.get("completed_seconds",0.0)) - float(completed.get("total_duration_seconds",0.0))
		by_id[completed_id] = archived
	var bookings: Array[Dictionary] = []
	for value in by_id.values():
		var booking: Dictionary = value
		var service_id := str(booking.get("service_type", booking.get("service_id", "parcel_logistics")))
		var status := str(booking.get("status", "Waiting"))
		var status_matches := service_booking_status_filter == "all" or (status.begins_with("On route") and service_booking_status_filter == "on route") or status.to_lower() == service_booking_status_filter
		var query := service_booking_search
		var search_matches := query.is_empty() or str(booking.get("id", "")).contains(query) or service_id.contains(query) or IDMServicePricing.short_label(service_id).to_lower().contains(query)
		if (service_booking_service_filter == "all" or service_id == service_booking_service_filter) and status_matches and search_matches: bookings.append(booking)
	bookings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var priority_a := int(a.get("express_priority", 0)) if str(a.get("status", "")) == "Waiting" else -1
		var priority_b := int(b.get("express_priority", 0)) if str(b.get("status", "")) == "Waiting" else -1
		if priority_a != priority_b: return priority_a > priority_b
		return float(a.get("created_seconds",0.0)) > float(b.get("created_seconds",0.0))
	)
	if bookings.is_empty():
		target.add_child(_management_card("No matching bookings", "Clear Search or choose a different service or status filter."))
		return
	const PAGE_SIZE := 8
	var page_count := maxi(1, int(ceil(float(bookings.size()) / float(PAGE_SIZE))))
	service_booking_page = clampi(service_booking_page, 0, page_count-1)
	for booking in bookings.slice(service_booking_page*PAGE_SIZE, mini(bookings.size(), (service_booking_page+1)*PAGE_SIZE)):
		var id := int(booking.get("id", -1))
		var service := str(booking.get("service_type", booking.get("service_id", "parcel_logistics")))
		var status := str(booking.get("status", "Waiting"))
		var card := _management_card("#%05d · %s" % [id, IDMServicePricing.short_label(service)], "%s · %s" % [status, _format_rm(float(booking.get("payout", 0.0)))])
		var detail_button := _button("Booking details", func(): selected_booking_detail_id = id; _refresh())
		_card_add(card, detail_button)
		if by_id.has(id) and _find_order(id).size() > 0: _add_service_booking_details(booking, card.get_child(0) as VBoxContainer)
		if by_id.has(id) and (status == "Waiting" or status == "Ready for pickup"):
			var candidates := _eligible_partner_candidates(booking)
			var recommended := "No eligible worker" if candidates.is_empty() else "Nearest eligible: partner %02d" % int(candidates[0].get("rider_id", -1))
			_card_add(card, _label(recommended, 10, "#45d9ec" if not candidates.is_empty() else "#f0ad68"))
			var dispatch := _button("Review and dispatch", func(): selected_order = id; selected_tab = "Map"; sheet_expanded = true; _refresh())
			dispatch.custom_minimum_size.y = _ui_size(44); _set_button_variant(dispatch, "action"); _card_add(card, dispatch)
			if status == "Waiting":
				var cancel := _button("Cancel booking", func(): _confirm_fleet_action("Cancel booking", "Remove this unassigned booking from the queue?", func(): _cancel_phase3_booking(id)))
				cancel.custom_minimum_size.y = _ui_size(44); _card_add(card, cancel)
			if float(booking.get("scheduled_window_start",0.0)) > elapsed: _card_add(card, _label("Scheduled · opens in %.1f game hours" % ((float(booking.scheduled_window_start)-elapsed)/3600.0), 10, "#91a8ba"))
		elif by_id.has(id) and status.begins_with("On route"):
			_card_add(card, _management_line("Partner", "%02d" % int(booking.get("rider", -1))))
		elif by_id.has(id) and status == "Interrupted" and bool(booking.get("cargo_on_board", false)):
			_card_add(card, _label("%s · cargo preserved at its actual road location." % str(booking.get("delivery_issue_reason", "Vehicle breakdown")), 10, "#f0ad68"))
			if booking.has("delivery_issue_reason"):
				_card_add(card, _button("Retry delivery", func(): _continue_delivery_after_issue(id, false)))
				_card_add(card, _button("Return to sender", func(): _continue_delivery_after_issue(id, true)))
			else:
				_card_add(card, _button("Assign eligible replacement", func(): _dispatch(id)))
		target.add_child(card)
	var pagination := HBoxContainer.new(); pagination.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	var previous := _button("Previous", func(): service_booking_page = maxi(0, service_booking_page-1); _refresh()); previous.disabled = service_booking_page <= 0; previous.custom_minimum_size.y = _ui_size(44)
	var page_label := _label("Page %d / %d · %d booking(s)" % [service_booking_page+1,page_count,bookings.size()], 11, "#a8bac8"); page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var next := _button("Next", func(): service_booking_page = mini(page_count-1,service_booking_page+1); _refresh()); next.disabled = service_booking_page >= page_count-1; next.custom_minimum_size.y = _ui_size(44)
	pagination.add_child(previous); pagination.add_child(page_label); pagination.add_child(next); target.add_child(pagination)

func _phase3_booking_record(booking_id: int) -> Dictionary:
	for booking in orders:
		if int(booking.get("id", -1)) == booking_id: return booking
	for record in service_management.completed_history:
		if int(record.get("booking_id", -1)) == booking_id:
			var archived := record.duplicate(true); archived["id"] = booking_id; archived["status"] = "Delivered"; archived["payout"] = float(record.get("gross_booking_sen",0))/100.0
			return archived
	return {}

func _render_service_booking_detail(target: VBoxContainer, booking: Dictionary) -> void:
	var service_id := str(booking.get("service_type",booking.get("service_id","parcel_logistics")))
	var card := _management_card("Booking #%05d · %s" % [int(booking.get("id",-1)),IDMServicePricing.label(service_id)], str(booking.get("status","Unknown")))
	_card_add(card, _button("Back to bookings", func(): selected_booking_detail_id = -1; _refresh()))
	_card_add(card, _management_line("Fare / gross booking value", _format_rm(float(booking.get("payout",float(booking.get("gross_booking_sen",0))/100.0)))))
	_card_add(card, _management_line("Distance / ETA", "%.1f km · %s" % [float(booking.get("route_distance_km",booking.get("distance_km",0.0))), "N/A" if not booking.has("route_eta_seconds") else "%.0f min" % (float(booking.get("route_eta_seconds",0.0))/60.0)]))
	_card_add(card, _management_line("Created / completed", "%.2f / %.2f game days" % [float(booking.get("created_seconds",0.0))/86400.0,float(booking.get("completed_seconds",0.0))/86400.0]))
	_card_add(card, _management_line("Partner / vehicle", "%s · %s" % [str(booking.get("partner_id",booking.get("rider","N/A"))),str(booking.get("vehicle_category","N/A"))]))
	_add_service_booking_details(booking, card.get_child(0) as VBoxContainer)
	var quote: Dictionary = booking.get("price_quote",booking.get("pricing_snapshot",{}))
	if not quote.is_empty(): _card_add(card, _management_line("Historical fare snapshot", _format_rm(float(quote.get("final_fare_sen",quote.get("fare_sen",0)))/100.0)))
	if str(booking.get("status","")) == "Waiting":
		var dispatch := _button("Review and dispatch", func(): selected_booking_detail_id = -1; selected_order = int(booking.get("id",-1)); selected_tab = "Map"; sheet_expanded = true; _refresh())
		dispatch.custom_minimum_size.y = _ui_size(44); _set_button_variant(dispatch,"action"); _card_add(card,dispatch)
	target.add_child(card)

func _add_service_booking_details(booking: Dictionary, target: VBoxContainer) -> void:
	var service := str(booking.get("service_type", "parcel_logistics"))
	match service:
		"parcel_logistics":
			var schedule := " · scheduled" if float(booking.get("scheduled_window_start",0.0)) > elapsed else ""
			target.add_child(_label("%s · %.1f kg · %.1f L%s" % [str(booking.get("parcel_category", "Parcel")).replace("_", " ").capitalize(), float(booking.get("parcel_weight_kg",0.0)), float(booking.get("parcel_volume_l",0.0)), schedule], 10, "#91a8ba"))
		"food_delivery": target.add_child(_label("%s · %s · %s" % [str(booking.get("restaurant_name", "Restaurant")), str(booking.get("food_reference", "Food order")), "preparing" if elapsed < float(booking.get("restaurant_ready_seconds",0.0)) else "ready"], 10, "#91a8ba"))
		"e_hailing": target.add_child(_label("%d passenger(s) · %s ride · pickup confirmation" % [int(booking.get("passenger_count",1)), str(booking.get("ride_class", "economy")).replace("_", " ").capitalize()], 10, "#91a8ba"))
		"merchant_delivery": target.add_child(_label("Merchant contract · %s · %d day settlement" % [str(booking.get("contract_id", "account booking")), int(booking.get("contract_settlement_days",0))], 10, "#91a8ba"))
		"express_logistics": target.add_child(_label("Express priority · standard delivery lifecycle", 10, "#91a8ba"))

func _render_service_pricing(target: VBoxContainer) -> void:
	target.add_child(_label("Simulated market rate assumptions · amounts in RM", 11, "#91a8ba"))
	for service_id in IDMServiceExpansionConfig.SERVICE_IDS:
		var values: Dictionary = service_management.pricing_policy.get(service_id, {}).duplicate(true)
		var card := _management_card(IDMServicePricing.label(str(service_id)), "Pricing applies to new bookings; accepted fares stay fixed")
		for spec in [["Base fare", "base_fare_sen"], ["Per km", "per_km_sen"], ["Minimum", "minimum_fare_sen"]]:
			var row := HBoxContainer.new()
			var label := _label(str(spec[0]), 11, "#c4d3dd"); label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(label)
			# Inputs display RM; a 25 sen adjustment is RM 0.25. Setting a 25 RM
			# step here snapped small base fares down to the RM 1 minimum.
			var input := SpinBox.new(); input.name = "ServicePrice_%s_%s" % [service_id, str(spec[1])]; input.min_value = 1; input.max_value = 100000; input.step = 0.25; input.custom_minimum_size.x = _ui_size(120); input.prefix = "RM "; input.value = float(values.get(str(spec[1]), 0)) / 100.0
			input.value_changed.connect(_on_service_price_value_changed.bind(service_id, str(spec[1]), values))
			row.add_child(input); _card_add(card, row)
		var adjustment_row := HBoxContainer.new()
		var adjustment_label := _label("Price adjustment", 11, "#c4d3dd"); adjustment_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; adjustment_row.add_child(adjustment_label)
		var adjustment := SpinBox.new(); adjustment.name = "ServicePrice_%s_manual_adjustment_bps" % service_id; adjustment.min_value = 50; adjustment.max_value = 200; adjustment.step = 5; adjustment.suffix = "%"; adjustment.custom_minimum_size.x = _ui_size(120); adjustment.value = float(values.get("manual_adjustment_bps", 10000)) / 100.0
		adjustment.value_changed.connect(_on_service_price_value_changed.bind(service_id, "manual_adjustment_bps", values))
		adjustment_row.add_child(adjustment); _card_add(card, adjustment_row)
		_card_add(card, _label("6 km example · %s" % _format_rm(float(service_management.quote(str(service_id), 6.0, 20.0).get("total_rm", 0.0))), 10, "#91a8ba"))
		target.add_child(card)
	var save := _button("Save pricing changes", _save_service_pricing); save.disabled = not service_price_dirty; _set_button_variant(save, "action"); target.add_child(save); service_price_save_button = save
	if not service_management.is_active("parcel_logistics") and service_management.services.is_empty(): return

func _save_service_pricing() -> void:
	for service_id in service_price_draft:
		var result := service_management.update_pricing(str(service_id), service_price_draft[service_id])
		if not result.get("ok", false): status_label.text = "Pricing validation failed"; return
	service_price_draft.clear(); service_price_dirty = false; service_price_save_button = null; status_label.text = "Service pricing saved"; _save_game(); _refresh()

func _on_service_price_value_changed(value: float, service_id: String, field: String, defaults: Dictionary) -> void:
	if not service_price_draft.has(service_id): service_price_draft[service_id] = defaults.duplicate(true)
	service_price_draft[service_id][field] = int(round(value * 100.0))
	service_price_dirty = true
	if is_instance_valid(service_price_save_button): service_price_save_button.disabled = false

func _render_service_analytics(target: VBoxContainer) -> void:
	var period_names := ["Daily", "Weekly", "Monthly", "Quarterly", "Yearly"]
	var periods := [86400.0, 604800.0, 2592000.0, 7776000.0, 31536000.0]
	var selected_index := int(performance_period_index % period_names.size())
	var period_button := _button("Reporting period · %s · tap to change" % period_names[selected_index], func(): performance_period_index = (performance_period_index + 1) % period_names.size(); _refresh())
	target.add_child(period_button)
	for service_id in IDMServiceExpansionConfig.SERVICE_IDS:
		var report := service_management.service_analytics(str(service_id), periods[selected_index])
		var prior := service_management.service_analytics(str(service_id), periods[selected_index], maxf(0.0, service_management.simulation_seconds - periods[selected_index]))
		var card := _management_card(IDMServicePricing.label(str(service_id)), "%d completed · actual transaction history" % int(report.get("completed_bookings", 0)))
		var period_records: Array[Dictionary] = []
		var history_cutoff := maxf(0.0, service_management.simulation_seconds - periods[selected_index])
		for record in service_management.completed_history:
			if str(record.get("service_id", "")) == str(service_id) and float(record.get("completed_seconds", 0.0)) >= history_cutoff: period_records.append(record)
		var trend := IDMServiceTrendChart.new(); trend.set_records(period_records); _card_add(card, trend)
		_card_add(card, _management_line("Gross booking value", _format_rm(float(report.get("gross_booking_sen",0))/100.0)))
		_card_add(card, _management_line("Recognized revenue", _format_rm(float(report.get("recognized_revenue_sen",0))/100.0)))
		_card_add(card, _management_line("Partner payouts", _format_rm(float(report.get("partner_payout_sen",0))/100.0)))
		_card_add(card, _management_line("Operating contribution", _format_rm(float(report.get("operating_contribution_sen",0))/100.0)))
		_card_add(card, _management_line("Contribution margin", "N/A" if report.get("contribution_margin", null) == null else "%.1f%%" % (float(report.contribution_margin)*100.0)))
		_card_add(card, _management_line("On-time / rating", "N/A" if report.get("on_time_rate", null) == null else "%.0f%% · %.1f★" % [float(report.on_time_rate)*100.0, float(report.average_rating)]))
		_card_add(card, _management_line("Acceptance / completion", "N/A" if report.get("acceptance_rate", null) == null else "%.0f%% / %.0f%%" % [float(report.acceptance_rate)*100.0, float(report.completion_rate)*100.0]))
		_card_add(card, _management_line("Pickup time / cancellations", "N/A · %d" % int(report.get("cancellations",0)) if report.get("average_pickup_duration_seconds",null) == null else "%.1f min · %d" % [float(report.average_pickup_duration_seconds)/60.0,int(report.get("cancellations",0))]))
		_card_add(card, _management_line("Previous period revenue", _format_rm(float(prior.get("recognized_revenue_sen",0))/100.0) if bool(prior.get("metric_available",false)) else "N/A"))
		target.add_child(card)

func _cancel_phase3_booking(order_id: int) -> void:
	var order := _find_order(order_id)
	if order.is_empty() or str(order.get("status", "")) != "Waiting":
		status_label.text = "Only unassigned bookings can be cancelled from the queue"; _refresh(); return
	order["status"] = "Cancelled"
	order["cancelled_seconds"] = elapsed
	service_management.record_cancellation(str(order.get("service_type", "parcel_logistics")), order_id)
	status_label.text = "Booking cancelled before dispatch; no delivery settlement was posted"
	_save_game(); _refresh()

func _render_merchants(target: VBoxContainer) -> void:
	target.add_child(_label("Merchant accounts and recurring commercial contracts", 11, "#91a8ba"))
	var restaurant_card := _management_card("Restaurant partners", "Basic onboarding · restaurants prepare and hand off food bookings")
	restaurant_name_input = LineEdit.new(); restaurant_name_input.placeholder_text = "Restaurant name"; _card_add(restaurant_card, restaurant_name_input)
	var restaurant_add := _button("Onboard restaurant", _create_phase3_restaurant); _set_button_variant(restaurant_add, "action"); _card_add(restaurant_card, restaurant_add)
	for restaurant in service_management.restaurants:
		_card_add(restaurant_card, _management_line(str(restaurant.get("name", "Restaurant")), "%d bookings · %d delivered" % [int(restaurant.get("bookings", 0)), int(restaurant.get("completed", 0))]))
	target.add_child(restaurant_card)
	var reports := service_management.merchant_reports()
	var summary := _management_card("Receivables", "Revenue is recognized once; settlement posts cash separately")
	_card_add(summary, _management_line("Outstanding", _format_rm(float(reports.outstanding_receivables_sen)/100.0)))
	_card_add(summary, _management_line("Overdue", _format_rm(float(reports.overdue_receivables_sen)/100.0)))
	for invoice in service_management.receivables:
		var merchant := service_management.merchant_by_id(str(invoice.get("merchant_id", "")))
		var days_due := maxf(0.0, float(invoice.get("due_seconds", elapsed)) - elapsed) / 86400.0
		_card_add(summary, _management_line("Booking #%05d · %s" % [int(invoice.get("booking_id",0)), str(merchant.get("name", "Merchant"))], "%s · %s" % [_format_rm(float(invoice.get("amount_sen",0))/100.0), str(invoice.get("status", "outstanding")).capitalize()]))
		if str(invoice.get("status", "")) == "outstanding": _card_add(summary, _management_line("Payment due", "%.0f game days" % days_due))
	target.add_child(summary)
	var create_card := _management_card("Onboard merchant", "Create an account before arranging a contract")
	merchant_name_input = LineEdit.new(); merchant_name_input.placeholder_text = "Merchant business name"; _card_add(create_card, merchant_name_input)
	var add_button := _button("Add merchant account", _create_phase3_merchant); _set_button_variant(add_button, "action"); _card_add(create_card, add_button); target.add_child(create_card)
	var terms_card := _management_card("Commercial contract terms", "Flat agreed rate per booking · volume discount grows after each 20 shipments")
	merchant_contract_price_input = SpinBox.new(); merchant_contract_price_input.min_value = 1; merchant_contract_price_input.max_value = 1000; merchant_contract_price_input.step = 1; merchant_contract_price_input.value = 8; merchant_contract_price_input.prefix = "RM "; _card_add(terms_card, _management_line("Agreed booking rate", "Edit below")); _card_add(terms_card, merchant_contract_price_input)
	merchant_contract_discount_input = SpinBox.new(); merchant_contract_discount_input.min_value = 0; merchant_contract_discount_input.max_value = 50; merchant_contract_discount_input.step = 1; merchant_contract_discount_input.value = 5; merchant_contract_discount_input.suffix = "%"; _card_add(terms_card, _management_line("Starting contract discount", "Edit below")); _card_add(terms_card, merchant_contract_discount_input)
	merchant_contract_days_input = SpinBox.new(); merchant_contract_days_input.min_value = 0; merchant_contract_days_input.max_value = 365; merchant_contract_days_input.step = 1; merchant_contract_days_input.value = 7; merchant_contract_days_input.suffix = " days"; _card_add(terms_card, _management_line("Payment due after", "Edit below")); _card_add(terms_card, merchant_contract_days_input)
	target.add_child(terms_card)
	for merchant in service_management.merchants:
		var card := _management_card(str(merchant.get("name", "Merchant")), "%s · %s" % [str(merchant.get("segment", "SME")), str(merchant.get("status", "active")).capitalize()])
		for contract_id in merchant.get("contract_ids", []):
			var contract := service_management.contract_by_id(str(contract_id))
			if contract.is_empty(): continue
			_card_add(card, _management_line("%s · agreed booking rate" % IDMServicePricing.short_label(str(contract.service_id)), _format_rm(float(contract.agreed_price_sen)/100.0)))
			_card_add(card, _management_line("Starting / volume discount", "%.1f%% / %.1f%%" % [float(contract.get("discount_bps",0))/100.0, float(service_management.effective_contract_discount_bps(contract))/100.0]))
			_card_add(card, _management_line("Contract status / expiry", "%s · %.0f days" % [str(contract.get("status", "inactive")).capitalize(), maxf(0.0,float(contract.get("end_seconds",elapsed))-elapsed)/86400.0]))
		_card_add(card, _button("Add Merchant Delivery contract", func(): _create_phase3_contract(str(merchant.id), int(round(merchant_contract_price_input.value * 100.0)), int(round(merchant_contract_discount_input.value * 100.0)), int(merchant_contract_days_input.value))))
		target.add_child(card)
	if service_management.merchants.is_empty(): target.add_child(_management_card("No merchant accounts", "Create an account to configure recurring contract shipments."))

func _create_phase3_merchant() -> void:
	if not is_instance_valid(merchant_name_input): return
	var result := service_management.add_merchant(merchant_name_input.text, "SME", player_starting_location)
	if not result.get("ok", false): status_label.text = "Merchant setup failed: %s" % str(result.get("error", "invalid details")); _refresh(); return
	status_label.text = "Merchant account created"; _save_game(); _refresh()

func _create_phase3_restaurant() -> void:
	if not is_instance_valid(restaurant_name_input): return
	var result := service_management.add_restaurant(restaurant_name_input.text, player_starting_location)
	if not result.get("ok", false): status_label.text = "Restaurant setup failed: %s" % str(result.get("error", "invalid details")); _refresh(); return
	status_label.text = "Restaurant partner onboarded"; _save_game(); _refresh()

func _create_phase3_contract(merchant_id: String, agreed_price_sen: int = 800, discount_bps: int = 500, settlement_days: int = 7) -> void:
	var result := service_management.create_contract(merchant_id, "merchant_delivery", agreed_price_sen, discount_bps, settlement_days, elapsed, elapsed + 2592000.0, 86400.0)
	if not result.get("ok", false): status_label.text = "Contract setup failed: %s" % str(result.get("error", "invalid terms"))
	else: status_label.text = "30-day parcel shipment contract created"
	_save_game(); _refresh()

func _management_card(title: String, subtitle: String = "") -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := _panel_style("#112535", 12)
	style.content_margin_left = ThemeService.dense_space("sm")
	style.content_margin_right = ThemeService.dense_space("sm")
	style.content_margin_top = ThemeService.dense_space("xs")
	style.content_margin_bottom = ThemeService.dense_space("xs")
	panel.add_theme_stylebox_override("panel", style)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", ThemeService.dense_space("xs"))
	panel.add_child(content)
	var heading := _label(title, 13, "#f1f6fa")
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Godot's smart-wrapped Label reports a one-pixel minimum height before
	# layout in nested PanelContainer/VBoxContainer trees. Reserve its rendered
	# line height explicitly so card headings remain visible in Web exports.
	heading.custom_minimum_size.y = _ui_size(18)
	content.add_child(heading)
	if not subtitle.is_empty():
		var supporting := _label(subtitle, 10, "#91a8ba")
		supporting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		supporting.custom_minimum_size.y = _ui_size(16)
		content.add_child(supporting)
	return panel

func _card_add(card: Control, child: Control) -> void:
	if card is PanelContainer and card.get_child_count() > 0:
		(card.get_child(0) as Control).add_child(child)
	else:
		card.add_child(child)

func _management_line(label_text: String, value_text: String, value_color: String = "#c4d3dd") -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := _label(label_text, 11, "#91a8ba")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.y = _ui_size(16)
	row.add_child(label)
	var value := _label(value_text, 11, value_color)
	value.size_flags_horizontal = Control.SIZE_SHRINK_END
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.custom_minimum_size = Vector2(_ui_size(clampi(value_text.length() * 7, 44, 128)), _ui_size(18))
	row.add_child(value)
	return row

func _empty_state(title: String, message: String) -> VBoxContainer:
	var empty := VBoxContainer.new()
	var title_label := _label(title, 13, "#f1f6fa")
	var message_label := _label(message, 11, "#91a8ba")
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.custom_minimum_size.y = _ui_size(18)
	message_label.custom_minimum_size.y = _ui_size(32)
	empty.add_child(title_label)
	empty.add_child(message_label)
	return empty

func _pager(first: int, last: int, total: int, page: int, page_count: int, callback_name: String) -> HBoxContainer:
	var pager := HBoxContainer.new()
	var previous := _button("‹", func(): call(callback_name, -1))
	previous.accessibility_name = "Previous page"
	previous.custom_minimum_size = Vector2(_ui_size(44), _ui_size(44))
	pager.add_child(previous)
	var summary := _label("%d–%d of %d  ·  %d/%d" % [mini(first + 1, total), last, total, page + 1, page_count], 10, "#a8bac8")
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pager.add_child(summary)
	var next := _button("›", func(): call(callback_name, 1))
	next.accessibility_name = "Next page"
	next.custom_minimum_size = Vector2(_ui_size(44), _ui_size(44))
	pager.add_child(next)
	return pager

func _open_worker_profile(worker_id: String) -> void:
	worker_profile_id = worker_id
	workforce_view = "profile"
	operations_section = "Workforce"
	_refresh()

func _set_workforce_sort(index: int) -> void:
	workforce_sort = "level" if index == 1 else "status" if index == 2 else "name"
	workforce_page = 0
	_refresh()

func _apply_vehicle_search(query: String) -> void:
	vehicle_search_text = query.strip_edges()
	vehicle_page = 0
	_refresh()

func _render_workforce_finance(target: VBoxContainer) -> void:
	var income := fleet_workforce.income_statement()
	var balance := fleet_workforce.balance_sheet()
	var flow := fleet_workforce.cash_flow_statement()
	var payouts := int(fleet_workforce._account_credit_balance("partner_payable"))
	var intro := _label("PHASE 2 FINANCIAL RECORDS  ·  SEN-BASED DOUBLE-ENTRY", 10, "#91a8ba")
	target.add_child(intro)
	if selected_subtab == "Statements":
		var period_card := _management_card("Reporting period", "All values use the same transaction ledger")
		var period_select := OptionButton.new()
		period_select.add_item("All history", 0)
		period_select.add_item("Last 24 hours", 1)
		period_select.add_item("Last 7 days", 2)
		period_select.add_item("Last 30 days", 3)
		period_select.add_item("Last 365 days", 4)
		period_select.select(0 if finance_period_seconds <= 0.0 else 1 if finance_period_seconds == 86400.0 else 2 if finance_period_seconds == 604800.0 else 3 if finance_period_seconds == 2592000.0 else 4)
		period_select.item_selected.connect(_select_finance_period)
		_card_add(period_card, period_select)
		target.add_child(period_card)
		var selected_period := fleet_workforce.income_statement_for_period(finance_period_seconds)
		flow = fleet_workforce.cash_flow_for_period(finance_period_seconds)
		var income_card := _management_card("Income Statement", "Recognized platform results for the selected period")
		_card_add(income_card, _management_line("Gross booking value", _format_rm(float(selected_period.get("gross_booking_value_sen", 0)) / 100.0)))
		_card_add(income_card, _management_line("Platform revenue", _format_rm(float(selected_period.get("revenue_sen", 0)) / 100.0)))
		_card_add(income_card, _management_line("Direct and operating expenses", _format_rm(float(selected_period.get("expense_sen", 0)) / 100.0)))
		_card_add(income_card, _management_line("Net profit", _format_rm(float(selected_period.get("net_profit_sen", 0)) / 100.0), "#40D4E5"))
		target.add_child(income_card)
		var balance_card := _management_card("Balance Sheet", "Assets = liabilities + equity")
		_card_add(balance_card, _management_line("Assets", _format_rm(float(balance.get("assets_sen", 0)) / 100.0)))
		_card_add(balance_card, _management_line("Liabilities", _format_rm(float(balance.get("liabilities_sen", 0)) / 100.0)))
		_card_add(balance_card, _management_line("Equity", _format_rm(float(balance.get("equity_sen", 0)) / 100.0)))
		_card_add(balance_card, _management_line("Partner payable", _format_rm(float(payouts) / 100.0)))
		_card_add(balance_card, _management_line("Payroll and bills due", _format_rm(float(balance.get("liabilities_due_sen", 0)) / 100.0)))
		_card_add(balance_card, _label("Reconciled" if bool(balance.get("balanced", false)) else "Reconciliation needs review", 11, "#40D4E5" if bool(balance.get("balanced", false)) else "#ef4444"))
		target.add_child(balance_card)
		var flow_card := _management_card("Cash Flow Statement", "Cash movement for the selected period")
		_card_add(flow_card, _management_line("Opening cash", _format_rm(float(flow.get("opening_cash_sen", 0)) / 100.0)))
		_card_add(flow_card, _management_line("Operating activities", _format_rm(float(flow.get("operating_sen", 0)) / 100.0)))
		_card_add(flow_card, _management_line("Investing activities", _format_rm(float(flow.get("investing_sen", 0)) / 100.0)))
		_card_add(flow_card, _management_line("Financing activities", _format_rm(float(flow.get("financing_sen", 0)) / 100.0)))
		_card_add(flow_card, _management_line("Net cash movement", _format_rm(float(flow.get("net_change_sen", 0)) / 100.0)))
		_card_add(flow_card, _management_line("Closing cash", _format_rm(float(flow.get("closing_cash_sen", 0)) / 100.0)))
		_card_add(flow_card, _label("Reconciled" if bool(flow.get("reconciled", false)) else "Cash movement needs review", 11, "#40D4E5" if bool(flow.get("reconciled", false)) else "#ef4444"))
		target.add_child(flow_card)
		var journal := _management_card("Recent transactions", "Posted entries · amounts shown in RM")
		var history_page := fleet_workforce.transaction_history_page(8, finance_history_page)
		var recent: Array[Dictionary] = history_page.get("items", [])
		if recent.is_empty(): _card_add(journal, _empty_state("No posted transactions yet", "Transactions appear when the company earns or pays money."))
		for transaction in recent:
			var signed_amount := int(transaction.get("debits_sen", 0))
			var source_label := str(transaction.get("source_id", "Transaction")).replace("_", " ").capitalize()
			_card_add(journal, _management_line(source_label, "%s  ·  %s" % [_format_rm(float(signed_amount) / 100.0), _simulation_time_label(float(transaction.get("simulation_seconds", 0.0)))]))
		if int(history_page.get("page_count", 1)) > 1:
			var pager := HBoxContainer.new()
			pager.add_child(_button("‹ Older", func(): _change_finance_history_page(1)))
			pager.add_child(_label("Page %d/%d  ·  %d entries" % [finance_history_page + 1, int(history_page.page_count), int(history_page.transaction_count)], 10, "#91a8ba"))
			pager.add_child(_button("Newer ›", func(): _change_finance_history_page(-1)))
			_card_add(journal, pager)
		target.add_child(journal)
	else:
		var summary_card := _management_card("Financial position", "Available cash and workforce-related balances")
		_card_add(summary_card, _management_line("Cash", _format_rm(cash)))
		_card_add(summary_card, _management_line("Platform revenue", _format_rm(float(income.get("revenue_sen", 0)) / 100.0)))
		_card_add(summary_card, _management_line("Partner payouts outstanding", _format_rm(float(payouts) / 100.0)))
		_card_add(summary_card, _management_line("Company vehicles", _format_rm(float(balance.get("vehicles_sen", 0)) / 100.0)))
		_card_add(summary_card, _management_line("Upcoming bills", _format_rm(float(balance.get("liabilities_due_sen", 0)) / 100.0)))
		target.add_child(summary_card)
		_card_add(summary_card, _label("Amounts are based on transactions posted to this save.", 10, "#91a8ba"))

func _select_finance_period(index: int) -> void:
	finance_period_seconds = [0.0, 86400.0, 604800.0, 2592000.0, 31536000.0][clampi(index, 0, 4)]
	finance_history_page = 0
	_refresh()

func _change_finance_history_page(direction: int) -> void:
	var pages := int(fleet_workforce.transaction_history_page(8,finance_history_page).get("page_count",1))
	finance_history_page = clampi(finance_history_page+direction,0,pages-1)
	_refresh()

func _simulation_time_label(seconds: float) -> String:
	var total_minutes := int(floor(maxf(0.0, seconds) / 60.0))
	var day := int(floor(float(total_minutes) / 1440.0)) + 1
	var hour := int(floor(float(total_minutes % 1440) / 60.0))
	var minute := total_minutes % 60
	return "Day %d · %02d:%02d" % [day, hour, minute]

func _set_operations_section(section: String) -> void:
	operations_section = section
	_refresh()

func _open_order_on_map(order_id: int) -> void:
	selected_order = order_id
	selected_tab = "Map"
	selected_subtab = "City"
	sheet_expanded = true
	waiting_bookings_page_open = false
	_refresh()

func _apply_workforce_search(query: String) -> void:
	workforce_search_text = query.strip_edges()
	workforce_page = 0
	_refresh()

func _apply_workforce_filter(index: int) -> void:
	workforce_filter = "independent_partner" if index == 1 else "employee" if index == 2 else "all"
	workforce_page = 0
	_refresh()

func _change_workforce_page(direction: int) -> void:
	workforce_page = maxi(0, workforce_page + direction)
	_refresh()

func _change_candidate_page(direction: int) -> void:
	candidate_page = maxi(0,candidate_page+direction)
	_refresh()

func _change_vehicle_page(direction: int) -> void:
	vehicle_page = maxi(0, vehicle_page + direction)
	_refresh()

func _change_performance_page(direction: int) -> void:
	performance_page = maxi(0, performance_page + direction)
	_refresh()

func _add_section_jump(target: VBoxContainer, label: String, section: String) -> void:
	var button := _button(label, func(): _set_operations_section(section))
	button.custom_minimum_size.y = _ui_size(44)
	target.add_child(button)

func _create_recruitment_candidate(workforce_type: String) -> void:
	var service := player_company_service if player_company_service in IDMServicePricing.service_ids() else "parcel_logistics"
	var vehicle_type := _partner_vehicle_for_service(service)
	var result := fleet_workforce.generate_candidate(workforce_type, _partner_service_capabilities(vehicle_type,service), vehicle_type)
	if result.get("ok",false): status_label.text = "Candidate profile ready for review"
	_refresh()

func _launch_recruitment(workforce_type: String) -> void:
	var service := player_company_service if player_company_service in IDMServicePricing.service_ids() else "parcel_logistics"
	var vehicle_type := _partner_vehicle_for_service(service)
	var result := fleet_workforce.launch_recruitment_campaign(workforce_type,_partner_service_capabilities(vehicle_type,service),25000,vehicle_type)
	if result.get("ok",false): cash += float(result.get("cash_delta_sen",0))/100.0
	else: status_label.text = "Recruitment campaign failed: %s" % str(result.get("error","unknown"))
	_refresh()

func _cancel_recruitment_campaign(campaign_id: String) -> void:
	var result := fleet_workforce.cancel_recruitment_campaign(campaign_id)
	if result:
		cash = float(fleet_workforce.cash_sen) / 100.0
		status_label.text = "Recruitment campaign cancelled · unused advertising budget refunded"
	else:
		status_label.text = "Campaign could not be cancelled"
	_refresh()

func _accept_recruitment_candidate(candidate_id: String) -> void:
	var pos := road_router.random_location_for_view(get_viewport_rect().size) if road_network_available else Vector2(0.5,0.5)
	if geographic_map_available and not legacy_map_mode and pos.x < 0.0:
		status_label.text = "No connected road recruitment location is available"
		return
	var result := fleet_workforce.accept_candidate(candidate_id,int(round(cash*100.0)))
	if not result.get("ok",false):
		status_label.text = "Recruitment failed: %s" % str(result.get("error","unknown"))
		_refresh()
		return
	cash += float(result.get("cash_delta_sen",0))/100.0
	var worker: Dictionary = result.worker
	var rider_id := next_rider_id
	fleet_workforce.link_worker_to_rider(str(worker.get("id","")),rider_id)
	riders.append({"id":rider_id,"status":"ready" if worker.get("workforce_type","") == "independent_partner" else "offline","order_id":-1,"remaining":0.0,"position":pos,"vehicle_type":worker.get("vehicle_type","motorcycle"),"capacity":float(worker.get("vehicle_capacity",_partner_capacity_for_vehicle(str(worker.get("vehicle_type","motorcycle"))))),"service_eligibility":worker.get("service_eligibility",[]),"workforce_type":worker.get("workforce_type","")})
	next_rider_id += 1
	if worker.get("workforce_type","") == "employee": worker["status"] = "offline"
	status_label.text = "%s hired. Assign a company vehicle to activate employees." % str(worker.get("name","Worker"))
	_save_game()
	_refresh()

func _reject_recruitment_candidate(candidate_id: String) -> void:
	fleet_workforce.reject_candidate(candidate_id)
	_refresh()

func _assign_vehicle(worker_id: String, vehicle_id: String, rider_id: int) -> void:
	var result := fleet_workforce.assign_company_vehicle(worker_id,vehicle_id,rider_id)
	if result.get("ok",false):
		for rider in riders:
			if int(rider.get("id",-1)) == rider_id: rider["status"] = "ready" if result.worker.get("status","") == "available" else "offline"
	else: status_label.text = "Vehicle assignment failed: %s" % str(result.get("error","unknown"))
	_save_game()
	_refresh()

func _purchase_vehicle(vehicle_type: String, method: String) -> void:
	_purchase_vehicle_with_used(vehicle_type,method,false)

func _purchase_vehicle_with_used(vehicle_type: String, method: String, is_used: bool) -> void:
	var result := fleet_workforce.purchase_company_vehicle(vehicle_type,method,is_used,int(round(cash*100.0)))
	if result.get("ok",false):
		cash += float(result.get("cash_delta_sen",0))/100.0
		status_label.text = "%s added to company fleet" % str(result.vehicle.model)
	else: status_label.text = "Vehicle purchase failed: %s" % str(result.get("error","unknown"))
	_save_game()
	_refresh()

func _sell_vehicle(vehicle_id: String) -> void:
	var result := fleet_workforce.resell_company_vehicle(vehicle_id,int(round(cash*100.0)))
	if result.get("ok",false): cash += float(result.get("cash_delta_sen",0))/100.0
	else: status_label.text = "Vehicle sale failed: %s" % str(result.get("error","unknown"))
	_save_game()
	_refresh()

func _confirm_fleet_action(title_text: String, message: String, action: Callable) -> void:
	if is_instance_valid(fleet_confirmation_dialog): fleet_confirmation_dialog.queue_free()
	fleet_confirmation_dialog = ConfirmationDialog.new()
	fleet_confirmation_dialog.title = title_text
	fleet_confirmation_dialog.dialog_text = message
	fleet_confirmation_dialog.ok_button_text = "Confirm"
	fleet_confirmation_dialog.cancel_button_text = "Cancel"
	add_child(fleet_confirmation_dialog)
	var dialog := fleet_confirmation_dialog
	dialog.confirmed.connect(func():
		action.call()
		if is_instance_valid(dialog): dialog.queue_free()
		fleet_confirmation_dialog = null
	)
	dialog.canceled.connect(func():
		if is_instance_valid(dialog): dialog.queue_free()
		fleet_confirmation_dialog = null
	)
	dialog.popup_centered(Vector2i(mini(420,int(viewport_size.x-24)),220))

func _confirm_fleet_purchase(vehicle_type: String, method: String, is_used: bool) -> void:
	var config: Dictionary = IDMFleetEconomyConfig.VEHICLES.get(vehicle_type,{})
	var purchase := int(round(float(config.get("purchase_sen",0))*(0.72 if is_used else 1.0)))
	var due := purchase if method == "cash" else int(round(float(purchase)*(0.25 if method == "finance" else 0.1)))
	var monthly_payment := int(round(float(purchase - due) * 0.035)) if method == "finance" else int(round(float(purchase) * 0.035)) if method == "lease" else 0
	var payment_text := " · estimated monthly %s" % _format_rm(float(monthly_payment) / 100.0) if monthly_payment > 0 else ""
	var detail := "%s %s via %s. %s due now%s." % ["Used" if is_used else "New",str(config.get("label",vehicle_type)),method,_format_rm(float(due)/100.0),payment_text]
	_confirm_fleet_action("Confirm vehicle acquisition",detail,func(): _purchase_vehicle_with_used(vehicle_type,method,is_used))

func _confirm_vehicle_sale(vehicle_id: String) -> void:
	var vehicle := fleet_workforce.vehicle_by_id(vehicle_id)
	var estimate := int(round(float(vehicle.get("book_value_sen",0))*clampf(float(vehicle.get("condition",100.0))/100.0,0.1,1.0)*0.75))
	_confirm_fleet_action("Confirm vehicle sale","Sell %s for an estimated %s. Any outstanding finance must be cleared from proceeds." % [str(vehicle.get("model","vehicle")),_format_rm(float(estimate)/100.0)],func(): _sell_vehicle(vehicle_id))

func _maintain_vehicle(vehicle_id: String, kind: String) -> void:
	var result := fleet_workforce.start_vehicle_maintenance(vehicle_id,kind,int(round(cash*100.0)))
	if result.get("ok",false):
		cash += float(result.get("cash_delta_sen",0))/100.0
		cost_total += float(result.get("cost_sen",0))/100.0
		var vehicle := fleet_workforce.vehicle_by_id(vehicle_id)
		var assigned_worker := fleet_workforce.worker_by_id(str(vehicle.get("assigned_worker_id","")))
		for rider in riders:
			if not assigned_worker.is_empty() and int(rider.get("id",-1)) == int(assigned_worker.get("rider_id",-2)): rider["status"] = "offline"
	else: status_label.text = "Maintenance failed: %s" % str(result.get("error","unknown"))
	_save_game()
	_refresh()

func _partner_vehicle_maintenance(worker_id: String, kind: String) -> void:
	var result := fleet_workforce.start_partner_vehicle_maintenance(worker_id,kind)
	if result.get("ok",false):
		var worker := fleet_workforce.worker_by_id(worker_id)
		for rider in riders:
			if int(rider.get("id",-1)) == int(worker.get("rider_id",-2)) and str(rider.get("status","")) != "busy":
				rider["status"] = "offline"
		status_label.text = "Partner maintenance started · personal estimated cost %s · no platform expense" % _format_rm(float(result.get("personal_cost_sen",0))/100.0)
	else:
		status_label.text = "Partner maintenance unavailable: %s" % str(result.get("error","unknown"))
	_save_game()
	_refresh()

func _toggle_automatic_maintenance() -> void:
	fleet_workforce.policies["auto_maintenance_enabled"] = not bool(fleet_workforce.policies.get("auto_maintenance_enabled",false))
	_save_game()
	_refresh()

func _toggle_worker_online(worker_id: String) -> void:
	var worker := fleet_workforce.worker_by_id(worker_id)
	var target := "offline" if bool(worker.get("online",false)) else "available"
	_set_worker_availability(worker_id,target)

func _set_worker_availability(worker_id: String, target: String) -> void:
	var result := fleet_workforce.set_availability(worker_id,target,riders)
	if not result.get("ok",false): status_label.text = "Availability update failed: %s" % str(result.get("error","unknown"))
	_save_game()
	_refresh()

func _apply_employee_shift(worker_id: String, start_hour: int, end_hour: int) -> void:
	if not fleet_workforce.set_employee_shift(worker_id,start_hour,end_hour): status_label.text = "Employee shift could not be updated"
	else: status_label.text = "Employee shift updated · %02d:00–%02d:00" % [start_hour,end_hour]
	_save_game()
	_refresh()

func _train_worker(worker_id: String, training_id: String = "safe_driving") -> void:
	var result := fleet_workforce.train_worker(worker_id,training_id,int(round(cash*100.0)))
	if result.get("ok",false): cash += float(result.get("cash_delta_sen",0))/100.0
	else: status_label.text = "Training could not start: %s" % str(result.get("error","unknown"))
	_save_game()
	_refresh()

func _worker_action(worker_id: String, action: String) -> void:
	if action in ["suspend", "terminate"]:
		var action_label := "Terminate worker" if action == "terminate" else "Suspend worker"
		_confirm_fleet_action(action_label, "Confirm %s for this worker?" % action_label.to_lower(), func(): _apply_worker_action(worker_id, action))
		return
	_apply_worker_action(worker_id, action)

func _apply_worker_action(worker_id: String, action: String) -> void:
	var result := fleet_workforce.apply_performance_action(worker_id,action)
	if not result.get("ok",false): status_label.text = "Action unavailable: %s" % str(result.get("error","unknown"))
	if action == "terminate" and result.get("ok", false):
		var terminated: Dictionary = result.get("worker", {})
		for rider in riders:
			if int(rider.get("id", -1)) == int(terminated.get("rider_id", -2)) and str(rider.get("status", "")) != "busy": rider["status"] = "offline"
	_save_game()
	_refresh()

func _change_policy(key: String, value: int) -> void:
	fleet_workforce.update_policy(key,value)
	_save_game()
	_refresh()

func _change_worker_compensation(worker_id: String, share_bps: int) -> void:
	var worker := fleet_workforce.worker_by_id(worker_id)
	var allowance := int(worker.get("partner_allowance_sen",0))
	var result := fleet_workforce.set_worker_compensation(worker_id,share_bps,allowance)
	if not result.get("ok",false): status_label.text = "Compensation change unavailable: %s" % str(result.get("error","unknown"))
	_save_game()
	_refresh()

func _change_worker_allowance(worker_id: String, allowance_sen: int) -> void:
	var worker := fleet_workforce.worker_by_id(worker_id)
	var share := int(worker.get("partner_share_bps_override",fleet_workforce.policies.get("partner_share_bps",8000))) if str(worker.get("workforce_type","")) == "independent_partner" else -1
	var result := fleet_workforce.set_worker_compensation(worker_id,share,allowance_sen)
	if not result.get("ok",false): status_label.text = "Allowance change unavailable: %s" % str(result.get("error","unknown"))
	_save_game()
	_refresh()

func _cycle_maintenance_threshold() -> void:
	var values := [30.0,45.0,60.0,75.0]
	var current := float(fleet_workforce.policies.get("maintenance_threshold",45.0))
	var index := (values.find(current)+1)%values.size()
	fleet_workforce.update_policy("maintenance_threshold",values[index])
	_save_game()
	_refresh()

func _metric_card(title: String, value: String) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 52)
	var card_style := _panel_style("#152e3e", 13)
	card_style.content_margin_left = ThemeService.dense_space("sm")
	card_style.content_margin_right = ThemeService.dense_space("sm")
	card_style.content_margin_top = ThemeService.space("xxs")
	card_style.content_margin_bottom = ThemeService.space("xxs")
	card.add_theme_stylebox_override("panel", card_style)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	card.add_child(stack)
	var heading := _label(title, ThemeService.font_size("caption"), "#9db1c1")
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.custom_minimum_size.y = _ui_size(18)
	stack.add_child(heading)
	var amount := _label(value, ThemeService.font_size("metric"), "#f1f6fa")
	var amount_size := 16 if value.length() <= 10 else 14 if value.length() <= 14 else 13
	amount.add_theme_font_size_override("font_size", int(round(float(amount_size) * ui_scale)))
	stack.add_child(amount)
	return card

func _format_rm(value: float) -> String:
	var fixed := "%.2f" % value
	var parts := fixed.split(".")
	var integer_part := str(parts[0])
	var grouped := ""
	for index in integer_part.length():
		if index > 0 and (integer_part.length() - index) % 3 == 0:
			grouped += ","
		grouped += integer_part.substr(index, 1)
	return "RM%s.%s" % [grouped, str(parts[1])]

func _toggle_theme() -> void:
	ThemeService.toggle()
	_refresh()

func _continue_game() -> void:
	if main_menu_active:
		var latest_path := _latest_valid_save_path()
		if latest_path.is_empty():
			return
		var manual_slot := _manual_slot_id_for_path(latest_path)
		if manual_slot > 0:
			_load_manual_slot(manual_slot)
			return
		if latest_path != save_path:
			_load_save_profile(latest_path)
			return
		main_menu_active = false
	game_session_started = true
	paused = false
	simulation_clock.set_paused(false)
	_set_map_dom_visible(true)
	map_view.visible = true
	hud.visible = true
	sim_controls.visible = true
	map_controls.visible = true
	sheet.visible = true
	bottom_nav.visible = true
	if is_instance_valid(menu_overlay):
		menu_overlay.queue_free()
	menu_overlay = null
	_close_save_overlay()
	selected_tab = "Map"
	selected_subtab = "City" if not world_map else "World"
	sheet_expanded = false
	status_label.text = "Continuing legacy fictional-map save" if legacy_map_mode else "Continuing KL / Selangor geographic game"
	_refresh()

func _confirm_new_game() -> void:
	if not geographic_map_available or not road_network_available:
		status_label.text = "New geographic games are unavailable because KL road data did not load. Your save is unchanged."
		return
	_close_new_game_confirmation()
	company_name_input = null
	company_service_option = null
	company_difficulty_option = null
	company_location_option = null
	company_setup_error = null
	company_setup_center = null
	company_setup_card = null
	new_game_confirmation = ColorRect.new()
	new_game_confirmation.color = Color(0.008, 0.025, 0.04, 0.84)
	new_game_confirmation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	new_game_confirmation.mouse_filter = Control.MOUSE_FILTER_STOP
	new_game_confirmation.name = "NewGameConfirmation"
	add_child(new_game_confirmation)
	company_setup_center = CenterContainer.new()
	company_setup_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	new_game_confirmation.add_child(company_setup_center)
	company_setup_card = PanelContainer.new()
	company_setup_card.custom_minimum_size = Vector2(minf(366.0, viewport_size.x - 24.0), 0)
	company_setup_card.add_theme_stylebox_override("panel", _panel_style("#102433", 20))
	company_setup_center.add_child(company_setup_card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ThemeService.dense_space("card"))
	company_setup_card.add_child(column)
	column.add_child(_label("CREATE YOUR COMPANY", 18, "#f1f6fa"))
	var message := _label("Choose your first service and a supported real KL / Selangor location. Existing saves stay untouched.", 12, "#a8bac8")
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(message)
	column.add_child(_label("COMPANY NAME", 11, "#91a8ba"))
	company_name_input = LineEdit.new()
	company_name_input.text = DEFAULT_COMPANY_NAME
	company_name_input.placeholder_text = DEFAULT_COMPANY_NAME
	company_name_input.max_length = 40
	company_name_input.custom_minimum_size.y = 46
	company_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	company_name_input.add_theme_font_size_override("font_size", 14)
	company_name_input.add_theme_color_override("font_color", Color("#f1f6fa"))
	company_name_input.add_theme_color_override("font_placeholder_color", Color("#91a8ba"))
	var input_style := StyleBoxFlat.new()
	input_style.bg_color = Color("#152f40")
	input_style.border_color = Color("#315263")
	input_style.set_border_width_all(1)
	input_style.set_corner_radius_all(12)
	input_style.content_margin_left = ThemeService.dense_space("md")
	input_style.content_margin_right = ThemeService.dense_space("md")
	company_name_input.add_theme_stylebox_override("normal", input_style)
	company_name_input.add_theme_stylebox_override("focus", input_style.duplicate())
	column.add_child(company_name_input)
	column.add_child(_label("STARTING SERVICE", 11, "#91a8ba"))
	company_service_option = _company_setup_option([
		["Food Delivery", "food_delivery"],
		["Parcel Logistics", "parcel_logistics"],
		["E-Hailing", "e_hailing"],
		["Same-Day / Express", "express_logistics"],
	], "food_delivery")
	column.add_child(company_service_option)
	column.add_child(_label("DIFFICULTY", 11, "#91a8ba"))
	company_difficulty_option = _company_setup_option([
		["Casual", "casual"], ["Standard", "standard"], ["Realistic", "realistic"],
	], "standard")
	column.add_child(company_difficulty_option)
	column.add_child(_label("STARTING LOCATION · REAL MAP DATA", 11, "#91a8ba"))
	var locations: Array = []
	for name in STARTING_LOCATION_NAMES:
		if _find_geographic_place(str(name)).size() > 0:
			locations.append([str(name), str(name)])
	company_location_option = _company_setup_option(locations, "Kuala Lumpur")
	company_location_option.name = "StartingLocationOption"
	column.add_child(company_location_option)
	company_setup_error = _label("", 11, "#ff9ba4")
	company_setup_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(company_setup_error)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	column.add_child(actions)
	var cancel_button := _button("Cancel", _close_new_game_confirmation)
	cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_button.custom_minimum_size.y = 50
	actions.add_child(cancel_button)
	var start_button := _button("Create Company", _start_new_geographic_game)
	start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_button.custom_minimum_size.y = 50
	start_button.add_theme_color_override("font_color", Color("#04252d"))
	var start_style := StyleBoxFlat.new()
	start_style.bg_color = Color("#48d9e9")
	start_style.set_corner_radius_all(14)
	start_button.add_theme_stylebox_override("normal", start_style)
	actions.add_child(start_button)
	_layout_ui()

func _company_setup_option(items: Array, selected_id: String) -> OptionButton:
	var option := OptionButton.new()
	option.custom_minimum_size.y = 46
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.add_theme_font_size_override("font_size", 13)
	option.add_theme_color_override("font_color", Color("#f1f6fa"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#152f40")
	style.border_color = Color("#315263")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	option.add_theme_stylebox_override("normal", style)
	option.add_theme_stylebox_override("hover", style.duplicate())
	option.add_theme_stylebox_override("pressed", style.duplicate())
	option.add_theme_stylebox_override("focus", style.duplicate())
	for item in items:
		var label := str(item[0])
		var value := str(item[1])
		option.add_item(label)
		option.set_item_metadata(option.item_count - 1, value)
		if value == selected_id:
			option.select(option.item_count - 1)
	return option

func _find_geographic_place(place_name: String) -> Dictionary:
	for place in geographic_service.places:
		if str(place.get("name", "")) == place_name:
			return place
	return {}

func _starting_location_center() -> Array:
	var place := _find_geographic_place(player_starting_location)
	if place.is_empty():
		return [DEFAULT_CITY_CENTER.x, DEFAULT_CITY_CENTER.y]
	return [float(place.get("lon_e6", DEFAULT_CITY_CENTER.x * 1000000.0)) / 1000000.0, float(place.get("lat_e6", DEFAULT_CITY_CENTER.y * 1000000.0)) / 1000000.0]

func _difficulty_starting_cash(difficulty: String) -> float:
	match difficulty:
		"casual": return 750.0
		"realistic": return 350.0
		_: return STARTING_CASH

func _close_new_game_confirmation() -> void:
	if is_instance_valid(new_game_confirmation):
		new_game_confirmation.queue_free()
	new_game_confirmation = null
	company_setup_center = null
	company_setup_card = null

func _start_new_geographic_game() -> void:
	if not geographic_map_available or not road_network_available:
		return
	var new_company_name := DEFAULT_COMPANY_NAME
	var new_service := "food_delivery"
	var new_difficulty := "standard"
	var new_location := "Kuala Lumpur"
	if is_instance_valid(company_name_input):
		new_company_name = company_name_input.text.strip_edges()
		if new_company_name.is_empty():
			company_setup_error.text = "Enter a company name to continue."
			return
		if new_company_name.length() > 40:
			company_setup_error.text = "Company names can be up to 40 characters."
			return
		if not is_instance_valid(company_service_option) or not is_instance_valid(company_difficulty_option) or not is_instance_valid(company_location_option):
			company_setup_error.text = "Choose a service, difficulty, and supported location."
			return
		new_service = str(company_service_option.get_item_metadata(company_service_option.selected))
		new_difficulty = str(company_difficulty_option.get_item_metadata(company_difficulty_option.selected))
		new_location = str(company_location_option.get_item_metadata(company_location_option.selected))
		if new_service not in IDMServicePricing.service_ids() or new_difficulty not in ["casual", "standard", "realistic"] or _find_geographic_place(new_location).is_empty():
			company_setup_error.text = "Choose a supported company setup before starting."
			return
	if game_session_started and _save_payload_for_path(save_path).size() > 0:
		_save_game()
		_register_current_save_profile()
	player_company_name = new_company_name
	player_company_service = new_service
	player_difficulty = new_difficulty
	player_starting_location = new_location
	var session_path := "%s%d_%06d.json" % [SAVE_SESSION_PREFIX, int(Time.get_unix_time_from_system()), randi_range(0, 999999)]
	while FileAccess.file_exists(session_path) or _web_save_mirror_exists(session_path):
		session_path = "%s%d_%06d.json" % [SAVE_SESSION_PREFIX, int(Time.get_unix_time_from_system()), randi_range(0, 999999)]
	save_path = session_path
	_set_active_save_path(save_path)
	main_menu_active = false
	game_session_started = true
	paused = false
	simulation_clock.set_paused(false)
	_set_map_dom_visible(true)
	map_view.visible = true
	hud.visible = true
	sim_controls.visible = true
	map_controls.visible = true
	sheet.visible = true
	bottom_nav.visible = true
	selected_tab = "Map"
	selected_subtab = "City"
	sheet_expanded = false
	world_map = false
	last_city_camera.clear()
	_new_game()
	for _index in 2:
		_spawn_order()
	_register_current_save_profile()
	_close_save_overlay()
	_close_new_game_confirmation()
	if is_instance_valid(menu_overlay):
		menu_overlay.queue_free()
	menu_overlay = null
	status_label.text = "New geographic game · real KL / Selangor roads"
	_refresh()

func _show_load_game() -> void:
	if game_session_started:
		_save_game()
		_register_current_save_profile()
	_close_save_overlay()
	save_overlay = ColorRect.new()
	save_overlay.color = Color(0.008, 0.025, 0.04, 0.84)
	save_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	save_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	save_overlay.name = "SaveProfilesOverlay"
	add_child(save_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	save_overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(minf(340.0, viewport_size.x - 32.0), 0)
	card.add_theme_stylebox_override("panel", _panel_style("#102433", 20))
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(column)
	column.add_child(_label("LOAD GAME", 19, "#f1f6fa"))
	var description := _label("Each game is saved separately. Legacy map coordinates stay fictional.", 12, "#a8bac8")
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(description)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var profile_list := VBoxContainer.new()
	profile_list.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	scroll.add_child(profile_list)
	profile_list.add_child(_label("MANUAL SAVES", 11, "#91a8ba"))
	for slot in range(1, MANUAL_SLOT_COUNT + 1):
		profile_list.add_child(_manual_slot_card(slot, "load"))
	profile_list.add_child(_label("AUTOSAVE PROFILES", 11, "#91a8ba"))
	var ordered_profiles := save_profiles.duplicate()
	ordered_profiles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_payload := _save_payload_for_path(str(a.get("path", "")))
		var b_payload := _save_payload_for_path(str(b.get("path", "")))
		var a_time := int(a_payload.get("saved_at", a.get("created_at", 0)))
		var b_time := int(b_payload.get("saved_at", b.get("created_at", 0)))
		return a_time > b_time
	)
	var visible_count := 0
	for profile in ordered_profiles:
		var path := str(profile.get("path", ""))
		if not _is_valid_save_path(path):
			continue
		visible_count += 1
		var is_legacy := str(profile.get("map_space", "legacy_normalized")) != "kl_selangor_web_mercator_uv"
		var valid_profile := not _save_payload_for_path(path).is_empty()
		var profile_state := "Unavailable · invalid save kept unchanged" if not valid_profile else "Current game · preserved" if path == save_path else "Tap to load"
		var payload := _save_payload_for_path(path)
		var company_data: Dictionary = payload.get("company", {})
		var company_display := str(company_data.get("name", profile.get("company_name", "Existing company")))
		var location_display := str(company_data.get("starting_location", profile.get("location", "Legacy location")))
		var label := "%s\n%s · %s\n%s" % [company_display, "Legacy fictional map" if is_legacy else "Geographic map", location_display, profile_state]
		var target_path := path
		var load_button := _button(label, func(): _load_save_profile(target_path))
		load_button.custom_minimum_size.y = 72
		load_button.disabled = path == save_path or not valid_profile
		profile_list.add_child(load_button)
	if visible_count == 0:
		profile_list.add_child(_label("No autosave profiles are available yet.", 13, "#a8bac8"))
	scroll.custom_minimum_size.y = minf(390.0, maxf(120.0, viewport_size.y - 260.0))
	var close_button := _button("Back to Main Menu" if main_menu_active else "Return to Game", _close_save_overlay)
	close_button.custom_minimum_size.y = 46
	column.add_child(close_button)

func _show_manual_save_slots() -> void:
	if not game_session_started:
		return
	_save_game()
	_register_current_save_profile()
	_close_save_overlay()
	save_overlay = ColorRect.new()
	save_overlay.color = Color(0.008, 0.025, 0.04, 0.84)
	save_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	save_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	save_overlay.name = "ManualSaveOverlay"
	add_child(save_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = safe_insets.x + 12.0
	center.offset_right = -(safe_insets.z + 12.0)
	center.offset_top = safe_insets.y + 12.0
	center.offset_bottom = -(safe_insets.w + 12.0)
	save_overlay.add_child(center)
	var card := PanelContainer.new()
	card.name = "ManualSaveCard"
	card.custom_minimum_size = Vector2(minf(520.0, viewport_size.x - safe_insets.x - safe_insets.z - 32.0), 0)
	card.add_theme_stylebox_override("panel", _panel_style("#102433", 20))
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	card.add_child(column)
	column.add_child(_label("SAVE GAME", 19, "#f1f6fa"))
	var description := _label("Manual slots are separate from your autosave. Existing slots require confirmation before replacement.", 12, "#a8bac8")
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(description)
	var scroll := ScrollContainer.new()
	scroll.name = "ManualSaveSlotsScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.x = maxf(0.0, card.custom_minimum_size.x - 40.0)
	scroll.custom_minimum_size.y = minf(270.0, maxf(180.0, viewport_size.y - safe_insets.y - safe_insets.w - 360.0))
	column.add_child(scroll)
	var slots := VBoxContainer.new()
	slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	scroll.add_child(slots)
	for slot in range(1, MANUAL_SLOT_COUNT + 1):
		slots.add_child(_manual_slot_card(slot, "save"))
	var close_button := _button("Return to Game", _close_save_overlay)
	close_button.custom_minimum_size.y = 46
	column.add_child(close_button)

func _manual_slot_card(slot: int, mode: String) -> Control:
	var panel := PanelContainer.new()
	panel.name = "ManualSaveSlot%d" % slot
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _panel_style("#152e3e", 13))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(row)
	var payload := _manual_slot_payload(slot)
	var slot_exists := _manual_slot_exists(slot)
	var slot_label := _label("SLOT %d\n%s" % [slot, "SAVED" if not payload.is_empty() else "EMPTY" if not slot_exists else "UNAVAILABLE"], 10, "#45d9ec")
	slot_label.custom_minimum_size = Vector2(58, 44)
	slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(slot_label)
	var details := _save_metadata_text(payload) if not payload.is_empty() else "No save in this slot." if not slot_exists else "This saved file cannot be read; it has been kept unchanged."
	var detail_label := _label(details, 11, "#a8bac8")
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(detail_label)
	var action_text := ("Overwrite" if slot_exists else "Save") if mode == "save" else "Load Slot %d" % slot
	var action := _button(action_text, func(): _save_manual_slot(slot) if mode == "save" else _load_manual_slot(slot))
	action.custom_minimum_size = Vector2(92 if mode == "save" else 108, 48)
	action.disabled = mode == "load" and payload.is_empty()
	_set_button_variant(action, "action" if mode == "save" or not payload.is_empty() else "quiet")
	row.add_child(action)
	return panel

func _manual_slot_exists(slot: int) -> bool:
	var mirrored: Variant = _web_storage_get("%s%d" % [MANUAL_SLOT_STORAGE_PREFIX, slot])
	return (mirrored is String and not mirrored.is_empty()) or FileAccess.file_exists(_manual_slot_path(slot)) or FileAccess.file_exists(_manual_slot_path(slot) + ".bak")

func _manual_slot_payload(slot: int) -> Dictionary:
	if slot < 1 or slot > MANUAL_SLOT_COUNT:
		return {}
	var mirrored: Variant = _web_storage_get("%s%d" % [MANUAL_SLOT_STORAGE_PREFIX, slot])
	if mirrored is String and not mirrored.is_empty():
		var parsed_mirror := JSON.new()
		if parsed_mirror.parse(mirrored) == OK and parsed_mirror.data is Dictionary:
			var envelope: Dictionary = parsed_mirror.data
			var mirrored_payload: Variant = envelope.get("data", {})
			if int(envelope.get("slot", 0)) == slot and mirrored_payload is Dictionary and _is_valid_game_save_payload(mirrored_payload):
				return mirrored_payload
	for path in [_manual_slot_path(slot), _manual_slot_path(slot) + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var parsed_file := JSON.new()
		if parsed_file.parse(file.get_as_text()) == OK and parsed_file.data is Dictionary and _is_valid_game_save_payload(parsed_file.data):
			return parsed_file.data
	return {}

func _is_valid_game_save_payload(payload: Dictionary) -> bool:
	return int(payload.get("version", 0)) == 1 and payload.get("riders", []) is Array and not (payload.get("riders", []) as Array).is_empty() and payload.get("orders", []) is Array and typeof(payload.get("cash", null)) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(payload.get("cash", 0.0)))

func _save_manual_slot(slot: int, overwrite_confirmed: bool = false) -> bool:
	if slot < 1 or slot > MANUAL_SLOT_COUNT or save_recovery_required or not game_session_started:
		return false
	if _manual_slot_exists(slot) and not overwrite_confirmed:
		_confirm_manual_slot_overwrite(slot)
		return false
	var payload := _build_save_payload()
	var path := _manual_slot_path(slot)
	var temp_path := path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		status_label.text = "Could not save Slot %d. Your autosave remains unchanged." % slot
		_refresh()
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	file.close()
	var verification := JSON.new()
	var temp_file := FileAccess.open(temp_path, FileAccess.READ)
	if temp_file == null or verification.parse(temp_file.get_as_text()) != OK or not verification.data is Dictionary or not _is_valid_game_save_payload(verification.data):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		status_label.text = "Slot %d did not verify. Your earlier saves remain unchanged." % slot
		_refresh()
		return false
	if FileAccess.file_exists(path):
		var backup_path := path + ".bak"
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(backup_path)) != OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
			status_label.text = "Could not protect the previous Slot %d save; overwrite was cancelled." % slot
			_refresh()
			return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), ProjectSettings.globalize_path(path)) != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		status_label.text = "Could not finish saving Slot %d. The earlier slot is preserved." % slot
		_refresh()
		return false
	var envelope := JSON.stringify({"slot": slot, "data": payload})
	_web_storage_set("%s%d" % [MANUAL_SLOT_STORAGE_PREFIX, slot], envelope)
	status_label.text = "Saved Slot %d · %s" % [slot, _format_saved_timestamp(int(payload.get("saved_at", 0)))]
	_close_save_overlay()
	_refresh()
	return true

func _confirm_manual_slot_overwrite(slot: int) -> void:
	if is_instance_valid(overwrite_confirmation_overlay):
		overwrite_confirmation_overlay.queue_free()
	overwrite_confirmation_overlay = ColorRect.new()
	overwrite_confirmation_overlay.color = Color(0.008, 0.025, 0.04, 0.88)
	overwrite_confirmation_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overwrite_confirmation_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overwrite_confirmation_overlay.name = "ManualSaveOverwriteConfirmation"
	if is_instance_valid(save_overlay):
		save_overlay.add_child(overwrite_confirmation_overlay)
	else:
		add_child(overwrite_confirmation_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overwrite_confirmation_overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(minf(340.0, viewport_size.x - 32.0), 0)
	card.add_theme_stylebox_override("panel", _panel_style("#102433", 20))
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ThemeService.dense_space("md"))
	card.add_child(column)
	column.add_child(_label("OVERWRITE SLOT %d?" % slot, 18, "#f1f6fa"))
	var warning := _label("The existing manual save will be backed up before replacement. Your separate autosave will not be changed.", 13, "#a8bac8")
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(warning)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", ThemeService.dense_space("sm"))
	column.add_child(actions)
	var cancel := _button("Cancel", _cancel_manual_slot_overwrite)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.custom_minimum_size.y = 46
	actions.add_child(cancel)
	var overwrite := _button("Overwrite Slot %d" % slot, func(): _save_manual_slot(slot, true))
	overwrite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overwrite.custom_minimum_size.y = 46
	_set_button_variant(overwrite, "action")
	actions.add_child(overwrite)

func _cancel_manual_slot_overwrite() -> void:
	if is_instance_valid(overwrite_confirmation_overlay):
		overwrite_confirmation_overlay.queue_free()
	overwrite_confirmation_overlay = null

func _load_manual_slot(slot: int) -> void:
	var payload := _manual_slot_payload(slot)
	if payload.is_empty():
		status_label.text = "Slot %d is empty or unavailable. Existing data was kept unchanged." % slot
		_refresh()
		return
	if game_session_started:
		_save_game()
		_register_current_save_profile()
	var previous_path := save_path
	save_recovery_required = false
	_load_game(payload)
	if save_recovery_required:
		save_path = previous_path
		_set_active_save_path(previous_path)
		save_recovery_required = false
		_load_game()
		status_label.text = "Slot %d could not be loaded. Your previous game and the slot remain unchanged." % slot
		_refresh()
		return
	var session_path := "%s%d_%06d.json" % [SAVE_SESSION_PREFIX, int(Time.get_unix_time_from_system()), randi_range(0, 999999)]
	while FileAccess.file_exists(session_path) or _web_save_mirror_exists(session_path):
		session_path = "%s%d_%06d.json" % [SAVE_SESSION_PREFIX, int(Time.get_unix_time_from_system()), randi_range(0, 999999)]
	save_path = session_path
	_set_active_save_path(save_path)
	main_menu_active = false
	game_session_started = true
	paused = false
	simulation_clock.set_paused(false)
	_set_map_dom_visible(true)
	map_view.visible = true
	hud.visible = true
	sim_controls.visible = true
	map_controls.visible = true
	sheet.visible = true
	bottom_nav.visible = true
	if is_instance_valid(menu_overlay):
		menu_overlay.queue_free()
	menu_overlay = null
	selected_tab = "Map"
	selected_subtab = "City" if not world_map else "World"
	_save_game()
	_register_current_save_profile()
	_close_save_overlay()
	status_label.text = "Loaded Manual Slot %d · original slot kept unchanged" % slot
	_refresh()

func _game_date_text(seconds: float) -> String:
	var whole_seconds := maxi(0, int(floor(seconds)))
	var day := whole_seconds / 86400 + 1
	var hour := (whole_seconds / 3600) % 24
	var minute := (whole_seconds / 60) % 60
	return "Game Day %02d · %02d:%02d" % [day, hour, minute]

func _format_saved_timestamp(timestamp: int) -> String:
	if timestamp <= 0:
		return "Not saved yet"
	var date := Time.get_datetime_dict_from_unix_time(timestamp)
	return "%04d-%02d-%02d %02d:%02d UTC" % [date.year, date.month, date.day, date.hour, date.minute]

func _save_metadata_text(payload: Dictionary) -> String:
	if payload.is_empty():
		return "No valid save details available."
	var company: Dictionary = payload.get("company", {})
	var company_name := str(company.get("name", LEGACY_COMPANY_NAME))
	var location := str(company.get("starting_location", "Legacy location" if str(payload.get("map_space", "")) != "kl_selangor_web_mercator_uv" else "Kuala Lumpur"))
	var game_date := _game_date_text(float(payload.get("elapsed", 0.0)))
	var saved := _format_saved_timestamp(int(payload.get("saved_at", 0)))
	return "%s · %s · %s\nSaved %s" % [company_name, game_date, location, saved]

func _build_save_payload() -> Dictionary:
	var data := {
		"version": 1,
		"saved_at": int(Time.get_unix_time_from_system()),
		"map_space": "kl_selangor_web_mercator_uv" if geographic_map_available and not legacy_map_mode else "legacy_normalized",
		"map_bounds_wsen": [IDMGeographicService.WEST, IDMGeographicService.SOUTH, IDMGeographicService.EAST, IDMGeographicService.NORTH] if geographic_map_available and not legacy_map_mode else [],
		"cash": cash,
		"revenue_total": revenue_total,
		"cost_total": cost_total,
		"delivered": delivered,
		"riders": riders,
		"fleet_workforce": fleet_workforce.to_save(),
		"service_management": service_management.to_save(),
		"orders": orders,
		"next_order_id": next_order_id,
		"next_rider_id": next_rider_id,
		"elapsed": elapsed,
		"simulation_time_seconds": elapsed,
		"order_spawn_accumulator": order_spawn_accumulator,
		"speed": speed,
		"company": {
			"id": "company_%s" % player_company_service if not player_company_service.is_empty() else "company_legacy",
			"name": player_company_name,
			"service_id": player_company_service,
			"difficulty": player_difficulty,
			"starting_location": player_starting_location,
		},
	}
	if _maplibre_active():
		var camera := _browser_camera_snapshot()
		if not camera.is_empty():
			data["map_camera"] = camera
	return data

func _web_save_mirror_exists(path: String) -> bool:
	var value: Variant = _web_storage_get(_save_mirror_key(path))
	if value is String and not value.is_empty():
		var parsed := JSON.new()
		if parsed.parse(value) == OK and typeof(parsed.data) == TYPE_DICTIONARY and str(parsed.data.get("path", "")) == path and parsed.data.get("data", {}) is Dictionary:
			return true
	if path == LEGACY_SAVE_PATH:
		value = _web_storage_get(WEB_SAVE_MIRROR_KEY)
		if value is String and not value.is_empty():
			var parsed := JSON.new()
			return parsed.parse(value) == OK and typeof(parsed.data) == TYPE_DICTIONARY and str(parsed.data.get("path", "")) == path
	return FileAccess.file_exists(path)

func _load_save_profile(path: String) -> void:
	if not _is_valid_save_path(path):
		status_label.text = "That saved game could not be found. Your current game remains active."
		return
	var previous_path := save_path
	if game_session_started:
		_save_game()
		_register_current_save_profile()
	save_path = path
	_set_active_save_path(path)
	save_recovery_required = false
	world_map = false
	_load_game()
	if save_recovery_required:
		save_path = previous_path
		_set_active_save_path(previous_path)
		save_recovery_required = false
		_load_game()
		_close_save_overlay()
		status_label.text = "That save could not be loaded. Your previous game was restored and kept unchanged."
		_refresh()
		return
	_register_current_save_profile()
	main_menu_active = false
	game_session_started = true
	paused = false
	simulation_clock.set_paused(false)
	_set_map_dom_visible(true)
	map_view.visible = true
	hud.visible = true
	sim_controls.visible = true
	map_controls.visible = true
	sheet.visible = true
	bottom_nav.visible = true
	if is_instance_valid(menu_overlay):
		menu_overlay.queue_free()
	menu_overlay = null
	selected_tab = "Map"
	selected_subtab = "City" if not world_map else "World"
	_close_save_overlay()
	status_label.text = "Loaded %s" % ("legacy fictional-map save" if legacy_map_mode else "KL / Selangor geographic game")
	_refresh()

func _close_save_overlay() -> void:
	if is_instance_valid(save_overlay):
		save_overlay.queue_free()
	save_overlay = null
	if is_instance_valid(overwrite_confirmation_overlay):
		overwrite_confirmation_overlay.queue_free()
	overwrite_confirmation_overlay = null

func _ready_count() -> int:
	var count := 0
	for rider in riders:
		if rider["status"] == "ready":
			count += 1
	return count

func _busy_count() -> int:
	var count := 0
	for rider in riders:
		if rider["status"] == "busy":
			count += 1
	return count

func _waiting_count() -> int:
	var count := 0
	for order in orders:
		if order["status"] == "Waiting":
			count += 1
	return count

func _refresh_map() -> void:
	if is_instance_valid(map_view):
		map_view.queue_redraw()

func _draw_map() -> void:
	var rect := map_view.get_rect()
	var size := rect.size
	if size.x <= 0 or size.y <= 0:
		return
	var browser_active := _maplibre_active()
	var map_rect := _map_content_rect(size)
	if not browser_active:
		map_view.draw_rect(Rect2(Vector2.ZERO, size), ThemeService.color("map_background"))
		map_view.draw_set_transform(map_camera.pan, 0.0, Vector2(map_camera.zoom, map_camera.zoom))
	if geographic_map_available and not legacy_map_mode and not browser_active and is_instance_valid(map_texture):
		map_view.draw_texture_rect(map_texture, map_rect, false)
		var major_places := ["Kuala Lumpur", "Petaling Jaya", "Shah Alam", "Subang Jaya", "Klang", "Kajang", "Ampang Jaya", "Puchong"]
		var drawn_label_rects: Array[Rect2] = []
		for place in geographic_service.places:
			var place_name := str(place.get("name", ""))
			var place_type := str(place.get("type", ""))
			if map_camera.zoom < 1.25 and place_name not in major_places:
				continue
			if map_camera.zoom >= 1.25 and place_type not in ["city", "town", "suburb", "quarter", "neighbourhood"]:
				continue
			var place_point: Vector2 = map_rect.position + place["uv"] * map_rect.size
			var screen_point := map_camera.world_to_screen(place["uv"], map_rect)
			var label_width := ThemeDB.fallback_font.get_string_size(place_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			var screen_bounds := Rect2(screen_point + Vector2(3, -18), Vector2(label_width + 8, 20))
			var label_bounds := Rect2(place_point + Vector2(3, -18), Vector2(label_width + 8, 20))
			var panel_obstruction := (size.x > size.y and screen_point.x > size.x - 390.0) or (size.x <= size.y and screen_point.y > size.y - 240.0)
			if panel_obstruction or screen_point.x < 8 or screen_point.x + label_width > size.x - 8 or screen_point.y < 185 or screen_point.y > size.y - 40:
				continue
			var overlaps_label := false
			for existing_bounds in drawn_label_rects:
				if existing_bounds.intersects(screen_bounds.grow(8)):
					overlaps_label = true
					break
			if overlaps_label:
				continue
			drawn_label_rects.append(screen_bounds)
			map_view.draw_rect(label_bounds, Color(0.02, 0.07, 0.10, 0.76))
			map_view.draw_string(ThemeDB.fallback_font, place_point + Vector2(7, -4), place_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ThemeService.color("text"))
		var attribution_x := 108.0 if size.x > size.y else 18.0
		map_view.draw_string(ThemeDB.fallback_font, Vector2(attribution_x, 155), "© OpenStreetMap contributors · KL/Selangor", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ThemeService.color("map_label"))
		if world_map:
			map_view.draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 105, size.y * 0.24), "World map coverage is not available in this build.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ThemeService.color("text"))
	else:
		if not browser_active:
			_draw_fictional_map_background(size)
	# MapLibre owns geographic projection, line tessellation, culling, and marker
	# placement. Painting a second copy here used a stale polled camera snapshot
	# and drifted behind the continuously animated browser map.
	if browser_active:
		return
	var selected_route_order := _find_order(selected_order)
	var selected_sim: IDMRouteSimulation = route_simulations.get(int(selected_route_order.get("rider", -1))) if not selected_route_order.is_empty() else null
	if selected_sim != null and selected_sim.is_active():
		_draw_route_polyline(selected_sim.pickup_route.get("points", []), Color("#ffcf63"), 5.0, map_rect)
		_draw_route_polyline(selected_sim.dropoff_route.get("points", []), Color("#39d5e8"), 5.0, map_rect)
		var pickup_point := _screen_for_uv(Vector2(selected_sim.pickup_route["points"][-1])) if browser_active else map_rect.position + Vector2(selected_sim.pickup_route["points"][-1]) * map_rect.size
		map_view.draw_circle(pickup_point, 11.0, Color("#ffcf63"))
		map_view.draw_string(ThemeDB.fallback_font, pickup_point + Vector2(-4, 4), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#342307"))
	for order in orders:
		if order["status"] == "Delivered":
			continue
		var point := _screen_for_uv(Vector2(order["destination"])) if browser_active else map_rect.position + Vector2(order["destination"]) * map_rect.size
		if point.x < -28 or point.y < -28 or point.x > size.x + 28 or point.y > size.y + 28:
			continue
		map_view.draw_circle(point, 23, ThemeService.color("rider_back"))
		map_view.draw_circle(point, 18, ThemeService.color("accent_fill"))
		map_view.draw_string(ThemeDB.fallback_font, point + Vector2(-5, 6), IDMServicePricing.marker(str(order.get("service_type", "parcel_logistics"))), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#06202a"))
	for rider in riders:
		var position: Vector2 = rider["position"]
		var route_sim: IDMRouteSimulation = route_simulations.get(int(rider.get("id", -1)))
		if route_sim != null and route_sim.is_active():
			position = route_sim.current_uv
		var point := _screen_for_uv(position) if browser_active else map_rect.position + position * map_rect.size
		if point.x < -28 or point.y < -28 or point.x > size.x + 28 or point.y > size.y + 28:
			continue
		map_view.draw_circle(point, 20, ThemeService.color("rider_back"))
		map_view.draw_circle(point, 15, ThemeService.color("rider"))
		map_view.draw_string(ThemeDB.fallback_font, point + Vector2(-5, 5), "R", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#06202a"))
	map_view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_route_polyline(route_points: Array, color: Color, width: float, map_rect: Rect2) -> void:
	if route_points.size() < 2:
		return
	var projected := PackedVector2Array()
	for point in route_points:
		projected.append(_screen_for_uv(Vector2(point)) if _maplibre_active() else map_rect.position + Vector2(point) * map_rect.size)
	map_view.draw_polyline(projected, color, width, true)

func _map_content_rect(size: Vector2) -> Rect2:
	return map_camera.content_rect(size, IDMGeographicService.TEXTURE_SIZE, geographic_map_available and not legacy_map_mode)

func _draw_fictional_map_background(size: Vector2) -> void:
	var columns := 7
	var rows := 9
	var cell_w := size.x / float(columns)
	var cell_h := size.y / float(rows)
	for row in rows:
		for column in columns:
			var cell := Rect2(Vector2(column * cell_w + 9, row * cell_h + 10), Vector2(cell_w - 18, cell_h - 20))
			var block := ThemeService.color("map_block") if (row + column) % 3 != 0 else ThemeService.color("map_block_alt")
			if (row == 2 and column == 1) or (row == 6 and column == 5):
				block = ThemeService.color("map_park")
			map_view.draw_rect(cell, block)
			map_view.draw_rect(cell, ThemeService.color("panel_border"), false, 1.0)
	for column in columns + 1:
		var x := column * cell_w
		map_view.draw_line(Vector2(x, 0), Vector2(x, size.y), ThemeService.color("map_road_outline"), 13.0, true)
		map_view.draw_line(Vector2(x, 0), Vector2(x, size.y), ThemeService.color("map_road"), 6.0, true)
	for row in rows + 1:
		var y := row * cell_h
		map_view.draw_line(Vector2(0, y), Vector2(size.x, y), ThemeService.color("map_road_outline"), 13.0, true)
		map_view.draw_line(Vector2(0, y), Vector2(size.x, y), ThemeService.color("map_road"), 6.0, true)
	map_view.draw_line(Vector2(size.x * 0.12, size.y * 0.78), Vector2(size.x * 0.88, size.y * 0.2), ThemeService.color("map_road_outline"), 23.0, true)
	map_view.draw_line(Vector2(size.x * 0.12, size.y * 0.78), Vector2(size.x * 0.88, size.y * 0.2), ThemeService.color("map_road"), 13.0, true)
	map_view.draw_string(ThemeDB.fallback_font, Vector2(18, 157), "FICTIONAL CITY  ·  EXISTING SAVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ThemeService.color("map_label"))
	map_view.draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.12, size.y * 0.3), "NORTH DEPOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ThemeService.color("map_label"))
	map_view.draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.57, size.y * 0.67), "MARKET DISTRICT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ThemeService.color("map_label"))

func _save_game() -> void:
	if save_recovery_required:
		return
	var data := _build_save_payload()
	var serialized := JSON.stringify(data)
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(serialized)
		file.close()
	# Web IDBFS persistence completes asynchronously. This synchronous mirror
	# keeps the latest autosave available if Safari/Chrome reloads before its
	# IndexedDB transaction finishes; the versioned user:// file remains primary
	# on native builds and a fallback on Web.
	var envelope := JSON.stringify({"path": save_path, "data": data})
	_web_storage_set(_save_mirror_key(save_path), envelope)
	# Keep the pre-profile mirror key writable for older IDM builds. Per-path
	# mirrors remain intact when the active profile changes.
	_web_storage_set(WEB_SAVE_MIRROR_KEY, envelope)

func _web_storage_get(key: String) -> Variant:
	if not Engine.has_singleton("JavaScriptBridge"):
		return null
	var bridge: Object = Engine.get_singleton("JavaScriptBridge")
	if bridge == null:
		return null
	return bridge.call("eval", "localStorage.getItem(" + JSON.stringify(key) + ")", true)

func _web_storage_set(key: String, value: String) -> bool:
	if not Engine.has_singleton("JavaScriptBridge"):
		return false
	var bridge: Object = Engine.get_singleton("JavaScriptBridge")
	if bridge == null:
		return false
	var code := "try { localStorage.setItem(" + JSON.stringify(key) + ", " + JSON.stringify(value) + "); true; } catch (error) { false; }"
	return bridge.call("eval", code, true) == true

func _web_save_mirror() -> Dictionary:
	var mirrored: Variant = _web_storage_get(_save_mirror_key(save_path))
	if not mirrored is String or mirrored.is_empty():
		mirrored = _web_storage_get(WEB_SAVE_MIRROR_KEY)
	if not mirrored is String or mirrored.is_empty():
		return {}
	var parsed := JSON.new()
	if parsed.parse(mirrored) != OK or typeof(parsed.data) != TYPE_DICTIONARY:
		return {}
	var envelope: Dictionary = parsed.data
	if str(envelope.get("path", "")) != save_path or not envelope.get("data", {}) is Dictionary:
		return {}
	var data: Dictionary = envelope["data"]
	if int(data.get("version", 0)) != 1 or not data.get("riders", []) is Array or not data.get("orders", []) is Array:
		return {}
	return data

func _load_game(override_payload: Dictionary = {}) -> void:
	selected_order = -1
	selected_rider_id = -1
	selected_dispatch_partner_id = -1
	sheet_expanded = false
	maplibre_initialized = false
	browser_map_state.clear()
	pending_map_camera.clear()
	var data := override_payload.duplicate(true) if not override_payload.is_empty() else _web_save_mirror()
	if data.is_empty():
		if not FileAccess.file_exists(save_path):
			_new_game(false)
			return
		var file := FileAccess.open(save_path, FileAccess.READ)
		if file == null:
			save_recovery_required = true
			return
		var parsed := JSON.new()
		if parsed.parse(file.get_as_text()) != OK or typeof(parsed.data) != TYPE_DICTIONARY:
			save_recovery_required = true
			return
		data = parsed.data
	if int(data.get("version", 0)) != 1:
		save_recovery_required = true
		return
	# Existing normalized saves belong to the old fictional prototype map. Keep
	# them in that coordinate space until a deliberate, visible migration exists.
	legacy_map_mode = str(data.get("map_space", "legacy_normalized")) != "kl_selangor_web_mercator_uv"
	var saved_company: Variant = data.get("company", {})
	if saved_company is Dictionary and not saved_company.is_empty():
		player_company_name = str(saved_company.get("name", LEGACY_COMPANY_NAME)).strip_edges()
		player_company_service = str(saved_company.get("service_id", ""))
		player_difficulty = str(saved_company.get("difficulty", "standard"))
		player_starting_location = str(saved_company.get("starting_location", "Kuala Lumpur" if not legacy_map_mode else "Legacy location"))
	else:
		player_company_name = str(data.get("company_name", LEGACY_COMPANY_NAME)).strip_edges()
		player_company_service = str(data.get("company_service", ""))
		player_difficulty = str(data.get("difficulty", "standard"))
		player_starting_location = str(data.get("starting_location", "Kuala Lumpur" if not legacy_map_mode else "Legacy location"))
	if player_company_name.is_empty():
		player_company_name = LEGACY_COMPANY_NAME
	if player_company_service not in IDMServicePricing.service_ids():
		player_company_service = ""
	if player_difficulty not in ["casual", "standard", "realistic"]:
		player_difficulty = "standard"
	if not legacy_map_mode and _find_geographic_place(player_starting_location).is_empty():
		player_starting_location = "Kuala Lumpur"
	var saved_camera: Variant = data.get("map_camera", {})
	if not legacy_map_mode and saved_camera is Dictionary and saved_camera.get("center", null) is Array:
		pending_map_camera = saved_camera.duplicate(true)
	cash = float(data.get("cash", STARTING_CASH))
	revenue_total = float(data.get("revenue_total", 0))
	cost_total = float(data.get("cost_total", 0))
	delivered = int(data.get("delivered", 0))
	next_order_id = int(data.get("next_order_id", 1))
	next_rider_id = int(data.get("next_rider_id", 1))
	var legacy_elapsed := maxf(0.0, float(data.get("elapsed", 0.0)))
	var service_payload: Dictionary = data.get("service_management", {}) if data.get("service_management", {}) is Dictionary else {}
	var workforce_payload: Dictionary = data.get("fleet_workforce", {}) if data.get("fleet_workforce", {}) is Dictionary else {}
	var saved_domain_time := maxf(float(service_payload.get("simulation_seconds", 0.0)), float(workforce_payload.get("simulation_seconds", 0.0)))
	var legacy_time_offset := maxf(0.0, saved_domain_time - legacy_elapsed)
	elapsed = maxf(legacy_elapsed, maxf(saved_domain_time, float(data.get("simulation_time_seconds", 0.0))))
	order_spawn_accumulator = maxf(0.0, float(data.get("order_spawn_accumulator", fposmod(legacy_elapsed, ORDER_INTERVAL))))
	var loaded_speed := int(data.get("speed", 1))
	speed = IDMSimulationClock.normalize_saved_speed(loaded_speed)
	simulation_clock.set_speed(speed)
	simulation_clock.simulation_seconds = elapsed
	simulation_clock.clear_accumulator()
	orders.assign(data.get("orders", []))
	if legacy_time_offset > 0.0 and not data.has("simulation_time_seconds"):
		# Older game saves persisted `elapsed` as the booking spawn remainder.
		# The Phase 2 domain clocks retained monotonic time; rebase any saved
		# absolute booking timestamps by the same offset without changing their
		# durations, routes, status or financial records.
		for order in orders:
			for time_key in ["created_seconds", "deadline_seconds", "scheduled_window_start", "scheduled_window_end", "restaurant_ready_seconds", "pickup_confirmed_seconds", "dispatched_seconds", "cancelled_seconds"]:
				if order.has(time_key): order[time_key] = maxf(0.0, float(order[time_key]) + legacy_time_offset)
	riders.assign(data.get("riders", []))
	fleet_workforce.restore_or_migrate(data.get("fleet_workforce", {}), riders, cash, int(data.get("saved_at", 0)))
	service_management.restore_or_migrate(data.get("service_management", {}), player_company_service, orders, elapsed)
	if riders.is_empty():
		save_recovery_required = true
		return
	route_simulations.clear()
	for order in orders:
		order["destination"] = _as_vector2(order.get("destination", ""), Vector2(0.5, 0.5))
		if order.has("pickup"):
			order["pickup"] = _as_vector2(order["pickup"], order["destination"])
		elif geographic_map_available and not legacy_map_mode:
			order["pickup"] = road_router.random_location_for_view(get_viewport_rect().size)
	for rider in riders:
		rider["position"] = _as_vector2(rider.get("position", ""), Vector2(0.5, 0.5))
	for rider in riders:
		if rider.get("status", "") != "busy":
			continue
		var order := _find_order(int(rider.get("order_id", -1)))
		if order.is_empty():
			rider["status"] = "ready"
			rider["order_id"] = -1
			continue
		if legacy_map_mode:
			rider["remaining"] = maxf(0.0, minf(float(rider.get("remaining", TRAVEL_SECONDS)), TRAVEL_SECONDS))
			order["status"] = "On route"
			continue
		var saved_route: Variant = rider.get("route_state", {})
		var simulation := IDMRouteSimulation.new()
		if road_network_available and saved_route is Dictionary and simulation.restore(saved_route) and simulation.is_active():
			route_simulations[int(rider["id"])] = simulation
			rider["position"] = simulation.current_uv
			rider["remaining"] = simulation.estimated_remaining_seconds(float(speed))
			order["status"] = "On route to pickup" if simulation.phase == IDMRouteSimulation.PHASE_PICKUP else "On route to delivery"
		else:
			# Older geographic saves have no road geometry. Requeue the booking and free the partner instead of teleporting.
			order["status"] = "Waiting"
			order["rider"] = -1
			rider["status"] = "ready"
			rider["order_id"] = -1
			rider.erase("route_state")
	for order in orders:
		if str(order.get("status", "")).begins_with("On route"):
			selected_order = int(order.get("id", -1))
			sheet_expanded = true
			break

func _as_vector2(value: Variant, fallback: Vector2) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	if value is Dictionary and value.has("x") and value.has("y"):
		return Vector2(float(value["x"]), float(value["y"]))
	if value is String:
		var parts: PackedStringArray = value.strip_edges().trim_prefix("(").trim_suffix(")").split(",")
		if parts.size() >= 2:
			return Vector2(parts[0].strip_edges().to_float(), parts[1].strip_edges().to_float())
	return fallback

func _new_game(persist: bool = true) -> void:
	save_recovery_required = false
	legacy_map_mode = false
	cash = _difficulty_starting_cash(player_difficulty)
	revenue_total = 0.0
	cost_total = 0.0
	delivered = 0
	elapsed = 0.0
	order_spawn_accumulator = 0.0
	autosave_elapsed = 0.0
	next_order_id = 1
	next_rider_id = 1
	speed = 1
	simulation_clock.set_speed(speed)
	simulation_clock.clear_accumulator()
	simulation_clock.simulation_seconds = 0.0
	paused = false
	simulation_clock.set_paused(false)
	selected_order = -1
	selected_rider_id = -1
	selected_dispatch_partner_id = -1
	sheet_expanded = false
	selected_tab = "Map"
	selected_subtab = "City"
	world_map = false
	maplibre_initialized = false
	browser_map_state.clear()
	pending_map_camera.clear()
	orders.clear()
	riders.clear()
	route_simulations.clear()
	followed_rider_id = -1
	for index in STARTING_RIDERS:
		var start_position := road_router.random_location_for_view(get_viewport_rect().size) if geographic_map_available and road_network_available else geographic_service.random_road_location(get_viewport_rect().size) if geographic_map_available else Vector2(0.5, 0.5)
		if geographic_map_available and start_position.x < 0.0:
			# Fall back to a bundled OSM spawn coordinate if the routing graph is
			# temporarily unavailable or still initializing. This does not invent
			# coordinates; dispatch remains gated on a loaded routable graph.
			start_position = geographic_service.random_road_location(get_viewport_rect().size)
		var service_profile := player_company_service if player_company_service in IDMServicePricing.service_ids() else "parcel_logistics"
		var vehicle_type := _partner_vehicle_for_service(service_profile)
		var rider := {"id": next_rider_id, "status": "ready", "order_id": -1, "remaining": 0.0, "position": start_position, "vehicle_type": vehicle_type, "capacity": _partner_capacity_for_vehicle(vehicle_type), "service_eligibility": _partner_service_capabilities(vehicle_type, service_profile)}
		if geographic_map_available:
			var point_geo := geographic_service.uv_to_geo(start_position)
			rider["latitude"] = point_geo.y
			rider["longitude"] = point_geo.x
			rider["coordinate_reference"] = "EPSG:4326"
		riders.append(rider)
		next_rider_id += 1
	fleet_workforce.begin_new_session(riders, cash, int(Time.get_unix_time_from_system()))
	service_management.begin_new_session(player_company_service if not player_company_service.is_empty() else "parcel_logistics", int(Time.get_unix_time_from_system()))
	if player_company_service == "food_delivery": service_management.add_restaurant("Founding Restaurant", player_starting_location)
	if player_company_service == "merchant_delivery": service_management.add_merchant("Founding Merchant", "SME", player_starting_location)
	if persist:
		_save_game()

func _show_save_recovery() -> void:
	if is_instance_valid(recovery_overlay):
		return
	recovery_overlay = ColorRect.new()
	recovery_overlay.color = Color(0.015, 0.04, 0.06, 0.88)
	recovery_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	recovery_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(recovery_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	recovery_overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(300, 0)
	card.add_theme_stylebox_override("panel", _panel_style("#102433", 20))
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ThemeService.dense_space("md"))
	card.add_child(column)
	column.add_child(_label("SAVE NEEDS ATTENTION", 17, "#f1f6fa"))
	column.add_child(_label("Your existing save was kept unchanged. Try loading it again, or start a separate recovery game.", 13, "#a8bac8"))
	column.add_child(_button("Try Load Again", _retry_load))
	column.add_child(_button("Start New Game · Keep Old Save", _start_recovery_game))

func _retry_load() -> void:
	save_recovery_required = false
	_load_game()
	if not save_recovery_required:
		if is_instance_valid(recovery_overlay):
			recovery_overlay.queue_free()
		_refresh()
	else:
		status_label.text = "Save could not be loaded. The original remains untouched."

func _start_recovery_game() -> void:
	var session_path := "%s%d_%06d.json" % [SAVE_SESSION_PREFIX, int(Time.get_unix_time_from_system()), randi_range(0, 999999)]
	save_path = session_path
	_set_active_save_path(save_path)
	_new_game()
	for _index in 2:
		_spawn_order()
	_register_current_save_profile()
	if is_instance_valid(recovery_overlay):
		recovery_overlay.queue_free()
	_refresh()
