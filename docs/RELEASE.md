# Releasing Glowlapse 1.0

The smallest version that does the job: albums, the ghost camera, compare,
and the timelapse with video export. Everything stays on the phone.

## Decisions

- [x] **No backend, no accounts.** Photos never leave the phone; that is
  the pitch. Accounts and sync can come later as a paid feature if people
  ask for them.
- [x] **Name:** Glowlapse, listed as "Glowlapse: Progress Photos".
- [x] **Bundle id:** `com.glowlapse` on both stores. Permanent once uploaded.
- [ ] **Revenue for 1.0:** free with Pro added in an update (fastest), free
  with a one-time Pro unlock from day one, or a subscription.

## Blockers

- [x] Bundle id without an underscore (iOS refuses `com.photo_zone`).
- [ ] Android release signing: an upload key, kept out of the repo.
- [ ] Remove the leftover `ios/Runner/GoogleService-Info.plist`.
- [ ] Check the share sheet's **Save Video** on a real iPhone; add
  `NSPhotoLibraryAddUsageDescription` if it asks.
- [ ] Reminders are offered in the album sheet (and the README) but never
  sent: build them or hide the option for 1.0.

## App

- [ ] Icon and launch screen.
- [ ] Back up / restore: Android's automatic backup stops at 25 MB, so
  photos are not saved there. An export to the user's own Drive or Files.
- [ ] A one- or two-screen first run: what it does, then camera access.
- [ ] On real phones: front-camera mirroring, haptics, video export with
  50 photos, low storage.
- [ ] Version 1.0.0 and a build number per upload.
- [ ] If Pro is in 1.0: the unlock, Restore purchases, products in both
  stores.

## Accounts and legal

- [ ] Apple Developer Program ($99 a year), Google Play Console ($25 once).
- [ ] Privacy policy page (short: nothing leaves the phone).
- [ ] Apple privacy label "Data not collected", Google Data safety form.
- [ ] Support email or page.
- [ ] If paid: Apple's paid apps agreement, bank and tax in both stores.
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
