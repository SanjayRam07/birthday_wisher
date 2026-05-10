import 'package:flutter/foundation.dart';
import '../models/birthday_person.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class BirthdayProvider with ChangeNotifier {
  List<BirthdayPerson> _birthdays = [];
  bool _isLoading = false;

  List<BirthdayPerson> get birthdays => _sortBirthdays(_birthdays);
  bool get isLoading => _isLoading;

  List<BirthdayPerson> _sortBirthdays(List<BirthdayPerson> list) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    list.sort((a, b) {
      final aDate = DateTime(now.year, a.birthDateTime.month, a.birthDateTime.day);
      final bDate = DateTime(now.year, b.birthDateTime.month, b.birthDateTime.day);
      
      final aIsPast = aDate.isBefore(today);
      final bIsPast = bDate.isBefore(today);
      
      // Today's birthdays come first
      if (a.isBirthdayToday && !b.isBirthdayToday) return -1;
      if (!a.isBirthdayToday && b.isBirthdayToday) return 1;
      
      // Then upcoming birthdays
      if (aIsPast && !bIsPast) return 1;
      if (!aIsPast && bIsPast) return -1;
      
      // Sort by days until birthday
      return a.daysUntilBirthday.compareTo(b.daysUntilBirthday);
    });
    
    return list;
  }

  Future<void> loadBirthdays() async {
    _isLoading = true;
    notifyListeners();
    
    _birthdays = await DatabaseService().getAllBirthdays();
    
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addBirthday(BirthdayPerson person) async {
    final id = await DatabaseService().insertBirthday(person);
    person.id = id;
    await NotificationService().scheduleBirthdayNotification(person);
    await loadBirthdays();
  }

  Future<void> updateBirthday(BirthdayPerson person) async {
    await DatabaseService().updateBirthday(person);
    await NotificationService().cancelNotification(person.id!);
    await NotificationService().scheduleBirthdayNotification(person);
    await loadBirthdays();
  }

  Future<void> deleteBirthday(int id) async {
    await DatabaseService().deleteBirthday(id);
    await NotificationService().cancelNotification(id);
    await loadBirthdays();
  }

  List<BirthdayPerson> get upcomingBirthdays {
    return birthdays.where((b) => !b.hasPassed || b.isBirthdayToday).toList();
  }

  List<BirthdayPerson> get todayBirthdays {
    return birthdays.where((b) => b.isBirthdayToday).toList();
  }
}