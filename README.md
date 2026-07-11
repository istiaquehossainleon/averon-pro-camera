# Averon - Pro Camera

Averon - Pro Camera is a free, no-ads, no-subscription camera app focused on clean photography and professional composition guides.

## Screenshots

<table>
  <tr>
    <td align="center">
      <img src="screenshots/01-portrait-rule-of-thirds.png" alt="Averon portrait camera view with Rule of Thirds guide" width="260">
      <br>
      <sub>Rule of Thirds</sub>
    </td>
    <td align="center">
      <img src="screenshots/02-portrait-symmetry.png.png" alt="Averon portrait camera view with Symmetry guide" width="260">
      <br>
      <sub>Symmetry</sub>
    </td>
    <td align="center">
      <img src="screenshots/03-portrait-fill-the-frame.png" alt="Averon portrait camera view with Fill the Frame guide" width="260">
      <br>
      <sub>Fill the Frame</sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="screenshots/04-portrait-golden-triangles.png" alt="Averon portrait camera view with Golden Triangles guide" width="260">
      <br>
      <sub>Golden Triangles</sub>
    </td>
    <td align="center">
      <img src="screenshots/05-landscape-fibonacci-spiral.png" alt="Averon landscape camera view with Fibonacci Spiral guide" width="360">
      <br>
      <sub>Fibonacci Spiral</sub>
    </td>
    <td align="center">
      <img src="screenshots/06-landscape-rule-of-thirds.png" alt="Averon landscape camera view with Rule of Thirds guide" width="360">
      <br>
      <sub>Landscape Rule of Thirds</sub>
    </td>
  </tr>
</table>

## Logo and Branding Assets

The project includes official Averon logo files in the root `Logo/` folder.

Current implementation:

- `Logo/Averon - Pro Camera.png` is the active production source for generated raster assets.
- `Logo/Averon - Pro Camera.ai` is preserved as the editable vector source for future design/export work.
- App icon PNGs are generated in `Averon/Resources/Assets.xcassets/AppIcon.appiconset`.
- App icon exports are flattened to opaque PNGs because App Store icon assets must not contain alpha.
- The reusable in-app logo image lives in `Averon/Resources/Assets.xcassets/AveronLogo.imageset`.
- The logo appears in the camera permission onboarding screen, Settings/About card, and Credits card.

Branding guidance:

- Keep the live camera screen minimal so the brand never competes with the viewfinder.
- Use the logo on onboarding, Settings, App Store screenshots, and metadata graphics.
- Avoid a custom animated splash screen; iOS launch should stay fast and static.
- For future App Store marketing, consider exporting a transparent monochrome logo, a horizontal wordmark, and screenshot-safe light/dark variants from the `.ai` source.

## Milestone 1

This milestone creates the Xcode project, SwiftUI app entry point, folder structure, and camera permission flow.

## Milestone 2

This milestone adds a live camera preview using `AVCaptureSession` and `AVCaptureVideoPreviewLayer`.

## Milestone 3

This milestone adds in-memory still-photo capture using `AVCapturePhotoOutput`.

Supported MVP capture formats:

- HEIF, using the HEVC codec when supported by the device
- JPEG, as a widely compatible fallback

Photos are not saved to the Photos library yet. Saving is intentionally reserved for Milestone 4 so capture and persistence stay easy to understand.

## Milestone 4

This milestone saves captured photos to the Photos library using add-only Photos permission.

Why add-only permission:

- Averon only needs to save new photos.
- Averon does not need to read, browse, analyze, upload, or track the user's existing library.
- This is the most privacy-friendly permission for the MVP.

## Milestone 5

This milestone adds the composition overlay engine.

The engine defines:

- The complete list of planned composition guides
- Shared guide color, opacity, rotation, and flip settings
- Reusable path primitives for lines and curves
- A SwiftUI overlay layer that sits above the live camera preview

The first visible guide is intentionally reserved for Milestone 6, where Rule of Thirds will plug into this engine.

