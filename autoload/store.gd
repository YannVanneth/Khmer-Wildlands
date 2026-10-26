extends Node
## In-app purchases and rewarded ads.
##
## Products (data/store.tres): the full story (Chapter 2 onwards) and a supporter pack
## (cosmetics only). What the player bought belongs to them, not to a save slot, so it is
## kept in its own file and restored from the store on start; only the per-save record of
## which ad rewards were used today goes through reset()/to_save()/from_save().
##
## Rewarded ads are always the player's choice and never needed to play: neighbours help
## gather wood after a storm, the calendar shows the week's weather, a lucky fishing day.
##
## Backends: on phones, the Google Play Billing and AdMob plugins (addons/, see
## docs/monetization.md); they are looked up by class name, so the game runs without them.
## Debug builds on desktop simulate the store; desktop releases are sold whole (all owned,
## no ads).

signal changed                                    # something was bought, restored, or an ad loaded
signal reward_earned(reward: StringName)
signal message(key: String)                       # a translation key for a short notice

const DATA: StoreData = preload("res://data/store.tres")
const PATH := "user://store.cfg"
const FAKE_PATH := "user://store_fake.cfg"
const FULL_STORY := &"full_story"
const SUPPORTER := &"supporter"
const REWARDS: Array[StringName] = [&"storm_help", &"forecast", &"fishing_luck"]
## Google's sample rewarded units: always fill, never pay. Used until real units are set.
const TEST_UNIT_ANDROID := "ca-app-pub-3940256099942544/5224354917"
const TEST_UNIT_IOS := "ca-app-pub-3940256099942544/1712485313"
const AD_RETRY := 30.0                            # seconds before retrying a failed ad load
const TEST_AD_SECONDS := 3.0                      # how long the pretend ad plays on desktop

var purchases_live := false   # a real store plugin is connected
var ads_live := false         # the AdMob plugin is present
var simulated := false        # debug desktop builds: purchases and ads are pretended
var persist := true           # tests keep purchases in memory only

var owned: Dictionary[StringName, bool] = {}
var prices: Dictionary[StringName, String] = {}   # formatted prices from the store
var silk_krama := false        # supporter perks the player switched on
var photo_frame := false
var used: Dictionary[StringName, int] = {}        # per save: reward -> game day it was earned

var _billing: Object
var _ok := 0                  # BillingClient.BillingResponseCode.OK
var _canceled := 1            # ... USER_CANCELED
var _purchased := 1           # BillingClient.PurchaseState.PURCHASED
var _pending := 2             # ... PENDING
var _inapp := 0               # BillingClient.ProductType.INAPP
var _ad: Object               # a loaded RewardedAd, ready to show
var _ad_loading := false
var _busy := false            # a simulated purchase or ad is playing
var fast_test_ads := false    # tests skip the pretend ad screen


func _ready() -> void:
	simulated = OS.is_debug_build() and not OS.has_feature("mobile")
	_load()
	if OS.has_feature("mobile"):
		_start_billing()
		_start_ads()


# --- what the player has --------------------------------------------------------

## Whether purchases can be made here at all (otherwise everything counts as owned).
func can_buy() -> bool:
	return purchases_live or simulated


func owns(product: StringName) -> bool:
	return not can_buy() or owned.get(product, false)


func supporter() -> bool:
	return owns(SUPPORTER) and can_buy()   # desktop copies are sold whole: no supporter perks to show


func price(product: StringName) -> String:
	return prices.get(product, "")


func toggle_silk_krama() -> void:
	silk_krama = not silk_krama
	_save()
	changed.emit()


func toggle_photo_frame() -> void:
	photo_frame = not photo_frame
	_save()
	changed.emit()


# --- buying ---------------------------------------------------------------------

## Starts buying `product`; the result arrives as `changed` (owned) or a `message`.
func buy(product: StringName) -> void:
	if owns(product) or _busy:
		return
	if simulated:
		_busy = true
		await get_tree().create_timer(0.3, true, false, true).timeout
		_busy = false
		_grant(product)
		message.emit("MSG_STORE_THANKS")
		return
	if not purchases_live:
		return
	if not _billing.call("is_ready"):
		_billing.call("start_connection")
		message.emit("MSG_STORE_OFFLINE")
		return
	var r: Variant = _billing.call("purchase", _store_id(product))
	if typeof(r) == TYPE_DICTIONARY and int(r.get("response_code", _ok)) != _ok:
		message.emit("MSG_STORE_FAILED")


## Asks the store again what the player owns (new phone, reinstall).
func restore() -> void:
	if simulated:
		message.emit("MSG_STORE_RESTORED")
	elif purchases_live:
		if _billing.call("is_ready"):
			_billing.call("query_purchases", _inapp)
		else:
			_billing.call("start_connection")   # queries purchases once connected


## Debug builds: forget the pretend purchases.
func reset_simulated() -> void:
	if simulated:
		owned.clear()
		silk_krama = false
		photo_frame = false
		_save()
		changed.emit()


func _grant(product: StringName) -> void:
	if owned.get(product, false):
		return
	owned[product] = true
	if product == SUPPORTER:   # put the new things on straight away
		silk_krama = true
		photo_frame = true
	_save()
	changed.emit()


