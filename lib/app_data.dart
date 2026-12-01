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
List<AppUser> users = []; // cached / demo user profiles
List<Pod> pods = []; // real-time synced / demo pods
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

String two(int n) {
  return n.toString().padLeft(2, '0');
}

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

String formatTime(DateTime d) {
  return '${two(d.hour)}:${two(d.minute)}';
}

String formatDay(DateTime d) {
  List<String> days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${days[d.weekday - 1]}, ${two(d.day)}/${two(d.month)}';
}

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

String initialOf(String name) {
  if (name.isEmpty) {
    return '?';
  }
  return name[0].toUpperCase();
}

// ============================================================
// SAVE / LOAD & REAL-TIME SYNC
// ============================================================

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

Future<void> loadData() async {
  try {
    User? fbUser = FirebaseService.auth.currentUser;
    if (fbUser != null) {
      AppUser profile = await FirebaseService.loadOrCreateUserProfile(fbUser);
      _startRealtimeSync(profile);
      return;
    }
  } catch (_) {
    // Offline or not initialized yet -> fall back to local cache / seed data
  }

  String? text = await readFromDisk();
  if (text == null) {
    loadSeedData();
    saveData();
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
    if (loadedUsers.isEmpty && loadedPods.isEmpty) {
      loadSeedData();
      saveData();
    } else {
      users = loadedUsers;
      pods = loadedPods;
    }
  } catch (_) {
    loadSeedData();
    saveData();
  }
}

// ============================================================
// PRESENTATION DEMO DATA
// Demo account: saim@university.edu / 123456
// ============================================================
List<Pod> buildDemoPods(String? userEmail) {
  DateTime now = DateTime.now();
  DateTime day1 = DateTime(now.year, now.month, now.day + 1, 18, 0);
  DateTime day2 = DateTime(now.year, now.month, now.day + 2, 18, 0);
  DateTime day3 = DateTime(now.year, now.month, now.day + 3, 20, 0);
  DateTime day4 = DateTime(now.year, now.month, now.day + 4, 17, 0);
  DateTime day5 = DateTime(now.year, now.month, now.day + 5, 16, 0);

  return [
    // ---------- POD 1 ----------
    Pod(
      name: 'CSE 301 Warriors',
      course: 'Database Systems',
      tags: ['Midterm Prep', 'Daily Practice'],
      members: [
        if (userEmail != null) userEmail,
        'anika@studypods.demo',
        'rafi@studypods.demo',
        'mim@studypods.demo',
      ],
      maxMembers: 6,
      streak: 12,
      sessions: [
        Session(title: 'Normalization recap', time: day1),
        Session(title: 'SQL Joins & Indexing drill', time: day2),
      ],
      resources: [
        Resource(
          title: 'ER Diagram Cheatsheet',
          type: 'note',
          content:
              'Entity = rectangle, Attribute = oval, Relationship = diamond. Remember the types: one to one, one to many, many to many.',
          sharedBy: 'anika@studypods.demo',
        ),
        Resource(
          title: 'Normalization notes',
          type: 'note',
          content:
              '1NF: no repeating groups. 2NF: no partial dependency. 3NF: no transitive dependency.',
          sharedBy: 'rafi@studypods.demo',
        ),
        Resource(
          title: '3NF vs BCNF',
          type: 'link',
          content: 'https://www.geeksforgeeks.org/normal-forms-in-dbms/',
          sharedBy: userEmail ?? 'anika@studypods.demo',
        ),
      ],
    ),

    // ---------- POD 2 ----------
    Pod(
      name: 'Os Night Owls',
      course: 'Operating Systems',
      tags: ['Final Exam', 'Review'],
      members: [
        'tanvir@studypods.demo',
        if (userEmail != null) userEmail,
        'nayeem@studypods.demo',
      ],
      maxMembers: 5,
      streak: 5,
      sessions: [Session(title: 'Deadlock deep dive', time: day3)],
      resources: [
        Resource(
          title: 'Deadlock conditions',
          type: 'note',
          content:
              'Four conditions: mutual exclusion, hold and wait, no preemption, circular wait.',
          sharedBy: 'tanvir@studypods.demo',
        ),
      ],
    ),

    // ---------- POD 3 ----------
    Pod(
      name: 'Algo Grinders',
      course: 'Algorithms',
      tags: ['Contest Prep', 'Daily Practice'],
      members: [
        'sadia@studypods.demo',
        'rakib@studypods.demo',
        if (userEmail != null) userEmail,
        'tisha@studypods.demo',
        'arif@studypods.demo',
      ],
      maxMembers: 8,
      streak: 27,
      sessions: [Session(title: 'Greedy & DP practice', time: day4)],
      resources: [
        Resource(
          title: 'Dynamic Programming Patterns',
          type: 'link',
          content: 'https://cp-algorithms.com/dynamic_programming/intro-to-dp.html',
          sharedBy: 'sadia@studypods.demo',
        ),
      ],
    ),

    // ---------- POD 4 (Discover Pods - not joined yet) ----------
    Pod(
      name: 'Network Ninjas',
      course: 'Computer Networks',
      tags: ['Midterm Prep', 'Concept Review'],
      members: ['farhan@studypods.demo', 'lamia@studypods.demo'],
      maxMembers: 6,
      streak: 8,
      sessions: [Session(title: 'Subnetting practice', time: day5)],
      resources: [
        Resource(
          title: 'OSI 7-Layer Summary',
          type: 'note',
          content:
              'Physical, Data Link, Network, Transport, Session, Presentation, Application.',
          sharedBy: 'farhan@studypods.demo',
        ),
      ],
    ),
  ];
}

