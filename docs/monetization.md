# Purchases and rewarded ads

All of it lives in the `Store` autoload (`autoload/store.gd`); numbers and product ids in
`data/store.tres`.

| What | How the player gets it | Effect |
|---|---|---|
| **Full story** (`full_story`) | one-time purchase | Chapter 2, Battambang, the festivals, the epilogue. Offered when Chapter 1 ends (`scripts/ui/unlock_panel.gd`); "Not now" keeps Chapter 1 open and the offer returns the next morning. |
| **Supporter pack** (`supporter_pack`) | one-time purchase | Silk krama for Dara (`art/characters/dara_silk.png`) and a lacquer frame on photos. Cosmetic only. |
| Storm help | rewarded ad, morning panel, the morning after a storm | Neighbours bring `storm_help_wood` wood. |
| Week's weather | rewarded ad, Calendar page | Rain and storms shown for `forecast_days` days (today). |
| Lucky fishing day | rewarded ad, Fish journal page | Each catch gives `fishing_luck_extra` more fish (today). |

Rules we keep: ads are never forced, never block progress, and are once a day each; nothing
for sale makes the tax easier or buys money. Purchases belong to the player (all save
slots), stored in `user://store.cfg` and re-checked with the store on every start.

## Where it runs

| Build | Behaviour |
|---|---|
| Android with the plugins | Real Google Play Billing + AdMob |
| Android/iOS **without** the billing plugin | Everything unlocked (warning in the log), ads only if AdMob is present |
| Desktop debug (editor, tests) | Simulated store: purchases and ads succeed after 0.3 s, kept in `user://store_fake.cfg`; "Reset test purchases" on the Support page |
| Desktop release | Sold whole: everything owned, no ads, no Support page |

Saves from play-testers who are already past Chapter 1 keep playing; the offer only appears
at the end of Chapter 1.

## Setting up Android

1. **Gradle build:** Project → Install Android Build Template, then in Export → Android
   turn on `gradle_build/use_gradle_build`.
2. **Billing plugin:** download the latest release of
   [godot-google-play-billing](https://github.com/godot-sdk-integrations/godot-google-play-billing)
   (Godot 4.2+ branch), copy it to `addons/GodotGooglePlayBilling/`, enable it in
   Project Settings → Plugins. It provides the `BillingClient` class the Store looks for.
3. **AdMob plugin:** install "AdMob" by Poing Studios from the Asset Library
   ([repo](https://github.com/poingstudios/godot-admob-plugin)), enable it, then
   Project → Tools → AdMob Manager → Android → Download & Install. Put your **AdMob app id**
   in the plugin's Android settings (it goes into the manifest).
4. Check `godot --headless res://tests/parse_all.tscn` still passes with the addons in place.

## Play Console and AdMob

- Create two **one-time products** with ids `full_story` and `supporter_pack` (Monetize →
  Products → In-app products). Change `data/store.tres` if you pick other ids.
- Add testers under **License testing**; purchases only work from a build uploaded to a
  testing track (internal testing is enough) and installed from Play.
- In AdMob create a **rewarded** ad unit; put its id in `rewarded_unit_android` and set
  `test_ads = false` **only for the release build**. Until then Google's test units are used
  (clicking real ads on your own device can get the account banned).
- Set up the **GDPR message** (Privacy & messaging → European regulations) in AdMob; the
  Store shows it through the UMP consent API before ads start.

## Before release

- Privacy policy URL (Play Console → App content) that mentions AdMob and Google Play Billing.
- Data safety form: ads SDK collects device identifiers / app interactions.
- Ads declaration: "contains ads" = yes. Target audience: if under-13s are included, AdMob
  needs child-directed settings and the Families policy applies.
- iOS later: StoreKit plugin + App Tracking Transparency prompt + an iOS rewarded unit
  (`rewarded_unit_ios`). The Store already reads `OS.has_feature("ios")` for the ad unit;
  billing on iOS needs its own backend in `store.gd`.
