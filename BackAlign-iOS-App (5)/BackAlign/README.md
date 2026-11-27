# BackAlign — Native iOS Back-Pain Physiotherapy Companion

**BackAlign** is a native iPhone app built with **SwiftUI** and Apple's on-device frameworks (**AVFoundation**, **Vision**, **Swift Charts**, **UserNotifications**, **AVSpeechSynthesizer**, and **PDFKit**) to help patients suffering from back pain perform physiotherapist-prescribed exercises safely and confidently at home.

## Key Features
- **Real-Time Posture Correction (`PostureCoachView`, `PostureAnalyzer`, `CameraManager`)**: Uses Apple's on-device `VNDetectHumanBodyPoseRequest` to detect shoulders, neck, spine, hips, knees, and ankles in real time, rendering a color-coded skeletal overlay (green = aligned, amber = adjust, red = reset), spoken voice coaching cues, haptic feedback, and hold-verified rep counting. Includes a **Simulator Demo Mode** so you can preview live tracking without a physical camera.
- **Prescribed Exercise Guidance (`HomeView`, `ExerciseDetailView`, `Exercise`)**: Includes 5 core back-rehab routines (Supine Pelvic Tilt, Glute Bridge, Bird-Dog, Cat-Cow Mobility, and Standing Neutral Spine Check) with step-by-step instructions, camera placement tips, and safety cautions.
- **Motivation & Local Reminders (`RemindersView`, `ReminderManager`, `DataStore`)**: Tracks daily streaks, weekly session goals, milestone badges, daily coaching reassurance notes, and customizable repeating `UNUserNotificationCenter` reminders.
- **Progress & Pain Tracking (`ProgressDashboardView`)**: Visualizes posture accuracy trends and pre/post-exercise pain levels (0–10 NRS) with **Swift Charts**, plus a full session log and one-tap demo history loader.
- **Share with Doctor / Physiotherapist (`DoctorShareView`, `DoctorReportGenerator`)**: Generates a structured clinical summary PDF on-device using `UIGraphicsPDFRenderer`, previews it inline with `PDFKit`, and shares it via the native iOS Share Sheet (`ShareLink`).

## Requirements & Setup
1. Open `BackAlign.xcodeproj` in **Xcode 15 or later** (macOS).
2. Select the **BackAlign** target → **Signing & Capabilities** → choose your Apple Developer Team (or Personal Team for local iPhone testing).
3. Run on a **physical iPhone (iOS 17+)** for live camera + Vision posture tracking, or run on the **iOS Simulator** where **Demo Mode** automatically enables simulated real-time pose tracking.
4. *(Optional)* In the **Progress** tab, tap the `•••` menu → **Load Demo Rehab History** to immediately populate charts and test PDF report generation.

## Privacy & Clinical Disclaimer
All pose detection and posture analysis runs 100% on-device via Apple Vision—no camera video is recorded or uploaded. BackAlign is a home-exercise guidance and adherence tool and is not a substitute for clinical diagnosis or in-person medical care.
