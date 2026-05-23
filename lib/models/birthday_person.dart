class BirthdayPerson {
  int? id;
  String name;
  String phoneNumber;
  String? email;
  String birthDate;
  String message;
  String preferredMethod;

  BirthdayPerson({
    this.id,
    required this.name,
    required this.phoneNumber,
    this.email,
    required this.birthDate,
    required this.message,
    this.preferredMethod = 'sms',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'email': email,
      'birthDate': birthDate,
      'message': message,
      'preferredMethod': preferredMethod,
    };
  }

  factory BirthdayPerson.fromMap(Map<String, dynamic> map) {
    return BirthdayPerson(
      id: map['id'],
      name: map['name'],
      phoneNumber: map['phoneNumber'] ?? '',
      email: map['email'],
      birthDate: map['birthDate'],
      message: map['message'],
      preferredMethod: map['preferredMethod'] ?? 'sms',
    );
  }

  DateTime get birthDateTime => DateTime.parse(birthDate);

  DateTime get nextBirthday {
    final now = DateTime.now();
    final birthDay = birthDateTime;
    var next = DateTime(now.year, birthDay.month, birthDay.day);
    
    if (next.isBefore(now)) {
      next = DateTime(now.year + 1, birthDay.month, birthDay.day);
    }
    
    return next;
  }

  int get daysUntilBirthday {
    final now = DateTime.now();
    final next = nextBirthday;
    return next.difference(now).inDays;
  }

  bool get isBirthdayToday {
    final now = DateTime.now();
    final birthDay = birthDateTime;
    return now.month == birthDay.month && now.day == birthDay.day;
  }

  bool get hasPassed {
    final now = DateTime.now();
    final birthDay = birthDateTime;
    final thisYearBirthday = DateTime(now.year, birthDay.month, birthDay.day);
    return thisYearBirthday.isBefore(DateTime(now.year, now.month, now.day));
  }

  bool get hasContactInfo {
    return phoneNumber.isNotEmpty || (email != null && email!.isNotEmpty);
  }

  /// Determines the actual messaging method to use based on priority:
  /// 1. SMS (if phone number exists) - Highest priority
  /// 2. Email (if email exists) - Middle priority
  /// 3. WhatsApp (if phone number exists) - Lowest priority
  /// Only returns one method - the highest priority available
  String get effectiveMessagingMethod {
    if (phoneNumber.isNotEmpty) {
      return 'sms'; // SMS has highest priority
    } else if (email != null && email!.isNotEmpty) {
      return 'email'; // Email is second priority
    } else if (phoneNumber.isNotEmpty) {
      return 'whatsapp'; // WhatsApp if phone exists but SMS not possible
    }
    return 'sms'; // Default fallback
  }

  /// Gets display name for messaging method
  String get messagingMethodDisplay {
    switch (effectiveMessagingMethod) {
      case 'email':
        return '📧 Email';
      case 'whatsapp':
        return '💬 WhatsApp';
      case 'sms':
      default:
        return '📱 SMS';
    }
  }
}