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

  static final FirebaseAuth auth = FirebaseAuth.instance;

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

  static Future<({AppUser? user, String? error})> signUp({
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
        return (user: null, error: 'Could not create user account.');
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

      return (user: newUser, error: null);
    } on FirebaseAuthException catch (e) {
      return (user: null, error: _friendlyAuthError(e));
    } catch (e) {
      return (user: null, error: 'Sign up failed: $e');
    }
  }

  static Future<({AppUser? user, String? error})> signIn({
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
        return (user: null, error: 'Sign in failed.');
      }

      AppUser profile = await loadOrCreateUserProfile(fbUser);
      return (user: profile, error: null);
    } on FirebaseAuthException catch (e) {
      return (user: null, error: _friendlyAuthError(e));
    } catch (e) {
      return (user: null, error: 'Login failed: $e');
    }
  }

  static Future<void> signOut() async {
    await stopListeners();
    await auth.signOut();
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
    await _userSub?.cancel();
    await _publicPodsSub?.cancel();
    await _myPodsSub?.cancel();
    _userSub = null;
    _publicPodsSub = null;
    _myPodsSub = null;
    _publicPodMap.clear();
    _myPodMap.clear();
  }

  // ---------- POD & USER WRITE OPERATIONS ----------

  static Future<void> createPod(Pod pod) async {
    String? uid = auth.currentUser?.uid;
    if (uid == null) return;
    DocumentReference<Map<String, dynamic>> docRef = pod.id.isNotEmpty
        ? db.collection('pods').doc(pod.id)
        : db.collection('pods').doc();
    pod.id = docRef.id;
    pod.ownerId = uid;
    pod.memberUids = [uid];
    pod.isPublic = true;

    await docRef.set({
      'ownerId': uid,
      'memberUids': [uid],
      'isPublic': true,
      'name': pod.name,
      'course': pod.course,
      'tags': pod.tags,
      'members': pod.members,
      'maxMembers': pod.maxMembers,
      'streak': pod.streak,
      'lastCheckIn': pod.lastCheckIn,
      'sessions': pod.sessions.map((s) => s.toMap()).toList(),
      'resources': pod.resources.map((r) => r.toMap()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> joinPod(Pod pod, String uid, String email) async {
    if (pod.id.isEmpty) return;
    await db.collection('pods').doc(pod.id).update({
      'memberUids': FieldValue.arrayUnion([uid]),
      'members': FieldValue.arrayUnion([email]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> leavePod(Pod pod, String uid, String email) async {
    if (pod.id.isEmpty) return;
    if (pod.members.isEmpty ||
        (pod.memberUids.length <= 1 && pod.memberUids.contains(uid))) {
      await db.collection('pods').doc(pod.id).delete();
      return;
    }
    await db.collection('pods').doc(pod.id).update({
      'memberUids': FieldValue.arrayRemove([uid]),
      'members': FieldValue.arrayRemove([email]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> syncPodActivity(Pod pod) async {
    if (pod.id.isEmpty) return;
    await db.collection('pods').doc(pod.id).update({
      'streak': pod.streak,
      'lastCheckIn': pod.lastCheckIn,
      'sessions': pod.sessions.map((s) => s.toMap()).toList(),
      'resources': pod.resources.map((r) => r.toMap()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateUserExam(
    String uid,
    String examName,
    String examDate,
  ) async {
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