func _store_id(product: StringName) -> String:
	return DATA.supporter_id if product == SUPPORTER else DATA.full_story_id


func _product(store_id: String) -> StringName:
	if store_id == DATA.full_story_id:
		return FULL_STORY
	if store_id == DATA.supporter_id:
		return SUPPORTER
	return &""


# --- rewarded ads -----------------------------------------------------------------

func ads_available() -> bool:
	return ads_live or simulated


## The reward is in effect today (the ad was watched).
func active(reward: StringName) -> bool:
	return used.get(reward, -1) == GameClock.day


## Whether to offer `reward` right now: once a day, and only when it makes sense.
func can_watch(reward: StringName) -> bool:
	if not ads_available() or active(reward):
		return false
	match reward:
		&"storm_help":   # the morning after a storm brought the branches down
			return GameClock.day > 1 and Weather.roll(GameClock.day - 1)[1]
		&"fishing_luck":
			return Inventory.has(&"fishing_rod")
	return true


## Plays a rewarded ad; `reward_earned` follows if it was watched to the end.
func watch(reward: StringName) -> void:
	if not can_watch(reward) or _busy:
		return
	if simulated:
		_busy = true
		await _play_test_ad()
		_busy = false
		_earn(reward)
		return
	if _ad == null:
		_load_ad()
		message.emit("MSG_AD_NOT_READY")
		return
	var ad := _ad
	_ad = null
	var listener := _new("OnUserEarnedRewardListener")
	if listener == null:
		return
	listener.set("on_user_earned_reward", func(_item: Variant) -> void: _earn.call_deferred(reward))
	ad.call("show", listener)
	changed.emit()
	_load_ad()   # the next one loads while this one plays


## Desktop debug builds: a stand-in for the video, so the flow can be seen without a phone.
func _play_test_ad(parent: Node = null) -> void:
	if fast_test_ads:
		await get_tree().create_timer(0.3, true, false, true).timeout
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	(parent if parent else self).add_child(layer)   # the shots tool draws it inside its viewport
	var root := ColorRect.new()
	root.color = Color("140f0b")                    # an ad covers the whole game
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = UI.theme()
	layer.add_child(root)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var pad := MarginContainer.new()   # keep the text and bar clear of the gold border
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, UI.GAP_L)
	panel.add_child(pad)
	var v := UI.vbox(UI.GAP)
	v.custom_minimum_size = Vector2(200, 0)
	pad.add_child(v)
	var title := UI.label(tr("AD_TEST_TITLE"), UI.GOLD, UI.TITLE_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	v.add_child(UI.divider(140))
	var text := UI.label(tr("AD_TEST_TEXT"), UI.CREAM, UI.SMALL_SIZE)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(text)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 5)
	bar.show_percentage = false
	bar.max_value = TEST_AD_SECONDS
	bar.add_theme_stylebox_override("fill", UI.box(UI.GOLD, UI.GOLD, 0))
	v.add_child(bar)
	var t := layer.create_tween()
	t.tween_property(bar, "value", TEST_AD_SECONDS, TEST_AD_SECONDS)
	await t.finished
	layer.queue_free()


func _earn(reward: StringName) -> void:
	used[reward] = GameClock.day
	match reward:
		&"storm_help":
			Inventory.add(&"wood", DATA.storm_help_wood)
	reward_earned.emit(reward)
	changed.emit()


func _start_ads() -> void:
	var mobile_ads := _class("MobileAds")
	if mobile_ads == null:
		return
	ads_live = true
	# Ask for consent first (UMP: required in the EEA/UK), then start the ads SDK.
	var params := _new("ConsentRequestParameters")
	var info := _class("ConsentInformation")
	var on_info := _new("OnConsentInfoUpdateListener")
	if params == null or info == null or on_info == null:
		mobile_ads.call("initialize")
		_load_ad()
		return
	on_info.set("on_consent_info_update_success", func() -> void:
		var form := _class("ConsentForm")
		var dismissed := _new("OnConsentFormDismissedListener")
		if form and dismissed and info.call("is_consent_form_available"):
			dismissed.set("on_consent_form_dismissed", func(_error: Variant) -> void:
				mobile_ads.call("initialize")
				_load_ad())
			form.call("load_and_show_consent_form_if_required", dismissed)
		else:
			mobile_ads.call("initialize")
			_load_ad())
	on_info.set("on_consent_info_update_failure", func(_error: Variant) -> void:
		mobile_ads.call("initialize")
		_load_ad())
	info.call("request_consent_info_update", params, on_info)


func _ad_unit() -> String:
	var ios := OS.has_feature("ios")
	var unit := DATA.rewarded_unit_ios if ios else DATA.rewarded_unit_android
	if DATA.test_ads or unit == "":
		return TEST_UNIT_IOS if ios else TEST_UNIT_ANDROID
	return unit


