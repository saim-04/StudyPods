# StudyPods — Firebase Authentication & Real-Time Cloud Firestore Sync

StudyPods is a collaborative study-group app where students can create or join study pods, schedule study sessions, share notes/links, track daily check-in streaks, and manage an exam countdown—synced in real time across devices using **Firebase Authentication** and **Cloud Firestore**.

---

## 1. Opening & Running the Project in VS Code (Flutter)

1. **Extract / Open the Folder in VS Code**
   - Open the project root folder (the folder containing `pubspec.yaml` and `lib/`) in **VS Code** (`File -> Open Folder...`).
   - Make sure the official **Flutter** and **Dart** extensions are installed in VS Code.

2. **Generate Flutter Platform Runner Folders (`android/`, `web/`)**
   - Run this once in the VS Code terminal (it will **not** overwrite `lib/`, `pubspec.yaml`, or `analysis_options.yaml`):
     ```bash
     flutter create . --platforms=android,web
     ```
   - If running on Android, copy the provisioned Firebase config file into Flutter's Android runner folder (Windows PowerShell):
     ```powershell
     Copy-Item app\google-services.json android\app\google-services.json
     ```
     And in `android\settings.gradle.kts` add `id("com.google.gms.google-services") version "4.4.2" apply false` under `plugins`, and in `android\app\build.gradle.kts` add `id("com.google.gms.google-services")` under `plugins` and set `minSdk = 23`.

3. **Install Dependencies & Run (Chrome or Android)**
   ```bash
   flutter pub get
   flutter run -d chrome
   ```
   *(Or run `flutter run` with an Android emulator/device connected, or press **F5** in VS Code using `.vscode/launch.json`.)*

