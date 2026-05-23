# Birthday Wisher - Architecture & System Flow Diagrams

## 🔄 Daily SMS Automation Flow

```
┌─────────────────────────────────────────────────────────────┐
│                    Device Time: 7:00 AM                      │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│            SchedulerService.sendDailyBirthdaySMS()           │
└─────────────────────────────────────────────────────────────┘
                            ↓
        ┌───────────────────┴───────────────────┐
        ↓                                       ↓
  DatabaseService()                    Get all birthdays
  .getAllBirthdays()                    from SQLite
                                              ↓
        ┌──────────────────────────────────────┘
        ↓
  Filter to TODAY's birthdays only
        ↓
┌─────────────────────────────────────────────────────────────┐
│  For each birthday person with phone number:                 │
│  ├─ SMS sent via MessagingService.sendSMS()                  │
│  ├─ Log: ✓ SMS sent to John (9876543210)                     │
│  ├─ Log: ✓ SMS sent to Jane (9876543211)                     │
│  └─ Log: ✗ Failed to send to Bob (invalid number)            │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│  Show Notification Summary:                                  │
│  📱 SMS Sent! Sent 2 birthday wishes today!                   │
└─────────────────────────────────────────────────────────────┘
```

---

## 📲 Message Priority System

```
User creates/edits contact
         ↓
┌─────────────────────────────────────────────────────────────┐
│  Determine effective messaging method for contact:           │
└─────────────────────────────────────────────────────────────┘
         ↓
    ┌────┴────┐
    ↓         ↓
 Has      Not
 Phone    Phone
   ?         ?
    ↓         ↓
   YES       NO
    ↓         ↓
┌──────────────────────────┐
│ Check Email               │
└──────────────────────────┘
   ↓                  ↓
  YES               NO
   ↓                 ↓
╔════════════╗  ╔═══════════════════════╗
║ PRIORITY 1 ║  │ Check if Phone exists? │
║ Use SMS    ║  └═══════════════════════╝
║(Automatic) ║         ↓          ↓
╚════════════╝        YES        NO
                       ↓         ↓
            ╔════════════════╗   ║
            ║ PRIORITY 3     ║   ║
            ║ Use WhatsApp   ║   ║
            ║ (Manual - open)║   ║
            ╚════════════════╝   ║
                                 ↓
                    ╔═════════════════════╗
                    ║ PRIORITY 2          ║
                    ║ Use Email           ║
                    ║ (Manual - opens app)║
                    ╚═════════════════════╝

RULE: Only ONE method is ever used
      Don't try multiple methods
```

---

## 🎯 Duplicate Phone Number Prevention

```
User enters phone number in form
         ↓
┌─────────────────────────────────────────────────────────────┐
│  Real-time Validation (TextFormField validator)              │
└─────────────────────────────────────────────────────────────┘
         ↓
  BirthdayProvider.doesPhoneNumberExist(
    number,
    excludeId: widget.person?.id  ← Ignore current person
  )
         ↓
    ┌────┴────┐
    ↓         ↓
  YES       NO
    ↓         ↓
  ✗ ERROR    ↓
  "This     Continue
  phone     to next
  number    validation
  already
  exists!"
         ↓
    User taps SAVE
         ↓
┌─────────────────────────────────────────────────────────────┐
│  Double-Check Before Saving (in _saveBirthday)               │
│  - Verify duplicate one more time                            │
│  - If duplicate found → show snackbar & cancel               │
│  - If not duplicate → save to database                       │
└─────────────────────────────────────────────────────────────┘
         ↓
    ┌────┴────────────┐
    ↓                 ↓
  NO DUP            DUP
  EXISTS            FOUND
    ↓                 ↓
  ✓ SAVE            ✗ CANCEL
  to DB             Show msg:
                    "This phone
                     already
                     exists!"
```

---

## 🏗️ Component Architecture

