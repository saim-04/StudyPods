package com.example.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.DeleteOutline
import androidx.compose.material.icons.filled.Description
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Groups
import androidx.compose.material.icons.filled.Link
import androidx.compose.material.icons.filled.LocalFireDepartment
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Star
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Slider
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Tab
import androidx.compose.material3.TabRow
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.credentials.CredentialManager
import androidx.lifecycle.ViewModelProvider.AndroidViewModelFactory.Companion.APPLICATION_KEY
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.example.R
import com.example.auth.signOutUser
import com.example.data.PodResource
import com.example.data.PodSession
import com.example.data.StudyPod
import com.example.data.StudyPodsRepository
import com.example.ui.theme.StudyCard
import com.example.ui.theme.StudyError
import com.example.ui.theme.StudyMutedText
import com.example.ui.theme.StudyPrimary
import com.example.ui.theme.StudyStatCard
import com.example.ui.theme.StudyTagBg
import com.example.ui.theme.StudyText
import com.google.firebase.Firebase
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.FirebaseUser
import com.google.firebase.auth.auth
import com.google.firebase.firestore.FirebaseFirestore
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

private fun FirebaseAuth.authStateFlow(): Flow<FirebaseUser?> = callbackFlow {
    val listener = FirebaseAuth.AuthStateListener { auth ->
        trySend(auth.currentUser)
    }
    addAuthStateListener(listener)
    awaitClose { removeAuthStateListener(listener) }
}

@Composable
fun StudyPodsAppRoot(auth: FirebaseAuth = Firebase.auth) {
    val currentUser by auth.authStateFlow().collectAsStateWithLifecycle(initialValue = auth.currentUser)
    val user = currentUser
    if (user == null) {
        AuthScreen(onAuthSuccess = {})
    } else {
        key(user.uid) {
            val viewModel: StudyPodsViewModel = viewModel(
                key = user.uid,
                factory = viewModelFactory {
                    initializer {
                        val app = checkNotNull(this[APPLICATION_KEY])
                        val databaseId = app.getString(R.string.firestore_database_id)
                        val db = FirebaseFirestore.getInstance(databaseId)
                        StudyPodsViewModel(
                            repository = StudyPodsRepository(db),
                            currentUserId = user.uid,
                            currentUserEmail = user.email ?: "",
                            currentUserName = user.displayName ?: "Student",
                        )
                    }
                },
            )
            StudyPodsMainScaffold(viewModel = viewModel)
        }
    }
}