void loadSeedData() {
  DateTime now = DateTime.now();
  DateTime exam = DateTime(now.year, now.month, now.day + 18);

  users = [
    AppUser(
      name: 'Saim',
      email: 'saim@university.edu',
      password: '123456',
      examName: 'Final Exams',
      examDate: dateKey(exam),
    ),
  ];

  pods = buildDemoPods('saim@university.edu');
}

// Seeds established pods to Cloud Firestore when the database has no pods yet.
// For new accounts (joinStarterPods: false), all seeded pods stay unjoined in Discover Pods.
Future<void> seedStarterPodsIfNeeded({bool joinStarterPods = false}) async {
  User? fbUser;
  try {
    fbUser = FirebaseService.auth.currentUser;
  } catch (_) {
    fbUser = null;
  }
  AppUser? me = currentUser;
  if (fbUser == null || me == null) return;

  bool exists = await FirebaseService.hasAnyPods(fbUser.uid);
  if (exists) return;

  List<Pod> demoPods = buildDemoPods(joinStarterPods ? me.email : null);
  List<String> demoUids = [
    'demo_anika',
    'demo_tanvir',
    'demo_sadia',
    'demo_farhan',
  ];
  for (int i = 0; i < demoPods.length; i++) {
    bool isDiscover = !joinStarterPods || (i == demoPods.length - 1);
    await FirebaseService.createPod(
      demoPods[i],
      isDiscoverDemo: isDiscover,
      demoMemberUid: demoUids[i % demoUids.length],
    );
  }
}

// Shob data muche sample data abar ano (Login page er "Reset sample data" button)
Future<void> resetData() async {
  await FirebaseService.signOut();
  loadSeedData();
  currentUser = null;
  saveData();
  _notifyListeners();
}

// ============================================================
// LOGIN / SIGN UP / LOG OUT (Firebase Authentication + Demo Support)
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
  await seedStarterPodsIfNeeded(joinStarterPods: false);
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

  if (result.error == null && result.user != null) {
    _startRealtimeSync(result.user!);
    await seedStarterPodsIfNeeded(
      joinStarterPods: cleanEmail == 'saim@university.edu',
    );
    saveData();
    _notifyListeners();
    return null;
  }

  // Presentation demo shortcut: saim@university.edu / 123456
  // Auto-provisions demo account in Firebase if it doesn't exist yet,
  // or falls back to local demo data if offline / Email-Password isn't enabled.
  if (cleanEmail == 'saim@university.edu' && password == '123456') {
    final created = await FirebaseService.signUp(
      name: 'Saim',
      email: cleanEmail,
      password: password,
    );
    if (created.error == null && created.user != null) {
      _startRealtimeSync(created.user!);
      await seedStarterPodsIfNeeded(joinStarterPods: true);
      saveData();
      _notifyListeners();
      return null;
    }

    if (users.isEmpty || pods.isEmpty) {
      loadSeedData();
    }
    for (AppUser u in users) {
      if (u.email == cleanEmail && u.password == password) {
        currentUser = u;
        saveData();
        _notifyListeners();
        return null;
      }
    }
  }

  return result.error ?? 'Wrong email or password';
}