```
┌──────────────────────────────────────────────────────────────┐
│                      MyApp                                    │
│                    (main.dart)                                │
└──────────────────┬───────────────────────────────────────────┘
                   │
    ┌──────────────┼──────────────┐
    ↓              ↓              ↓
┌────────────┐  ┌──────────┐  ┌──────────┐
│ Providers  │  │ Services │  │ Screens  │
└─────┬──────┘  └────┬─────┘  └────┬─────┘
      │              │             │
      │         ┌────┴─────────────┤
      ↓         ↓                  ↓
┌─────────────┐
│ Birthday    ├─────────┐    ┌──────────────────┐
│ Provider    │         ├────┤   AuthService    │
└─────────────┘         │    └──────────────────┘
      ↑                 │
      │         ┌───────┴─────────┐
      │         ↓                 ↓
      │    ┌──────────────┐  ┌─────────────┐
      ├────┤ Database     │  │ Messaging   │
      │    │ Service      │  │ Service     │
      │    └──────────────┘  └─────────────┘
      │         ↑
      │         │
      │    ┌────┴────────┐
      │    ↓             ↓
      └─ ┌──────────┐  ┌──────────────┐
        │ Scheduler │  │ Notification │
        │ Service   │  │ Service      │
        └──────────┘  └──────────────┘
             ↓
    SQLite Database
    (birthdays.db)
```

---

## 📊 Data Flow Diagram

```
┌─────────────────────────────────────┐
│   BirthdayPerson                    │
│ ┌─────────────────────────────────┐ │
│ │ name: String                    │ │
│ │ phoneNumber: String             │ │ ──→ effectiveMessagingMethod
│ │ email: String?                  │ │     (determines actual method)
│ │ birthDate: String               │ │
│ │ message: String                 │ │ ──→ messagingMethodDisplay
│ │ preferredMethod: String         │ │     (display name with emoji)
│ └─────────────────────────────────┘ │
└─────────────────────────────────────┘
           ↓
    ┌──────────────┐
    │ toMap()      │ → SQLite Database
    └──────────────┘
           ↑
    ┌──────────────┐
    │ fromMap()    │ ← Load from DB
    └──────────────┘

BirthdayProvider
├─ birthdays: List<BirthdayPerson>
├─ isLoading: bool
├─ smsAutomationEnabled: bool
├─ todayBirthdays: List → get birthdays for today
├─ upcomingBirthdays: List → get upcoming birthdays
├─ doesPhoneNumberExist() → validate duplicates
├─ removeDuplicatePhoneNumbers() → cleanup
├─ sendBirthdaySMSAutomation() → execute 7 AM sending
└─ toggleSMSAutomation() → enable/disable

       ↓
    ┌──────────────────┐
    │ MessagingService │
    ├──────────────────┤
    │ sendSMS()        │
    │ sendEmail()      │
    │ sendWhatsApp()   │
    │ sendByPriority() │
    └──────────────────┘
           ↓
    ┌──────────────────────────┐
    │ Contact Methods          │
    ├──────────────────────────┤
    │ SMS: sms: scheme         │
    │ Email: mailto: scheme    │
    │ WhatsApp: wa.me URL      │
    └──────────────────────────┘
```

---

## 🕐 Daily Scheduler Timeline

```
┌────────────────────────────────────────────────────────────┐
│                      24-Hour Timeline                       │
├────────────────────────────────────────────────────────────┤
│                                                             │
│  12:00 AM                                                   │
│    ↓ (Midnight)                                             │
│    [Device may sleep/inactive]                              │
│                                                             │
│  06:59 AM                                                   │
│    ↓                                                         │
│    [Device wakes up / Scheduler prepares]                   │
│                                                             │
│  ⭐ 07:00 AM (CRITICAL TIME)                               │
│    ├─ Notification fires                                   │
│    ├─ SchedulerService.sendDailyBirthdaySMS() starts       │
│    ├─ Gets today's birthdays                               │
│    ├─ Sends SMS to each person                             │
│    ├─ Logs results (success/failure)                       │
│    └─ Shows summary notification                           │
│                                                             │
│  07:05 AM                                                   │
│    ↓                                                         │
│    [Process complete, reschedule for next day]              │
│                                                             │
│  08:00 AM - 06:59 PM                                        │
│    ↓ (Normal operations)                                    │
│    [User can manually send messages anytime]                │
│                                                             │
│  07:00 PM - 11:59 PM                                        │
│    ↓                                                         │
│    [App continues running or in background]                 │
│                                                             │
│  12:00 AM (Tomorrow)                                        │
│    ↓                                                         │
│    [Schedule repeats daily]                                 │
│                                                             │
└────────────────────────────────────────────────────────────┘
```

