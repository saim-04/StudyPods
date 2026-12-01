import 'package:flutter/material.dart';
import 'colors.dart';
import 'app_data.dart';

// ============================================================
// PAGE 4 : SCHEDULE + PROFILE SUMMARY PAGE
// Home page er bottom bar e "Schedule" e click korle ei page
// ============================================================
class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  // ============================================================
  // EXAM COUNTDOWN TEXT ("18 days left")
  // ============================================================
  String examText() {
    int? days = daysUntilExam();

    if (days == null) {
      return 'Tap to set exam date';
    }
    if (days < 0) {
      return 'Exam date passed';
    }
    if (days == 0) {
      return 'Exam is today';
    }
    if (days == 1) {
      return '1 day left';
    }
    return '$days days left';
  }

  // ============================================================
  // EXAM EDIT KORA (banner e click korle cholbe)
  // Prothome exam er naam, tarpor date jiggesh kore
  // ============================================================
  Future<void> editExam() async {
    TextEditingController nameController = TextEditingController(
      text: currentUser!.examName,
    );

    // 1. Exam er naam jiggesh koro
    String? name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Exam name'),
        content: TextField(
          controller: nameController,
          decoration: InputDecoration(hintText: 'e.g. Final Exams'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, nameController.text.trim());
            },
            child: Text('Next'),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty) return;
    if (!mounted) return;

    // 2. Exam er date jiggesh koro (calendar popup)
    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);

    DateTime initial = today;
    if (currentUser!.examDate != '') {
      DateTime old = DateTime.parse(currentUser!.examDate);
      if (!old.isBefore(today)) {
        initial = old;
      }
    }

    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(now.year + 3, now.month, now.day),
      helpText: 'Select exam date',
    );

    if (picked == null) return;

    setExam(name, picked);
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Join kora shob pod er upcoming session (somoy onujayi)
    List<SessionWithPod> sessions = allUpcomingSessions();

    return SingleChildScrollView(
      padding: EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 16),

          // ---------- TITLE ("Schedule") ----------
          Text(
            'Schedule',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          SizedBox(height: 4),

          // ---------- SUBTITLE ----------
          Text(
            'All sessions across your pods',
            style: TextStyle(fontSize: 14, color: mutedTextColor),
          ),
          SizedBox(height: 20),

          // ---------- EXAM COUNTDOWN BANNER (click korle exam change hoy) ----------
          GestureDetector(
            onTap: () {
              editExam();
            },
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentUser!.examDate == ''
                              ? 'Exam Countdown'
                              : currentUser!.examName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          examText(),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.edit, color: Colors.white70),
                ],
              ),
            ),
          ),
          SizedBox(height: 28),

          // ---------- "UPCOMING SESSIONS" HEADING ----------
          Text(
            'Upcoming Sessions',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          SizedBox(height: 14),

          // ---------- SESSION NA THAKLE ----------
          if (sessions.isEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'No upcoming sessions. Open a pod and add one.',
                style: TextStyle(fontSize: 14, color: mutedTextColor),
              ),
            ),

          // ---------- SESSION CARD GULO ----------
          for (SessionWithPod item in sessions) sessionCard(item),

          Divider(color: Colors.black45),
          SizedBox(height: 16),

          // ---------- PROFILE (gol avatar + naam) ----------
          Row(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: primaryColor,
                child: Text(
                  initialOf(currentUser!.name),
                  style: TextStyle(fontSize: 34, color: Colors.white),
                ),
              ),
              SizedBox(width: 18),
              Expanded(
                child: Text(
                  currentUser!.name,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 28),

          // ---------- STAT BOX 1 + STAT BOX 2 ----------
          Row(
            children: [
              Expanded(
                child: statBox('${combinedStreak()} Days', 'Combined Streak'),
              ),
              SizedBox(width: 16),
              Expanded(child: statBox('${myPods().length}', 'Active Pods')),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EKTA SESSION CARD (date bamdike + title + pod er naam)
  // ============================================================
  Widget sessionCard(SessionWithPod item) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // Date (27 / Aug)
          Column(
            children: [
              Text(
                '${item.session.time.day}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              Text(
                monthName(item.session.time.month),
                style: TextStyle(fontSize: 12, color: textColor),
              ),
            ],
          ),
          SizedBox(width: 28),

          // Session er naam + pod er naam + somoy
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.session.title,
                  style: TextStyle(fontSize: 16, color: textColor),
                ),
                SizedBox(height: 2),
                Text(
                  '${item.pod.name} . ${formatTime(item.session.time)}',
                  style: TextStyle(fontSize: 12, color: mutedTextColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EKTA STAT BOX (44 Days / Combined Streak)
  // ============================================================
  Widget statBox(String value, String label) {
    return Container(
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: statCardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 13, color: textColor)),
        ],
      ),
    );
  }
}