## Milestone 6

This milestone adds the first visible composition guide: Rule of Thirds.

Rule of Thirds divides the camera preview into three equal columns and three equal rows. Photographers often place important subjects near the line intersections to create cleaner, more balanced compositions.

## Milestone 7

This milestone adds the remaining composition guides and quick guide switching.

Available guides:

- Rule of Thirds
- Symmetry
- Phi Grid
- Fibonacci Spiral
- Golden Triangles
- Leading Lines
- Fill the Frame
- Negative Space
- Left-to-Right Flow

Some directional guides support quick rotation and horizontal flipping so the composition can match the scene.

## Milestone 8

This milestone adds advanced capture format detection for RAW/DNG and Apple ProRAW, plus a safe JPEG fallback when RAW is unavailable.

Important behavior:

- HEIF remains the default recommended format.
- JPEG remains available when supported.
- RAW is always selectable so the UI can clearly communicate support status.
- RAW shows `RAW ✓ Supported` when the current camera output reports RAW pixel formats.
- RAW shows `RAW → JPEG` and `Not Supported` when RAW capture is unavailable.
- ProRAW appears only when `AVCapturePhotoOutput` reports Apple ProRAW support.
- Unsupported RAW capture never crashes and never blocks the shutter.
- If RAW is selected on an unsupported device, Averon shows a small message and captures JPEG automatically.
- RAW and ProRAW are saved as `.dng` files.

Why this approach:

- Averon uses AVFoundation feature detection at runtime.
- Averon does not hardcode iPhone model names.
- Future iPhones can gain or lose format capabilities without requiring app logic changes.
- The view model receives support status from the camera service, keeping detection out of SwiftUI views.

## Milestone 9

This milestone adds UI polish, a Settings sheet, and guide customization controls.

Settings include:

- Guide color: White or Yellow
- Guide opacity: 10% to 100%
- A live guide preview
- Capture format support status
- Averon's no-ads, no-subscription, offline-first app promise

Guide customization is stored locally with `UserDefaults`, so color and opacity stay the same after closing and reopening the app.

Why this approach:

- The camera screen stays minimal while deeper controls live in Settings.
- SwiftUI views remain lightweight and focused on presentation.
- The camera view model owns user-facing camera state.
- No accounts, cloud sync, or network services are needed.

## Milestone 10

This milestone prepares Averon for App Store submission.

Release preparation includes:

- A complete iPhone app icon asset catalog
- A privacy manifest
- App Store metadata draft
- Screenshot capture plan
- Release checklist
- Build validation

Files added:

- `Averon/Resources/Assets.xcassets`
- `Averon/Resources/PrivacyInfo.xcprivacy`
- `AppStore/AppStoreMetadata.md`
- `AppStore/ScreenshotPlan.md`
- `AppStore/ReleaseChecklist.md`

Why this approach:

- App icons belong in an asset catalog so Xcode can compile them correctly.
- Privacy information belongs in a privacy manifest so the app is ready for modern App Store review.
- Metadata and screenshot plans stay outside the app target because they help submission but should not ship inside the app.
- Real camera screenshots should be captured on a real iPhone because the simulator cannot show true camera hardware behavior.

## How to Open

Open `Averon - Pro Camera.xcodeproj` in Xcode.

## How to Run

1. Choose an iPhone simulator or a connected iPhone.
2. Press `Command + R`.
3. The first screen explains why Averon needs camera access.
4. Tap `Allow Camera Access`.
5. On a real iPhone, confirm the camera preview appears.
6. Tap the shutter button to capture a HEIF or JPEG image.
7. Allow Photos access when iOS asks.
8. Open the Photos app and confirm the image was saved.
9. Use the guide chips to switch between every composition guide.
10. Confirm directional guides show rotate and flip controls.
11. If your iPhone supports RAW or ProRAW, select the format chip and capture a photo.
12. Tap the slider/settings button in the top-right corner.
13. Change guide color to Yellow and adjust opacity.
14. Tap `Done` and confirm the overlay updates on the camera preview.
15. Relaunch the app and confirm guide color and opacity are remembered.
16. Confirm the Averon app icon appears in Xcode under `Averon/Resources/Assets.xcassets`.
17. Review `AppStore/ReleaseChecklist.md` before archiving.
18. Capture App Store screenshots using `AppStore/ScreenshotPlan.md`.
19. Copy metadata from `AppStore/AppStoreMetadata.md` into App Store Connect.

