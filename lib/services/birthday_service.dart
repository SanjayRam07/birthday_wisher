import 'package:birthday_wisher/models/birthday.dart';
import 'package:hive/hive.dart';

class BirthdayService {
  static const String birthdayBoxName = 'birthdays';

  static Future<void> init() async {
    await Hive.openBox<Birthday>(birthdayBoxName);
  }

  // open box
  static Box<Birthday> openBox() => Hive.box<Birthday>(birthdayBoxName);

  // Add new birthday
  static Future<void> addBirthday(Birthday birthday) async {
    final box = openBox();
    await box.add(birthday);
  }

  // Get all birthdays
  static List<Birthday> getAllBirthdays() {
    final box = openBox();
    return box.values.toList();
  }

  // Delete birthday by index
  static Future<void> deleteBirthdayAt(int index) async {
    await openBox().deleteAt(index);
  }

  // Delete birthday by key
  static Future<void> deleteBirthday(Birthday birthday) async {
    await birthday.delete();
  }

  // Update birthday by key
  static Future<void> updateBirthday(int key, Birthday birthday) async {
    final box = openBox();
    await box.put(key, birthday);
  }

  // clear all birthdays
  static Future<void> clearAllBirthdays() async {
    final box = openBox();
    await box.clear();
  }
}