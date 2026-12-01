import 'package:flutter/material.dart';
import 'colors.dart';
import 'models.dart';
import 'app_data.dart';

// ============================================================
// ADD SESSION PAGE (Pod Detail er "Add Session" button e click korle ashbe)
// ============================================================
class AddSessionPage extends StatefulWidget {
  final Pod pod;

  const AddSessionPage({super.key, required this.pod});

  @override
  State<AddSessionPage> createState() => _AddSessionPageState();
}

class _AddSessionPageState extends State<AddSessionPage> {
  // Session title input box e ja likha hobe
  TextEditingController titleController = TextEditingController();

  // Kon date ar somoy select kora hoise (select na korle null)
  DateTime? pickedDate;
  TimeOfDay? pickedTime;

  // Calendar popup khule date select korte dey
  Future<void> pickDate() async {
    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);

    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: DateTime(now.year + 2, now.month, now.day),
    );

    if (picked != null) {
      setState(() {
        pickedDate = picked;
      });
    }
  }

  // Clock popup khule somoy select korte dey
  Future<void> pickTime() async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: 18, minute: 0),
    );

    if (picked != null) {
      setState(() {
        pickedTime = picked;
      });
    }
  }

  // Save button e click korle eta cholbe
  void doSave() {
    if (titleController.text.trim().isEmpty) {
      showMessage(context, 'Please enter a session title');
      return;
    }
    if (pickedDate == null || pickedTime == null) {
      showMessage(context, 'Please select a date and a time');
      return;
    }

    // Date + somoy ek sathe jora lagiye ekta DateTime banano
    DateTime time = DateTime(
      pickedDate!.year,
      pickedDate!.month,
      pickedDate!.day,
      pickedTime!.hour,
      pickedTime!.minute,
    );

    if (!time.isAfter(DateTime.now())) {
      showMessage(context, 'Please pick a future date and time');
      return;
    }

    addSession(widget.pod, titleController.text.trim(), time);
    showMessage(context, 'Session added');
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
                'Add Session',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              SizedBox(height: 6),

              // ---------- SUBTITLE (pod er naam) ----------
              Text(
                'for ${widget.pod.name}',
                style: TextStyle(fontSize: 14, color: mutedTextColor),
              ),
              SizedBox(height: 30),

              // ---------- SESSION TITLE LABEL + INPUT ----------
              Text(
                'Session Title',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 8),
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  hintText: 'e.g. Normalization recap',
                  filled: true,
                  fillColor: inputColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 22),

              // ---------- DATE LABEL + DATE BOX ----------
              Text(
                'Date',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 8),
              GestureDetector(
                onTap: () {
                  pickDate();
                },
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: inputColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month, color: primaryColor),
                      SizedBox(width: 12),
                      Text(
                        pickedDate == null
                            ? 'Select date'
                            : '${formatDay(pickedDate!)}, ${pickedDate!.year}',
                        style: TextStyle(fontSize: 15, color: textColor),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 22),

              // ---------- TIME LABEL + TIME BOX ----------
              Text(
                'Time',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 8),
              GestureDetector(
                onTap: () {
                  pickTime();
                },
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: inputColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.access_time, color: primaryColor),
                      SizedBox(width: 12),
                      Text(
                        pickedTime == null
                            ? 'Select time'
                            : '${two(pickedTime!.hour)}:${two(pickedTime!.minute)}',
                        style: TextStyle(fontSize: 15, color: textColor),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 40),

              // ---------- SAVE BUTTON ----------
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
                    doSave();
                  },
                  child: Text(
                    'Save Session',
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
}