## Phase 1 Quick Wins

This phase polishes the app after the MVP milestones.

Included improvements:

- App display name updated to `Averon - Pro Camera`
- Settings credits section
- Free forever / no ads / no subscriptions messaging
- Removed the visible milestone badge from the camera UI
- Flash modes: Auto, On, Off
- Camera timer: Off, 3 seconds, 10 seconds

Why this approach:

- Flash support uses AVFoundation feature detection through the camera service.
- Timer and flash preferences live in the camera view model and persist locally with `UserDefaults`.
- Unsupported flash controls are hidden instead of crashing or showing unusable buttons.
- The old badge area remains reserved as empty space for future camera controls.

### Phase 1 Testing

1. Run the app on a real iPhone.
2. Confirm the installed app name is `Averon - Pro Camera`.
3. Open Settings and confirm the Credits section shows the developer, organization, tagline, and free/no-ads/no-subscriptions promise.
4. Confirm no milestone/debug badge is visible on the camera screen.
5. If the device supports flash, tap the flash button and cycle Auto, On, and Off.
6. If the device does not support flash, confirm the flash button is hidden and Settings says flash is unavailable.
7. Select timer `3s`, tap the shutter, and confirm the countdown appears before capture.
8. Select timer `10s`, tap the shutter, and confirm the countdown prevents extra shutter taps.
9. Capture with HEIF, JPEG, and RAW or RAW fallback while using the timer.
10. Relaunch the app and confirm flash/timer settings are remembered.

## Phase 2 Core Camera Features

This phase adds core camera controls that photographers expect during capture.

Included improvements:

- Runtime ultra-wide detection
- Native-style `0.5×` and `1×` lens switching when ultra-wide is available
- Aspect ratios: `4:3` and `16:9`
- Preview frame changes to match the selected aspect ratio
- Composition guides automatically stay inside the selected preview frame
- Saved HEIF/JPEG photos are cropped to the selected aspect ratio
- RAW/ProRAW stays available at `4:3`; when `16:9` is selected, RAW/ProRAW falls back to JPEG so the saved file matches the selected ratio
- Exposure compensation from `-2.0 EV` to `+2.0 EV`
- Exposure reset button
- Lens, aspect ratio, and exposure settings persist locally

Why this approach:

- Camera hardware support is detected with AVFoundation device discovery, not iPhone model names.
- Lens switching happens inside the camera service on the session queue so SwiftUI never mutates AVFoundation directly.
- Aspect ratio preview is handled by the SwiftUI preview container, while saved HEIF/JPEG files are center-cropped before saving.
- RAW/DNG files are not destructively cropped because RAW data is sensor-native; Averon uses a clear JPEG fallback for `16:9`.
- Exposure uses AVFoundation exposure target bias APIs and clamps to the current camera's supported range.

### Phase 2 Testing

1. Run the app on a real iPhone.
2. On a device with ultra-wide, confirm `0.5×` and `1×` appear above the shutter.
3. Tap `0.5×`, confirm the preview widens, then tap `1×` to return to the main camera.
4. On a device without ultra-wide, confirm the `0.5×` button is hidden.
5. Switch between `4:3` and `16:9`; confirm the live preview frame changes shape.
6. Turn on Rule of Thirds or another guide and confirm the guide stays inside the visible preview frame.
7. Capture HEIF/JPEG at `4:3` and `16:9`; confirm the saved photo shape matches the selected ratio.
8. Select RAW at `4:3` on a RAW-capable device and confirm RAW/DNG capture still works.
9. Select RAW at `16:9`; confirm Averon shows the JPEG fallback message and saves a `16:9` JPEG.
10. Tap `EV`, move the exposure slider darker and brighter, and confirm the preview exposure changes.
11. Tap reset and confirm exposure returns to `EV 0.0`.
12. Relaunch the app and confirm lens, aspect ratio, and exposure preferences are remembered.

