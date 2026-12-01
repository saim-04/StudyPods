import 'package:shared_preferences/shared_preferences.dart';

// ============================================================
// STORAGE -- data phone/browser e save kore rakhe,
// jate app bondho kore abar khulleo data thake.
// Firebase Cloud Firestore er sathe local cache hishebe kaj kore.
// ============================================================

const String storageKey = 'studypods_data';

// Save kora data poro (kichu save kora na thakle null dey)
Future<String?> readFromDisk() async {
  try {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(storageKey);
  } catch (e) {
    return null;
  }
}

// Data save koro
Future<void> saveToDisk(String text) async {
  try {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, text);
  } catch (e) {
    // save na hole kichu korar nai, app cholte thakbe
  }
}
