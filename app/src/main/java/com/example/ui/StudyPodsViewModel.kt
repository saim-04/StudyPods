package com.example.ui

import android.util.Log
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.example.data.PodResource
import com.example.data.PodSession
import com.example.data.StudyPod
import com.example.data.StudyPodsRepository
import com.example.data.StudyUserProfile
import com.google.firebase.firestore.FirebaseFirestoreException
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

sealed interface UiState<out T> {
    data object Loading : UiState<Nothing>
    data class Success<T>(val data: T) : UiState<T>
    data class Error(val message: String) : UiState<Nothing>
}

data class StudyPodsDashboard(
    val profile: StudyUserProfile?,
    val myPods: List<StudyPod>,
    val discoverPods: List<StudyPod>,
)

class StudyPodsViewModel(
    private val repository: StudyPodsRepository,
    val currentUserId: String,
    val currentUserEmail: String,
    val currentUserName: String,
) : ViewModel() {

    private val _actionMessage = MutableStateFlow<String?>(null)
    val actionMessage: StateFlow<String?> = _actionMessage.asStateFlow()

    init {
        viewModelScope.launch {
            repository.ensureUserProfile(currentUserName, currentUserEmail)
            repository.seedDemoPodsIfEmpty(currentUserEmail)
        }
    }

    val dashboardState: StateFlow<UiState<StudyPodsDashboard>> = combine(
        repository.observeUserProfile(currentUserId),
        repository.observeMyPods(currentUserId),
        repository.observePublicPods(),
    ) { profile, myPods, publicPods ->
        val myIds = myPods.map { it.id }.toSet()
        val discover = publicPods.filter { it.id !in myIds }
        UiState.Success(
            StudyPodsDashboard(
                profile = profile,
                myPods = myPods.sortedByDescending { it.updatedAt?.seconds ?: 0L },
                discoverPods = discover.sortedByDescending { it.updatedAt?.seconds ?: 0L },
            )
        ) as UiState<StudyPodsDashboard>
    }
        .catch { error ->
            val firestoreError = generateSequence(error) { it.cause }
                .filterIsInstance<FirebaseFirestoreException>()
                .firstOrNull()
            if (firestoreError == null && error is CancellationException) throw error
            val rootError = firestoreError ?: error
            Log.w("StudyPodsVM", "Error observing StudyPods data", rootError)
            emit(UiState.Error(rootError.message ?: "Failed to sync StudyPods data"))
        }
        .stateIn(
            scope = viewModelScope,
            started = SharingStarted.WhileSubscribed(5000L),
            initialValue = UiState.Loading,
        )

    fun clearMessage() {
        _actionMessage.value = null
    }

    fun createPod(name: String, course: String, tags: List<String>, maxMembers: Int) {
        viewModelScope.launch {
            val result = repository.createPod(name, course, tags, maxMembers, currentUserEmail)
            _actionMessage.value = if (result.isSuccess) {
                "Pod created successfully!"
            } else {
                result.exceptionOrNull()?.localizedMessage ?: "Failed to create pod"
            }
        }
    }

    fun joinPod(pod: StudyPod) {
        viewModelScope.launch {
            val result = repository.joinPod(pod, currentUserEmail)
            _actionMessage.value = if (result.isSuccess) {
                "You joined ${pod.name}"
            } else {
                result.exceptionOrNull()?.localizedMessage ?: "Failed to join pod"
            }
        }
    }

    fun leavePod(pod: StudyPod, onLeft: () -> Unit) {
        viewModelScope.launch {
            val result = repository.leavePod(pod, currentUserEmail)
            if (result.isSuccess) {
                _actionMessage.value = "You left ${pod.name}"
                onLeft()
            } else {
                _actionMessage.value = result.exceptionOrNull()?.localizedMessage ?: "Failed to leave pod"
            }
        }
    }

    fun checkIn(pod: StudyPod) {
        viewModelScope.launch {
            val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            val today = fmt.format(Date())
            val cal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -1) }
            val yesterday = fmt.format(cal.time)
            val result = repository.checkIn(pod, today, yesterday)
            _actionMessage.value = if (result.isSuccess) {
                "Checked in!"
            } else {
                result.exceptionOrNull()?.localizedMessage ?: "Check-in failed"
            }
        }
    }

    fun addSession(pod: StudyPod, title: String, isoTime: String) {
        viewModelScope.launch {
            val updated = pod.sessions + PodSession(title = title.trim(), time = isoTime)
            val result = repository.updateSessions(pod, updated)
            _actionMessage.value = if (result.isSuccess) {
                "Session added"
            } else {
                result.exceptionOrNull()?.localizedMessage ?: "Failed to add session"
            }
        }
    }

    fun deleteSession(pod: StudyPod, session: PodSession) {
        viewModelScope.launch {
            val updated = pod.sessions.filterNot { it == session }
            val result = repository.updateSessions(pod, updated)
            _actionMessage.value = if (result.isSuccess) {
                "Session deleted"
            } else {
                result.exceptionOrNull()?.localizedMessage ?: "Failed to delete session"
            }
        }
    }

    fun addResource(pod: StudyPod, title: String, type: String, content: String) {
        viewModelScope.launch {
            val newRes = PodResource(
                title = title.trim(),
                type = type,
                content = content.trim(),
                sharedBy = currentUserEmail,
            )
            val updated = listOf(newRes) + pod.resources
            val result = repository.updateResources(pod, updated)
            _actionMessage.value = if (result.isSuccess) {
                "Resource shared"
            } else {
                result.exceptionOrNull()?.localizedMessage ?: "Failed to share resource"
            }
        }
    }

    fun deleteResource(pod: StudyPod, resource: PodResource) {
        viewModelScope.launch {
            val updated = pod.resources.filterNot { it == resource }
            val result = repository.updateResources(pod, updated)
            _actionMessage.value = if (result.isSuccess) {
                "Resource deleted"
            } else {
                result.exceptionOrNull()?.localizedMessage ?: "Failed to delete resource"
            }
        }
    }

    fun updateExam(examName: String, examDate: String) {
        viewModelScope.launch {
            val result = repository.updateExam(examName, examDate)
            _actionMessage.value = if (result.isSuccess) {
                "Exam countdown updated"
            } else {
                result.exceptionOrNull()?.localizedMessage ?: "Failed to update exam"
            }
        }
    }
}
