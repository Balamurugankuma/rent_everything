# RentEverything 🏠

A cross-platform rental marketplace app built with **Flutter** and **Firebase**, targeting **Android** and **Web**.

---

## 📋 Table of Contents

- [Features](#features)
- [Tech Stack](#tech-stack)
- [Firestore Data Structure](#firestore-data-structure)
- [Overlap Booking Logic](#overlap-booking-logic)
- [Firebase Setup](#firebase-setup)
- [Running the App](#running-the-app)
- [Android Build](#android-apk-build)
- [Web Build & Hosting](#web-build--hosting)
- [Cloud Functions (FCM)](#cloud-functions-fcm)

---

## ✨ Features

| Feature | Description |
|---------|-------------|
| **Item Listing** | Browse rental items in a responsive grid with category filters and search |
| **Item Detail** | View full item info with hero animation |
| **Add Item (Lender)** | Form with image upload to Firebase Storage |
| **Booking (Renter)** | Date-range picker with **double-booking prevention** |
| **My Bookings** | View all bookings made |
| **FCM Notifications** | Push notification to item owner on new booking |

---

## 🛠 Tech Stack

- **Flutter** 3.x (Dart)
- **Firebase** – Firestore, Storage, Cloud Messaging, Hosting
- **go_router** – Navigation
- **provider** – State management
- **image_picker** – Camera / gallery
- **cached_network_image** – Image caching
- **google_fonts** – Inter font
- **shimmer** – Loading skeleton

---

## 🗂 Firestore Data Structure

```
Firestore Root
├── items/                          ← Collection
│   └── {itemId}/                   ← Document
│       ├── name: String
│       ├── description: String
│       ├── pricePerDay: Number
│       ├── imageUrl: String         ← Firebase Storage download URL
│       ├── available: Boolean
│       ├── ownerId: String
│       ├── ownerName: String
│       ├── ownerFcmToken: String    ← For push notifications
│       ├── category: String
│       ├── createdAt: Timestamp
│       └── bookings/               ← Subcollection
│           └── {bookingId}/        ← Document
│               ├── itemId: String
│               ├── itemName: String
│               ├── renterId: String
│               ├── renterName: String
│               ├── startDate: Timestamp
│               ├── endDate: Timestamp
│               ├── totalPrice: Number
│               └── createdAt: Timestamp
│
└── bookings_flat/                  ← Flat mirror collection (for "My Bookings" query)
    └── {bookingId}/                ← Same data as subcollection booking
```

### Why a flat `bookings_flat` collection?
Firestore does not support collection-group queries with inequality filters across parent document boundaries efficiently. The `bookings_flat` collection mirrors all bookings with `renterId` field for fast "My Bookings" queries.

---

## 🔒 Overlap Booking Logic

Implemented in [`lib/core/utils/booking_date_utils.dart`](lib/core/utils/booking_date_utils.dart) and enforced in [`lib/services/firestore_service.dart`](lib/services/firestore_service.dart).

**Algorithm:**

```
hasOverlap(newStart, newEnd, existingStart, existingEnd):
  return newStart <= existingEnd AND newEnd >= existingStart
```

**In `createBooking()`:**
1. Fetch all existing bookings for the item from Firestore.
2. For each existing booking, run the overlap check.
3. If **any** overlap is found → return an error message (booking rejected).
4. If **no** overlap → atomically write to both `items/{id}/bookings` and `bookings_flat` using a Firestore batch.

> This check runs on the **client** for demo purposes. In production, use a Firestore transaction or a Cloud Function to avoid race conditions.

---

## 🔥 Firebase Setup

### Step 1 – Create a Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click **Add project** → name it `rent-everything` → Continue
3. Disable Google Analytics (optional) → **Create project**

### Step 2 – Enable Firebase Services

In the Firebase Console for your project:

| Service | Where to enable |
|---------|----------------|
| Firestore | Build → Firestore Database → Create database (Start in **test mode**) |
| Storage | Build → Storage → Get started |
| Cloud Messaging | Already enabled by default |
| Functions | Build → Functions → Get started (requires Blaze plan) |

### Step 3 – Register Android App

1. In Project settings → **Add app** → Android
2. Package name: `com.example.rent_everything`
3. Download `google-services.json`
4. **Replace** `android/app/google-services.json` with the downloaded file

### Step 4 – Register Web App

1. In Project settings → **Add app** → Web
2. Register the app and copy the config object

### Step 5 – Generate `firebase_options.dart`

```bash
# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Run in project root (will auto-generate firebase_options.dart)
flutterfire configure
```

> Select your Firebase project and the platforms (Android, Web) when prompted.
> This will **replace** the placeholder `lib/firebase_options.dart` with real values.

### Step 6 – Update Web Service Worker

Replace the placeholder values in `web/firebase-messaging-sw.js` with your actual Firebase web config.

---

## 🚀 Running the App

```bash
# 1. Get dependencies
flutter pub get

# 2. Run on Chrome (Web)
flutter run -d chrome

# 3. Run on Android emulator / device
flutter run
```

---

## 📦 Android APK Build

```bash
# Debug APK
flutter build apk --debug

# Release APK (requires signing config)
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

---

## 🌐 Web Build & Hosting

```bash
# Build web
flutter build web --release

# Deploy to Firebase Hosting
firebase deploy --only hosting
```

---

## 🔔 Cloud Functions (FCM)

The function `onBookingCreated` in `functions/index.js` automatically sends a push notification to the item owner when a new booking is created.

```bash
# Navigate to functions directory
cd functions

# Install dependencies
npm install

# Deploy to Firebase
firebase deploy --only functions
```

> **Note:** Cloud Functions require the **Blaze (pay-as-you-go) plan**. The free Spark plan does not support deploying functions. However, the function can be tested locally with the Firebase Emulator Suite.

### Local testing with Emulator

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Start emulators
firebase emulators:start
```

---

## 📁 Project Structure

```
rent_everything/
├── lib/
│   ├── main.dart                 # Entry point + Firebase init
│   ├── firebase_options.dart     # Firebase config (auto-generated)
│   ├── app/app.dart              # Routes + MaterialApp
│   ├── core/
│   │   ├── constants/app_colors.dart
│   │   ├── theme/app_theme.dart
│   │   └── utils/booking_date_utils.dart  ← Overlap logic
│   ├── models/
│   │   ├── item_model.dart
│   │   └── booking_model.dart
│   ├── services/
│   │   ├── firestore_service.dart   ← CRUD + overlap check
│   │   ├── storage_service.dart     ← Image upload
│   │   └── fcm_service.dart         ← Push notifications
│   ├── screens/
│   │   ├── home/home_screen.dart
│   │   ├── item_detail/item_detail_screen.dart
│   │   ├── add_item/add_item_screen.dart
│   │   ├── booking/booking_screen.dart
│   │   └── my_bookings/my_bookings_screen.dart
│   └── widgets/
│       ├── item_card.dart
│       ├── custom_button.dart
│       └── app_text_field.dart
├── android/                      # Android-specific config
│   └── app/
│       ├── build.gradle.kts      # google-services plugin
│       └── google-services.json  ← Replace with yours
├── web/
│   ├── index.html                # SEO meta tags
│   └── firebase-messaging-sw.js  ← FCM service worker
├── functions/
│   ├── index.js                  # Cloud Function (FCM trigger)
│   └── package.json
├── firestore.rules
├── storage.rules
└── firebase.json
```

---

## 🔐 Security Notes

- The current Firestore and Storage rules are **open** (`allow read, write: if true`) for demo purposes.
- Before deploying to production, lock rules to authenticated users.
- The FCM server key in `fcm_service.dart` should be moved to a Cloud Function or backend.
- Use Firebase Auth to replace `'demo_user'` / `'demo_renter'` placeholders.

---

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request
