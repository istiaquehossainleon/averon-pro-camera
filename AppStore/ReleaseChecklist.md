# Averon - Pro Camera Release Checklist

Use this checklist before uploading a build to App Store Connect.

## Build Configuration

- [ ] Version is correct: `MARKETING_VERSION = 1.0`.
- [ ] Build number is correct: `CURRENT_PROJECT_VERSION = 1`.
- [ ] Bundle ID is correct: `com.istiaquehossain.averon`.
- [ ] App display name is correct: `Averon - Pro Camera`.
- [ ] Deployment target is iOS 17.0.
- [ ] Target device family is iPhone.
- [ ] App icon appears correctly on Home Screen.
- [ ] App icon has no alpha channel.
- [ ] Privacy manifest is included in the app target.
- [ ] Release archive builds with no Swift errors or warnings.
- [ ] No `print`, `debugPrint`, `NSLog`, `TODO`, or `FIXME` markers remain in shipped app code.
- [ ] Supported orientations are Portrait and Landscape Right only.

## Device Test Matrix

Test on as many real devices as available:

- [ ] iPhone 11 or similar non-Pro device
- [ ] iPhone 11 Pro or similar small display device
- [ ] iPhone 12/13/14/15/16/17 standard-size device
- [ ] iPhone Plus or Pro Max large display device
- [ ] iPhone with ultra-wide camera
- [ ] iPhone without RAW/DNG support
- [ ] iPhone with RAW/DNG support
- [ ] iPhone with Apple ProRAW support

## Functional Tests

- [ ] First launch shows camera permission explanation.
- [ ] Camera permission request works.
- [ ] Live camera preview appears.
- [ ] HEIF capture works.
- [ ] JPEG capture works.
- [ ] Save to Photos works with add-only permission.
- [ ] RAW capture works on supported devices.
- [ ] RAW selection falls back to JPEG on unsupported devices.
- [ ] ProRAW appears only on supported devices.
- [ ] Rule of Thirds guide displays correctly.
- [ ] All composition guides display correctly.
- [ ] Rotation works for guides that support it.
- [ ] Flip works for guides that support it.
- [ ] Settings opens and closes correctly.
- [ ] Guide color persists after relaunch.
- [ ] Guide opacity persists after relaunch.
- [ ] Flash Auto, On, and Off work where supported.
- [ ] Timer Off, 3 seconds, and 10 seconds work.
- [ ] Exposure compensation persists and reset works.
- [ ] White balance presets work or fall back to Auto when unsupported.
- [ ] Histogram never appears in saved photos.
- [ ] Horizon level can be shown and hidden.
- [ ] Thumbnail opens only the most recent Averon capture.
- [ ] Photo preview zoom, pan, double-tap zoom, share, and close work.

## Orientation Tests

- [ ] Portrait capture saves with correct orientation in Photos.
- [ ] Portrait capture previews correctly inside Averon.
- [ ] Landscape Right capture saves with correct orientation in Photos.
- [ ] Landscape Right capture previews correctly inside Averon.
- [ ] Landscape Left remains unsupported intentionally.

## Accessibility Tests

- [ ] VoiceOver announces camera controls clearly.
- [ ] VoiceOver announces selected states for guide, format, lens, and quick controls.
- [ ] Larger Text does not break Settings or permission screens.
- [ ] Reduce Motion keeps interactions usable without unnecessary motion.
- [ ] Buttons remain tappable with at least 44-point effective hit areas.

## App Store Connect Tasks

- [ ] Create app record.
- [ ] Upload build from Xcode Organizer.
- [ ] Add app icon through the uploaded build.
- [ ] Upload iPhone screenshots.
- [ ] Paste metadata from `AppStore/AppStoreMetadata.md`.
- [ ] Fill privacy questionnaire.
- [ ] Select `No, we do not collect data from this app`.
- [ ] Confirm price is Free.
- [ ] Confirm there are no in-app purchases.
- [ ] Add support URL.
- [ ] Host and add privacy policy URL using `AppStore/PrivacyPolicy.md`.
- [ ] Complete export compliance questionnaire.
- [ ] Complete age rating questionnaire.
- [ ] Complete any required regional compliance fields for selected App Store territories.
- [ ] Submit for review.
