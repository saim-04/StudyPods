import 'package:cloud_firestore/cloud_firestore.dart';

// ============================================================
// MODELS -- app er data kemon hoy tar structure ekhane
// 4 ta class: AppUser, Session, Resource, Pod
// toMap / fromMap = data ke save korar jonno text e convert kora
// ============================================================

// ---------- USER (account) ----------
class AppUser {
  String uid;
  String name;
  String email;
  String password;
  String examName; // e.g. Final Exams
  String examDate; // 'yyyy-MM-dd' format, set kora na thakle khali ''

  AppUser({
    this.uid = '',
    required this.name,
    required this.email,
    this.password = '',
    this.examName = 'Final Exams',
    this.examDate = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'password': password,
      'examName': examName,
      'examDate': examDate,
    };
  }

  static AppUser fromMap(Map<String, dynamic> map) {
    return AppUser(
      uid: (map['uid'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      password: (map['password'] as String?) ?? '',
      examName: (map['examName'] as String?) ?? 'Final Exams',
      examDate: (map['examDate'] as String?) ?? '',
    );
  }

  static AppUser fromFirestoreMap(
    Map<String, dynamic> map, {
    required String uid,
  }) {
    return AppUser(
      uid: uid,
      name: (map['name'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      password: '',
      examName: (map['examName'] as String?) ?? 'Final Exams',
      examDate: (map['examDate'] as String?) ?? '',
    );
  }
}

// ---------- SESSION (study session) ----------
class Session {
  String title; // e.g. Normalization recap
  DateTime time; // kobe, koTay

  Session({required this.title, required this.time});

  Map<String, dynamic> toMap() {
    return {'title': title, 'time': time.toIso8601String()};
  }

  static Session fromMap(Map<String, dynamic> map) {
    return Session(
      title: (map['title'] as String?) ?? '',
      time: DateTime.parse(map['time'] as String),
    );
  }
}

// ---------- RESOURCE (shared note ba link) ----------
class Resource {
  String title; // e.g. Normalization notes
  String type; // 'note' ba 'link'
  String content; // note er text ba link er URL
  String sharedBy; // je share korse tar email

  Resource({
    required this.title,
    required this.type,
    required this.content,
    required this.sharedBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'type': type,
      'content': content,
      'sharedBy': sharedBy,
    };
  }

  static Resource fromMap(Map<String, dynamic> map) {
    return Resource(
      title: (map['title'] as String?) ?? '',
      type: (map['type'] as String?) ?? 'note',
      content: (map['content'] as String?) ?? '',
      sharedBy: (map['sharedBy'] as String?) ?? '',
    );
  }
}

// ---------- POD (study group) ----------
class Pod {
  String id;
  String ownerId;
  List<String> memberUids;
  bool isPublic;
  String name; // e.g. CSE 301 Warriors
  String course; // e.g. Database Systems
  List<String> tags; // e.g. ['Midterm Prep', 'Daily Practice']
  List<String> members; // member der email (prothom jon = leader)
  int maxMembers; // maximum koyjon member hobe
  int streak; // koto din streak
  String lastCheckIn; // last kobe check in hoyeche ('yyyy-MM-dd'), na hole ''
  Map<String, int> memberStreaks; // prottek member er nijer streak
  Map<String, String> memberCheckIns; // prottek member er last check-in date
  List<Session> sessions;
  List<Resource> resources;
  int updatedAtMillis;

  Pod({
    this.id = '',
    this.ownerId = '',
    List<String>? memberUids,
    this.isPublic = true,
    required this.name,
    required this.course,
    required this.tags,
    required this.members,
    required this.maxMembers,
    this.streak = 0,
    this.lastCheckIn = '',
    Map<String, int>? memberStreaks,
    Map<String, String>? memberCheckIns,
    required this.sessions,
    required this.resources,
    this.updatedAtMillis = 0,
  })  : memberUids = memberUids ?? [],
        memberStreaks = memberStreaks ?? {},
        memberCheckIns = memberCheckIns ?? {};

  static Map<String, int> _parseIntMap(dynamic raw) {
    Map<String, int> result = {};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (key != null && value is num) {
          result[key.toString()] = value.toInt();
        }
      });
    }
    return result;
  }

  static Map<String, String> _parseStringMap(dynamic raw) {
    Map<String, String> result = {};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (key != null && value != null) {
          result[key.toString()] = value.toString();
        }
      });
    }
    return result;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerId': ownerId,
      'memberUids': memberUids,
      'isPublic': isPublic,
      'name': name,
      'course': course,
      'tags': tags,
      'members': members,
      'maxMembers': maxMembers,
      'streak': streak,
      'lastCheckIn': lastCheckIn,
      'memberStreaks': memberStreaks,
      'memberCheckIns': memberCheckIns,
      'sessions': sessions.map((s) => s.toMap()).toList(),
      'resources': resources.map((r) => r.toMap()).toList(),
    };
  }

  static Pod fromMap(Map<String, dynamic> map) {
    List<Session> loadedSessions = [];
    for (var s in (map['sessions'] as List? ?? [])) {
      loadedSessions.add(Session.fromMap(Map<String, dynamic>.from(s)));
    }

    List<Resource> loadedResources = [];
    for (var r in (map['resources'] as List? ?? [])) {
      loadedResources.add(Resource.fromMap(Map<String, dynamic>.from(r)));
    }

    return Pod(
      id: (map['id'] as String?) ?? '',
      ownerId: (map['ownerId'] as String?) ?? '',
      memberUids: List<String>.from(map['memberUids'] ?? []),
      isPublic: (map['isPublic'] as bool?) ?? true,
      name: (map['name'] as String?) ?? '',
      course: (map['course'] as String?) ?? '',
      tags: List<String>.from(map['tags'] ?? []),
      members: List<String>.from(map['members'] ?? []),
      maxMembers: (map['maxMembers'] as num?)?.toInt() ?? 5,
      streak: (map['streak'] as num?)?.toInt() ?? 0,
      lastCheckIn: (map['lastCheckIn'] as String?) ?? '',
      memberStreaks: _parseIntMap(map['memberStreaks']),
      memberCheckIns: _parseStringMap(map['memberCheckIns']),
      sessions: loadedSessions,
      resources: loadedResources,
    );
  }

  static Pod fromFirestoreDoc(String docId, Map<String, dynamic> map) {
    List<Session> loadedSessions = [];
    for (var s in (map['sessions'] as List? ?? [])) {
      loadedSessions.add(Session.fromMap(Map<String, dynamic>.from(s)));
    }

    List<Resource> loadedResources = [];
    for (var r in (map['resources'] as List? ?? [])) {
      loadedResources.add(Resource.fromMap(Map<String, dynamic>.from(r)));
    }

    Timestamp? updatedTs = map['updatedAt'] as Timestamp?;

    return Pod(
      id: docId,
      ownerId: (map['ownerId'] as String?) ?? '',
      memberUids: List<String>.from(map['memberUids'] ?? []),
      isPublic: (map['isPublic'] as bool?) ?? true,
      name: (map['name'] as String?) ?? '',
      course: (map['course'] as String?) ?? '',
      tags: List<String>.from(map['tags'] ?? []),
      members: List<String>.from(map['members'] ?? []),
      maxMembers: (map['maxMembers'] as num?)?.toInt() ?? 5,
      streak: (map['streak'] as num?)?.toInt() ?? 0,
      lastCheckIn: (map['lastCheckIn'] as String?) ?? '',
      memberStreaks: _parseIntMap(map['memberStreaks']),
      memberCheckIns: _parseStringMap(map['memberCheckIns']),
      sessions: loadedSessions,
      resources: loadedResources,
      updatedAtMillis: updatedTs?.millisecondsSinceEpoch ?? 0,
    );
  }
}
