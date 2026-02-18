# Flutter Live Trip Tracking

A Flutter application that simulates live vehicle tracking using Google Maps, incorporating polling updates, geofence alerts, and ETA display.

## Setup Instructions

1. **Clone the repository**.
2. **Add Google Maps API Key**:
   - **Android**: Open `android/app/src/main/AndroidManifest.xml` and replace `YOUR_API_KEY_HERE` with your actual API key.
   - **iOS**: Open `ios/Runner/AppDelegate.swift` and replace `YOUR_API_KEY_HERE` with your actual API key.
   - Ensure the API key has **Maps SDK for Android** and **Maps SDK for iOS** enabled in Google Cloud Console.
3. **Install Dependencies**:
   ```bash
   flutter pub get
   ```
4. **Run the App**:
   ```bash
   flutter run
   ```

## Design Notes

### Architecture
The project follows a **Clean Architecture** inspired structure with **MVVM** pattern using **Provider** for state management.
- `data/`: Models, API Services (Mock), Repositories.
- `presentation/`: Screens, Widgets, Providers.

### Polling Mechanism
To ensure real-time updates without WebSockets (as per requirements), we use **Periodic Polling**:
- **Vehicle Location**: Polled every **10 seconds** (`_trackingTimer`). This updates the vehicle marker on the map.
- **ETA**: Polled every **60 seconds** (`_etaTimer`). This updates the ETA display.
- **Implementation**: We use `Timer.periodic` within `TrackingProvider`. the timers are cancelled in `dispose()` to prevent memory leaks.

### Geofence Handling
- The backend (mocked in `MockApiService`) calculates distance and determines if the vehicle is within the geofence radius.
- The API returns an `isInsideGeofence` flag.
- **Alert Logic**:
    1. `TrackingProvider` checks `isInsideGeofence` on every tracking update.
    2. If true and the alert hasn't been shown yet (`!_alertShown`), it sets `_shouldShowAlert = true`.
    3. The UI (`TrackingScreen`) listens to changes. If `shouldShowAlert` is true, it triggers a `showDialog`.
    4. **Duplicate Prevention**: A local flag `_isAlertVisible` in the UI ensures only one dialog is shown at a time. Once dismissed, `markAlertAsSeen()` is called to prevent future alerts for the same session.

### Edge Cases Handled
- **Network Delays**: `isLoading` state (though mostly for initial load).
- **App Reopen**: State re-initializes and fetches fresh data.
- **Navigation/Dispose**: Timers are strictly cancelled to avoid background operations updating disposed widgets.
