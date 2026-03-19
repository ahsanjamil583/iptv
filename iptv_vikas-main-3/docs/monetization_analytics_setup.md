# Monetization & Analytics Setup

## Implemented in App

- Centralized AdMob service for:
  - adaptive banner ads
  - interstitial ads with 3-minute frequency cap
  - native ads with small/large templates
- RevenueCat-based premium state management
- Premium purchase screen refresh
- Firebase analytics event helpers for:
  - ad impressions/clicks
  - subscription lifecycle
  - onboarding experiment events
- Remote Config + sticky onboarding variant assignment (`a`, `b`, `c`)

## Still Required in Dashboards / Stores

### AdMob

Set production ad unit IDs using `--dart-define`:

- `ADMOB_ANDROID_BANNER_ID`
- `ADMOB_IOS_BANNER_ID`
- `ADMOB_ANDROID_INTERSTITIAL_ID`
- `ADMOB_IOS_INTERSTITIAL_ID`
- `ADMOB_ANDROID_NATIVE_ID`
- `ADMOB_IOS_NATIVE_ID`

Debug builds currently fall back to Google test IDs.

### RevenueCat

Recommended products:

- `app.monthly`
- `app.yearly`
- `app.lifetime`

The app also accepts older legacy IDs already present in this project, so rollout can be staged.

Recommended entitlement:

- `premium`

### Firebase Remote Config

Keys used by onboarding experiment:

- `onboarding_experiment_enabled` (`bool`)
- `onboarding_variant_override` (`string: auto|a|b|c`)

### Analytics Events Added

- `ad_impression`
- `ad_click`
- `subscription_started`
- `subscription_renewed`
- `subscription_cancelled`
- `subscription_restore_completed`
- `subscription_restore_failed`
- `onboarding_started`
- `onboarding_completed`
- `onboarding_skipped`
- `onboarding_preference_selected`

## QA Focus

- Verify banners appear only for non-premium users.
- Verify interstitials do not show on first app open.
- Verify interstitials do not exceed one display per 3 minutes.
- Verify native ad insertion every 8th content slot.
- Verify RevenueCat restore works across reinstall/device changes.
- Verify onboarding variants can be forced via Remote Config override.