## Phase 3 UX Improvements

This phase improves the camera workflow after capture and makes guide controls easier to reach.

Included improvements:

- Rotate and Flip guide controls moved to the right side of the HEIF/JPEG/RAW format row.
- The format row remains horizontally scrollable so it works on small iPhones and landscape layouts.
- The last-captured thumbnail now opens a full-screen preview.
- The preview supports pinch to zoom, drag to pan, double-tap reset, close, and share.
- The preview only uses the most recent in-memory capture and does not read the Photos library.
- RAW/DNG captures show a professional placeholder if iOS cannot render a preview, while sharing still uses the captured file data.

Why this approach:

- Rotate/Flip stay close to the capture format row without adding another stacked control row.
- The photo preview is a separate SwiftUI view so camera capture stays focused and maintainable.
- Sharing writes the most recent capture to a temporary file and shares that file directly.
- Averon avoids requesting Photos read access because the preview does not browse the library.

### Phase 3 Testing

1. Run the app on a real iPhone.
2. Select a guide that supports rotation or flip, such as Fibonacci Spiral or Golden Triangles.
3. Confirm Rotate and/or Flip appear on the right side of the HEIF/JPEG/RAW row.
4. Rotate and flip the guide; confirm the overlay changes and the format chips still scroll.
5. Rotate the device or test a smaller simulator layout; confirm the row does not overlap the shutter controls.
6. Capture a HEIF or JPEG photo.
7. Tap the bottom-left thumbnail and confirm the full-screen preview opens.
8. Pinch to zoom, drag to pan, then double-tap to reset.
9. Tap Share and confirm the iOS share sheet appears.
10. Tap Close and confirm the camera preview returns with all controls still working.
11. Capture RAW/DNG if supported and confirm the preview screen opens with a RAW placeholder or renderable preview.

## Phase 4 Professional Features

This phase adds a real-time horizon level indicator for cleaner handheld composition.

Included improvements:

- CoreMotion-based horizon level indicator
- Smooth motion filtering to reduce jitter
- Green indicator when the phone is level
- White indicator while the phone is being adjusted
- Portrait, landscape-left, landscape-right, and upside-down orientation support
- Motion updates start only while the camera preview is active and stop when the camera stops

Why this approach:

- `MotionService` owns CoreMotion so motion code stays out of SwiftUI views.
- `CameraViewModel` subscribes to motion updates and exposes simple `HorizonLevelState`.
- `HorizonLevelIndicatorView` is a reusable component that only draws state.
- The service uses low-rate device-motion updates and smoothing to avoid battery drain, jitter, and camera lag.
- Calibration is automatic: Averon treats the nearest 90-degree device orientation as level, so portrait and landscape both work without a manual calibration button.

### Phase 4 Testing

1. Run the app on a real iPhone because Simulator does not provide real motion sensor behavior.
2. Hold the phone in portrait orientation and slowly tilt left/right.
3. Confirm the horizon line rotates smoothly and turns green when level.
4. Rotate to landscape-left and repeat the tilt test.
5. Rotate to landscape-right and repeat the tilt test.
6. Move the phone quickly, then stop; confirm the indicator settles smoothly without jitter.
7. Put the app in the background and return; confirm the indicator resumes.
8. Point the phone nearly flat toward the sky/table; the indicator may hide because roll is unreliable in that position.
9. Capture photos while the indicator is visible and confirm shutter responsiveness stays normal.

## Phase 5 Camera Experience Polish

This phase makes Averon feel more intentional during everyday shooting.

Included improvements:

