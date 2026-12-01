package com.example.data

import androidx.annotation.Keep
import com.google.firebase.Timestamp
import com.google.firebase.firestore.DocumentId
import com.google.firebase.firestore.DocumentSnapshot
import com.google.firebase.firestore.IgnoreExtraProperties
import com.google.firebase.firestore.ServerTimestamp

@Keep
@IgnoreExtraProperties
data class StudyUserProfile(
    @DocumentId val id: String = "",
    val uid: String = "",
    val name: String = "",
    val email: String = "",
    val examName: String = "Final Exams",
    val examDate: String = "",
    @ServerTimestamp val createdAt: Timestamp? = null,
    @ServerTimestamp val updatedAt: Timestamp? = null,
)

data class PodSession(
    val title: String = "",
    val time: String = "",
) {
    fun toMap(): Map<String, Any> = mapOf(
        "title" to title,
        "time" to time,
    )
}

data class PodResource(
    val title: String = "",
    val type: String = "note",
    val content: String = "",
    val sharedBy: String = "",
) {
    fun toMap(): Map<String, Any> = mapOf(
        "title" to title,
        "type" to type,
        "content" to content,
        "sharedBy" to sharedBy,
    )
}

@Keep
@IgnoreExtraProperties
data class StudyPod(
    val id: String = "",
    val ownerId: String = "",
    val memberUids: List<String> = emptyList(),
    val isPublic: Boolean = true,
    val name: String = "",
    val course: String = "",
    val tags: List<String> = emptyList(),
    val members: List<String> = emptyList(),
    val maxMembers: Int = 5,
    val streak: Int = 0,
    val lastCheckIn: String = "",
    val memberStreaks: Map<String, Int> = emptyMap(),
    val memberCheckIns: Map<String, String> = emptyMap(),
    val sessions: List<PodSession> = emptyList(),
    val resources: List<PodResource> = emptyList(),
    val updatedAt: Timestamp? = null,
) {
    companion object {
        @Suppress("UNCHECKED_CAST")
        fun fromSnapshot(doc: DocumentSnapshot): StudyPod? {
            val data = doc.data ?: return null
            val rawSessions = data["sessions"] as? List<Map<String, Any?>> ?: emptyList()
            val parsedSessions = rawSessions.map { map ->
                PodSession(
                    title = map["title"] as? String ?: "",
                    time = map["time"] as? String ?: "",
                )
            }
            val rawResources = data["resources"] as? List<Map<String, Any?>> ?: emptyList()
            val parsedResources = rawResources.map { map ->
                PodResource(
                    title = map["title"] as? String ?: "",
                    type = map["type"] as? String ?: "note",
                    content = map["content"] as? String ?: "",
                    sharedBy = map["sharedBy"] as? String ?: "",
                )
            }
            val rawStreaks = data["memberStreaks"] as? Map<*, *> ?: emptyMap<Any?, Any?>()
            val parsedStreaks = rawStreaks.entries.mapNotNull { (k, v) ->
                val key = k as? String
                val value = (v as? Number)?.toInt()
                if (key != null && value != null) key to value else null
            }.toMap()
            val rawCheckIns = data["memberCheckIns"] as? Map<*, *> ?: emptyMap<Any?, Any?>()
            val parsedCheckIns = rawCheckIns.entries.mapNotNull { (k, v) ->
                val key = k as? String
                val value = v as? String
                if (key != null && value != null) key to value else null
            }.toMap()
            return StudyPod(
                id = doc.id,
                ownerId = data["ownerId"] as? String ?: "",
                memberUids = (data["memberUids"] as? List<*>)?.filterIsInstance<String>() ?: emptyList(),
                isPublic = data["isPublic"] as? Boolean ?: true,
                name = data["name"] as? String ?: "",
                course = data["course"] as? String ?: "",
                tags = (data["tags"] as? List<*>)?.filterIsInstance<String>() ?: emptyList(),
                members = (data["members"] as? List<*>)?.filterIsInstance<String>() ?: emptyList(),
                maxMembers = (data["maxMembers"] as? Number)?.toInt() ?: 5,
                streak = (data["streak"] as? Number)?.toInt() ?: 0,
                lastCheckIn = data["lastCheckIn"] as? String ?: "",
                memberStreaks = parsedStreaks,
                memberCheckIns = parsedCheckIns,
                sessions = parsedSessions,
                resources = parsedResources,
                updatedAt = doc.getTimestamp("updatedAt", DocumentSnapshot.ServerTimestampBehavior.ESTIMATE),
            )
        }
    }
}
