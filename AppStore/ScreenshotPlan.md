# Averon - Pro Camera Screenshot Plan

Apple requires one to ten screenshots for iPhone apps. Capture real screenshots on device whenever possible because Averon - Pro Camera is a camera app.

## Required Screenshot Set

Prioritize the 6.9-inch iPhone display set first.

Accepted sizes for the 6.9-inch display include:

- 1260 x 2736 pixels
- 2736 x 1260 pixels
- 1290 x 2796 pixels
- 2796 x 1290 pixels
- 1320 x 2868 pixels
- 2868 x 1320 pixels

If 6.9-inch screenshots are not available, provide the 6.5-inch set.

Accepted sizes for the 6.5-inch display include:

- 1284 x 2778 pixels
- 2778 x 1284 pixels
- 1242 x 2688 pixels
- 2688 x 1242 pixels

Optional extra device-specific sets can be captured for 6.3-inch and 6.1-inch devices, but App Store Connect can scale from the larger required sets.

## Recommended Screenshot Story

Use five screenshots:

1. Clean camera preview with Rule of Thirds
   - Caption: Compose cleaner photos

2. Guide selector with multiple overlays visible
   - Caption: Professional composition guides

3. Fibonacci Spiral or Golden Triangles
   - Caption: Shape stronger frames

4. Settings sheet with color and opacity controls
   - Caption: Tune your guides

5. RAW selected or RAW fallback message
   - Caption: RAW when supported, JPEG when needed

Optional sixth screenshot:

6. Landscape Right capture layout
   - Caption: Compose in landscape

## How To Capture Screenshots

1. Connect a real iPhone to your Mac.
2. Open `Averon - Pro Camera.xcodeproj` in Xcode.
3. Select the connected iPhone as the run destination.
4. Press `Command + R`.
5. Grant camera and Photos permissions.
6. Set the desired guide and format state for each screenshot.
7. Capture screenshots on the iPhone with Side Button + Volume Up.
8. AirDrop or import the screenshots to your Mac.
9. Confirm each screenshot uses an accepted App Store size before upload.
10. Capture at least one Landscape Right screenshot if you want to show landscape support in App Store Connect.

## Beginner Mistakes To Avoid

- Do not submit screenshots with private information visible.
- Do not show broken permissions, error states, or debug overlays.
- Do not use simulator screenshots for camera preview marketing if the simulator preview is blank.
- Do not include unsupported claims such as AI enhancement, cloud sync, or computational photography.
- Do not add fake UI that is not present in the app.