- Grid toggle to show/hide composition guides without forgetting the last selected guide
- Horizon level toggle to start or stop CoreMotion updates on demand
- Light haptic feedback on shutter press
- Soft haptic feedback when the phone settles perfectly level
- Persisted guide, grid, and horizon preferences using `UserDefaults`

Why this approach:

- `CameraViewModel` owns user-facing camera state so SwiftUI views stay declarative.
- `HapticFeedbackService` isolates UIKit haptics from camera and view code.
- CoreMotion updates stop when the horizon toggle is off, reducing battery use.
- The camera control row scrolls horizontally so controls remain usable on smaller iPhones.

### Phase 5 Testing

1. Run the app on a real iPhone.
2. Tap `Grid`; confirm composition guides disappear.
3. Tap `Grid Off`; confirm the previous guide returns.
4. Select a different guide, quit the app, relaunch, and confirm that guide is restored.
5. Tap `Level`; confirm the horizon indicator disappears and motion haptics stop.
6. Tap `Level Off`; confirm the horizon indicator returns.
7. Press the shutter and confirm a light haptic occurs.
8. Slowly level the phone and confirm one soft haptic occurs when the indicator turns green.
9. Background and reopen the app; confirm saved grid, horizon, and guide preferences persist.

Common beginner mistakes:

- Do not put `CMMotionManager`, `AVCaptureDevice`, or haptic generators directly inside SwiftUI views.
- Do not keep motion updates running when the user turns the level off.
- Do not erase the selected guide when hiding the grid; hide the overlay but remember the last guide.
- Do not run camera configuration on the main thread.

## Phase 6 Professional Camera Controls

This phase adds professional capture aids while preserving Averon's minimal viewfinder-first design.

Included improvements:

- White balance presets: Auto, Daylight, Cloudy, Tungsten, and Fluorescent
- Runtime white balance support detection with Auto fallback
- Real-time luminance histogram overlay
- Histogram toggle in Settings
- Persisted white balance mode and histogram preference

Architecture:

- `WhiteBalanceMode` and `LuminanceHistogram` are small models that describe UI-safe state.
- `WhiteBalanceService` converts presets into AVFoundation white balance gains and clamps them safely.
- `HistogramService` samples low-rate BGRA preview frames on a background queue and publishes normalized luminance bins.
- `CameraSessionService` owns all AVFoundation objects and runs camera mutations on `sessionQueue`.
- `CameraViewModel` persists preferences with `UserDefaults`, requests service changes, and exposes simple state to SwiftUI.
- `HistogramView` only renders state; it does not touch AVFoundation.

Simplification decision:

- Manual Focus and AE/AF Lock were removed after review because Averon is a composition-focused camera, not a full manual camera.
- The camera now keeps normal autofocus behavior, reducing UI clutter and decision fatigue.
- This better supports the product philosophy: "Shoot clean. Compose better. Edit later."

Focus peaking decision:

- Focus peaking is intentionally skipped.
- Edge detection requires extra real-time image analysis over preview frames, and the app already includes histogram processing.
- Skipping it keeps camera latency, battery use, and thermal behavior safer for iPhone 11 through future devices.

### Phase 6 Testing

White Balance:

1. Run on a real iPhone.
2. Open the camera and find the `WB` chip in the horizontal control row.
3. Select `Daylight`, `Cloudy`, `Tungsten`, and `Fluorescent`.
4. Point the camera at a neutral white/gray subject and confirm color temperature changes.
5. Select `Auto` and confirm the camera returns to automatic white balance.
6. On unsupported hardware, confirm only Auto is available or Averon falls back to Auto with a clear message.
7. Quit and relaunch; confirm the last supported white balance mode is restored.

Histogram:

1. Open Settings.
2. Turn on `Live Histogram`.
3. Return to the camera and point at a dark scene; confirm bars shift left.
4. Point at a bright scene; confirm bars shift right.
5. Rotate the device and confirm the histogram remains readable.
6. Capture a photo and open the preview/Photos; confirm the histogram is not saved into the image.
7. Turn `Live Histogram` off in Settings and confirm the overlay disappears.
8. Quit and relaunch; confirm the histogram preference persists.

