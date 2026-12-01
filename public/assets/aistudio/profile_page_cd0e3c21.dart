import 'package:flutter/material.dart';
import 'colors.dart';
import 'models.dart';
import 'app_data.dart';
import 'login_page.dart';

// ============================================================
// PROFILE PAGE (bottom bar er "Profile" tab e click korle ashbe)
// ============================================================
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Join kora pod gulo (streak list er jonno)
    List<Pod> joinedPods = myPods();

    return SingleChildScrollView(
      padding: EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 16),

          // ---------- TITLE ("Profile") ----------
          Text(
            'Profile',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          SizedBox(height: 24),

          // ---------- AVATAR + NAME + EMAIL ----------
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentUser!.name,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    Text(
                      currentUser!.email,
                      style: TextStyle(fontSize: 14, color: mutedTextColor),
                    ),
                  ],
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
              Expanded(child: statBox('${joinedPods.length}', 'Active Pods')),
            ],
          ),
          SizedBox(height: 28),

          // ---------- "STREAKS BY POD" HEADING ----------
          Text(
            'Streaks by Pod',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          SizedBox(height: 14),

          // ---------- POD NA THAKLE ----------
          if (joinedPods.isEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'You have not joined any pod yet',
                style: TextStyle(fontSize: 14, color: mutedTextColor),
              ),
            ),

          // ---------- PROTI POD ER STREAK ROW ----------
          for (Pod pod in joinedPods)
            streakRow(pod.name, '${shownStreak(pod)}d'),
          SizedBox(height: 10),

          // ---------- LOG OUT BUTTON ----------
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
              onPressed: () {
                // Log Out korle abar Login page e jabe (ager shob page muche jabe)
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => LoginPage()),
                  (route) => false,
                );
                logOut();
              },
              child: Text(
                'Log Out',
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Ekta stat box (44 Days / Combined Streak)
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

  // Ekta streak row (pod er naam + streak)
  Widget streakRow(String podName, String streak) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(podName, style: TextStyle(fontSize: 15, color: textColor)),
          Text(
            streak,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }
}
