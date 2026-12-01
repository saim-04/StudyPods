import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'models.dart';

// ============================================================
// FIREBASE SERVICE -- Handles Firebase Authentication API &
// real-time Cloud Firestore database syncing.
// ============================================================
class FirebaseService {
  FirebaseService._();

  static FirebaseAuth get auth => FirebaseAuth.instance;

  // Uses the provisioned named Firestore database ID (never falls back to unprovisioned "(default)")
  static FirebaseFirestore get db => FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: DefaultFirebaseOptions.databaseId,
      );

  static StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _userSub;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _publicPodsSub;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _myPodsSub;

  static final Map<String, Pod> _publicPodMap = {};
  static final Map<String, Pod> _myPodMap = {};

  // ---------- AUTHENTICATION ----------

  static Future<({AppUser? user, String? error, String? code})> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      UserCredential credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? fbUser = credential.user;
      if (fbUser == null) {
        return (user: null, error: 'Could not create user account.', code: null);
      }

      await fbUser.updateDisplayName(name);

      AppUser newUser = AppUser(
        uid: fbUser.uid,
        name: name,
        email: email,
        password: '',
        examName: 'Final Exams',
        examDate: '',
      );

      await db.collection('users').doc(fbUser.uid).set({
        'uid': fbUser.uid,
        'name': name,
        'email': email,
        'examName': newUser.examName,
        'examDate': newUser.examDate,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return (user: newUser, error: null, code: null);
    } on FirebaseAuthException catch (e) {
      return (user: null, error: _friendlyAuthError(e), code: e.code);
    } catch (e) {
      return (user: null, error: 'Sign up failed: $e', code: 'unknown');
    }
  }

  static Future<({AppUser? user, String? error, String? code})> signIn({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential credential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? fbUser = credential.user;
      if (fbUser == null) {
        return (user: null, error: 'Sign in failed.', code: null);
      }

      AppUser profile = await loadOrCreateUserProfile(fbUser);
      return (user: profile, error: null, code: null);
    } on FirebaseAuthException catch (e) {
      return (user: null, error: _friendlyAuthError(e), code: e.code);
    } catch (e) {
      return (user: null, error: 'Login failed: $e', code: 'unknown');
    }
  }

  static Future<void> signOut() async {
    await stopListeners();
    try {
      await auth.signOut();
    } catch (_) {
      // ignore if Firebase not initialized in offline demo mode
    }
  }

  static Future<AppUser> loadOrCreateUserProfile(User fbUser) async {
    DocumentReference<Map<String, dynamic>> docRef =
        db.collection('users').doc(fbUser.uid);
    DocumentSnapshot<Map<String, dynamic>> snapshot = await docRef.get();

    if (snapshot.exists && snapshot.data() != null) {
      return AppUser.fromFirestoreMap(snapshot.data()!, uid: fbUser.uid);
    }

    String fallbackName = fbUser.displayName?.trim().isNotEmpty == true
        ? fbUser.displayName!.trim()
        : (fbUser.email ?? 'Student').split('@').first;
    String email = (fbUser.email ?? '').toLowerCase();

    AppUser profile = AppUser(
      uid: fbUser.uid,
      name: fallbackName,
      email: email,
      password: '',
      examName: 'Final Exams',
      examDate: '',
    );

    await docRef.set({
      'uid': fbUser.uid,
      'name': profile.name,
      'email': profile.email,
      'examName': profile.examName,
      'examDate': profile.examDate,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return profile;
  }

  static Future<bool> hasAnyPods(String uid) async {
    try {
      QuerySnapshot<Map<String, dynamic>> mine = await db
          .collection('pods')
          .where('memberUids', arrayContains: uid)
          .limit(1)
          .get();
      if (mine.docs.isNotEmpty) return true;
      QuerySnapshot<Map<String, dynamic>> pub = await db
          .collection('pods')
          .where('isPublic', isEqualTo: true)
          .limit(1)
          .get();
      return pub.docs.isNotEmpty;
    } catch (_) {
      return true;
    }
  }

  // ---------- REAL-TIME FIRESTORE LISTENERS ----------

  static void startListeners({
    required String uid,
    required void Function(AppUser user) onUserUpdated,
    required void Function(List<Pod> pods) onPodsUpdated,
  }) {
    stopListeners();

    _userSub = db.collection('users').doc(uid).snapshots().listen((snapshot) {
      Map<String, dynamic>? data = snapshot.data();
      if (snapshot.exists && data != null) {
        onUserUpdated(AppUser.fromFirestoreMap(data, uid: uid));
      }
    });

    void emitMergedPods() {
      Map<String, Pod> merged = {..._publicPodMap, ..._myPodMap};
      List<Pod> list = merged.values.toList()
        ..sort((a, b) => b.updatedAtMillis.compareTo(a.updatedAtMillis));
      onPodsUpdated(list);
    }

    _publicPodsSub = db
        .collection('pods')
        .where('isPublic', isEqualTo: true)
        .snapshots()
        .listen((snapshot) {
      _publicPodMap.clear();
      for (var doc in snapshot.docs) {
        _publicPodMap[doc.id] = Pod.fromFirestoreDoc(doc.id, doc.data());
      }
      emitMergedPods();
    });

    _myPodsSub = db
        .collection('pods')
        .where('memberUids', arrayContains: uid)
        .snapshots()
        .listen((snapshot) {
      _myPodMap.clear();
      for (var doc in snapshot.docs) {
        _myPodMap[doc.id] = Pod.fromFirestoreDoc(doc.id, doc.data());
      }
      emitMergedPods();
    });
  }

  static Future<void> stopListeners() async {
    final userSub = _userSub;
    final publicSub = _publicPodsSub;
    final mySub = _myPodsSub;
    _userSub = null;
    _publicPodsSub = null;
    _myPodsSub = null;
    _publicPodMap.clear();
    _myPodMap.clear();
    await userSub?.cancel();
    await publicSub?.cancel();
    await mySub?.cancel();
  }

  // ---------- POD & USER WRITE OPERATIONS ----------

  static Future<void> createPod(
    Pod pod, {
    bool isDiscoverDemo = false,
    String demoMemberUid = 'demo_farhan',
  }) async {
    String? uid;
    try {
      uid = auth.currentUser?.uid;
    } catch (_) {
      uid = null;
    }
    if (uid == null) return;

    DocumentReference<Map<String, dynamic>> docRef = pod.id.isNotEmpty
        ? db.collection('pods').doc(pod.id)
        : db.collection('pods').doc();
    pod.id = docRef.id;
    pod.ownerId = uid;
    List<String> targetMemberUids = isDiscoverDemo ? [demoMemberUid] : [uid];
    pod.memberUids = targetMemberUids;
    pod.isPublic = true;

    await docRef.set({
      'ownerId': uid,
      'memberUids': targetMemberUids,
      'isPublic': true,
      'name': pod.name,
      'course': pod.course,
      'tags': pod.tags,
      'members': pod.members,
      'maxMembers': pod.maxMembers,
      'streak': pod.streak,
      'lastCheckIn': pod.lastCheckIn,
      'memberStreaks': pod.memberStreaks,
      'memberCheckIns': pod.memberCheckIns,
      'sessions': pod.sessions.map((s) => s.toMap()).toList(),
      'resources': pod.resources.map((r) => r.toMap()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> joinPod(Pod pod, String uid, String email) async {
    if (pod.id.isEmpty || uid.isEmpty) return;
    await db.collection('pods').doc(pod.id).update({
      'memberUids': FieldValue.arrayUnion([uid]),
      'members': FieldValue.arrayUnion([email]),
      'memberStreaks.$uid': 1,
      'memberCheckIns.$uid': '',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> leavePod(Pod pod, String uid, String email) async {
    if (pod.id.isEmpty || uid.isEmpty) return;
    await db.collection('pods').doc(pod.id).update({
      'memberUids': FieldValue.arrayRemove([uid]),
      'members': FieldValue.arrayRemove([email]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> syncPodActivity(Pod pod) async {
    if (pod.id.isEmpty) return;
    String? uid;
    try {
      uid = auth.currentUser?.uid;
    } catch (_) {
      uid = null;
    }
    if (uid == null) return;

    Map<String, dynamic> updatePayload = {
      'streak': pod.streak,
      'lastCheckIn': pod.lastCheckIn,
      'sessions': pod.sessions.map((s) => s.toMap()).toList(),
      'resources': pod.resources.map((r) => r.toMap()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (pod.memberStreaks.containsKey(uid)) {
      updatePayload['memberStreaks.$uid'] = pod.memberStreaks[uid];
    }
    if (pod.memberCheckIns.containsKey(uid)) {
      updatePayload['memberCheckIns.$uid'] = pod.memberCheckIns[uid];
    }
    await db.collection('pods').doc(pod.id).update(updatePayload);
  }

  static Future<void> updateUserExam(
    String uid,
    String examName,
    String examDate,
  ) async {
    if (uid.isEmpty) return;
    await db.collection('users').doc(uid).update({
      'examName': examName,
      'examDate': examDate,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static String _friendlyAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password';
      case 'email-already-in-use':
        return 'This email is already registered. Please log in.';
      case 'invalid-email':
        return 'Please enter a valid email';
      case 'weak-password':
        return 'Password must be at least 6 characters';
      case 'operation-not-allowed':
        return 'Enable Email/Password sign-in in Firebase Console -> Authentication -> Sign-in method.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed (${e.code})';
    }
  }
}
