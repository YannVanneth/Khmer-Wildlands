class_name StoreData
extends Resource
## Store products and rewarded-ad settings (data/store.tres). Product ids must match the
## one-time products created in Google Play Console (and App Store Connect later).

@export var full_story_id := "full_story"         # unlocks Chapter 2 onwards
@export var supporter_id := "supporter_pack"      # cosmetics and thanks, nothing that helps play
## AdMob rewarded ad units. Until real units are filled in, Google's test units are used.
@export var rewarded_unit_android := ""
@export var rewarded_unit_ios := ""
@export var test_ads := true                      # force Google's test units (keep on until release)
@export var storm_help_wood := 6                  # wood the neighbours bring after a storm
@export var forecast_days := 7                    # days of weather the calendar shows after an ad
@export var fishing_luck_extra := 1               # extra fish per catch on a lucky day
