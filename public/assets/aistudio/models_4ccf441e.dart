// ============================================================
// MODELS -- app er data kemon hoy tar structure ekhane
// 4 ta class: AppUser, Session, Resource, Pod
// toMap / fromMap = data ke save korar jonno text e convert kora
// (eta boilerplate, ei duita method ke mukhosto korar dorkar nai)
// ============================================================

// ---------- USER (account) ----------
class AppUser {
  String name;
  String email;
  String password;
  String examName; // e.g. Final Exams
  String examDate; // 'yyyy-MM-dd' format, set kora na thakle khali ''

  AppUser({
    required this.name,
    required this.email,
    required this.password,
    this.examName = 'Final Exams',
    this.examDate = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'password': password,
      'examName': examName,
      'examDate': examDate,
    };
  }

  static AppUser fromMap(Map<String, dynamic> map) {
    return AppUser(
      name: map['name'],
      email: map['email'],
      password: map['password'],
      examName: map['examName'],
      examDate: map['examDate'],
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
    return Session(title: map['title'], time: DateTime.parse(map['time']));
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
      title: map['title'],
      type: map['type'],
      content: map['content'],
      sharedBy: map['sharedBy'],
    );
  }
}

// ---------- POD (study group) ----------
class Pod {
  String name; // e.g. CSE 301 Warriors
  String course; // e.g. Database Systems
  List<String> tags; // e.g. ['Midterm Prep', 'Daily Practice']
  List<String> members; // member der email (prothom jon = leader)
  int maxMembers; // maximum koyjon member hobe
  int streak; // koto din streak
  String lastCheckIn; // last kobe check in hoyeche ('yyyy-MM-dd'), na hole ''
  List<Session> sessions;
  List<Resource> resources;

  Pod({
    required this.name,
    required this.course,
    required this.tags,
    required this.members,
    required this.maxMembers,
    this.streak = 0,
    this.lastCheckIn = '',
    required this.sessions,
    required this.resources,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'course': course,
      'tags': tags,
      'members': members,
      'maxMembers': maxMembers,
      'streak': streak,
      'lastCheckIn': lastCheckIn,
      'sessions': sessions.map((s) => s.toMap()).toList(),
      'resources': resources.map((r) => r.toMap()).toList(),
    };
  }

  static Pod fromMap(Map<String, dynamic> map) {
    List<Session> loadedSessions = [];
    for (var s in map['sessions']) {
      loadedSessions.add(Session.fromMap(s));
    }

    List<Resource> loadedResources = [];
    for (var r in map['resources']) {
      loadedResources.add(Resource.fromMap(r));
    }

    return Pod(
      name: map['name'],
      course: map['course'],
      tags: List<String>.from(map['tags']),
      members: List<String>.from(map['members']),
      maxMembers: map['maxMembers'],
      streak: map['streak'],
      lastCheckIn: map['lastCheckIn'],
      sessions: loadedSessions,
      resources: loadedResources,
    );
  }
}
