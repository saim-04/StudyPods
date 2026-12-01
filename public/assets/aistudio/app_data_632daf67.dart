import 'dart:convert';
import 'package:flutter/material.dart';
import 'models.dart';
import 'storage.dart';

// ============================================================
// APP DATA -- shob page er shared data ar kaj (function) ekhane
// Page gulo ei file er function call kore data change kore
// ============================================================

// ---------- SHARED DATA (shob page ei data dekhe) ----------
List<AppUser> users = []; // shob account
List<Pod> pods = []; // shob pod
AppUser? currentUser; // ekhon kon user login kora (null = keu na)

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
// SAVE / LOAD
// ============================================================

// Shob data save koro (kono kichu change hole eta call hoy)
void saveData() {
  Map<String, dynamic> data = {
    'users': users.map((u) => u.toMap()).toList(),
    'pods': pods.map((p) => p.toMap()).toList(),
  };
  saveToDisk(jsonEncode(data));
}

// App start hole data load koro. Kichu save kora na thakle sample data dey.
Future<void> loadData() async {
  String? text = await readFromDisk();

  if (text == null) {
    loadSeedData();
    saveData();
    return;
  }

  try {
    Map<String, dynamic> data = jsonDecode(text);

    List<AppUser> loadedUsers = [];
    for (var u in data['users']) {
      loadedUsers.add(AppUser.fromMap(u));
    }

    List<Pod> loadedPods = [];
    for (var p in data['pods']) {
      loadedPods.add(Pod.fromMap(p));
    }

    users = loadedUsers;
    pods = loadedPods;
  } catch (e) {
    // save kora data nosto hole sample data diye shuru koro
    loadSeedData();
    saveData();
  }
}

// ============================================================
// SAMPLE DATA (prothom bar app khullei ei data thake)
// Demo account: saim@university.edu / 123456
// ============================================================
void loadSeedData() {
  DateTime now = DateTime.now();
  DateTime exam = DateTime(now.year, now.month, now.day + 18);
  DateTime day1 = DateTime(now.year, now.month, now.day + 1, 18, 0);
  DateTime day2 = DateTime(now.year, now.month, now.day + 2, 18, 0);
  DateTime day3 = DateTime(now.year, now.month, now.day + 3, 20, 0);
  DateTime day4 = DateTime(now.year, now.month, now.day + 4, 17, 0);
  DateTime day5 = DateTime(now.year, now.month, now.day + 5, 16, 0);

  users = [
    AppUser(
      name: 'Saim',
      email: 'saim@university.edu',
      password: '123456',
      examName: 'Final Exams',
      examDate: dateKey(exam),
    ),
  ];

  pods = [
    // ---------- POD 1 ----------
    Pod(
      name: 'CSE 301 Warriors',
      course: 'Database Systems',
      tags: ['Midterm Prep', 'Daily Practice'],
      members: [
        'anika@studypods.demo',
        'rafi@studypods.demo',
        'saim@university.edu',
        'mim@studypods.demo',
      ],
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
          sharedBy: 'saim@university.edu',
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
        'saim@university.edu',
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
      tags: ['Contest Prep'],
      members: [
        'sadia@studypods.demo',
        'rakib@studypods.demo',
        'saim@university.edu',
        'tisha@studypods.demo',
        'arif@studypods.demo',
        'nabil@studypods.demo',
      ],
      maxMembers: 8,
      streak: 27,
      sessions: [Session(title: 'Greedy practice', time: day4)],
      resources: [],
    ),

    // ---------- POD 4 (Saim join kore nai, tai "Discover Pods" e dekhabe) ----------
    Pod(
      name: 'Network Ninjas',
      course: 'Computer Networks',
      tags: ['Midterm Prep', 'Concept Review'],
      members: ['farhan@studypods.demo', 'lamia@studypods.demo'],
      maxMembers: 6,
      streak: 8,
      sessions: [Session(title: 'Subnetting practice', time: day5)],
      resources: [],
    ),
  ];
}

// Shob data muche sample data abar ano (Login page er "Reset sample data" button)
void resetData() {
  loadSeedData();
  currentUser = null;
  saveData();
}

// ============================================================
// LOGIN / SIGN UP / LOG OUT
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

String? signUp(String name, String email, String password) {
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
  for (AppUser u in users) {
    if (u.email == cleanEmail) {
      return 'This email is already registered. Please log in.';
    }
  }

  AppUser user = AppUser(
    name: cleanName,
    email: cleanEmail,
    password: password,
  );
  users.add(user);
  currentUser = user;
  saveData();
  return null;
}

String? logIn(String email, String password) {
  String cleanEmail = email.trim().toLowerCase();

  if (cleanEmail.isEmpty || password.isEmpty) {
    return 'Please enter your email and password';
  }
  for (AppUser u in users) {
    if (u.email == cleanEmail && u.password == password) {
      currentUser = u;
      return null;
    }
  }
  return 'Wrong email or password';
}

void logOut() {
  currentUser = null;
}

// ============================================================
// POD ER KAJ (join, leave, create, streak)
// ============================================================

// Current user ei pod e ache kina
bool isJoined(Pod pod) {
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
  if (isJoined(pod)) {
    return 'You already joined this pod';
  }
  if (pod.members.length >= pod.maxMembers) {
    return 'This pod is full';
  }
  pod.members.add(currentUser!.email);
  saveData();
  return null;
}

// Pod theke ber hoye jay. Kono member na thakle pod ta delete hoye jay.
void leavePod(Pod pod) {
  pod.members.remove(currentUser!.email);
  if (pod.members.isEmpty) {
    pods.remove(pod);
  }
  saveData();
}

Pod createPod(
  String name,
  String course,
  List<String> tags,
  int maxMembers,
) {
  Pod pod = Pod(
    name: name,
    course: course,
    tags: tags,
    members: [currentUser!.email],
    maxMembers: maxMembers,
    sessions: [],
    resources: [],
  );
  pods.insert(0, pod);
  saveData();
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
}

void deleteSession(Pod pod, Session session) {
  pod.sessions.remove(session);
  saveData();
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
}

void deleteResource(Pod pod, Resource resource) {
  pod.resources.remove(resource);
  saveData();
}

// ============================================================
// EXAM COUNTDOWN
// ============================================================

// Exam er aar koto din baki. Date set kora na thakle null.
int? daysUntilExam() {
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
  currentUser!.examName = name;
  currentUser!.examDate = dateKey(date);
  saveData();
}
