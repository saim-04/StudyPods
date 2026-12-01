package com.example.data

import android.content.Context
import com.example.R
import com.google.firebase.Firebase
import com.google.firebase.auth.auth
import com.google.firebase.firestore.DocumentSnapshot
import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.FirebaseFirestoreException
import com.google.firebase.firestore.snapshots
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.emitAll
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.tasks.await

class StudyPodsRepository(private val db: FirebaseFirestore) {
    constructor(context: Context) : this(
        FirebaseFirestore.getInstance(
            context.applicationContext.getString(R.string.firestore_database_id)
        )
    )

    private val auth = Firebase.auth

    private fun requireUserId(): String {
        return auth.currentUser?.uid
            ?: throw IllegalStateException("User must be signed in before accessing Firestore.")
    }

    fun observeUserProfile(userId: String): Flow<StudyUserProfile?> = flow {
        val uid = requireUserId()
        check(uid == userId) { "User ID mismatch" }
        val docRef = db.collection("users").document(uid)
        emitAll(
            docRef.snapshots()
                .map { snapshot ->
                    if (snapshot.exists()) {
                        snapshot.toObject(
                            StudyUserProfile::class.java,
                            DocumentSnapshot.ServerTimestampBehavior.ESTIMATE,
                        )
                    } else {
                        null
                    }
                }
                .catch { error ->
                    val firestoreError = generateSequence(error) { it.cause }
                        .filterIsInstance<FirebaseFirestoreException>()
                        .firstOrNull()
                    if (firestoreError == null && error is CancellationException) throw error
                    val exceptionToLog = firestoreError ?: (error as? Exception)
                    if (exceptionToLog != null && auth.currentUser?.uid == uid) {
                        handleFirestoreError(exceptionToLog, OperationType.GET, docRef.path)
                    }
                    throw error
                }
        )
    }

    fun observePublicPods(): Flow<List<StudyPod>> = flow {
        val uid = requireUserId()
        val path = "pods"
        emitAll(
            db.collection(path)
                .whereEqualTo("isPublic", true)
                .snapshots()
                .map { snapshot ->
                    snapshot.documents.mapNotNull { StudyPod.fromSnapshot(it) }
                }
                .catch { error ->
                    val firestoreError = generateSequence(error) { it.cause }
                        .filterIsInstance<FirebaseFirestoreException>()
                        .firstOrNull()
                    if (firestoreError == null && error is CancellationException) throw error
                    val exceptionToLog = firestoreError ?: (error as? Exception)
                    if (exceptionToLog != null && auth.currentUser?.uid == uid) {
                        handleFirestoreError(exceptionToLog, OperationType.LIST, path)
                    }
                    throw error
                }
        )
    }

    fun observeMyPods(userId: String): Flow<List<StudyPod>> = flow {
        val uid = requireUserId()
        check(uid == userId) { "User ID mismatch" }
        val path = "pods"
        emitAll(
            db.collection(path)
                .whereArrayContains("memberUids", uid)
                .snapshots()
                .map { snapshot ->
                    snapshot.documents.mapNotNull { StudyPod.fromSnapshot(it) }
                }
                .catch { error ->
                    val firestoreError = generateSequence(error) { it.cause }
                        .filterIsInstance<FirebaseFirestoreException>()
                        .firstOrNull()
                    if (firestoreError == null && error is CancellationException) throw error
                    val exceptionToLog = firestoreError ?: (error as? Exception)
                    if (exceptionToLog != null && auth.currentUser?.uid == uid) {
                        handleFirestoreError(exceptionToLog, OperationType.LIST, path)
                    }
                    throw error
                }
        )
    }

