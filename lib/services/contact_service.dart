import 'package:flutter_contacts/flutter_contacts.dart';
import '../models/birthday_person.dart';

class ContactService {
  Future<List<BirthdayPerson>> fetchBirthdaysFromContacts() async {
    final status = await FlutterContacts.permissions.request(PermissionType.read);
    if (status != PermissionStatus.granted) {
      return [];
    }

    final List<Contact> contacts = await FlutterContacts.getAll(
      properties: ContactProperties.all,
    );

    final List<BirthdayPerson> birthdays = [];

    for (var contact in contacts) {
      if (contact.events.isNotEmpty) {
        // Look for birthday event
        Event? birthdayEvent;
        try {
          birthdayEvent = contact.events.firstWhere(
            (e) => e.label == EventLabel.birthday,
          );
        } catch (_) {
          birthdayEvent = null;
        }

        if (birthdayEvent != null && birthdayEvent.month != 0) {
          final name = contact.displayName ?? 'Unknown';
          final phone = contact.phones.isNotEmpty ? contact.phones.first.number : '';
          final email = contact.emails.isNotEmpty ? contact.emails.first.address : '';
          
          final year = birthdayEvent.year ?? DateTime.now().year;
          final month = birthdayEvent.month.toString().padLeft(2, '0');
          final day = birthdayEvent.day.toString().padLeft(2, '0');
          
          birthdays.add(BirthdayPerson(
            name: name,
            phoneNumber: phone,
            email: email,
            birthDate: '$year-$month-$day',
            message: 'Happy Birthday $name!',
            preferredMethod: phone.isNotEmpty ? 'whatsapp' : (email.isNotEmpty ? 'email' : 'sms'),
          ));
        }
      }
    }

    return birthdays;
  }
}
