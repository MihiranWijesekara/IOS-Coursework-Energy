# EnergyLens — Sri Lankan Household Electricity Intelligence

**Module:** NIBM BSCCOMP25.1P (2026) iOS Mobile Application Development Coursework  
**Targets:** `ios-final-coursework` (iPhone & iPad, iOS 18.0+) · `EnergyLensWidgetExtension` (WidgetKit + AppIntents) · `ios-final-courseworkTests` (Swift Testing)

---

## Key Capabilities & Architecture

- **Protocol-Oriented MVVM (`View` → `@Observable @MainActor ViewModel` → `Protocols/` → `CoreDataStack`):**
  - Clean separation of UI, state, and services for deterministic in-memory unit testing.
  - Genuine **Core Data** (`NSPersistentContainer` + `EnergyLens.xcdatamodeld`) strictly scoped per authenticated `userEmail` (`CDUser`, `CDElectricityBill`, `CDAppliance`, `CDSavingsScenario`, `CDPrediction`, `CDNotificationItem`, `CDWeatherCache`).
- **On-Device Vision OCR & Sri Lankan Bill Parser (`BillTextRecognitionService`):**
  - `VisionKit` (`VNDocumentCameraViewController`) for physical camera scanning + `ImageRenderer` sample CEB/LECO bill presets for instant real-OCR testing on Simulator.
  - Two-pass `CoreImage` preprocessing (`CIColorControls` + `CISharpenLuminance`), `VNRecognizeTextRequest` (`usesLanguageCorrection = false`), multi-column row grouping, OCR character disambiguation, credit balance (`-Rs.` / `CR`) support, and 6-rule `Decimal` financial reconciliation.
- **On-Device Core ML Forecasting & Progressive CEB Tariff Engine:**
  - Asynchronous `EnergyBillPredictor.mlmodel` tabular regression (`historicalAvgKWh`, `applianceMonthlyKWh`, `temperatureC`, `humidityPercent`, `occupants`) trained on a 240-row dataset (`Docs/TrainingData/energy_training_data.csv`).
  - Progressive Sri Lankan CEB Domestic D-1/D-2 slab calculator (`CEBTariffCalculator`) with `60 / 90 / 180 kWh` tariff cliff insights and Apple `Charts` visualizations.
- **External REST APIs & Hardware Sensors (LO3 & LO4):**
  - **Open-Meteo Geocoding & Forecast API** (`WeatherService`) with `CoreLocation` GPS town detection (`LocationService`) and Core Data offline caching.
  - **Firebase Auth & Cloud Firestore REST API** (`FirebaseRESTService`) with `KeychainService`-backed Bearer tokens and bidirectional `PATCH` + `GET` sync.
  - **LocalAuthentication** (Face ID / Touch ID + Keychain-hashed PIN) and **UserNotifications** (`UNCalendarNotificationTrigger` 3-day bill due-date reminders).
- **Adaptive Multi-Device UI & Accessibility (LO1 & Component 4):**
  - Adaptive `TabView` + `NavigationStack` on iPhone and `NavigationSplitView` + 2-column `LazyVGrid` + side-by-side **Bill Image | Extracted Fields** inspector on iPad.
  - Dynamic Type, adaptive Light/Dark Mode tokens, VoiceOver labels/values/hints, and `accessibilityReduceMotion` support.

## Running Tests

Open `ios-final-coursework.xcodeproj` in Xcode 16+ and press **⌘U** to run the `ios-final-courseworkTests` **Swift Testing (`import Testing`)** suite on any iPhone or iPad Simulator (iOS 18.0+).
