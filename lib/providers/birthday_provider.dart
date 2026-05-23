import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/birthday_person.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/messaging_service.dart';

class BirthdayProvider with ChangeNotifier {
  List<BirthdayPerson> _birthdays = [];
  bool _isLoading = false;
  bool _smsAutomationEnabled = true;
  late SharedPreferences _prefs;
  Set<int> _wishesSentToday = {};

  List<BirthdayPerson> get birthdays => _sortBirthdays(_birthdays);
  bool get isLoading => _isLoading;
  bool get smsAutomationEnabled => _smsAutomationEnabled;
  Set<int> get wishesSentToday => _wishesSentToday;

  /// Initialize shared preferences and load wish tracking
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadWishTracking();
  }

  /// Load today's wish tracking from SharedPreferences
  Future<void> _loadWishTracking() async {
    final today = DateTime.now();
    final dateKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    
    final lastDate = _prefs.getString('wish_last_date') ?? '';
    
    // If date changed, reset the wish list
    if (lastDate != dateKey) {
      _wishesSentToday.clear();
      await _prefs.setString('wish_last_date', dateKey);
      await _prefs.setStringList('wishes_sent_today', []);
    } else {
      // Load existing wishes for today
      final wishIds = _prefs.getStringList('wishes_sent_today') ?? [];
      _wishesSentToday = wishIds.map((id) => int.parse(id)).toSet();
    }
  }

  /// Mark a birthday as having wish sent
  Future<void> markWishSent(int birthdayId) async {
    _wishesSentToday.add(birthdayId);
    await _prefs.setStringList('wishes_sent_today', _wishesSentToday.map((id) => id.toString()).toList());
    notifyListeners();
  }

  /// Check if wish already sent for this birthday today
  bool hasWishBeenSent(int birthdayId) {
    return _wishesSentToday.contains(birthdayId);
  }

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
    
    // Reload wish tracking and ensure today's wishes are sent if automation enabled
    await _loadWishTracking();
    if (_smsAutomationEnabled) {
      await _ensureTodayWishesSent();
    }
    
    _isLoading = false;
    notifyListeners();
  }

  /// Check and send any today's birthdays that haven't received wishes yet
  /// Called when app starts or comes to foreground
  Future<void> _ensureTodayWishesSent() async {
    final todayBdays = todayBirthdays;
    
    for (final person in todayBdays) {
      if (person.phoneNumber.isNotEmpty && person.id != null) {
        // Send if not already sent
        if (!hasWishBeenSent(person.id!)) {
          try {
            await _sendSMSAndMarkWish(person);
          } catch (e) {
            debugPrint('Error sending wish to ${person.name}: $e');
          }
        }
      }
    }
  }

  Future<void> addBirthday(BirthdayPerson person) async {
    final id = await DatabaseService().insertBirthday(person);
    person.id = id;
    await NotificationService().scheduleBirthdayNotification(person);
    await loadBirthdays();
    
    // If added birthday is today and SMS automation enabled, send immediately
    if (person.isBirthdayToday && _smsAutomationEnabled && person.phoneNumber.isNotEmpty) {
      if (!hasWishBeenSent(id)) {
        await _sendSMSAndMarkWish(person);
      }
    }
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

  /// Check if phone number already exists (excluding current person ID)
  bool doesPhoneNumberExist(String phoneNumber, {int? excludeId}) {
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    return _birthdays.any((person) {
      final personCleanNumber = person.phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      if (excludeId != null && person.id == excludeId) {
        return false; // Don't check against the person being edited
      }
      return personCleanNumber == cleanNumber && cleanNumber.isNotEmpty;
    });
  }

  /// Get duplicate phone numbers and keep only the first entry
  Future<void> removeDuplicatePhoneNumbers() async {
    final seenNumbers = <String>{};
    final duplicateIds = <int>[];

    for (final person in _birthdays) {
      final cleanNumber = person.phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      if (cleanNumber.isNotEmpty && seenNumbers.contains(cleanNumber)) {
        // This is a duplicate
        if (person.id != null) {
          duplicateIds.add(person.id!);
        }
      } else if (cleanNumber.isNotEmpty) {
        seenNumbers.add(cleanNumber);
      }
    }

    // Delete duplicates
    for (final id in duplicateIds) {
      await DatabaseService().deleteBirthday(id);
    }

    if (duplicateIds.isNotEmpty) {
      await loadBirthdays();
    }
  }

  /// Send SMS to all birthday people today (called by scheduler at 7 AM)
  Future<void> sendBirthdaySMSAutomation() async {
    if (!_smsAutomationEnabled) return;

    // Reload wish tracking in case date changed
    await _loadWishTracking();

    final todayBdays = todayBirthdays;
    if (todayBdays.isEmpty) return;

    int sentCount = 0;
    int skippedCount = 0;
    
    for (final person in todayBdays) {
      if (person.phoneNumber.isNotEmpty && person.id != null) {
        try {
          // Skip if already sent a wish today
          if (hasWishBeenSent(person.id!)) {
            skippedCount++;
            debugPrint('Wish already sent to ${person.name} today, skipping');
            continue;
          }
          
          await _sendSMSAndMarkWish(person);
          sentCount++;
        } catch (e) {
          debugPrint('Error sending SMS to ${person.name}: $e');
        }
      }
    }
    
    debugPrint('SMS Automation: $sentCount sent, $skippedCount skipped (already sent)');
  }

  /// Send SMS using messaging service and mark wish as sent
  Future<void> _sendSMSAndMarkWish(BirthdayPerson person) async {
    if (person.id == null) return;
    
    try {
      await MessagingService().sendSMSAutomated(person.phoneNumber, person.message);
      await markWishSent(person.id!);
      debugPrint('✓ SMS sent to ${person.name} and marked in wish tracking');
    } catch (e) {
      debugPrint('Error in _sendSMSAndMarkWish: $e');
      rethrow;
    }
  }

  /// Toggle SMS automation on/off
  void toggleSMSAutomation(bool enabled) {
    _smsAutomationEnabled = enabled;
    notifyListeners();
  }

  /// Send manual SMS wish (for when user manually sends)
  Future<void> sendManualSMSWish(BirthdayPerson person) async {
    if (person.id == null) return;
    
    try {
      await MessagingService().sendSMS(person.phoneNumber, person.message);
      await markWishSent(person.id!);
      debugPrint('✓ Manual SMS sent to ${person.name}');
    } catch (e) {
      debugPrint('Error sending manual SMS: $e');
      rethrow;
    }
  }
}