# જલ્સો

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

---

### Running without Firebase

This app normally uses Firebase for authentication, Firestore, and storage.
If you haven't configured Firebase (see `lib/firebase_options.dart`), the
code will automatically switch to a **dummy mode** so you can test the
login/signup flow locally.

- On the **login screen** you will see a warning banner.
- Use the sample account `user@example.com` / `password` or sign up with any
  email/password combination; the app remembers the fake user in memory.
- Posts, feeds and other network features will be empty/no-op in dummy mode.

Configure Firebase later with `flutterfire configure` when you're ready.
