# Releasing Glowlapse 1.0

The smallest version that does the job: albums, the ghost camera, compare,
and the timelapse with video export. Everything stays on the phone.

## Decisions

- [x] **No backend, no accounts.** Photos never leave the phone; that is
  the pitch. Accounts and sync can come later as a paid feature if people
  ask for them.
- [x] **Name:** Glowlapse. On Play it's "Glowlapse: Progress Photos"; on
  the App Store that name was taken, so it's "Glowlapse" with "Progress
  Photos" in the subtitle.
- [x] **Bundle id:** `com.glowlapse` on both stores. Permanent once uploaded.
- [x] **Revenue:** free, with a one-time **Glowlapse Pro** unlock
  (`com.glowlapse.pro`, $6.99) from day one. Free keeps 2 albums and marks
  saved videos; Pro has unlimited albums and no mark (`ProFeature`).

## Blockers

- [x] Bundle id without an underscore (iOS refuses `com.photo_zone`).
- [x] Android release signing. The build already uses an upload key when
  `android/key.properties` exists (it is ignored by git):
  1. Make the key, once, outside the repo:
     `keytool -genkey -v -keystore ~/keys/glowlapse-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
  2. Write `android/key.properties`:
     ```
     storePassword=<the store password>
     keyPassword=<the key password>
     keyAlias=upload
     storeFile=/Users/<you>/keys/glowlapse-upload.jks
     ```
  3. Keep the `.jks` file and both passwords in a password manager. With
     Play App Signing (the default) Google holds the app's signing key, so
     a lost upload key can be reset through Play support, slowly.
- [ ] App icon: the Android launcher icons are the old Photo Zone ones.
- [x] Remove the leftover Firebase config files (they were never tracked
  after the first commits, but old commits hold them: delete the old
  Firebase project too).
- [ ] Check the share sheet's **Save Video** on a real iPhone; add
  `NSPhotoLibraryAddUsageDescription` if it asks.
- [x] Reminders are hidden for 1.0 (`Features.reminders` is off) until
  notifications send them.

## App

- [ ] Launch screen.
- [ ] Back up / restore: Android's automatic backup stops at 25 MB, so
  photos are not saved there. An export to the user's own Drive or Files.
- [ ] A one- or two-screen first run: what it does, then camera access.
- [ ] On real phones: front-camera mirroring, haptics, video export with
  50 photos, low storage.
- [x] Version 1.0.0 and a build number per upload (1 is on Play's
  internal track; bump `+N` in pubspec.yaml for every upload).
- [x] The Pro unlock in the app: paywall, Restore purchase, the album
  limit and the video mark. No server: the store keeps the purchase.
- [x] App Store Connect: the Paid Apps agreement with banking and tax,
  then an In-App Purchase, type Non-Consumable, id `com.glowlapse.pro`,
  $6.99, with a name, description and a review
  screenshot of the paywall. Submit it together with the first build.
- [x] Play Console: upload a build to internal testing first (products
  can't be made before an app has one), then Monetize > In-app products:
  id `com.glowlapse.pro`, $6.99, active. Add your account as a license
  tester to buy without being charged.
- [ ] Try the real purchase sheet on iOS: open `ios/Runner.xcworkspace`
  in Xcode and run; the scheme uses `ios/Runner/Glowlapse.storekit`, so
  buying and restoring work on the simulator with no money involved.
  (`flutter run` skips it; there the product won't load.)

## Accounts and legal

- [x] Apple Developer Program ($99 a year), Google Play Console ($25 once).
- [ ] Privacy policy page (short: nothing leaves the phone).
- [ ] Apple privacy label "Data not collected", Google Data safety form.
- [ ] Support email or page.
- [x] If paid: Apple's paid apps agreement, bank and tax in both stores.
- [ ] Google Play: a new personal account needs a 14-day closed test with
  testers before going public. Start it early.
- [ ] Trademark search for Glowlapse (USPTO and the local register), and
  the domain if a site is wanted.

## Store listing

- [ ] Screenshots: iPhone 6.9" and an Android phone.
- [ ] Subtitle, short and full description, keywords.
- [ ] Category (Health & Fitness or Photo & Video), age rating.
- [ ] TestFlight build, then App Store review (usually 1 to 3 days).

## Not in 1.0

Backend, accounts, sync, Arabic and right-to-left, Face ID lock, analytics,
iPad, landscape.
