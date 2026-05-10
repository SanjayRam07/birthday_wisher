import 'package:intl/intl.dart';
import 'package:googleapis/calendar/v3.dart';
import 'package:flutter/foundation.dart';
import '../models/birthday_person.dart';
import 'auth_service.dart';

class CalendarService {
  final AuthService _authService;

  CalendarService(this._authService);

  Future<List<BirthdayPerson>> fetchBirthdaysFromCalendar() async {
    final httpClient = await _authService.calendarClient;
    if (httpClient == null) return [];

    final calendarApi = CalendarApi(httpClient);
    final List<BirthdayPerson> birthdays = [];

    try {
      // Search for events containing "birthday" in the primary calendar
      final events = await calendarApi.events.list('primary', q: 'birthday');
      
      if (events.items != null) {
        for (var event in events.items!) {
          final summary = event.summary ?? '';
          if (summary.toLowerCase().contains('birthday')) {
            // 1. Separate the name from titles like "John's Birthday" or "Birthday: Sarah"
            String name = summary
                .replaceAll(RegExp(r"['s\s]*birthday", caseSensitive: false), '')
                .replaceAll(RegExp(r"^birthday[:\-\s]*", caseSensitive: false), '')
                .trim();
            
            if (name.isEmpty) name = "Unknown";

            // 2. Extract the date (handles both All-Day and Timed events)
            DateTime? eventDate;
            if (event.start?.date != null) {
              eventDate = event.start!.date; // Google stores all-day events in .date
            } else if (event.start?.dateTime != null) {
              eventDate = event.start!.dateTime;
            }

            if (eventDate != null) {
              // Format to YYYY-MM-DD for our local database
              final dateStr = DateFormat('yyyy-MM-dd').format(eventDate);
              
              birthdays.add(BirthdayPerson(
                name: name,
                phoneNumber: '', // Not usually in calendar titles
                birthDate: dateStr,
                message: 'Happy Birthday $name!',
                preferredMethod: 'whatsapp',
              ));
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching from calendar: $e');
    }

    return birthdays;
  }
}
