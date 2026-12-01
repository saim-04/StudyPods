import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'colors.dart';
import 'models.dart';
import 'app_data.dart';
import 'add_session_page.dart';
import 'add_resource_page.dart';

// ============================================================
// PAGE 3 : POD DETAIL PAGE
// 3 ta tab ase: Sessions, Members, Resources
// Home page theke pura "pod" ta ei page e ashe
// ============================================================
class PodDetailPage extends StatefulWidget {
  final Pod pod;

  const PodDetailPage({super.key, required this.pod});

  @override
  State<PodDetailPage> createState() => _PodDetailPageState();
}

class _PodDetailPageState extends State<PodDetailPage> {
  // Real-time synced pod lookup (Firestore update ashle latest pod pabe)
  Pod get pod {
    if (widget.pod.id.isNotEmpty) {
      for (Pod p in pods) {
        if (p.id == widget.pod.id) return p;
      }
    }
    return widget.pod;
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    dataVersion.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    dataVersion.removeListener(_onDataChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: backgroundColor,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------- BACK BUTTON ----------
              IconButton(
                icon: Icon(Icons.arrow_back),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),

              // ---------- POD NAME + COURSE (upore) ----------
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pod.name,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      pod.course,
                      style: TextStyle(fontSize: 14, color: mutedTextColor),
                    ),
                  ],
                ),
              ),

              // ---------- JOIN BANNER (shudhu join kora na thakle) ----------
              if (!isJoined(pod)) joinBanner(),
              SizedBox(height: 16),

              // ---------- TAB BAR (Sessions | Members | Resources) ----------
              TabBar(
                labelColor: primaryColor,
                unselectedLabelColor: textColor,
                indicatorColor: primaryColor,
                tabs: [
                  Tab(text: 'Sessions'),
                  Tab(text: 'Members'),
                  Tab(text: 'Resources'),
                ],
              ),

              // ---------- TAB ER CONTENT ----------
              Expanded(
                child: TabBarView(
                  children: [sessionsTab(), membersTab(), resourcesTab()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // JOIN BANNER (join kora na thakle upore dekhay)
  // ============================================================
  Widget joinBanner() {
    return Container(
      margin: EdgeInsets.fromLTRB(22, 14, 22, 0),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tagBgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Join this pod to add sessions, check in and share resources',
              style: TextStyle(fontSize: 13, color: textColor),
            ),
          ),
          SizedBox(width: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              String? error = joinPod(pod);
              if (error != null) {
                showMessage(context, error);
                return;
              }
              setState(() {});
              showMessage(context, 'You joined ${pod.name}');
            },
            child: Text('Join', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TAB 1 : SESSIONS
  // ============================================================
  Widget sessionsTab() {
    List<Session> upcoming = upcomingSessions(pod);
    bool joined = isJoined(pod);

    return SingleChildScrollView(
      padding: EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- NEXT SESSION BOX ----------
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Next Session',
                  style: TextStyle(fontSize: 13, color: mutedTextColor),
                ),
                SizedBox(height: 4),
                Text(
                  upcoming.isEmpty
                      ? 'No session planned'
                      : '${formatTime(upcoming[0].time)} . ${formatDay(upcoming[0].time)}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),

          // ---------- POD STREAK BOX + CHECK IN BUTTON ----------
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Icon(Icons.local_fire_department, color: primaryColor),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pod Streak',
                        style: TextStyle(fontSize: 13, color: mutedTextColor),
                      ),
                      Text(
                        '${shownStreak(pod)} days',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (joined) checkInButton(),
              ],
            ),
          ),
          SizedBox(height: 28),

          // ---------- "UPCOMING" HEADING ----------
          Text(
            'Upcoming',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          SizedBox(height: 14),

          // ---------- SESSION NA THAKLE ----------
          if (upcoming.isEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'No upcoming sessions yet',
                style: TextStyle(fontSize: 14, color: mutedTextColor),
              ),
            ),

          // ---------- SESSION GULO ----------
          for (Session s in upcoming) sessionRow(s, joined),
          SizedBox(height: 10),

          // ---------- ADD SESSION BUTTON (shudhu join kora thakle) ----------
          if (joined)
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () async {
                  // Add Session page e jabe, ferot ashle list refresh hobe
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddSessionPage(pod: pod),
                    ),
                  );
                  setState(() {});
                },
                child: Text(
                  'Add Session',
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Check In button (ajke check in hoye gele "Checked in today" dekhay)
  Widget checkInButton() {
    bool done = checkedInToday(pod);

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        disabledBackgroundColor: tagBgColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: done
          ? null
          : () {
              checkIn(pod);
              setState(() {});
              showMessage(
                context,
                'Checked in! Streak is now ${shownStreak(pod)} days',
              );
            },
      child: Text(
        done ? 'Checked in today' : 'Check In',
        style: TextStyle(color: done ? primaryColor : Colors.white),
      ),
    );
  }

  // Ekta session row (star icon + naam + somoy + delete button)
  Widget sessionRow(Session s, bool joined) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.star, color: textColor),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title, style: TextStyle(fontSize: 15, color: textColor)),
                SizedBox(height: 2),
                Text(
                  '${formatDay(s.time)} . ${formatTime(s.time)}',
                  style: TextStyle(fontSize: 12, color: mutedTextColor),
                ),
              ],
            ),
          ),
          if (joined)
            IconButton(
              icon: Icon(Icons.delete_outline, color: errorColor),
              onPressed: () {
                deleteSession(pod, s);
                setState(() {});
                showMessage(context, 'Session deleted');
              },
            ),
        ],
      ),
    );
  }

  // ============================================================
  // TAB 2 : MEMBERS
  // ============================================================
  Widget membersTab() {
    bool joined = isJoined(pod);

    return SingleChildScrollView(
      padding: EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${pod.members.length} of ${pod.maxMembers} members',
            style: TextStyle(fontSize: 14, color: mutedTextColor),
          ),
          SizedBox(height: 14),

          // ---------- MEMBER GULO (prothom jon = leader) ----------
          for (int i = 0; i < pod.members.length; i++)
            memberRow(pod.members[i], i == 0),
          SizedBox(height: 10),

          // ---------- LEAVE POD BUTTON (shudhu join kora thakle) ----------
          if (joined)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: errorColor,
                side: BorderSide(color: errorColor),
                minimumSize: Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                confirmLeave();
              },
              child: Text('Leave Pod', style: TextStyle(fontSize: 16)),
            ),
        ],
      ),
    );
  }

  // Ekta member row (gol avatar + naam + Leader/You label)
  Widget memberRow(String email, bool isLeader) {
    String name = displayName(email);
    bool isMe = email == currentUser!.email;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: primaryColor,
            child: Text(
              initialOf(name), // naam er prothom akkhor
              style: TextStyle(color: Colors.white),
            ),
          ),
          SizedBox(width: 14),
          Text(name, style: TextStyle(fontSize: 16, color: textColor)),
          Spacer(),
          if (isLeader) smallLabel('Leader'),
          if (isLeader && isMe) SizedBox(width: 6),
          if (isMe) smallLabel('You'),
        ],
      ),
    );
  }

  // Choto label (Leader, You)
  Widget smallLabel(String text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tagBgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
      ),
    );
  }

  // Pod theke ber howar age "sure?" jiggesh kore
  Future<void> confirmLeave() async {
    bool? sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Leave pod?'),
        content: Text('You will leave ${pod.name}.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: Text('Leave', style: TextStyle(color: errorColor)),
          ),
        ],
      ),
    );

    if (sure == true) {
      String podName = pod.name;
      leavePod(pod);
      if (!mounted) return;
      showMessage(context, 'You left $podName');
      Navigator.pop(context);
    }
  }

  // ============================================================
  // TAB 3 : RESOURCES
  // ============================================================
  Widget resourcesTab() {
    bool joined = isJoined(pod);

    return SingleChildScrollView(
      padding: EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- RESOURCE NA THAKLE ----------
          if (pod.resources.isEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'No resources shared yet',
                style: TextStyle(fontSize: 14, color: mutedTextColor),
              ),
            ),

          // ---------- RESOURCE GULO ----------
          for (Resource r in pod.resources) resourceRow(r),
          SizedBox(height: 10),

          // ---------- SHARE RESOURCE BUTTON (shudhu join kora thakle) ----------
          if (joined)
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddResourcePage(pod: pod),
                    ),
                  );
                  setState(() {});
                },
                child: Text(
                  'Share Resource',
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Ekta resource row (icon + naam + kon share korse). Click korle details dekhay.
  Widget resourceRow(Resource r) {
    return GestureDetector(
      onTap: () {
        showResource(r);
      },
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(bottom: 14),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              r.type == 'link' ? Icons.link : Icons.description,
              color: primaryColor,
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.title,
                    style: TextStyle(fontSize: 15, color: textColor),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Shared by ${displayName(r.sharedBy)}',
                    style: TextStyle(fontSize: 12, color: mutedTextColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Resource er full content ekta popup e dekhay (Copy / Delete / Close button shoho)
  void showResource(Resource r) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(r.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Shared by ${displayName(r.sharedBy)}',
                style: TextStyle(fontSize: 12, color: mutedTextColor),
              ),
              SizedBox(height: 12),
              SelectableText(r.content),
            ],
          ),
        ),
        actions: [
          // Delete shudhu je share korse se dekhbe
          if (r.sharedBy == currentUser!.email)
            TextButton(
              onPressed: () {
                deleteResource(pod, r);
                Navigator.pop(dialogContext);
                setState(() {});
              },
              child: Text('Delete', style: TextStyle(color: errorColor)),
            ),
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: r.content));
              Navigator.pop(dialogContext);
              showMessage(context, 'Copied to clipboard');
            },
            child: Text(r.type == 'link' ? 'Copy Link' : 'Copy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: Text('Close'),
          ),
        ],
      ),
    );
  }
}
