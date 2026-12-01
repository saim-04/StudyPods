import 'package:flutter/material.dart';
import 'colors.dart';
import 'models.dart';
import 'app_data.dart';
import 'create_pod_page.dart';
import 'pod_detail_page.dart';
import 'profile_page.dart';
import 'schedule_page.dart';

// ============================================================
// PAGE 2 : HOME PAGE (Your Pods) + BOTTOM NAVIGATION BAR
// Pod er data "pods" list e thake (app_data.dart file e)
// ============================================================
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Kon tab select kora ase: 0 = Pods, 1 = Schedule, 2 = Profile
  int currentTab = 0;

  // Search box e ja likha hobe ta ekhane thakbe
  TextEditingController searchController = TextEditingController();

  // ============================================================
  // SEARCH FILTER
  // Pod er naam, course ba tag er sathe search text mile gele true dey
  // ============================================================
  bool matchesSearch(Pod pod) {
    String text = searchController.text.toLowerCase().trim();

    if (text.isEmpty) {
      return true;
    }
    if (pod.name.toLowerCase().contains(text)) {
      return true;
    }
    if (pod.course.toLowerCase().contains(text)) {
      return true;
    }
    for (String tag in pod.tags) {
      if (tag.toLowerCase().contains(text)) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: dataVersion,
          builder: (context, _, __) {
            if (currentTab == 0) {
              return podsList(); // Pods tab
            } else if (currentTab == 1) {
              return SchedulePage(); // Schedule tab
            } else {
              return ProfilePage(); // Profile tab
            }
          },
        ),
      ),

      // ---------- "NEW POD" BUTTON (shudhu Pods tab e dekhabe) ----------
      floatingActionButton: currentTab == 0
          ? FloatingActionButton.extended(
              backgroundColor: primaryColor,
              onPressed: () async {
                // "New Pod" e click korle Create Pod page e jabe
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => CreatePodPage()),
                );
                // Ferot ashle list abar dekhao (notun pod add hoye thakte pare)
                setState(() {});
              },
              label: Text(
                'New Pod',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,

      // ---------- BOTTOM NAVIGATION BAR ----------
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentTab,
        selectedItemColor: primaryColor,
        unselectedItemColor: mutedTextColor,
        onTap: (index) {
          setState(() {
            currentTab = index;
          });
        },
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.groups), label: 'Pods'),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: 'Schedule',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  // ============================================================
  // PODS LIST (Home page er main content)
  // ============================================================
  Widget podsList() {
    // Search er por pod gulo 2 bhage bhag hobe:
    // myList = je pod e join kora ase, otherList = join kora nai
    List<Pod> myList = [];
    List<Pod> otherList = [];
    for (Pod pod in pods) {
      if (!matchesSearch(pod)) {
        continue;
      }
      if (isJoined(pod)) {
        myList.add(pod);
      } else {
        otherList.add(pod);
      }
    }

    bool isSearching = searchController.text.trim() != '';

    return SingleChildScrollView(
      padding: EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 16),

          // ---------- TITLE ("Your Pods") ----------
          Text(
            'Your Pods',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          SizedBox(height: 4),

          // ---------- SUBTITLE (join kora pod er shonkha automatic ashe) ----------
          Text(
            '${myPods().length} active study pods',
            style: TextStyle(fontSize: 14, color: mutedTextColor),
          ),
          SizedBox(height: 20),

          // ---------- SEARCH BOX (likhle pod list filter hoy) ----------
          TextField(
            controller: searchController,
            onChanged: (value) {
              setState(() {});
            },
            decoration: InputDecoration(
              hintText: 'Search by course or goal',
              filled: true,
              fillColor: cardColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          SizedBox(height: 24),

          // ---------- JOIN KORA POD GULO ----------
          for (Pod pod in myList) podCard(pod),

          // ---------- KONO POD JOIN KORA NA THAKLE ----------
          if (myList.isEmpty && !isSearching)
            Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: Text(
                'You have not joined any pod yet. Join one below or create a new pod.',
                style: TextStyle(fontSize: 14, color: mutedTextColor),
              ),
            ),

          // ---------- DISCOVER PODS (join kora nai emon pod) ----------
          if (otherList.isNotEmpty)
            Text(
              'Discover Pods',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          if (otherList.isNotEmpty) SizedBox(height: 14),
          for (Pod pod in otherList) podCard(pod),

          // ---------- SEARCH E KICHU NA PELE ----------
          if (myList.isEmpty && otherList.isEmpty && isSearching)
            Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(
                child: Text(
                  'No pods found',
                  style: TextStyle(fontSize: 16, color: mutedTextColor),
                ),
              ),
            ),

          // "New Pod" button er niche jaygar jonno
          SizedBox(height: 80),
        ],
      ),
    );
  }

  // ============================================================
  // EKTA POD CARD (list er proti pod er jonno ekta kore)
  // ============================================================
  Widget podCard(Pod pod) {
    return GestureDetector(
      // Card e click korle Pod Detail page e jabe
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => PodDetailPage(pod: pod)),
        );
        // Ferot ashle card abar dekhao (join/leave/streak change hoye thakte pare)
        setState(() {});
      },
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(bottom: 18),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pod er naam
            Text(
              pod.name,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            SizedBox(height: 6),

            // Course er naam
            Text(
              pod.course,
              style: TextStyle(fontSize: 14, color: mutedTextColor),
            ),
            SizedBox(height: 12),

            // Tag gulo (Midterm Prep, Daily Practice)
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [for (String tag in pod.tags) tagChip(tag)],
            ),
            SizedBox(height: 12),

            Divider(color: Colors.black26),

            // Members ar Streak (card er niche)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  pod.members.length == 1
                      ? '1 member'
                      : '${pod.members.length} members',
                  style: TextStyle(color: textColor),
                ),
                Text(
                  'streak ${shownStreak(pod)}d',
                  style: TextStyle(color: textColor),
                ),
              ],
            ),

            // JOIN BUTTON (shudhu jei pod e join kora nai segulote dekhabe)
            if (!isJoined(pod)) joinButton(pod),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // JOIN POD BUTTON
  // Click korle pod e join hoy. Pod full hole "Pod is full" dekhay.
  // ============================================================
  Widget joinButton(Pod pod) {
    // Pod full hole button er jaygay text dekhabe
    if (pod.members.length >= pod.maxMembers) {
      return Padding(
        padding: EdgeInsets.only(top: 12),
        child: Text(
          'Pod is full',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: mutedTextColor,
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(top: 12),
      child: SizedBox(
        width: double.infinity,
        height: 42,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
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
          child: Text(
            'Join Pod',
            style: TextStyle(fontSize: 15, color: Colors.white),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // EKTA TAG (choto rounded box)
  // ============================================================
  Widget tagChip(String text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: tagBgColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
      ),
    );
  }
}