4. **Enable Email/Password Sign-In in Firebase Console (One-Time Step)**
   - Your Firebase project (`gen-lang-client-0317782223`) and Cloud Firestore database (`ai-studio-android-studypod-3418724b-f9c2-459b-afbf-38aef0ef69cd`) are already provisioned and security rules (`firestore.rules`) are deployed.
   - In the [Firebase Console](https://console.firebase.google.com/project/gen-lang-client-0317782223/authentication/providers), open **Authentication → Sign-in method → Email/Password** and click **Enable** so the Flutter Login/Sign Up screens work with email + password.

5. **Demo Data for Presenting to Your Teacher**
   - **Quick Demo Login**: On the Login screen, enter **`saim@university.edu`** / **`123456`** (or click **Reset sample data** anytime to restore fresh demo records).
   - **New Accounts & Established Pods**: Brand-new accounts created via **Sign Up** start with **0 joined pods**, **0 streak days**, and an empty Exam Countdown (`Tap to set exam date`), showing the **4 established pods** (*CSE 301 Warriors*, *Os Night Owls*, *Algo Grinders*, *Network Ninjas*) under **Discover Pods**. When a user joins an existing pod, their personal streak in that pod starts from **streak 1**.

---

## 2. Firebase & API Connections Made

No third-party REST APIs or hardcoded secrets are used. All cloud communication goes through the official **Firebase SDKs** configured in `lib/firebase_options.dart` and `app/google-services.json`:

| Service | Connection / Configuration | Purpose |
| :--- | :--- | :--- |
| **Firebase Core** | `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` in `lib/main.dart` | Initializes Firebase with Project ID `gen-lang-client-0317782223` and App ID `1:621381714752:android:f83bfa3d79e5e7fea3f0a5`. |
| **Firebase Authentication** | `FirebaseAuth.instance` in `lib/firebase_service.dart` | Handles user registration (`createUserWithEmailAndPassword`), login (`signInWithEmailAndPassword`), profile display name (`updateDisplayName`), persistent login (`currentUser`), and logout (`signOut`). |
| **Cloud Firestore (Named DB)** | `FirebaseFirestore.instanceFor(app: Firebase.app(), databaseId: 'ai-studio-android-studypod-3418724b-f9c2-459b-afbf-38aef0ef69cd')` | Connects to the provisioned Firestore Enterprise database (instead of `(default)`). |
| **Real-Time Streams** | `.snapshots().listen(...)` on `/users/{uid}` and `/pods` (`isPublic == true` and `memberUids array-contains uid`) | Automatically pushes live changes (new pods, joined members, check-ins, sessions, shared resources, exam dates) to all connected users without manual refresh. |
| **Firestore Security Rules** | `/firestore.rules` (deployed to Firebase) | Zero-trust rules ensuring only signed-in users access data, user profiles are private to their owner, and only pod members can check in, add/delete sessions, or share resources. |

### Firestore Database Schema (`/firebase-blueprint.json`)
- **`/users/{userId}`** (`UserProfile`): `uid`, `name`, `email`, `examName`, `examDate`, `createdAt`, `updatedAt`
- **`/pods/{podId}`** (`StudyPod`): `ownerId`, `memberUids`, `isPublic`, `name`, `course`, `tags`, `members`, `maxMembers`, `streak`, `lastCheckIn`, `sessions`, `resources`, `createdAt`, `updatedAt`

---

## 3. Backend-to-UI Connection Map (For Explaining to Your Teacher)

| UI Screen (`lib/*.dart`) | User Action in UI | Function Called in `lib/app_data.dart` | Backend Call in `lib/firebase_service.dart` | Firebase / Local Effect |
| :--- | :--- | :--- | :--- | :--- |
| `main.dart` | App launches | `loadData()` | `FirebaseAuth.instance.currentUser` + `loadOrCreateUserProfile()` + `startListeners()` | Restores signed-in session and starts real-time Firestore streams (falls back to `storage.dart` cache if offline). |
| `login_page.dart` | Tap **Log In** | `logIn(email, password)` | `FirebaseService.signIn(...)` → `signInWithEmailAndPassword()` | Authenticates user with Firebase Auth, fetches `/users/{uid}`, and starts real-time pod listeners. |
| `login_page.dart` | Tap **Reset sample data** | `resetData()` | `FirebaseService.signOut()` | Signs out of Firebase Auth and clears local cache. |
| `signup_page.dart` | Tap **Sign Up** | `signUp(name, email, password)` | `FirebaseService.signUp(...)` → `createUserWithEmailAndPassword()` + `/users/{uid}.set(...)` + `seedStarterPodsIfNeeded()` | Creates Firebase Auth account, saves profile in Firestore, starts real-time sync, and seeds starter study pods. |
| `home_page.dart` | View Pods / Search / Switch Tabs | `myPods()`, `isJoined()`, `shownStreak()`, listens to `dataVersion` | Real-time `_publicPodsSub` & `_myPodsSub` streams | `ValueListenableBuilder(valueListenable: dataVersion)` rebuilds Pods, Schedule, and Profile automatically whenever Firestore updates. |
| `home_page.dart` & `pod_detail_page.dart` | Tap **Join Pod** / **Join** | `joinPod(pod)` | `FirebaseService.joinPod(...)` → `FieldValue.arrayUnion` + `memberStreaks.$uid = 1` | Adds user to the pod in Firestore and starts their personal pod streak at **1**. |
| `create_pod_page.dart` | Tap **Create Pod** | `createPod(name, course, tags, maxMembers)` | `FirebaseService.createPod(pod)` → `/pods/{id}.set(...)` | Creates a public pod in Firestore with server timestamps. |
| `pod_detail_page.dart` | Tap **Check In** | `checkIn(pod)` | `FirebaseService.syncPodActivity(pod)` | Updates `streak` and `lastCheckIn` in Firestore. |
| `pod_detail_page.dart` | Tap **Leave Pod** | `leavePod(pod)` | `FirebaseService.leavePod(...)` → `arrayRemove` | Removes user from pod (`memberUids` & `members`) while keeping the pod in **Discover Pods** so they can rejoin or new members can join. |
| `pod_detail_page.dart` | Delete Session / Resource | `deleteSession()`, `deleteResource()` | `FirebaseService.syncPodActivity(pod)` | Syncs updated `sessions` or `resources` array to Firestore. |
| `add_session_page.dart` | Tap **Save Session** | `addSession(pod, title, time)` | `FirebaseService.syncPodActivity(pod)` | Appends session `{title, time}` and syncs to Firestore. |
| `add_resource_page.dart` | Tap **Share** | `addResource(pod, title, type, content)` | `FirebaseService.syncPodActivity(pod)` | Inserts note/link resource and syncs to Firestore. |
| `schedule_page.dart` | Edit Exam Banner | `setExam(name, date)` | `FirebaseService.updateUserExam(uid, examName, examDate)` | Updates `examName` and `examDate` in `/users/{uid}`. |
| `profile_page.dart` | Tap **Log Out** | `logOut()` | `FirebaseService.signOut()` | Cancels Firestore snapshot listeners and signs out of Firebase Auth. |

---

## 4. Complete File & Function Reference

### Backend & Configuration Files (`lib/`)
- **`lib/firebase_options.dart`**
  - `DefaultFirebaseOptions.currentPlatform`: Returns the Android `FirebaseOptions` (`apiKey`, `appId`, `messagingSenderId`, `projectId`, `storageBucket`) and stores `databaseId`.
- **`lib/firebase_service.dart`**
  - `db`: Returns `FirebaseFirestore` bound to the named database ID.
  - `signUp(...)`: Creates Firebase Auth account, sets display name, writes `/users/{uid}` document.
  - `signIn(...)`: Authenticates via Firebase Auth and loads/creates `/users/{uid}`.
  - `signOut()`: Stops all snapshot listeners and signs out of Firebase Auth.
  - `loadOrCreateUserProfile(fbUser)`: Reads `/users/{uid}` from Firestore or creates it on first login.
  - `startListeners(...)`: Attaches 3 real-time `.snapshots()` listeners (`/users/{uid}`, public pods, user's joined pods) and merges pod results.
  - `stopListeners()`: Cancels active Firestore stream subscriptions cleanly on sign-out.
  - `createPod(pod)`: Writes a new `/pods/{id}` document to Firestore.
  - `joinPod(pod, uid, email)`: Atomically adds `uid` and `email` via `FieldValue.arrayUnion`.
  - `leavePod(pod, uid, email)`: Removes `uid` and `email` via `FieldValue.arrayRemove`, keeping the public pod discoverable for rejoining or new members.
  - `syncPodActivity(pod)`: Pushes updated `streak`, `lastCheckIn`, `sessions`, and `resources` to `/pods/{id}`.
  - `updateUserExam(uid, examName, examDate)`: Updates exam countdown fields in `/users/{uid}`.
  - `_friendlyAuthError(e)`: Translates `FirebaseAuthException` error codes into readable UI messages.
- **`lib/models.dart`**
  - `AppUser` (`toMap`, `fromMap`, `fromFirestoreMap`): User account and exam countdown model.
  - `Session` (`toMap`, `fromMap`): Study session title + ISO timestamp model.
  - `Resource` (`toMap`, `fromMap`): Shared note or link model.
  - `Pod` (`toMap`, `fromMap`, `fromFirestoreDoc`): Study pod model including Firestore metadata (`id`, `ownerId`, `memberUids`, `isPublic`, `updatedAtMillis`).
- **`lib/storage.dart`**
  - `readFromDisk()` / `saveToDisk(text)`: Reads and writes JSON cache to `SharedPreferences` for offline fallback.
- **`lib/app_data.dart`**
  - Shared state: `users`, `pods`, `currentUser`, `dataVersion` (`ValueNotifier<int>`).
  - Helpers: `showMessage`, `two`, `dateKey`, `todayKey`, `yesterdayKey`, `formatTime`, `formatDay`, `monthName`, `displayName`, `initialOf`.
  - Auth & Lifecycle: `loadData`, `saveData`, `_startRealtimeSync`, `seedStarterPodsIfNeeded`, `resetData`, `isValidEmail`, `signUp`, `logIn`, `logOut`.
  - Pod & Study Logic: `isJoined`, `myPods`, `joinPod`, `leavePod`, `createPod`, `shownStreak`, `checkedInToday`, `checkIn`, `combinedStreak`, `upcomingSessions`, `allUpcomingSessions`, `addSession`, `deleteSession`, `addResource`, `deleteResource`, `daysUntilExam`, `setExam`.

### UI Files (`lib/`)
- **`lib/main.dart`**: `main()` (initializes Firebase and loads session), `StudyPodsApp` (launches `HomePage` if logged in, otherwise `LoginPage`).
- **`lib/colors.dart`**: Shared color constants (`primaryColor`, `cardColor`, `backgroundColor`, `textColor`, `mutedTextColor`, `tagBgColor`, `inputColor`, `statCardColor`, `errorColor`).
- **`lib/login_page.dart`**: `LoginPage` (`doLogin`, `build`) — email/password login form, navigation to `SignUpPage` and `HomePage`.
- **`lib/signup_page.dart`**: `SignUpPage` (`doSignUp`, `build`) — registration form creating Firebase Auth + Firestore user profile.
- **`lib/home_page.dart`**: `HomePage` (`matchesSearch`, `build`, `podsList`, `podCard`, `joinButton`, `tagChip`) — 3-tab shell (`Pods`, `Schedule`, `Profile`), search filter, `Discover Pods`, and `New Pod` FAB.
- **`lib/pod_detail_page.dart`**: `PodDetailPage` (`joinBanner`, `sessionsTab`, `checkInButton`, `sessionRow`, `membersTab`, `memberRow`, `smallLabel`, `confirmLeave`, `resourcesTab`, `resourceRow`, `showResource`) — 3-tab pod workspace.
- **`lib/schedule_page.dart`**: `SchedulePage` (`examText`, `editExam`, `build`, `sessionCard`, `statBox`) — exam countdown banner, cross-pod upcoming sessions, and streak summary.
- **`lib/profile_page.dart`**: `ProfilePage` (`build`, `statBox`, `streakRow`) — user profile card, streaks by pod, and log out.
- **`lib/create_pod_page.dart`**: `CreatePodPage` (`doCreate`, `build`, `goalChip`) — pod creation form with course dropdown (including `Other (Custom Course)` custom text input), goal chips, and max-members slider.
- **`lib/add_session_page.dart`**: `AddSessionPage` (`pickDate`, `pickTime`, `doSave`, `build`) — date/time picker form to schedule a study session.
- **`lib/add_resource_page.dart`**: `AddResourcePage` (`doShare`, `build`, `typeChip`) — note/link sharing form.

### Firebase Security & Native Android Preview Files
- **`firestore.rules` & `firebase-blueprint.json`**: Zero-trust Cloud Firestore rules and entity schema definitions.
- **`firestore.test.js` & `firebase.json`**: Automated security rules test suite and single-database emulator config.
- **`app/src/main/java/com/example/...`**: Native Jetpack Compose Android companion implementation (`MainActivity.kt`, `AuthScreen.kt`, `StudyPodsScreens.kt`, `StudyPodsViewModel.kt`, `StudyPodsRepository.kt`, `StudyPodsModels.kt`, `AuthHelper.kt`, `FirestoreErrorHandler.kt`) used by AI Studio's Android build preview.
