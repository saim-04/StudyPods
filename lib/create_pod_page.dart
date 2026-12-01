import 'package:flutter/material.dart';
import 'colors.dart';
import 'app_data.dart';

// ============================================================
// CREATE POD PAGE (Home page er "New Pod" button e click korle ashbe)
// ============================================================
class CreatePodPage extends StatefulWidget {
  const CreatePodPage({super.key});

  @override
  State<CreatePodPage> createState() => _CreatePodPageState();
}

class _CreatePodPageState extends State<CreatePodPage> {
  static const String customCourseOption = 'Other (Custom Course)';

  // Dropdown e jei course gulo dekhabe
  List<String> courses = [
    'Database Systems',
    'Algorithms',
    'Operating Systems',
    'Computer Networks',
    'Data Structures',
    'Software Engineering',
    'Microprocessors',
    'Computer Architecture',
    customCourseOption,
  ];

  // Goal chip e jei goal gulo dekhabe
  List<String> goals = [
    'Midterm Prep',
    'Final Exam',
    'Daily Practice',
    'Review',
    'Contest Prep',
    'Concept Review',
  ];

  // Kon kon goal select kora ase
  Set<String> selectedGoals = {};

  // Max members slider er value
  double maxMembers = 5;

  // Pod Name input box e ja likha hobe ta ekhane thakbe
  TextEditingController nameController = TextEditingController();
  TextEditingController customCourseController = TextEditingController();

  // Dropdown theke kon course select kora hoise (kichu select na korle null)
  String? selectedCourse;

  @override
  void dispose() {
    nameController.dispose();
    customCourseController.dispose();
    super.dispose();
  }

  // Create Pod button e click korle eta cholbe
  void doCreate() {
    if (nameController.text.trim().isEmpty) {
      showMessage(context, 'Please enter a pod name');
      return;
    }

    String finalCourse = selectedCourse == customCourseOption
        ? customCourseController.text.trim()
        : (selectedCourse ?? '');

    if (finalCourse.isEmpty) {
      showMessage(
        context,
        selectedCourse == customCourseOption
            ? 'Please enter your course name'
            : 'Please select a course',
      );
      return;
    }

    // Notun pod toiri hoy (app_data.dart er createPod function)
    createPod(
      nameController.text.trim(),
      finalCourse,
      selectedGoals.toList(),
      maxMembers.round(),
    );

    showMessage(context, 'Pod created successfully!');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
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
              SizedBox(height: 10),

              // ---------- TITLE ----------
              Text(
                'Create Pod',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              SizedBox(height: 6),

              // ---------- SUBTITLE ----------
              Text(
                'start a new study group',
                style: TextStyle(fontSize: 14, color: mutedTextColor),
              ),
              SizedBox(height: 30),

              // ---------- POD NAME LABEL + INPUT ----------
              Text(
                'Pod Name',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 8),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  hintText: 'e.g. CSE 301 Warriors',
                  filled: true,
                  fillColor: inputColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 22),

              // ---------- COURSE LABEL + DROPDOWN ----------
              Text(
                'Course',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                hint: Text('Select a course'),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: inputColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: [
                  for (String course in courses)
                    DropdownMenuItem(value: course, child: Text(course)),
                ],
                onChanged: (value) {
                  setState(() {
                    selectedCourse = value;
                  });
                },
              ),
              if (selectedCourse == customCourseOption) ...[
                SizedBox(height: 12),
                TextField(
                  controller: customCourseController,
                  decoration: InputDecoration(
                    hintText: 'Enter custom course name',
                    filled: true,
                    fillColor: inputColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 22),

              // ---------- GOALS LABEL + CHIPS ----------
              Text(
                'Goals',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [for (String goal in goals) goalChip(goal)],
              ),
              SizedBox(height: 22),

              // ---------- MAX MEMBERS LABEL + NUMBER ----------
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Max Members',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  Text(
                    '${maxMembers.round()}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),

              // ---------- MAX MEMBERS SLIDER ----------
              Slider(
                value: maxMembers,
                min: 2,
                max: 10,
                divisions: 8,
                activeColor: primaryColor,
                onChanged: (value) {
                  setState(() {
                    maxMembers = value;
                  });
                },
              ),
              SizedBox(height: 30),

              // ---------- CREATE POD BUTTON ----------
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    doCreate();
                  },
                  child: Text(
                    'Create Pod',
                    style: TextStyle(fontSize: 22, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // EKTA GOAL CHIP (click korle select/unselect hoy)
  // ============================================================
  Widget goalChip(String goal) {
    return FilterChip(
      label: Text(goal),
      selected: selectedGoals.contains(goal),
      selectedColor: tagBgColor,
      backgroundColor: cardColor,
      checkmarkColor: primaryColor,
      side: BorderSide.none,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: selectedGoals.contains(goal) ? primaryColor : textColor,
      ),
      onSelected: (bool isSelected) {
        setState(() {
          if (isSelected) {
            selectedGoals.add(goal);
          } else {
            selectedGoals.remove(goal);
          }
        });
      },
    );
  }
}
