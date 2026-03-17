# Firebase Setup for જલ્સો (Jalso)

This app uses **Firebase** for real-time backend: **Authentication**, **Firestore** (database), and **Storage** (images/videos). All data is **yours** and **user-generated**—no third-party content APIs—so it's safe for Play Store.

---

## How to Log In and Manage Your Data

**Firebase does not have a separate "Firebase ID" or "Firebase password".**

- You use your **Google account** (Gmail + password) to sign in at the Firebase Console.
- **Console URL:** [https://console.firebase.google.com](https://console.firebase.google.com)
- Sign in with the same Google account you use for Gmail. That is your "login" to see and manage all app data (users, posts, stories, reels).

After setup, you can:
- View and edit data in **Firestore** (posts, stories, reels, users).
- View files in **Storage** (uploaded images/videos).
- Manage **Authentication** (registered users).

---

## Step-by-Step Setup

### 1. Create a Firebase project

1. Go to [https://console.firebase.google.com](https://console.firebase.google.com).
2. Sign in with your **Google account**.
3. Click **Add project** (or **Create a project**).
4. Enter a project name (e.g. `jalso-app`) and follow the steps (Google Analytics optional).
5. Click **Create project**.

### 2. Register your Android app

1. In the project overview, click the **Android** icon to add an Android app.
2. **Android package name:** must match your app. Open `android/app/build.gradle` and use `applicationId` (e.g. `com.example.jalso`).
3. **App nickname:** optional (e.g. "Jalso").
4. **Debug signing certificate:** optional for now.
5. Click **Register app**.
6. **Download `google-services.json`** and place it in:
   ```
   jalso/android/app/google-services.json
   ```
   (Create `android` inside `jalso` if your Flutter project is inside `jalso`; otherwise place inside your project’s `android/app/`.)
7. Click **Next** until you finish the wizard.

### 3. Enable Authentication (Email/Password)

1. In the left sidebar, go to **Build → Authentication**.
2. Click **Get started**.
3. Open the **Sign-in method** tab.
4. Click **Email/Password**, turn **Enable** on, then **Save**.

### 4. Create Firestore database

1. Go to **Build → Firestore Database**.
2. Click **Create database**.
3. Choose **Start in test mode** (for development). For production, switch to **production** and set security rules.
4. Pick a location (e.g. your nearest region) and **Enable**.

### 5. Enable Storage

1. Go to **Build → Storage**.
2. Click **Get started**.
3. Use **test mode** for development (or set your own rules for production).
4. Choose a location and **Done**.

### 6. Generate Flutter Firebase config

You must run this on your machine so that Firebase can link your app to the project:

1. Install FlutterFire CLI (one time):
   ```bash
   dart pub global activate flutterfire_cli
   ```
2. From your project root (the folder that contains `pubspec.yaml`), run:
   ```bash
   flutterfire configure
   ```
3. Sign in with the **same Google account** you used for the Firebase Console.
4. Select the Firebase project you created (e.g. `jalso-app`).
5. Select the platforms you use (e.g. Android, iOS).
6. The command will:
   - Create/update `lib/firebase_options.dart` with your project keys.
   - Update Android/iOS config files as needed.

After this, **do not** share `firebase_options.dart` or `google-services.json` publicly (they are in `.gitignore` by default).

### 7. Run the app

```bash
flutter pub get
flutter run
```

Sign up with a new email/password in the app. You will see that user under **Authentication** in the Firebase Console, and their data (e.g. first post) in **Firestore** and **Storage**.

---

## Summary: "ID and password" for Firebase

| What you need        | What to use                          |
|----------------------|--------------------------------------|
| Firebase Console login | Your **Google account** (Gmail + password) |
| App users (sign in)  | **Email/Password** they register in the app |

There is no separate "Firebase ID/password" for you as developer—only your **Google account** for the Console. For your app’s users, they use the **email and password they choose when signing up** in the app.

---

## Security rules (before Play Store)

Before releasing:

1. **Firestore:** Set proper rules so only authenticated users can read/write their data (and public read for feed if you want). See [Firestore security rules](https://firebase.google.com/docs/firestore/security/get-started).
2. **Storage:** Restrict who can read/write (e.g. authenticated users only). See [Storage security](https://firebase.google.com/docs/storage/security).
3. **Authentication:** Keep Email/Password enabled; add other methods only if needed.

Once Firebase is configured with `flutterfire configure` and the steps above are done, the app uses **real-time** Auth, Firestore, and Storage—no dummy or static data for production.
