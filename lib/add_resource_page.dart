import 'package:flutter/material.dart';
import 'colors.dart';
import 'models.dart';
import 'app_data.dart';

// ============================================================
// ADD RESOURCE PAGE (Pod Detail er "Share Resource" button e click korle ashbe)
// Note (text) ba Link share kora jay
// ============================================================
class AddResourcePage extends StatefulWidget {
  final Pod pod;

  const AddResourcePage({super.key, required this.pod});

  @override
  State<AddResourcePage> createState() => _AddResourcePageState();
}

class _AddResourcePageState extends State<AddResourcePage> {
  TextEditingController titleController = TextEditingController();
  TextEditingController contentController = TextEditingController();

  // Kon type select kora: 'note' ba 'link'
  String type = 'note';

  // Share button e click korle eta cholbe
  void doShare() {
    String title = titleController.text.trim();
    String content = contentController.text.trim();

    if (title.isEmpty) {
      showMessage(context, 'Please enter a title');
      return;
    }
    if (content.isEmpty) {
      showMessage(
        context,
        type == 'link' ? 'Please enter the link' : 'Please write the note',
      );
      return;
    }
    if (type == 'link' && !content.startsWith('http')) {
      showMessage(context, 'A link must start with http');
      return;
    }

    addResource(widget.pod, title, type, content);
    showMessage(context, 'Resource shared');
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
                'Share Resource',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              SizedBox(height: 6),

              // ---------- SUBTITLE (pod er naam) ----------
              Text(
                'with ${widget.pod.name}',
                style: TextStyle(fontSize: 14, color: mutedTextColor),
              ),
              SizedBox(height: 30),

              // ---------- TYPE LABEL + NOTE / LINK CHIP ----------
              Text(
                'Type',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  typeChip('Note', 'note'),
                  SizedBox(width: 10),
                  typeChip('Link', 'link'),
                ],
              ),
              SizedBox(height: 22),

              // ---------- TITLE LABEL + INPUT ----------
              Text(
                'Title',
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
                  hintText: 'e.g. Normalization notes',
                  filled: true,
                  fillColor: inputColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 22),

              // ---------- NOTE / LINK LABEL + INPUT ----------
              Text(
                type == 'link' ? 'Link' : 'Note',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              SizedBox(height: 8),
              TextField(
                controller: contentController,
                maxLines: type == 'link' ? 1 : 5,
                decoration: InputDecoration(
                  hintText: type == 'link'
                      ? 'https://...'
                      : 'Write your note here',
                  filled: true,
                  fillColor: inputColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 40),

              // ---------- SHARE BUTTON ----------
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
                    doShare();
                  },
                  child: Text(
                    'Share',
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
  // EKTA TYPE CHIP (Note / Link, click korle select hoy)
  // ============================================================
  Widget typeChip(String label, String value) {
    bool selected = type == value;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: tagBgColor,
      backgroundColor: cardColor,
      side: BorderSide.none,
      labelStyle: TextStyle(
        fontWeight: FontWeight.bold,
        color: selected ? primaryColor : textColor,
      ),
      onSelected: (bool isSelected) {
        setState(() {
          type = value;
        });
      },
    );
  }
}