---

## 🎨 UI Component Hierarchy

```
HomeScreen
├─ AppBar
│  └─ PopupMenuButton
│     ├─ Import Contacts
│     ├─ Import Calendar
│     ├─ Sender Settings
│     └─ Logout
│
└─ ListView (Birthday List)
   └─ _BirthdayCard (Repeated for each person)
      ├─ Container (Gradient background)
      │
      ├─ Row
      │  ├─ Days Counter Box
      │  │  └─ "🎉" or number
      │  │
      │  ├─ Expanded Column (Name, Date info)
      │  │  ├─ Row
      │  │  │  ├─ Name (Expanded)
      │  │  │  │
      │  │  │  └─ Messaging Badge (RIGHT SIDE) ⭐ NEW
      │  │  │     ├─ Icon (SMS/Email/WhatsApp)
      │  │  │     ├─ Label (SMS/EMAIL/WHATSAPP)
      │  │  │     └─ Tooltip (Full method name)
      │  │  │
      │  │  ├─ Birth Date
      │  │  ├─ "TODAY!" badge (if today)
      │  │  └─ "in X days" (if upcoming)
      │  │
      │  └─ PopupMenuButton (Edit/Delete)
      │
      └─ InkWell
         └─ onTap: Open MessageOptions

AddEditBirthdayScreen
├─ Form
│  ├─ TextFormField (Name) *
│  ├─ TextFormField (Phone)
│  │  └─ Validator: Check duplicate ⭐ NEW
│  ├─ TextFormField (Email)
│  ├─ DatePicker (Birth Date) *
│  ├─ TextFormField (Message) *
│  ├─ Radio Buttons (Preferred Method)
│  │  ├─ SMS
│  │  ├─ WhatsApp
│  │  └─ Email
│  └─ Save Button
│     └─ onPressed: _saveBirthday()
│        ├─ Validate form
│        ├─ Validate duplicate (DOUBLE-CHECK) ⭐ NEW
│        └─ Save to database
```

---

## 🔐 Data Integrity Measures

```
Add/Edit Birthday Flow:

1. TextFormField Validator (Real-time)
   └─ Check: doesPhoneNumberExist()?
      If YES → Show error in field

2. _saveBirthday() Method (Before saving)
   └─ Check: form.validate() passes?
      └─ Check: doesPhoneNumberExist() again?
         If YES → Show snackbar, cancel save

3. Database Level (Optional - recommended)
   └─ ALTER TABLE birthdays 
      ADD CONSTRAINT unique_phone UNIQUE(phoneNumber)
      
Result: ZERO duplicate phone numbers possible
```

---

## ✅ Testing Scenarios

```
Test Case 1: Duplicate Phone Prevention
─────────────────────────────────────────
1. Add contact: John, Phone: 9876543210
2. Try add contact: Jane, Phone: 9876543210
3. Expected: Show error "This phone number already exists!"
4. Result: ✓ Phone field shows error in red

Test Case 2: Edit Doesn't Block Own Number
──────────────────────────────────────────
1. Edit existing contact: John, Phone: 9876543210
2. Keep same phone number, change name to "Johnny"
3. Expected: Save should work
4. Result: ✓ Saves successfully (excludes current ID)

Test Case 3: 7 AM SMS Sending
──────────────────────────────
1. Add 3 contacts with birthdays TODAY
2. Wait until 7:00 AM (or manually call testSendBirthdaySMS)
3. Expected: 3 SMS messages sent + notification
4. Result: ✓ All SMS sent, summary notification appears

Test Case 4: Message Priority
──────────────────────────────
1. Create Contact A: Phone=9876543210, Email=a@test.com
2. Tap to send message
3. Expected: Only SMS option shows first (or auto-sent at 7 AM)
4. Result: ✓ Shows SMS as primary option with label
```

---

**Architecture Version:** 1.1.0  
**Last Updated:** May 16, 2026  
**Status:** Implemented & Ready for Integration
