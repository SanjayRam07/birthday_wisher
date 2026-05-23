import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:telephony/telephony.dart';
import '../models/birthday_person.dart';

class MessagingService {
  static final MessagingService _instance = MessagingService._internal();
  factory MessagingService() => _instance;
  MessagingService._internal();

  // Send WhatsApp message
  Future<bool> sendWhatsApp(String phoneNumber, String message) async {
    try {
      final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      final encodedMessage = Uri.encodeComponent(message);
      final url = Uri.parse('https://wa.me/$cleanNumber?text=$encodedMessage');
      
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error sending WhatsApp: $e');
      return false;
    }
  }

  // Send SMS
  Future<bool> sendSMS(String phoneNumber, String message) async {
    try {
      final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      final encodedMessage = Uri.encodeComponent(message);
      final url = Uri.parse('sms:$cleanNumber?body=$encodedMessage');
      
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error sending SMS: $e');
      return false;
    }
  }

  /// Send SMS directly without opening SMS app (for automation)
  /// Uses Telephony plugin for direct Android SMS sending
  Future<bool> sendSMSAutomated(String phoneNumber, String message) async {
    try {
      final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      final telephony = Telephony.instance;
      
      // Check if SMS permission is granted
      if (await telephony.requestPhoneAndSmsPermissions ?? false) {
        // Send SMS directly
        await telephony.sendSms(
          to: cleanNumber,
          message: message,
        );
        debugPrint('✓ SMS sent successfully to $cleanNumber');
        return true;
      } else {
        debugPrint('SMS permission denied');
        return false;
      }
    } catch (e) {
      debugPrint('Error in sendSMSAutomated: $e');
      return false;
    }
  }

  // Send Email
  Future<bool> sendEmail(String email, String subject, String body) async {
    try {
      final encodedSubject = Uri.encodeComponent(subject);
      final encodedBody = Uri.encodeComponent(body);
      final url = Uri.parse('mailto:$email?subject=$encodedSubject&body=$encodedBody');
      
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error sending Email: $e');
      return false;
    }
  }

  /// Send message based on priority order:
  /// 1. SMS (if phone number exists) - Highest priority
  /// 2. Email (if email exists) - Middle priority  
  /// 3. WhatsApp (if phone number exists) - Lowest priority
  /// Only sends via ONE method - the highest available priority
  Future<void> sendMessageByPriority(BirthdayPerson person) async {
    try {
      // Priority 1: SMS is always attempted first if phone exists
      if (person.phoneNumber.isNotEmpty) {
        debugPrint('Sending SMS to ${person.name} at ${person.phoneNumber}');
        await sendSMS(person.phoneNumber, person.message);
        return; // Don't try other methods if SMS succeeded
      }
      
      // Priority 2: Email if SMS not available
      if (person.email != null && person.email!.isNotEmpty) {
        debugPrint('Sending Email to ${person.name} at ${person.email}');
        await sendEmail(
          person.email!,
          '🎉 Happy Birthday ${person.name}!',
          person.message,
        );
        return; // Don't try other methods if Email succeeded
      }
      
      // Priority 3: WhatsApp is fallback only
      if (person.phoneNumber.isNotEmpty) {
        debugPrint('Opening WhatsApp for ${person.name} at ${person.phoneNumber}');
        await sendWhatsApp(person.phoneNumber, person.message);
      }
    } catch (e) {
      debugPrint('Error sending message to ${person.name}: $e');
    }
  }

  /// Manual message sending with user choice
  Future<void> showMessageOptions(
    BuildContext context,
    BirthdayPerson person,
  ) async {
    return showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Send Birthday Wishes',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'to ${person.name}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 24),
            // SMS Option
            if (person.phoneNumber.isNotEmpty)
              _buildMessageOption(
                context: context,
                icon: Icons.sms,
                title: 'Send SMS',
                subtitle: person.phoneNumber,
                onTap: () {
                  sendSMS(person.phoneNumber, person.message);
                  Navigator.pop(context);
                },
              ),
            if (person.phoneNumber.isNotEmpty) const SizedBox(height: 12),
            // Email Option
            if (person.email != null && person.email!.isNotEmpty)
              _buildMessageOption(
                context: context,
                icon: Icons.email,
                title: 'Send Email',
                subtitle: person.email!,
                onTap: () {
                  sendEmail(
                    person.email!,
                    '🎉 Happy Birthday ${person.name}!',
                    person.message,
                  );
                  Navigator.pop(context);
                },
              ),
            if (person.email != null && person.email!.isNotEmpty) const SizedBox(height: 12),
            // WhatsApp Option
            if (person.phoneNumber.isNotEmpty)
              _buildMessageOption(
                context: context,
                icon: Icons.chat,
                title: 'Send via WhatsApp',
                subtitle: person.phoneNumber,
                onTap: () {
                  sendWhatsApp(person.phoneNumber, person.message);
                  Navigator.pop(context);
                },
              ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }
}
