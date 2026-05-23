import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/messaging_service.dart';
import '../providers/birthday_provider.dart';
import '../models/birthday_person.dart';
import '../services/calendar_service.dart';
import '../services/contact_service.dart';
import 'add_edit_birthday_screen.dart';
import 'dart:async';
import 'dart:math';
import '../services/notification_service.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:confetti/confetti.dart';
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late StreamSubscription _notificationSubscription;
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = Provider.of<BirthdayProvider>(context, listen: false);
      await provider.loadBirthdays();
      _checkInitialNotification();
      
      // Play confetti if any birthday is today
      if (provider.birthdays.any((b) => b.isBirthdayToday)) {
        _confettiController.play();
      }
    });

    _notificationSubscription = NotificationService().selectNotificationStream.stream.listen((String? payload) {
      if (payload != null) {
        _handleNotificationTap(payload);
      }
    });
  }

  @override
  void dispose() {
    _notificationSubscription.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _checkInitialNotification() async {
    final details = await NotificationService().getInitialNotification();
    if (details != null && details.didNotificationLaunchApp) {
      final payload = details.notificationResponse?.payload;
      if (payload != null) {
        _handleNotificationTap(payload);
      }
    }
  }

  void _handleNotificationTap(String payload) {
    final id = int.tryParse(payload);
    if (id != null) {
      final provider = Provider.of<BirthdayProvider>(context, listen: false);
      try {
        final person = provider.birthdays.firstWhere((p) => p.id == id);
        if (person.hasContactInfo) {
          MessagingService().showMessageOptions(context, person);
        }
      } catch (e) {
        debugPrint('Could not find birthday person with id $id');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Birthday Wisher'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF673AB7)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              offset: const Offset(0, 50),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'import_contacts',
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.contacts_rounded, color: Colors.blue, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Text('Import Contacts', style: TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'import_calendar',
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.purple.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.calendar_month_rounded, color: Colors.purple, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Text('Import Calendar', style: TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'settings',
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.settings_rounded, color: Colors.black54, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Text('Sender Settings', style: TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.logout_rounded, color: Colors.red, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Text('Logout', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red)),
                    ],
                  ),
                ),
              ],
              onSelected: (value) async {
                if (value == 'logout') {
                  await Provider.of<AuthService>(context, listen: false).signOut();
                  if (!mounted) return;
                  Navigator.pushReplacementNamed(context, '/login');
                } else if (value == 'settings') {
                  Navigator.pushNamed(context, '/settings');
                } else if (value == 'import_calendar') {
                  _importFromCalendar();
                } else if (value == 'import_contacts') {
                  _importFromContacts();
                }
              },
            ),
          ),
        ],
      ),
      body: Consumer<BirthdayProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.birthdays.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cake_outlined,
                    size: 100,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'No birthdays added yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Tap + to add your first birthday',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            );
          }

          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: () => provider.loadBirthdays(),
                child: AnimationLimiter(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: provider.birthdays.length,
                    itemBuilder: (context, index) {
                      final person = provider.birthdays[index];
                      return AnimationConfiguration.staggeredList(
                        position: index,
                        duration: const Duration(milliseconds: 400),
                        child: SlideAnimation(
                          verticalOffset: 50.0,
                          child: FadeInAnimation(
                            child: _BirthdayCard(
                              person: person,
                              onTap: () {
                                if (person.hasContactInfo) {
                                  MessagingService().showMessageOptions(context, person);
                                }
                              },
                              onEdit: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AddEditBirthdayScreen(person: person),
                                  ),
                                );
                              },
                              onDelete: () => _showDeleteDialog(person),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confettiController,
                  blastDirection: pi / 2, // straight down
                  maxBlastForce: 5,
                  minBlastForce: 2,
                  emissionFrequency: 0.05,
                  numberOfParticles: 20,
                  gravity: 0.1,
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddEditBirthdayScreen(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _importFromCalendar() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    if (authService.isGuestMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in with Google to use this feature')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final calendarService = CalendarService(authService);
      final birthdays = await calendarService.fetchBirthdaysFromCalendar();
      
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      if (birthdays.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No birthdays found in your calendar')),
        );
        return;
      }

      // Show results and ask to import
      final successCount = await _showImportConfirmation(birthdays);
      
      if (successCount > 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported $successCount birthdays!')),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error importing: $e')),
        );
      }
    }
  }

  Future<void> _importFromContacts() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final contactService = ContactService();
      final birthdays = await contactService.fetchBirthdaysFromContacts();
      
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      if (birthdays.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No birthdays found in your phone contacts')),
        );
        return;
      }

      // Show results and ask to import
      final successCount = await _showImportConfirmation(birthdays);
      
      if (successCount > 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported $successCount birthdays!')),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error importing from contacts: $e')),
        );
      }
    }
  }

  Future<int> _showImportConfirmation(List<BirthdayPerson> birthdays) async {
    int imported = 0;
    final selected = List.generate(birthdays.length, (index) => true);

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Import Birthdays'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: birthdays.length,
              itemBuilder: (context, index) {
                final b = birthdays[index];
                return CheckboxListTile(
                  title: Text(b.name),
                  subtitle: Text(b.birthDate),
                  value: selected[index],
                  onChanged: (val) => setState(() => selected[index] = val!),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final provider = Provider.of<BirthdayProvider>(context, listen: false);
                for (int i = 0; i < birthdays.length; i++) {
                  if (selected[i]) {
                    await provider.addBirthday(birthdays[i]);
                    imported++;
                  }
                }
                Navigator.pop(context);
              },
              child: const Text('Import'),
            ),
          ],
        ),
      ),
    );
    return imported;
  }

  void _showDeleteDialog(BirthdayPerson person) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Birthday'),
        content: Text('Are you sure you want to delete ${person.name}\'s birthday?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Provider.of<BirthdayProvider>(context, listen: false)
                  .deleteBirthday(person.id!);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _BirthdayCard extends StatelessWidget {
  final BirthdayPerson person;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BirthdayCard({
    required this.person,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  IconData _getPreferredMethodIcon() {
    switch (person.effectiveMessagingMethod) {
      case 'sms':
        return Icons.sms;
      case 'email':
        return Icons.email;
      case 'whatsapp':
        return Icons.chat;
      default:
        return Icons.chat;
    }
  }

  Color _getPreferredMethodColor() {
    switch (person.effectiveMessagingMethod) {
      case 'sms':
        return Colors.blue;
      case 'email':
        return Colors.orange;
      case 'whatsapp':
        return Colors.green;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    final isPast = person.hasPassed && !person.isBirthdayToday;
    
    final gradient = person.isBirthdayToday
        ? const LinearGradient(colors: [Color(0xFFFF9A9E), Color(0xFFFECFEF)])
        : isPast
            ? LinearGradient(colors: [Colors.grey.shade300, Colors.grey.shade200])
            : const LinearGradient(colors: [Color(0xFFE0C3FC), Color(0xFF8EC5FC)]);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: person.isBirthdayToday ? Colors.pink.withOpacity(0.3) : Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: person.hasContactInfo ? onTap : null,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 65,
                  height: 65,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      person.isBirthdayToday
                          ? '🎉'
                          : person.daysUntilBirthday.toString(),
                      style: TextStyle(
                        fontSize: person.isBirthdayToday ? 32 : 24,
                        fontWeight: FontWeight.w800,
                        color: isPast ? Colors.grey.shade700 : const Color(0xFF673AB7),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              person.name,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isPast ? Colors.grey.shade800 : Colors.black87,
                              ),
                            ),
                          ),
                          if (person.hasContactInfo)
                            Tooltip(
                              message: person.messagingMethodDisplay,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.8),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _getPreferredMethodColor().withOpacity(0.5),
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _getPreferredMethodIcon(),
                                      size: 14,
                                      color: _getPreferredMethodColor(),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      person.effectiveMessagingMethod.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: _getPreferredMethodColor(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        dateFormat.format(person.birthDateTime),
                        style: TextStyle(
                          fontSize: 14,
                          color: isPast ? Colors.grey.shade700 : Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (person.isBirthdayToday)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.pinkAccent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'TODAY!',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 1.2,
                            ),
                          ),
                        )
                      else if (!isPast)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'in ${person.daysUntilBirthday} days',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF673AB7),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Theme(
                  data: Theme.of(context).copyWith(
                    iconTheme: const IconThemeData(color: Colors.black54),
                  ),
                  child: PopupMenuButton(
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_rounded, size: 20),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_rounded, size: 20, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                    onSelected: (value) {
                      if (value == 'edit') {
                        onEdit();
                      } else if (value == 'delete') {
                        onDelete();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}