    suspend fun ensureUserProfile(name: String, email: String): Result<Unit> {
        var docPath = "users/${auth.currentUser?.uid ?: "unauthenticated"}"
        return try {
            val uid = requireUserId()
            val docRef = db.collection("users").document(uid)
            docPath = docRef.path
            val existing = docRef.get().await()
            if (!existing.exists()) {
                val safeName = name.trim().take(80).ifEmpty { "Student" }
                val safeEmail = email.trim().lowercase().take(120).ifEmpty { "student@studypods.app" }
                docRef.set(
                    mapOf(
                        "uid" to uid,
                        "name" to safeName,
                        "email" to safeEmail,
                        "examName" to "Final Exams",
                        "examDate" to "",
                        "createdAt" to FieldValue.serverTimestamp(),
                        "updatedAt" to FieldValue.serverTimestamp(),
                    )
                ).await()
            }
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.WRITE, docPath)
            Result.failure(e)
        }
    }

    suspend fun updateExam(examName: String, examDate: String): Result<Unit> {
        var docPath = "users/${auth.currentUser?.uid ?: "unauthenticated"}"
        return try {
            val uid = requireUserId()
            val docRef = db.collection("users").document(uid)
            docPath = docRef.path
            docRef.update(
                mapOf(
                    "examName" to examName.trim().take(80),
                    "examDate" to examDate.trim().take(20),
                    "updatedAt" to FieldValue.serverTimestamp(),
                )
            ).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.UPDATE, docPath)
            Result.failure(e)
        }
    }

    suspend fun createPod(
        name: String,
        course: String,
        tags: List<String>,
        maxMembers: Int,
        creatorEmail: String,
    ): Result<Unit> {
        var docPath = "pods"
        return try {
            val uid = requireUserId()
            val cleanName = name.trim().take(80)
            require(cleanName.isNotEmpty()) { "Pod name cannot be empty" }
            val cleanCourse = course.trim().take(80)
            require(cleanCourse.isNotEmpty()) { "Course cannot be empty" }
            val boundedMax = maxMembers.coerceIn(2, 10)
            val docRef = db.collection("pods").document()
            docPath = docRef.path
            docRef.set(
                mapOf(
                    "ownerId" to uid,
                    "memberUids" to listOf(uid),
                    "isPublic" to true,
                    "name" to cleanName,
                    "course" to cleanCourse,
                    "tags" to tags.take(10),
                    "members" to listOf(creatorEmail.ifBlank { uid }),
                    "maxMembers" to boundedMax,
                    "streak" to 0,
                    "lastCheckIn" to "",
                    "sessions" to emptyList<Map<String, Any>>(),
                    "resources" to emptyList<Map<String, Any>>(),
                    "createdAt" to FieldValue.serverTimestamp(),
                    "updatedAt" to FieldValue.serverTimestamp(),
                )
            ).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.CREATE, docPath)
            Result.failure(e)
        }
    }

    suspend fun joinPod(pod: StudyPod, userEmail: String): Result<Unit> {
        val docPath = "pods/${pod.id}"
        return try {
            val uid = requireUserId()
            require(pod.id.isNotBlank()) { "Pod ID is required" }
            val newMemberUids = (pod.memberUids + uid).distinct()
            val newMembers = (pod.members + userEmail.ifBlank { uid }).distinct()
            db.collection("pods").document(pod.id).update(
                mapOf(
                    "memberUids" to newMemberUids,
                    "members" to newMembers,
                    "updatedAt" to FieldValue.serverTimestamp(),
                )
            ).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.UPDATE, docPath)
            Result.failure(e)
        }
    }

    suspend fun leavePod(pod: StudyPod, userEmail: String): Result<Unit> {
        val docPath = "pods/${pod.id}"
        return try {
            val uid = requireUserId()
            require(pod.id.isNotBlank()) { "Pod ID is required" }
            val remainingUids = pod.memberUids.filter { it != uid }
            val remainingMembers = pod.members.filter { it != userEmail }
            val docRef = db.collection("pods").document(pod.id)
            if (remainingUids.isEmpty()) {
                docRef.delete().await()
            } else {
                docRef.update(
                    mapOf(
                        "memberUids" to remainingUids,
                        "members" to remainingMembers,
                        "updatedAt" to FieldValue.serverTimestamp(),
                    )
                ).await()
            }
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.UPDATE, docPath)
            Result.failure(e)
        }
    }

    suspend fun checkIn(pod: StudyPod, todayKey: String, yesterdayKey: String): Result<Unit> {
        val docPath = "pods/${pod.id}"
        return try {
            requireUserId()
            require(pod.id.isNotBlank()) { "Pod ID is required" }
            if (pod.lastCheckIn == todayKey) return Result.success(Unit)
            val nextStreak = if (pod.lastCheckIn.isEmpty() || pod.lastCheckIn == yesterdayKey) {
                pod.streak + 1
            } else {
                1
            }
            db.collection("pods").document(pod.id).update(
                mapOf(
                    "streak" to nextStreak,
                    "lastCheckIn" to todayKey,
                    "updatedAt" to FieldValue.serverTimestamp(),
                )
            ).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.UPDATE, docPath)
            Result.failure(e)
        }
    }

    suspend fun updateSessions(pod: StudyPod, sessions: List<PodSession>): Result<Unit> {
        val docPath = "pods/${pod.id}"
        return try {
            requireUserId()
            require(pod.id.isNotBlank()) { "Pod ID is required" }
            db.collection("pods").document(pod.id).update(
                mapOf(
                    "sessions" to sessions.take(100).map { it.toMap() },
                    "updatedAt" to FieldValue.serverTimestamp(),
                )
            ).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.UPDATE, docPath)
            Result.failure(e)
        }
    }

    suspend fun updateResources(pod: StudyPod, resources: List<PodResource>): Result<Unit> {
        val docPath = "pods/${pod.id}"
        return try {
            requireUserId()
            require(pod.id.isNotBlank()) { "Pod ID is required" }
            db.collection("pods").document(pod.id).update(
                mapOf(
                    "resources" to resources.take(100).map { it.toMap() },
                    "updatedAt" to FieldValue.serverTimestamp(),
                )
            ).await()
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            handleFirestoreError(e, OperationType.UPDATE, docPath)
            Result.failure(e)
        }
    }
}