Regression:

1. Capture HEIF and confirm it saves.
2. Capture JPEG and confirm it saves.
3. Select RAW/ProRAW or RAW fallback and confirm previous behavior still works.
4. Test Flash Auto/On/Off where supported.
5. Test Timer Off/3s/10s.
6. Adjust Exposure Compensation and reset it.
7. Toggle Horizon Level and confirm CoreMotion behavior still works.
8. Toggle Grid and switch composition guides.
9. Tap the last-photo thumbnail and verify photo preview, zoom, pan, and share still work.

Common beginner mistakes:

- Do not apply white balance gains without clamping them to `maxWhiteBalanceGain`.
- Do not draw histogram data into captured photo data; it must stay preview-only.
- Do not process every preview pixel every frame; sample efficiently on a background queue.
- Do not let SwiftUI views directly mutate `AVCaptureDevice`.

## Milestone 10 App Store Testing

Before submitting:

1. Build the app in Xcode with a real iPhone selected.
2. Confirm the app installs with the Averon icon.
3. Confirm first launch permissions still work.
4. Capture one HEIF photo.
5. Capture one JPEG photo.
6. Test RAW or RAW fallback behavior.
7. Save a photo to Photos.
8. Change guide color and opacity in Settings.
9. Relaunch and confirm settings persist.
10. Capture final App Store screenshots on a real iPhone.
11. Archive from Xcode using `Product > Archive`.
12. Upload from Organizer.

## Phase 4 App Store Readiness

This phase audits release configuration, privacy, App Store metadata, screenshots, and final cleanup without changing camera behavior.

App Store readiness files:

- `AppStore/AppStoreMetadata.md`
- `AppStore/ScreenshotPlan.md`
- `AppStore/ReleaseChecklist.md`
- `AppStore/PrivacyPolicy.md`

Release notes:

- App Store privacy answers should declare that Averon does not collect data.
- A live privacy policy URL is required before submission, even though Averon collects no data.
- App icons are opaque and include the required App Store marketing icon.
- Screenshots should prioritize the 6.9-inch iPhone display set, with 6.5-inch as the fallback required set.
- Landscape Right can be shown in screenshots, but Landscape Left remains intentionally unsupported.
- Do not use competitor names, trademarked app names, or unsupported claims in keywords or promotional metadata.

## Milestone 8 RAW Testing

Test on a real iPhone whenever possible. The simulator is useful for layout, but it does not provide real camera hardware capabilities.

### Device with RAW/DNG support

1. Run Averon on a connected iPhone that supports RAW capture.
2. Open the camera screen.
3. Confirm the RAW chip says `RAW ✓` and `Supported`.
4. Select RAW.
5. Tap the shutter.
6. Confirm the status text says the photo was captured and saved as RAW.
7. Open Photos and confirm the saved file is available as a DNG/RAW image.

### Device with Apple ProRAW support

1. Run Averon on a connected iPhone that supports Apple ProRAW.
2. Confirm the ProRAW chip appears.
3. Select ProRAW.
4. Tap the shutter.
5. Confirm Averon captures and saves a `.dng` file.

### Device without RAW/DNG support

1. Run Averon on a connected iPhone that does not report RAW pixel formats.
2. Confirm the RAW chip still appears.
3. Confirm the RAW chip says `RAW → JPEG` and `Not Supported`.
4. Select RAW.
5. Tap the shutter.
6. Confirm Averon shows: `RAW capture is not supported on this device. Averon will capture this photo as JPEG instead.`
7. Confirm the photo is captured and saved automatically as JPEG.
8. Confirm the app does not crash, freeze, or block capture.

Camera hardware features should be tested on a real iPhone. The simulator is useful for checking layout and basic app launch, but it is not a replacement for real camera testing.