@Composable
fun StudyPodsMainScaffold(viewModel: StudyPodsViewModel) {
    val dashboardState by viewModel.dashboardState.collectAsStateWithLifecycle()
    val actionMessage by viewModel.actionMessage.collectAsStateWithLifecycle()
    val snackbarHostState = remember { SnackbarHostState() }

    var currentTab by remember { mutableIntStateOf(0) }
    var selectedPodId by remember { mutableStateOf<String?>(null) }
    var showCreatePod by remember { mutableStateOf(false) }

    LaunchedEffect(actionMessage) {
        val msg = actionMessage
        if (msg != null) {
            snackbarHostState.showSnackbar(msg)
            viewModel.clearMessage()
        }
    }

    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val credentialManager = remember(context) { CredentialManager.create(context) }

    val dashboard = (dashboardState as? UiState.Success)?.data
    val selectedPod = remember(dashboard, selectedPodId) {
        if (selectedPodId == null || dashboard == null) null
        else (dashboard.myPods + dashboard.discoverPods).firstOrNull { it.id == selectedPodId }
    }

    if (showCreatePod) {
        BackHandler { showCreatePod = false }
        CreatePodScreen(
            onBack = { showCreatePod = false },
            onCreate = { name, course, tags, max ->
                viewModel.createPod(name, course, tags, max)
                showCreatePod = false
            },
        )
        return
    }

    if (selectedPod != null) {
        BackHandler { selectedPodId = null }
        PodDetailScreen(
            pod = selectedPod,
            currentUserId = viewModel.currentUserId,
            currentUserEmail = viewModel.currentUserEmail,
            onBack = { selectedPodId = null },
            onJoin = { viewModel.joinPod(selectedPod) },
            onLeave = { viewModel.leavePod(selectedPod) { selectedPodId = null } },
            onCheckIn = { viewModel.checkIn(selectedPod) },
            onAddSession = { title, isoTime -> viewModel.addSession(selectedPod, title, isoTime) },
            onDeleteSession = { session -> viewModel.deleteSession(selectedPod, session) },
            onAddResource = { title, type, content -> viewModel.addResource(selectedPod, title, type, content) },
            onDeleteResource = { res -> viewModel.deleteResource(selectedPod, res) },
        )
        return
    }

    Scaffold(
        snackbarHost = { SnackbarHost(snackbarHostState) },
        containerColor = MaterialTheme.colorScheme.background,
        contentWindowInsets = WindowInsets(0, 0, 0, 0),
        floatingActionButton = {
            if (currentTab == 0) {
                FloatingActionButton(
                    onClick = { showCreatePod = true },
                    containerColor = StudyPrimary,
                    contentColor = Color.White,
                    modifier = Modifier.testTag("new_pod_fab"),
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 16.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Icon(Icons.Filled.Add, contentDescription = "Create new pod")
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("New Pod", fontWeight = FontWeight.Bold)
                    }
                }
            }
        },
        bottomBar = {
            NavigationBar(windowInsets = WindowInsets.navigationBars) {
                NavigationBarItem(
                    selected = currentTab == 0,
                    onClick = { currentTab = 0 },
                    icon = { Icon(Icons.Filled.Groups, contentDescription = "Pods tab") },
                    label = { Text("Pods") },
                    modifier = Modifier.testTag("nav_pods"),
                )
                NavigationBarItem(
                    selected = currentTab == 1,
                    onClick = { currentTab = 1 },
                    icon = { Icon(Icons.Filled.CalendarMonth, contentDescription = "Schedule tab") },
                    label = { Text("Schedule") },
                    modifier = Modifier.testTag("nav_schedule"),
                )
                NavigationBarItem(
                    selected = currentTab == 2,
                    onClick = { currentTab = 2 },
                    icon = { Icon(Icons.Filled.Person, contentDescription = "Profile tab") },
                    label = { Text("Profile") },
                    modifier = Modifier.testTag("nav_profile"),
                )
            }
        },
    ) { innerPadding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding),
        ) {
            when (val state = dashboardState) {
                is UiState.Loading -> {
                    CircularProgressIndicator(
                        color = StudyPrimary,
                        modifier = Modifier.align(Alignment.Center),
                    )
                }
                is UiState.Error -> {
                    Text(
                        text = state.message,
                        color = StudyError,
                        modifier = Modifier
                            .align(Alignment.Center)
                            .padding(24.dp),
                    )
                }
                is UiState.Success -> {
                    val data = state.data
                    when (currentTab) {
                        0 -> PodsTabScreen(
                            myPods = data.myPods,
                            discoverPods = data.discoverPods,
                            currentUserId = viewModel.currentUserId,
                            onOpenPod = { selectedPodId = it.id },
                            onJoinPod = { viewModel.joinPod(it) },
                        )
                        1 -> ScheduleTabScreen(
                            data = data,
                            currentUserId = viewModel.currentUserId,
                            fallbackName = viewModel.currentUserName,
                            onUpdateExam = { name, date -> viewModel.updateExam(name, date) },
                        )
                        2 -> ProfileTabScreen(
                            data = data,
                            currentUserId = viewModel.currentUserId,
                            fallbackName = viewModel.currentUserName,
                            fallbackEmail = viewModel.currentUserEmail,
                            onSignOut = {
                                signOutUser(credentialManager, scope)
                            },
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun PodsTabScreen(
    myPods: List<StudyPod>,
    discoverPods: List<StudyPod>,
    currentUserId: String,
    onOpenPod: (StudyPod) -> Unit,
    onJoinPod: (StudyPod) -> Unit,
) {
    var search by remember { mutableStateOf("") }
    val q = search.trim().lowercase()

    fun matches(pod: StudyPod): Boolean {
        if (q.isEmpty()) return true
        return pod.name.lowercase().contains(q) ||
            pod.course.lowercase().contains(q) ||
            pod.tags.any { it.lowercase().contains(q) }
    }

    val filteredMy = myPods.filter(::matches)
    val filteredDiscover = discoverPods.filter(::matches)

    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .padding(horizontal = 20.dp),
    ) {
        item {
            Spacer(modifier = Modifier.height(24.dp))
            Text(
                text = "Your Pods",
                fontSize = 32.sp,
                fontWeight = FontWeight.Bold,
                color = StudyPrimary,
            )
            Spacer(modifier = Modifier.height(4.dp))
            Text(
                text = "${myPods.size} active study pods",
                fontSize = 14.sp,
                color = StudyMutedText,
            )
            Spacer(modifier = Modifier.height(16.dp))
            OutlinedTextField(
                value = search,
                onValueChange = { search = it },
                placeholder = { Text("Search by course or goal") },
                singleLine = true,
                shape = RoundedCornerShape(18.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("search_pods_input"),
            )
            Spacer(modifier = Modifier.height(20.dp))
        }

        if (filteredMy.isEmpty() && q.isEmpty()) {
            item {
                Text(
                    text = "You have not joined any pod yet. Join one below or create a new pod.",
                    fontSize = 14.sp,
                    color = StudyMutedText,
                    modifier = Modifier.padding(bottom = 20.dp),
                )
            }
        }

        items(filteredMy, key = { it.id }) { pod ->
            PodCardItem(
                pod = pod,
                isJoined = true,
                currentUserId = currentUserId,
                onOpen = { onOpenPod(pod) },
                onJoin = {},
            )
        }

        if (filteredDiscover.isNotEmpty()) {
            item {
                Spacer(modifier = Modifier.height(8.dp))
                Text(
                    text = "Discover Pods",
                    fontSize = 20.sp,
                    fontWeight = FontWeight.Bold,
                    color = StudyText,
                )
                Spacer(modifier = Modifier.height(12.dp))
            }
            items(filteredDiscover, key = { it.id }) { pod ->
                PodCardItem(
                    pod = pod,
                    isJoined = false,
                    currentUserId = currentUserId,
                    onOpen = { onOpenPod(pod) },
                    onJoin = { onJoinPod(pod) },
                )
            }
        }

        item { Spacer(modifier = Modifier.height(88.dp)) }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun PodCardItem(
    pod: StudyPod,
    isJoined: Boolean,
    currentUserId: String,
    onOpen: () -> Unit,
    onJoin: () -> Unit,
) {
    Card(
        shape = RoundedCornerShape(20.dp),
        colors = CardDefaults.cardColors(containerColor = StudyCard),
        modifier = Modifier
            .fillMaxWidth()
            .padding(bottom = 16.dp)
            .clickable(onClick = onOpen)
            .testTag("pod_card_${pod.id}"),
    ) {
        Column(modifier = Modifier.padding(16.dp)) {
            Text(
                text = pod.name,
                fontSize = 18.sp,
                fontWeight = FontWeight.Bold,
                color = StudyText,
            )
            Spacer(modifier = Modifier.height(4.dp))
            Text(
                text = pod.course,
                fontSize = 14.sp,
                color = StudyMutedText,
            )
            if (pod.tags.isNotEmpty()) {
                Spacer(modifier = Modifier.height(10.dp))
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    pod.tags.forEach { tag ->
                        Surface(
                            color = StudyTagBg,
                            shape = RoundedCornerShape(14.dp),
                        ) {
                            Text(
                                text = tag,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                color = StudyPrimary,
                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp),
                            )
                        }
                    }
                }
            }
            Spacer(modifier = Modifier.height(12.dp))
            HorizontalDivider(color = Color.Black.copy(alpha = 0.2f))
            Spacer(modifier = Modifier.height(8.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Text(
                    text = if (pod.members.size == 1) "1 member" else "${pod.members.size} members",
                    color = StudyText,
                )
                Text(
                    text = "streak ${shownStreak(pod, currentUserId)}d",
                    color = StudyText,
                )
            }
            if (!isJoined) {
                Spacer(modifier = Modifier.height(12.dp))
                if (pod.members.size >= pod.maxMembers) {
                    Text(
                        text = "Pod is full",
                        fontWeight = FontWeight.Bold,
                        color = StudyMutedText,
                    )
                } else {
                    Button(
                        onClick = onJoin,
                        colors = ButtonDefaults.buttonColors(containerColor = StudyPrimary),
                        shape = RoundedCornerShape(12.dp),
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(48.dp)
                            .testTag("join_pod_button"),
                    ) {
                        Text("Join Pod")
                    }
                }
            }
        }
    }
}

@Composable
private fun ScheduleTabScreen(
    data: StudyPodsDashboard,
    currentUserId: String,
    fallbackName: String,
    onUpdateExam: (String, String) -> Unit,
) {
    var showEditExam by remember { mutableStateOf(false) }
    val examName = data.profile?.examName?.ifBlank { "Final Exams" } ?: "Final Exams"
    val examDate = data.profile?.examDate ?: ""
    val daysText = remember(examDate) {
        if (examDate.isBlank()) "Tap to set exam date"
        else {
            try {
                val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
                val target = fmt.parse(examDate)
                val today = fmt.parse(fmt.format(Date()))
                val diff = (((target?.time ?: 0L) - (today?.time ?: 0L)) / 86400000L).toInt()
                when {
                    diff < 0 -> "Exam date passed"
                    diff == 0 -> "Exam is today"
                    diff == 1 -> "1 day left"
                    else -> "$diff days left"
                }
            } catch (_: Exception) {
                "Tap to set exam date"
            }
        }
    }

    val upcoming = remember(data.myPods) {
        data.myPods.flatMap { pod ->
            pod.sessions.map { pod to it }
        }.sortedBy { it.second.time }
    }

    val displayName = data.profile?.name?.ifBlank { fallbackName } ?: fallbackName
    val combinedStreak = data.myPods.sumOf { shownStreak(it, currentUserId) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(20.dp),
    ) {
        Spacer(modifier = Modifier.height(8.dp))
        Text("Schedule", fontSize = 32.sp, fontWeight = FontWeight.Bold, color = StudyText)
        Text("All sessions across your pods", fontSize = 14.sp, color = StudyMutedText)
        Spacer(modifier = Modifier.height(20.dp))

        Card(
            shape = RoundedCornerShape(16.dp),
            colors = CardDefaults.cardColors(containerColor = StudyPrimary),
            modifier = Modifier
                .fillMaxWidth()
                .clickable { showEditExam = true }
                .testTag("exam_countdown_banner"),
        ) {
            Row(
                modifier = Modifier.padding(18.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = if (examDate.isBlank()) "Exam Countdown" else examName,
                        color = Color.White,
                        fontWeight = FontWeight.Bold,
                        fontSize = 16.sp,
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = daysText,
                        color = Color.White,
                        fontWeight = FontWeight.Bold,
                        fontSize = 24.sp,
                    )
                }
                Icon(Icons.Filled.Edit, contentDescription = "Edit exam", tint = Color.White.copy(alpha = 0.8f))
            }
        }

        Spacer(modifier = Modifier.height(24.dp))
        Text("Upcoming Sessions", fontSize = 20.sp, fontWeight = FontWeight.Bold, color = StudyText)
        Spacer(modifier = Modifier.height(12.dp))

        if (upcoming.isEmpty()) {
            Text(
                text = "No upcoming sessions. Open a pod and add one.",
                fontSize = 14.sp,
                color = StudyMutedText,
            )
        } else {
            upcoming.forEach { (pod, session) ->
                Card(
                    shape = RoundedCornerShape(12.dp),
                    colors = CardDefaults.cardColors(containerColor = StudyCard),
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(bottom = 12.dp),
                ) {
                    Column(modifier = Modifier.padding(16.dp)) {
                        Text(session.title, fontSize = 16.sp, color = StudyText)
                        Text("${pod.name} • ${session.time}", fontSize = 12.sp, color = StudyMutedText)
                    }
                }
            }
        }

        Spacer(modifier = Modifier.height(16.dp))
        HorizontalDivider(color = Color.Black.copy(alpha = 0.25f))
        Spacer(modifier = Modifier.height(16.dp))

        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                modifier = Modifier
                    .size(64.dp)
                    .clip(CircleShape)
                    .background(StudyPrimary),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = displayName.firstOrNull()?.uppercase() ?: "?",
                    fontSize = 28.sp,
                    color = Color.White,
                    fontWeight = FontWeight.Bold,
                )
            }
            Spacer(modifier = Modifier.width(16.dp))
            Text(displayName, fontSize = 26.sp, fontWeight = FontWeight.Bold, color = StudyText)
        }
        Spacer(modifier = Modifier.height(20.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            StatBox("$combinedStreak Days", "Combined Streak", Modifier.weight(1f))
            StatBox("${data.myPods.size}", "Active Pods", Modifier.weight(1f))
        }
    }

    if (showEditExam) {
        var nameInput by remember { mutableStateOf(examName) }
        var dateInput by remember { mutableStateOf(examDate.ifBlank { "2026-12-20" }) }
        AlertDialog(
            onDismissRequest = { showEditExam = false },
            title = { Text("Update Exam Countdown") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    OutlinedTextField(
                        value = nameInput,
                        onValueChange = { nameInput = it },
                        label = { Text("Exam Name") },
                        singleLine = true,
                    )
                    OutlinedTextField(
                        value = dateInput,
                        onValueChange = { dateInput = it },
                        label = { Text("Date (yyyy-MM-dd)") },
                        singleLine = true,
                    )
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        onUpdateExam(nameInput, dateInput)
                        showEditExam = false
                    }
                ) { Text("Save") }
            },
            dismissButton = {
                TextButton(onClick = { showEditExam = false }) { Text("Cancel") }
            },
        )
    }
}

@Composable
private fun ProfileTabScreen(
    data: StudyPodsDashboard,
    currentUserId: String,
    fallbackName: String,
    fallbackEmail: String,
    onSignOut: () -> Unit,
) {
    val displayName = data.profile?.name?.ifBlank { fallbackName } ?: fallbackName
    val email = data.profile?.email?.ifBlank { fallbackEmail } ?: fallbackEmail
    val combinedStreak = data.myPods.sumOf { shownStreak(it, currentUserId) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(20.dp),
    ) {
        Spacer(modifier = Modifier.height(8.dp))
        Text("Profile", fontSize = 32.sp, fontWeight = FontWeight.Bold, color = StudyText)
        Spacer(modifier = Modifier.height(20.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                modifier = Modifier
                    .size(68.dp)
                    .clip(CircleShape)
                    .background(StudyPrimary),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = displayName.firstOrNull()?.uppercase() ?: "?",
                    fontSize = 30.sp,
                    color = Color.White,
                    fontWeight = FontWeight.Bold,
                )
            }
            Spacer(modifier = Modifier.width(16.dp))
            Column {
                Text(displayName, fontSize = 24.sp, fontWeight = FontWeight.Bold, color = StudyText)
                Text(email, fontSize = 14.sp, color = StudyMutedText)
            }
        }
        Spacer(modifier = Modifier.height(24.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            StatBox("$combinedStreak Days", "Combined Streak", Modifier.weight(1f))
            StatBox("${data.myPods.size}", "Active Pods", Modifier.weight(1f))
        }
        Spacer(modifier = Modifier.height(24.dp))
        Text("Streaks by Pod", fontSize = 20.sp, fontWeight = FontWeight.Bold, color = StudyText)
        Spacer(modifier = Modifier.height(12.dp))
        if (data.myPods.isEmpty()) {
            Text("You have not joined any pod yet", fontSize = 14.sp, color = StudyMutedText)
        } else {
            data.myPods.forEach { pod ->
                Card(
                    shape = RoundedCornerShape(14.dp),
                    colors = CardDefaults.cardColors(containerColor = StudyCard),
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(bottom = 10.dp),
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(16.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                    ) {
                        Text(pod.name, color = StudyText)
                        Text("${shownStreak(pod, currentUserId)}d", fontWeight = FontWeight.Bold, color = StudyPrimary)
                    }
                }
            }
        }
        Spacer(modifier = Modifier.height(16.dp))
        Button(
            onClick = onSignOut,
            colors = ButtonDefaults.buttonColors(containerColor = StudyPrimary),
            shape = RoundedCornerShape(14.dp),
            modifier = Modifier
                .fillMaxWidth()
                .height(52.dp)
                .testTag("sign_out_button"),
        ) {
            Text("Log Out", fontSize = 17.sp)
        }
    }
}

@Composable
private fun StatBox(value: String, label: String, modifier: Modifier = Modifier) {
    Card(
        shape = RoundedCornerShape(12.dp),
        colors = CardDefaults.cardColors(containerColor = StudyStatCard),
        modifier = modifier,
    ) {
        Column(modifier = Modifier.padding(14.dp)) {
            Text(value, fontSize = 18.sp, fontWeight = FontWeight.Bold, color = StudyText)
            Spacer(modifier = Modifier.height(4.dp))
            Text(label, fontSize = 13.sp, color = StudyText)
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun CreatePodScreen(
    onBack: () -> Unit,
    onCreate: (String, String, List<String>, Int) -> Unit,
) {
    val customCourseOption = "Custom"
    val courses = listOf(
        "Database Systems",
        "Algorithms",
        "Operating Systems",
        "Computer Networks",
        "Data Structures",
        "Software Engineering",
        customCourseOption,
    )
    val goals = listOf(
        "Midterm Prep",
        "Final Exam",
        "Daily Practice",
        "Review",
        "Contest Prep",
        "Concept Review",
    )

    var name by remember { mutableStateOf("") }
    var selectedCourse by remember { mutableStateOf(courses.first()) }
    var customCourse by remember { mutableStateOf("") }
    var selectedGoals by remember { mutableStateOf(setOf<String>()) }
    var maxMembers by remember { mutableStateOf(5f) }

    Scaffold(
        containerColor = MaterialTheme.colorScheme.background,
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .verticalScroll(rememberScrollState())
                .padding(24.dp),
        ) {
            IconButton(onClick = onBack, modifier = Modifier.testTag("create_pod_back_button")) {
                Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back")
            }
            Text("Create Pod", fontSize = 32.sp, fontWeight = FontWeight.Bold, color = StudyPrimary)
            Text("start a new study group", fontSize = 14.sp, color = StudyMutedText)
            Spacer(modifier = Modifier.height(24.dp))

            OutlinedTextField(
                value = name,
                onValueChange = { name = it },
                label = { Text("Pod Name") },
                placeholder = { Text("e.g. CSE 301 Warriors") },
                singleLine = true,
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("pod_name_input"),
            )
            Spacer(modifier = Modifier.height(18.dp))
            Text("Course", fontWeight = FontWeight.Bold, color = StudyText)
            Spacer(modifier = Modifier.height(8.dp))
            FlowRow(
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                courses.forEach { course ->
                    FilterChip(
                        selected = selectedCourse == course,
                        onClick = { selectedCourse = course },
                        label = { Text(course) },
                    )
                }
            }
            if (selectedCourse == customCourseOption) {
                Spacer(modifier = Modifier.height(10.dp))
                OutlinedTextField(
                    value = customCourse,
                    onValueChange = { customCourse = it },
                    label = { Text("Custom Course Name") },
                    placeholder = { Text("e.g. Artificial Intelligence") },
                    singleLine = true,
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("custom_course_input"),
                )
            }
            Spacer(modifier = Modifier.height(18.dp))
            Text("Goals", fontWeight = FontWeight.Bold, color = StudyText)
            Spacer(modifier = Modifier.height(8.dp))
            FlowRow(
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                goals.forEach { goal ->
                    val isSelected = goal in selectedGoals
                    FilterChip(
                        selected = isSelected,
                        onClick = {
                            selectedGoals = if (isSelected) selectedGoals - goal else selectedGoals + goal
                        },
                        label = { Text(goal) },
                    )
                }
            }
            Spacer(modifier = Modifier.height(18.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Text("Max Members", fontWeight = FontWeight.Bold, color = StudyText)
                Text("${maxMembers.roundToInt()}", fontWeight = FontWeight.Bold, color = StudyPrimary)
            }
            Slider(
                value = maxMembers,
                onValueChange = { maxMembers = it },
                valueRange = 2f..10f,
                steps = 7,
            )
            Spacer(modifier = Modifier.height(24.dp))
            val finalCourse = if (selectedCourse == customCourseOption) customCourse.trim() else selectedCourse
            Button(
                onClick = {
                    if (name.trim().isNotEmpty() && finalCourse.isNotEmpty()) {
                        onCreate(name.trim(), finalCourse, selectedGoals.toList(), maxMembers.roundToInt())
                    }
                },
                colors = ButtonDefaults.buttonColors(containerColor = StudyPrimary),
                shape = RoundedCornerShape(10.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .height(54.dp)
                    .testTag("submit_create_pod_button"),
            ) {
                Text("Create Pod", fontSize = 18.sp)
            }
        }
    }
}

@Composable
private fun PodDetailScreen(
    pod: StudyPod,
    currentUserId: String,
    currentUserEmail: String,
    onBack: () -> Unit,
    onJoin: () -> Unit,
    onLeave: () -> Unit,
    onCheckIn: () -> Unit,
    onAddSession: (String, String) -> Unit,
    onDeleteSession: (PodSession) -> Unit,
    onAddResource: (String, String, String) -> Unit,
    onDeleteResource: (PodResource) -> Unit,
) {
    var tabIndex by remember { mutableIntStateOf(0) }
    var showAddSession by remember { mutableStateOf(false) }
    var showAddResource by remember { mutableStateOf(false) }
    val isJoined = currentUserId in pod.memberUids

    Scaffold(
        containerColor = MaterialTheme.colorScheme.background,
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding),
        ) {
            IconButton(onClick = onBack, modifier = Modifier.testTag("pod_detail_back_button")) {
                Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back")
            }
            Column(modifier = Modifier.padding(horizontal = 22.dp)) {
                Text(pod.name, fontSize = 24.sp, fontWeight = FontWeight.Bold, color = StudyText)
                Text(pod.course, fontSize = 14.sp, color = StudyMutedText)
            }

            if (!isJoined) {
                Card(
                    colors = CardDefaults.cardColors(containerColor = StudyTagBg),
                    shape = RoundedCornerShape(14.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 22.dp, vertical = 12.dp),
                ) {
                    Row(
                        modifier = Modifier.padding(14.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text(
                            text = "Join this pod to add sessions, check in and share resources",
                            fontSize = 13.sp,
                            color = StudyText,
                            modifier = Modifier.weight(1f),
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Button(
                            onClick = onJoin,
                            colors = ButtonDefaults.buttonColors(containerColor = StudyPrimary),
                        ) {
                            Text("Join")
                        }
                    }
                }
            }

            TabRow(selectedTabIndex = tabIndex, contentColor = StudyPrimary) {
                Tab(selected = tabIndex == 0, onClick = { tabIndex = 0 }, text = { Text("Sessions") })
                Tab(selected = tabIndex == 1, onClick = { tabIndex = 1 }, text = { Text("Members") })
                Tab(selected = tabIndex == 2, onClick = { tabIndex = 2 }, text = { Text("Resources") })
            }

            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .verticalScroll(rememberScrollState())
                    .padding(22.dp),
            ) {
                when (tabIndex) {
                    0 -> {
                        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
                        val userLastCheckIn = if (pod.memberCheckIns.containsKey(currentUserId)) {
                            pod.memberCheckIns[currentUserId].orEmpty()
                        } else {
                            pod.lastCheckIn
                        }
                        val checkedToday = userLastCheckIn == today
                        Card(
                            colors = CardDefaults.cardColors(containerColor = StudyCard),
                            shape = RoundedCornerShape(18.dp),
                            modifier = Modifier.fillMaxWidth(),
                        ) {
                            Row(
                                modifier = Modifier.padding(16.dp),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Icon(Icons.Filled.LocalFireDepartment, contentDescription = "Streak", tint = StudyPrimary)
                                Spacer(modifier = Modifier.width(10.dp))
                                Column(modifier = Modifier.weight(1f)) {
                                    Text("Pod Streak", fontSize = 13.sp, color = StudyMutedText)
                                    Text("${shownStreak(pod, currentUserId)} days", fontSize = 18.sp, fontWeight = FontWeight.Bold)
                                }
                                if (isJoined) {
                                    Button(
                                        onClick = onCheckIn,
                                        enabled = !checkedToday,
                                        colors = ButtonDefaults.buttonColors(containerColor = StudyPrimary),
                                    ) {
                                        Text(if (checkedToday) "Checked in" else "Check In")
                                    }
                                }
                            }
                        }
                        Spacer(modifier = Modifier.height(20.dp))
                        Text("Upcoming", fontSize = 20.sp, fontWeight = FontWeight.Bold, color = StudyText)
                        Spacer(modifier = Modifier.height(12.dp))
                        if (pod.sessions.isEmpty()) {
                            Text("No upcoming sessions yet", color = StudyMutedText)
                        } else {
                            pod.sessions.forEach { session ->
                                Card(
                                    colors = CardDefaults.cardColors(containerColor = StudyCard),
                                    shape = RoundedCornerShape(14.dp),
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .padding(bottom = 12.dp),
                                ) {
                                    Row(
                                        modifier = Modifier.padding(14.dp),
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Icon(Icons.Filled.Star, contentDescription = "Session", tint = StudyText)
                                        Spacer(modifier = Modifier.width(12.dp))
                                        Column(modifier = Modifier.weight(1f)) {
                                            Text(session.title, fontSize = 15.sp, color = StudyText)
                                            Text(session.time, fontSize = 12.sp, color = StudyMutedText)
                                        }
                                        if (isJoined) {
                                            IconButton(onClick = { onDeleteSession(session) }) {
                                                Icon(Icons.Filled.DeleteOutline, contentDescription = "Delete session", tint = StudyError)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        if (isJoined) {
                            Spacer(modifier = Modifier.height(12.dp))
                            Button(
                                onClick = { showAddSession = true },
                                colors = ButtonDefaults.buttonColors(containerColor = StudyPrimary),
                                shape = RoundedCornerShape(14.dp),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(52.dp),
                            ) {
                                Text("Add Session", fontSize = 17.sp)
                            }
                        }
                    }

                    1 -> {
                        Text("${pod.members.size} of ${pod.maxMembers} members", color = StudyMutedText)
                        Spacer(modifier = Modifier.height(12.dp))
                        pod.members.forEachIndexed { idx, email ->
                            Card(
                                colors = CardDefaults.cardColors(containerColor = StudyCard),
                                shape = RoundedCornerShape(14.dp),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(bottom = 10.dp),
                            ) {
                                Row(
                                    modifier = Modifier.padding(14.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                ) {
                                    Box(
                                        modifier = Modifier
                                            .size(40.dp)
                                            .clip(CircleShape)
                                            .background(StudyPrimary),
                                        contentAlignment = Alignment.Center,
                                    ) {
                                        Text(email.firstOrNull()?.uppercase() ?: "?", color = Color.White)
                                    }
                                    Spacer(modifier = Modifier.width(12.dp))
                                    Text(email.substringBefore("@"), modifier = Modifier.weight(1f), color = StudyText)
                                    if (idx == 0) {
                                        Surface(color = StudyTagBg, shape = RoundedCornerShape(10.dp)) {
                                            Text(
                                                "Leader",
                                                fontSize = 11.sp,
                                                fontWeight = FontWeight.Bold,
                                                color = StudyPrimary,
                                                modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp),
                                            )
                                        }
                                    }
                                }
                            }
                        }
                        if (isJoined) {
                            Spacer(modifier = Modifier.height(12.dp))
                            OutlinedButton(
                                onClick = onLeave,
                                shape = RoundedCornerShape(14.dp),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(50.dp),
                            ) {
                                Text("Leave Pod", color = StudyError)
                            }
                        }
                    }

                    2 -> {
                        if (pod.resources.isEmpty()) {
                            Text("No resources shared yet", color = StudyMutedText)
                        } else {
                            pod.resources.forEach { res ->
                                Card(
                                    colors = CardDefaults.cardColors(containerColor = StudyCard),
                                    shape = RoundedCornerShape(14.dp),
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .padding(bottom = 12.dp),
                                ) {
                                    Row(
                                        modifier = Modifier.padding(14.dp),
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Icon(
                                            imageVector = if (res.type == "link") Icons.Filled.Link else Icons.Filled.Description,
                                            contentDescription = "Resource",
                                            tint = StudyPrimary,
                                        )
                                        Spacer(modifier = Modifier.width(12.dp))
                                        Column(modifier = Modifier.weight(1f)) {
                                            Text(res.title, fontSize = 15.sp, color = StudyText)
                                            Text(res.content, fontSize = 12.sp, color = StudyMutedText)
                                        }
                                        if (res.sharedBy == currentUserEmail) {
                                            IconButton(onClick = { onDeleteResource(res) }) {
                                                Icon(Icons.Filled.DeleteOutline, contentDescription = "Delete resource", tint = StudyError)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        if (isJoined) {
                            Spacer(modifier = Modifier.height(12.dp))
                            Button(
                                onClick = { showAddResource = true },
                                colors = ButtonDefaults.buttonColors(containerColor = StudyPrimary),
                                shape = RoundedCornerShape(14.dp),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(52.dp),
                            ) {
                                Text("Share Resource", fontSize = 17.sp)
                            }
                        }
                    }
                }
            }
        }
    }

    if (showAddSession) {
        var title by remember { mutableStateOf("") }
        var time by remember { mutableStateOf("2026-12-05T18:00:00") }
        AlertDialog(
            onDismissRequest = { showAddSession = false },
            title = { Text("Add Session") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    OutlinedTextField(
                        value = title,
                        onValueChange = { title = it },
                        label = { Text("Session Title") },
                    )
                    OutlinedTextField(
                        value = time,
                        onValueChange = { time = it },
                        label = { Text("Date & Time (ISO)") },
                    )
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        if (title.isNotBlank()) {
                            onAddSession(title, time)
                            showAddSession = false
                        }
                    }
                ) { Text("Save") }
            },
            dismissButton = {
                TextButton(onClick = { showAddSession = false }) { Text("Cancel") }
            },
        )
    }

    if (showAddResource) {
        var title by remember { mutableStateOf("") }
        var content by remember { mutableStateOf("") }
        var type by remember { mutableStateOf("note") }
        AlertDialog(
            onDismissRequest = { showAddResource = false },
            title = { Text("Share Resource") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        FilterChip(selected = type == "note", onClick = { type = "note" }, label = { Text("Note") })
                        FilterChip(selected = type == "link", onClick = { type = "link" }, label = { Text("Link") })
                    }
                    OutlinedTextField(
                        value = title,
                        onValueChange = { title = it },
                        label = { Text("Title") },
                    )
                    OutlinedTextField(
                        value = content,
                        onValueChange = { content = it },
                        label = { Text(if (type == "link") "URL" else "Note") },
                    )
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        if (title.isNotBlank() && content.isNotBlank()) {
                            onAddResource(title, type, content)
                            showAddResource = false
                        }
                    }
                ) { Text("Share") }
            },
            dismissButton = {
                TextButton(onClick = { showAddResource = false }) { Text("Cancel") }
            },
        )
    }
}

private fun shownStreak(pod: StudyPod, currentUserId: String): Int {
    val joined = currentUserId in pod.memberUids
    val baseStreak = if (joined && currentUserId in pod.memberStreaks) {
        pod.memberStreaks[currentUserId] ?: pod.streak
    } else {
        pod.streak
    }
    val baseLast = if (joined && currentUserId in pod.memberCheckIns) {
        pod.memberCheckIns[currentUserId].orEmpty()
    } else {
        pod.lastCheckIn
    }
    if (baseLast.isEmpty()) return baseStreak
    val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
    val today = fmt.format(Date())
    val cal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -1) }
    val yesterday = fmt.format(cal.time)
    return if (baseLast == today || baseLast == yesterday) baseStreak else 0
}