void logOut() {
  FirebaseService.signOut();
  currentUser = null;
  pods = [];
  saveData();
  _notifyListeners();
}

// ============================================================
// POD ER KAJ (join, leave, create, streak) -- Firestore synced
// ============================================================

bool isJoined(Pod pod) {
  if (currentUser == null) return false;
  if (currentUser!.uid.isNotEmpty && pod.id.isNotEmpty) {
    return pod.memberUids.contains(currentUser!.uid);
  }
  return pod.members.contains(currentUser!.email);
}

List<Pod> myPods() {
  List<Pod> result = [];
  for (Pod pod in pods) {
    if (isJoined(pod)) {
      result.add(pod);
    }
  }
  return result;
}

String _userStreakKey() {
  if (currentUser == null) return '';
  return currentUser!.uid.isNotEmpty ? currentUser!.uid : currentUser!.email;
}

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
  if (!pod.members.contains(currentUser!.email)) {
    pod.members.add(currentUser!.email);
  }
  if (currentUser!.uid.isNotEmpty && !pod.memberUids.contains(currentUser!.uid)) {
    pod.memberUids.add(currentUser!.uid);
  }
  String key = _userStreakKey();
  if (key.isNotEmpty) {
    pod.memberStreaks[key] = 1;
    pod.memberCheckIns[key] = '';
  }
  saveData();
  _notifyListeners();
  FirebaseService.joinPod(pod, currentUser!.uid, currentUser!.email);
  return null;
}

void leavePod(Pod pod) {
  if (currentUser == null) return;
  String uid = currentUser!.uid;
  String email = currentUser!.email;
  pod.members.remove(email);
  pod.memberUids.remove(uid);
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
  String key = uid.isNotEmpty ? uid : email;
  Pod pod = Pod(
    ownerId: uid,
    memberUids: uid.isNotEmpty ? [uid] : [],
    isPublic: true,
    name: name,
    course: course,
    tags: tags,
    members: [email],
    maxMembers: maxMembers,
    memberStreaks: key.isNotEmpty ? {key: 0} : {},
    memberCheckIns: key.isNotEmpty ? {key: ''} : {},
    sessions: [],
    resources: [],
  );
  pods.insert(0, pod);
  saveData();
  _notifyListeners();
  FirebaseService.createPod(pod);
  return pod;
}

int shownStreak(Pod pod) {
  if (!isJoined(pod)) {
    return 0;
  }
  String key = _userStreakKey();
  int baseStreak = pod.streak;
  String baseLast = pod.lastCheckIn;
  if (key.isNotEmpty && pod.memberStreaks.containsKey(key)) {
    baseStreak = pod.memberStreaks[key]!;
    baseLast = pod.memberCheckIns[key] ?? '';
  }
  if (baseLast == '') {
    return baseStreak;
  }
  if (baseLast == todayKey() || baseLast == yesterdayKey()) {
    return baseStreak;
  }
  return 0;
}

bool checkedInToday(Pod pod) {
  String key = _userStreakKey();
  if (key.isNotEmpty && pod.memberCheckIns.containsKey(key)) {
    return pod.memberCheckIns[key] == todayKey();
  }
  return pod.lastCheckIn == todayKey();
}

void checkIn(Pod pod) {
  String key = _userStreakKey();
  String currentLast = (key.isNotEmpty && pod.memberCheckIns.containsKey(key))
      ? (pod.memberCheckIns[key] ?? '')
      : pod.lastCheckIn;
  if (currentLast == todayKey()) {
    return;
  }
  int currentVal = (key.isNotEmpty && pod.memberStreaks.containsKey(key))
      ? pod.memberStreaks[key]!
      : pod.streak;
  int nextStreak = (currentLast == '' || currentLast == yesterdayKey())
      ? currentVal + 1
      : 1;

  if (key.isNotEmpty) {
    pod.memberStreaks[key] = nextStreak;
    pod.memberCheckIns[key] = todayKey();
  }
  if (pod.streak == 0 || nextStreak > pod.streak || pod.memberUids.length <= 1) {
    pod.streak = nextStreak;
    pod.lastCheckIn = todayKey();
  }
  saveData();
  _notifyListeners();
  FirebaseService.syncPodActivity(pod);
}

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
