import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'firebase_service.dart';
import 'models.dart';
import 'storage.dart';

// ============================================================
// APP DATA -- shob page er shared data ar kaj (function) ekhane
// Page gulo ei file er function call kore data change kore,
// ebong Firebase Auth + Cloud Firestore er sathe real-time sync hoy.
// ============================================================

// ---------- SHARED DATA (shob page ei data dekhe) ----------
List<AppUser> users = []; // cached user profiles
List<Pod> pods = []; // real-time synced pods
AppUser? currentUser; // ekhon kon user login kora (null = keu na)

// Real-time UI rebuild notifier (Firestore update ashlei increment hoy)
final ValueNotifier<int> dataVersion = ValueNotifier<int>(0);

void _notifyListeners() {
  dataVersion.value++;
}

// Session + tar pod ek sathe (Schedule page e lage)
class SessionWithPod {
  Pod pod;
  Session session;
  SessionWithPod(this.pod, this.session);
}

// ============================================================
// SNACKBAR (niche choto message)
// ============================================================
void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

// ============================================================
// DATE / TIME HELPER
// ============================================================

// 5 ke "05" banay
String two(int n) {
  return n.toString().padLeft(2, '0');
}

// Date ke 'yyyy-MM-dd' text e banay (e.g. 2026-11-25)
String dateKey(DateTime d) {
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

String todayKey() {
  return dateKey(DateTime.now());
}

String yesterdayKey() {
  DateTime n = DateTime.now();
  return dateKey(DateTime(n.year, n.month, n.day - 1));
}

// 18:00
String formatTime(DateTime d) {
  return '${two(d.hour)}:${two(d.minute)}';
}

// Wed, 27/08
String formatDay(DateTime d) {
  List<String> days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${days[d.weekday - 1]}, ${two(d.day)}/${two(d.month)}';
}

// Aug
String monthName(int month) {
  List<String> months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[month - 1];
}

// ============================================================
// NAAM HELPER
// ============================================================

// Email theke naam ber kore. Account thakle tar naam, na thakle
// email er age er ongsho (anika@x.com -> Anika)
String displayName(String email) {
  for (AppUser u in users) {
    if (u.email == email) {
      return u.name;
    }
  }
  String part = email.split('@')[0];
  if (part.isEmpty) {
    return email;
  }
  return part[0].toUpperCase() + part.substring(1);
}

// Naam er prothom akkhor (avatar e dekhay)
String initialOf(String name) {
  if (name.isEmpty) {
    return '?';
  }
  return name[0].toUpperCase();
}

// ============================================================
// SAVE / LOAD & REAL-TIME SYNC
// ============================================================

// Local disk cache save koro (offline backup)
void saveData() {
  Map<String, dynamic> data = {
    'users': users.map((u) => u.toMap()).toList(),
    'pods': pods.map((p) => p.toMap()).toList(),
  };
  saveToDisk(jsonEncode(data));
}

void _startRealtimeSync(AppUser user) {
  currentUser = user;
  if (!users.any((u) => u.email == user.email)) {
    users.add(user);
  }
  FirebaseService.startListeners(
    uid: user.uid,
    onUserUpdated: (updatedUser) {
      currentUser = updatedUser;
      int idx = users.indexWhere((u) => u.email == updatedUser.email);
      if (idx >= 0) {
        users[idx] = updatedUser;
      } else {
        users.add(updatedUser);
      }
      saveData();
      _notifyListeners();
    },
    onPodsUpdated: (syncedPods) {
      pods = syncedPods;
      saveData();
      _notifyListeners();
    },
  );
}

// App start hole Firebase session check koro & real-time listener chalu koro
Future<void> loadData() async {
  User? fbUser = FirebaseService.auth.currentUser;
  if (fbUser != null) {
    try {
      AppUser profile = await FirebaseService.loadOrCreateUserProfile(fbUser);
      _startRealtimeSync(profile);
      return;
    } catch (_) {
      // Offline hole local cache load korbe
    }
  }

  String? text = await readFromDisk();
  if (text == null) {
    return;
  }
  try {
    Map<String, dynamic> data = jsonDecode(text);
    List<AppUser> loadedUsers = [];
    for (var u in (data['users'] as List? ?? [])) {
      loadedUsers.add(AppUser.fromMap(Map<String, dynamic>.from(u)));
    }
    List<Pod> loadedPods = [];
    for (var p in (data['pods'] as List? ?? [])) {
      loadedPods.add(Pod.fromMap(Map<String, dynamic>.from(p)));
    }
    users = loadedUsers;
    pods = loadedPods;
  } catch (_) {
    // ignore corrupt cache
  }
}

// Sample pods Firestore e seed koro (shudhu logged-in thakle)
Future<void> seedStarterPodsIfNeeded() async {
  User? fbUser = FirebaseService.auth.currentUser;
  AppUser? me = currentUser;
  if (fbUser == null || me == null) return;

  DateTime now = DateTime.now();
  DateTime day1 = DateTime(now.year, now.month, now.day + 1, 18, 0);
  DateTime day2 = DateTime(now.year, now.month, now.day + 2, 18, 0);
  DateTime day3 = DateTime(now.year, now.month, now.day + 3, 20, 0);
  DateTime day4 = DateTime(now.year, now.month, now.day + 4, 17, 0);

  List<Pod> starterPods = [
    Pod(
      name: 'CSE 301 Warriors',
      course: 'Database Systems',
      tags: ['Midterm Prep', 'Daily Practice'],
      members: [me.email],
      maxMembers: 6,
      streak: 12,
      sessions: [
        Session(title: 'Normalization recap', time: day1),
        Session(title: 'DP problem set #4', time: day2),
      ],
      resources: [
        Resource(
          title: 'ER Diagram Cheatsheet',
          type: 'note',
          content:
              'Entity = rectangle, Attribute = oval, Relationship = diamond. Remember the types: one to one, one to many, many to many.',
          sharedBy: me.email,
        ),
        Resource(
          title: '3NF vs BCNF',
          type: 'link',
          content: 'https://www.geeksforgeeks.org/normal-forms-in-dbms/',
          sharedBy: me.email,
        ),
      ],
    ),
    Pod(
      name: 'Os Night Owls',
      course: 'Operating Systems',
      tags: ['Final Exam', 'Review'],
      members: [me.email],
      maxMembers: 5,
      streak: 5,
      sessions: [Session(title: 'Deadlock deep dive', time: day3)],
      resources: [
        Resource(
          title: 'Deadlock conditions',
          type: 'note',
          content:
              'Four conditions: mutual exclusion, hold and wait, no preemption, circular wait.',
          sharedBy: me.email,
        ),
      ],
    ),
    Pod(
      name: 'Algo Grinders',
      course: 'Algorithms',
      tags: ['Contest Prep'],
      members: [me.email],
      maxMembers: 8,
      streak: 27,
      sessions: [Session(title: 'Greedy practice', time: day4)],
      resources: [],
    ),
  ];

  for (Pod pod in starterPods) {
    await FirebaseService.createPod(pod);
  }
}

// Shob local cache reset koro (Sign out kore abar shuru koro)
Future<void> resetData() async {
  await FirebaseService.signOut();
  users = [];
  pods = [];
  currentUser = null;
  saveData();
  _notifyListeners();
}

// ============================================================
// LOGIN / SIGN UP / LOG OUT (Firebase Authentication)
// Error hole error message (text) ferot dey, sob thik thakle null dey
// ============================================================

bool isValidEmail(String email) {
  int at = email.indexOf('@');
  int dot = email.lastIndexOf('.');
  return at > 0 &&
      dot > at + 1 &&
      dot < email.length - 1 &&
      !email.contains(' ');
}

Future<String?> signUp(String name, String email, String password) async {
  String cleanName = name.trim();
  String cleanEmail = email.trim().toLowerCase();

  if (cleanName.isEmpty) {
    return 'Please enter your full name';
  }
  if (!isValidEmail(cleanEmail)) {
    return 'Please enter a valid email';
  }
  if (password.length < 6) {
    return 'Password must be at least 6 characters';
  }

  final result = await FirebaseService.signUp(
    name: cleanName,
    email: cleanEmail,
    password: password,
  );
  if (result.error != null || result.user == null) {
    return result.error ?? 'Sign up failed';
  }

  _startRealtimeSync(result.user!);
  await seedStarterPodsIfNeeded();
  saveData();
  _notifyListeners();
  return null;
}

Future<String?> logIn(String email, String password) async {
  String cleanEmail = email.trim().toLowerCase();

  if (cleanEmail.isEmpty || password.isEmpty) {
    return 'Please enter your email and password';
  }

  final result = await FirebaseService.signIn(
    email: cleanEmail,
    password: password,
  );
  if (result.error != null || result.user == null) {
    return result.error ?? 'Wrong email or password';
  }

  _startRealtimeSync(result.user!);
  saveData();
  _notifyListeners();
  return null;
}

void logOut() {
  FirebaseService.signOut();
  currentUser = null;
  pods = [];
  _notifyListeners();
}

// ============================================================
// POD ER KAJ (join, leave, create, streak) -- Firestore synced
// ============================================================

// Current user ei pod e ache kina
bool isJoined(Pod pod) {
  if (currentUser == null) return false;
  if (currentUser!.uid.isNotEmpty && pod.memberUids.contains(currentUser!.uid)) {
    return true;
  }
  return pod.members.contains(currentUser!.email);
}

// Current user er join kora pod gulo
List<Pod> myPods() {
  List<Pod> result = [];
  for (Pod pod in pods) {
    if (isJoined(pod)) {
      result.add(pod);
    }
  }
  return result;
}

// Error hole message, thik thakle null
String? joinPod(Pod pod) {
  if (currentUser == null) {
    return 'Please log in first';
  }
  if (isJoined(pod)) {
    return 'You already joined this pod';
  }
  if (pod.members.length >= pod.maxMembers) {
    return 'This pod is full';
  }
  pod.members.add(currentUser!.email);
  if (currentUser!.uid.isNotEmpty && !pod.memberUids.contains(currentUser!.uid)) {
    pod.memberUids.add(currentUser!.uid);
  }
  saveData();
  _notifyListeners();
  FirebaseService.joinPod(pod, currentUser!.uid, currentUser!.email);
  return null;
}

// Pod theke ber hoye jay. Kono member na thakle pod ta delete hoye jay.
void leavePod(Pod pod) {
  if (currentUser == null) return;
  String uid = currentUser!.uid;
  String email = currentUser!.email;
  pod.members.remove(email);
  pod.memberUids.remove(uid);
  if (pod.members.isEmpty || pod.memberUids.isEmpty) {
    pods.remove(pod);
  }
  saveData();
  _notifyListeners();
  FirebaseService.leavePod(pod, uid, email);
}

Pod createPod(
  String name,
  String course,
  List<String> tags,
  int maxMembers,
) {
  String uid = currentUser?.uid ?? '';
  String email = currentUser?.email ?? '';
  Pod pod = Pod(
    ownerId: uid,
    memberUids: uid.isNotEmpty ? [uid] : [],
    isPublic: true,
    name: name,
    course: course,
    tags: tags,
    members: [email],
    maxMembers: maxMembers,
    sessions: [],
    resources: [],
  );
  pods.insert(0, pod);
  saveData();
  _notifyListeners();
  FirebaseService.createPod(pod);
  return pod;
}

// ---------- STREAK ----------

// Streak koto dekhabe. Last check in 1 diner beshi age hole streak bhenge geche (0)
int shownStreak(Pod pod) {
  if (pod.lastCheckIn == '') {
    return pod.streak;
  }
  if (pod.lastCheckIn == todayKey() || pod.lastCheckIn == yesterdayKey()) {
    return pod.streak;
  }
  return 0;
}

bool checkedInToday(Pod pod) {
  return pod.lastCheckIn == todayKey();
}

// Ajker check in. Ajke already hoyeche hole kichu hoy na.
void checkIn(Pod pod) {
  if (pod.lastCheckIn == todayKey()) {
    return;
  }
  if (pod.lastCheckIn == '' || pod.lastCheckIn == yesterdayKey()) {
    pod.streak = pod.streak + 1;
  } else {
    pod.streak = 1;
  }
  pod.lastCheckIn = todayKey();
  saveData();
  _notifyListeners();
  FirebaseService.syncPodActivity(pod);
}

// Current user er shob join kora pod er streak er jog
int combinedStreak() {
  int total = 0;
  for (Pod pod in myPods()) {
    total = total + shownStreak(pod);
  }
  return total;
}

// ============================================================
// SESSION ER KAJ
// ============================================================

// Ekta pod er age na howa session gulo (somoy onujayi)
List<Session> upcomingSessions(Pod pod) {
  List<Session> result = [];
  DateTime now = DateTime.now();
  for (Session s in pod.sessions) {
    if (s.time.isAfter(now)) {
      result.add(s);
    }
  }
  result.sort((a, b) => a.time.compareTo(b.time));
  return result;
}

// Current user er shob pod er upcoming session (Schedule page e)
List<SessionWithPod> allUpcomingSessions() {
  List<SessionWithPod> result = [];
  for (Pod pod in myPods()) {
    for (Session s in upcomingSessions(pod)) {
      result.add(SessionWithPod(pod, s));
    }
  }
  result.sort((a, b) => a.session.time.compareTo(b.session.time));
  return result;
}

void addSession(Pod pod, String title, DateTime time) {
  pod.sessions.add(Session(title: title, time: time));
  saveData();
  _notifyListeners();
  FirebaseService.syncPodActivity(pod);
}

void deleteSession(Pod pod, Session session) {
  pod.sessions.remove(session);
  saveData();
  _notifyListeners();
  FirebaseService.syncPodActivity(pod);
}

// ============================================================
// RESOURCE ER KAJ
// ============================================================

void addResource(Pod pod, String title, String type, String content) {
  pod.resources.insert(
    0,
    Resource(
      title: title,
      type: type,
      content: content,
      sharedBy: currentUser!.email,
    ),
  );
  saveData();
  _notifyListeners();
  FirebaseService.syncPodActivity(pod);
}

void deleteResource(Pod pod, Resource resource) {
  pod.resources.remove(resource);
  saveData();
  _notifyListeners();
  FirebaseService.syncPodActivity(pod);
}

// ============================================================
// EXAM COUNTDOWN
// ============================================================

// Exam er aar koto din baki. Date set kora na thakle null.
int? daysUntilExam() {
  if (currentUser == null) return null;
  String date = currentUser!.examDate;
  if (date == '') {
    return null;
  }
  DateTime exam = DateTime.parse(date);
  DateTime now = DateTime.now();
  DateTime today = DateTime(now.year, now.month, now.day);
  return (exam.difference(today).inHours / 24).round();
}

void setExam(String name, DateTime date) {
  if (currentUser == null) return;
  currentUser!.examName = name;
  currentUser!.examDate = dateKey(date);
  saveData();
  _notifyListeners();
  if (currentUser!.uid.isNotEmpty) {
    FirebaseService.updateUserExam(
      currentUser!.uid,
      currentUser!.examName,
      currentUser!.examDate,
    );
  }
}
