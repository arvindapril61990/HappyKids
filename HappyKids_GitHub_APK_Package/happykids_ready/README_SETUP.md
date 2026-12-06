# HappyKids Firebase Flutter starter

This is a functional marketplace MVP starter, not a production-audited marketplace.

## Included
- Email/password login and registration for customer and seller roles
- Customer product catalogue, search/category filtering, cart, order placement and order history
- Seller product creation/edit/delete, photo upload, and order status controls
- Admin dashboard for users, products, and orders
- Firestore and Storage security-rule starter files
- Payment gateway intentionally not included

## 1. Create/configure Firebase
1. Create a Firebase project at https://console.firebase.google.com/
2. Add an Android app. Use the Android application ID you intend to keep (for example `com.happykids.app`).
3. In Firebase Authentication, enable Email/Password.
4. Create a Cloud Firestore database.
5. Enable Firebase Storage.
6. Install FlutterFire CLI and configure this Flutter project:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This generates `lib/firebase_options.dart`. Do not create this file manually. Select your Firebase project and Android platform.

## 2. Add files to your Flutter project
- Replace your project's `lib/main.dart` with this package's `lib/main.dart`.
- Merge dependencies from this package's `pubspec.yaml` into your existing pubspec (or replace it if this is a fresh project).
- Copy `firestore.rules` into Firebase Console > Firestore Database > Rules and publish.
- Copy `storage.rules` into Firebase Console > Storage > Rules and publish.
- Then run:

```bash
flutter pub get
flutter run
```

## 3. Make the first admin
Do NOT expose admin registration in the app.
1. Register a normal account in the app.
2. In Firebase Console > Firestore Database > `users`, open that account's document (document ID is its Firebase Auth UID).
3. Change its `role` field to `admin`.
4. Sign out and sign back in. That account will open the admin dashboard.

## Important implementation notes before public launch
- The included rules are a starter and need a security review. In particular, seller order visibility/status updates should be hardened using server-side Cloud Functions or a normalized orderItems collection; current client-side seller order filtering is a prototype convenience.
- Admin role assignment should be restricted to trusted Firebase Console/admin tooling.
- Add stronger validation, pagination, stock reservation, refunds, notifications, privacy/terms, crash reporting, backups, and abuse protection before launch.
- The MVP uses a simple address text field and pay-later order placement; no payment gateway is connected.
- Android package/application ID must match the one registered in Firebase.


## 100 sample catalogue items
After Firebase is configured, sign in using an account whose Firestore `users/{uid}` document has `role: admin`. Open the Admin dashboard and tap **Load 100 sample products**. This adds 100 sample items to Firestore with category emojis and sample pricing. Sample products are demonstration data, not real inventory. The sample catalogue seeding operation requires admin access under the supplied Firestore rules.