func _load_ad() -> void:
	if not ads_live or _ad_loading or _ad != null:
		return
	var loader := _new("RewardedAdLoader")
	var callback := _new("RewardedAdLoadCallback")
	var request := _new("AdRequest")
	if loader == null or callback == null or request == null:
		return
	_ad_loading = true
	callback.set("on_ad_loaded", func(ad: Object) -> void:
		_ad = ad
		_ad_loading = false
		changed.emit())
	callback.set("on_ad_failed_to_load", func(_error: Variant) -> void:
		_ad_loading = false
		get_tree().create_timer(AD_RETRY, true, false, true).timeout.connect(_load_ad))
	loader.call("load", _ad_unit(), request, callback)


# --- Google Play Billing ------------------------------------------------------------

func _start_billing() -> void:
	var script := _class("BillingClient")
	if script == null:
		push_warning("Store: no billing plugin in this build; the full story is unlocked.")
		return
	var consts := script.get_script_constant_map()
	_ok = consts.get("BillingResponseCode", {}).get("OK", _ok)
	_canceled = consts.get("BillingResponseCode", {}).get("USER_CANCELED", _canceled)
	_purchased = consts.get("PurchaseState", {}).get("PURCHASED", _purchased)
	_pending = consts.get("PurchaseState", {}).get("PENDING", _pending)
	_inapp = consts.get("ProductType", {}).get("INAPP", _inapp)
	_billing = script.new()
	if _billing is Node:
		add_child(_billing)
	_billing.connect("connected", _on_billing_connected)
	_billing.connect("query_product_details_response", _on_product_details)
	_billing.connect("query_purchases_response", _on_purchases.bind(true))
	_billing.connect("on_purchase_updated", _on_purchases.bind(false))
	purchases_live = true
	_billing.call("start_connection")


func _on_billing_connected() -> void:
	_billing.call("query_product_details", PackedStringArray([DATA.full_story_id, DATA.supporter_id]), _inapp)
	_billing.call("query_purchases", _inapp)


func _on_product_details(response: Dictionary) -> void:
	if int(response.get("response_code", -1)) != _ok:
		return
	for d: Variant in response.get("product_details", []):
		if typeof(d) != TYPE_DICTIONARY:
			continue
		var offer: Variant = d.get("one_time_purchase_offer_details", {})
		var p := _product(String(d.get("product_id", "")))
		if p != &"" and typeof(offer) == TYPE_DICTIONARY:
			prices[p] = String(offer.get("formatted_price", ""))
	changed.emit()


## Purchases from a query (the full list of what is owned) or from a purchase just made.
func _on_purchases(response: Dictionary, full_list: bool) -> void:
	var code := int(response.get("response_code", -1))
	if code != _ok:
		if not full_list:
			message.emit("" if code == _canceled else "MSG_STORE_FAILED")
		return
	var found: Dictionary[StringName, bool] = {}
	for p: Variant in response.get("purchases", []):
		if typeof(p) != TYPE_DICTIONARY:
			continue
		var state := int(p.get("purchase_state", 0))
		for id: Variant in p.get("product_ids", []):
			var product := _product(String(id))
			if product == &"":
				continue
			if state == _pending:
				if not full_list:
					message.emit("MSG_STORE_PENDING")
				continue
			if state != _purchased:
				continue
			found[product] = true
			var fresh: bool = not owned.get(product, false)
			_grant(product)
			if fresh and not full_list:
				message.emit("MSG_STORE_THANKS")
		if state == _purchased and not p.get("is_acknowledged", true):
			_billing.call("acknowledge_purchase", String(p.get("purchase_token", "")))   # or Play refunds it
	if full_list:   # refunded purchases drop out of the list
		for product: StringName in owned.keys():
			if not found.has(product):
				owned.erase(product)
		_save()
		changed.emit()


# --- plugin lookup --------------------------------------------------------------

## A script class an addon registered (class_name), or null when the addon isn't there.
func _class(class_id: String) -> Script:
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == class_id:
			return load(c["path"])
	return null


func _new(class_id: String) -> Object:
	var s := _class(class_id)
	return s.new() if s else null


# --- per save -------------------------------------------------------------------------

func reset() -> void:
	used.clear()


func to_save() -> Dictionary:
	var d := {}
	for r in used:
		d[String(r)] = used[r]
	return {"used": d}


func from_save(d: Dictionary) -> void:
	used.clear()
	var u: Variant = d.get("used", {})
	if typeof(u) == TYPE_DICTIONARY:
		for r: Variant in u:
			used[StringName(r)] = int(u[r])


# --- purchases file -------------------------------------------------------------------

func _path() -> String:
	return FAKE_PATH if simulated else PATH


func _load() -> void:
	var cfg := ConfigFile.new()
	if not persist or cfg.load(_path()) != OK:
		return
	owned.clear()
	for p: Variant in cfg.get_value("store", "owned", []):
		owned[StringName(p)] = true
	silk_krama = cfg.get_value("perks", "silk_krama", false)
	photo_frame = cfg.get_value("perks", "photo_frame", false)


## A local copy, so purchases show straight away even offline; the store's list wins.
func _save() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("store", "owned", owned.keys().map(func(p: StringName) -> String: return String(p)))
	cfg.set_value("perks", "silk_krama", silk_krama)
	cfg.set_value("perks", "photo_frame", photo_frame)
	cfg.save(_path())
