# Birthday Wisher - Quick Integration Guide

## 🚀 Step-by-Step Integration

### Step 1: Update main.dart

Replace your current `main()` function with this:

```dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'services/scheduler_service.dart';
import 'providers/birthday_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize SMS Scheduler (7 AM daily)
  await SchedulerService().init();
  
  // Clean up duplicate phone numbers on app start
  final provider = BirthdayProvider();
  await provider.removeDuplicatePhoneNumbers();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => BirthdayProvider()),
      ],
      child: MaterialApp(
        title: 'Birthday Wisher',
        theme: ThemeData(
          primarySwatch: Colors.purple,
          useMaterial3: true,
        ),
        home: const SplashScreen(),
        // Add your routes here...
      ),
    );
  }
}
```

---

### Step 2: Verify pubspec.yaml Dependencies

Ensure your `pubspec.yaml` has all these dependencies:

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  firebase_core: ^2.24.2
  firebase_auth: ^4.15.3
  google_sign_in: ^6.1.6
  
  sqflite: ^2.3.0
  path: ^1.8.3
  shared_preferences: ^2.2.2
  
  flutter_local_notifications: ^16.3.0
  timezone: ^0.9.2
  permission_handler: ^11.0.1
  
  intl: ^0.18.1
  url_launcher: ^6.2.2
  provider: ^6.1.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
```

Run:
```bash
flutter pub get
```

---

### Step 3: Update Android Configuration

Edit `android/app/build.gradle`:

```gradle
android {
    compileSdkVersion 34
    
    defaultConfig {
        applicationId "com.example.birthday_wisher"
        minSdkVersion 21  // IMPORTANT: Must be 21+ for notifications
        targetSdkVersion 34
        versionCode 1
        versionName "1.1.0"
    }
}
```

Edit `android/app/src/main/AndroidManifest.xml`:

Add these permissions:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    
    <!-- SMS Permissions -->
    <uses-permission android:name="android.permission.SEND_SMS" />
    <uses-permission android:name="android.permission.RECEIVE_SMS" />
    
    <!-- Notification Permissions -->
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    
    <!-- Internet & Contact Permissions -->
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.READ_CONTACTS" />
    
    <application>
        <!-- Your existing app config -->
    </application>
    
</manifest>
```

---

### Step 4: Update iOS Configuration (Info.plist)

Edit `ios/Runner/Info.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- Your existing config -->
    
    <!-- Add these notification keys -->
    <key>NSUserNotificationsUsageDescription</key>
    <string>This app sends birthday reminders and notifications</string>
    
    <key>NSContactsUsageDescription</key>
    <string>We need access to your contacts to import birthdays</string>
    
    <!-- SMS/WhatsApp can be used without permissions (iOS) -->
    
</dict>
</plist>
```

---

### Step 5: Test the Implementation

#### Test 1: Check Scheduler Initialization
```dart
// In home_screen.dart or any screen, add this button temporarily:
ElevatedButton(
  onPressed: () {
    final pending = SchedulerService().getPendingNotifications();
    print('Pending notifications: $pending');
  },
  child: const Text('Check Scheduler'),
)
```

#### Test 2: Manual SMS Trigger (Testing)
```dart
// Add this button temporarily for testing:
ElevatedButton(
  onPressed: () async {
    await SchedulerService().testSendBirthdaySMS();
  },
  child: const Text('Test SMS Now'),
)
```

#### Test 3: Duplicate Phone Prevention
1. Add contact: John, Phone: 9876543210
2. Try add contact: Jane, Phone: 9876543210
3. Should see error: "This phone number already exists!"

---

### Step 6: Verify All Files Created

Check that these files exist in your project:

✓ `lib/models/birthday_person.dart` (Updated)
✓ `lib/providers/birthday_provider.dart` (Updated)  
✓ `lib/services/messaging_service.dart` (Updated)
✓ `lib/services/scheduler_service.dart` (NEW - Created)
✓ `lib/screen/add_edit_birthday_screen.dart` (Updated)
✓ `lib/screen/home_screen.dart` (Updated)

---

### Step 7: Run the App

```bash
# Clean build
flutter clean

# Get dependencies
flutter pub get

# Run in debug mode
flutter run

# Or run on specific device
flutter run -d <device_id>
```

---

## 🎯 What Each File Does

| File | Changes | Purpose |
|------|---------|---------|
| `birthday_person.dart` | Added 2 getters | Determines messaging method by priority |
| `birthday_provider.dart` | Added 4 methods | Validation & SMS automation |
| `scheduler_service.dart` | NEW FILE | Handles 7 AM daily SMS sending |
| `messaging_service.dart` | Refactored | Priority-based message sending |
| `add_edit_birthday_screen.dart` | Added validation | Prevents duplicate phone numbers |
| `home_screen.dart` | Updated UI | Shows messaging method badge |

---

## 📋 Checklist After Integration

- [ ] main.dart initializes SchedulerService
- [ ] main.dart calls removeDuplicatePhoneNumbers()
- [ ] Android minSdkVersion is 21 or higher
- [ ] Android permissions added to AndroidManifest.xml
- [ ] iOS notification descriptions added to Info.plist
- [ ] All 6 files listed above are updated/created
- [ ] `flutter pub get` runs without errors
- [ ] App builds successfully
- [ ] Can create contact with phone number
- [ ] Cannot create duplicate phone number
- [ ] Messaging method badge shows on home screen
- [ ] 7 AM scheduler test button works

---

## 🔍 Common Issues & Solutions

### Issue 1: "SchedulerService not found"
**Solution:** Make sure `lib/services/scheduler_service.dart` file is created correctly

### Issue 2: "Duplicate key 'id' in BirthdayProvider"
**Solution:** Make sure you're using the UPDATED files from this guide

### Issue 3: Scheduler doesn't trigger at 7 AM
**Solution:** 
- Check: Device time is correct
- Check: App is not force-stopped
- Check: Battery optimization is off for app
- Test manually using `testSendBirthdaySMS()`

### Issue 4: SMS permission denied
**Solution:**
- Android: Grant SMS permission at runtime
- iOS: Should work automatically (no special permission needed)

### Issue 5: Notifications don't show
**Solution:**
- Android: Check notification settings in Settings > Apps
- iOS: Check notification settings in Settings > Birthday Wisher

---

## 📞 Support

If you encounter issues:

1. Check the `AUTOMATION_IMPLEMENTATION.md` for detailed documentation
2. Check the `SYSTEM_ARCHITECTURE.md` for flow diagrams
3. Verify all files are updated correctly
4. Check device logs: `flutter logs`
5. Run: `flutter doctor -v` to check environment

---

## 🎉 Success Indicators

Once integrated successfully, you should see:

1. ✅ App boots without errors
2. ✅ Can add contacts without duplicate phone number error
3. ✅ Home screen shows messaging method badge (SMS/EMAIL/WHATSAPP)
4. ✅ Test SMS sends immediately
5. ✅ Notification summary appears after SMS batch
6. ✅ 7 AM scheduler is active (check with test button)

---

**Ready to integrate?**  
Start with **Step 1** and work through each step sequentially.

**Questions?**  
Refer to the detailed documentation files:
- `AUTOMATION_IMPLEMENTATION.md` - Complete technical details
- `SYSTEM_ARCHITECTURE.md` - Visual diagrams & flow charts

---

**Version:** 1.1.0  
**Date:** May 16, 2026  
**Status:** Ready for Implementation
