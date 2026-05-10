import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:flutter_sms/flutter_sms.dart' as sms_plugin;
import 'package:telephony/telephony.dart';
import 'package:whatsapp_unilink/whatsapp_unilink.dart';
import '../models/birthday_person.dart';
import 'settings_service.dart';

class MessagingService {
  static final MessagingService _instance = MessagingService._internal();
  factory MessagingService() => _instance;
  MessagingService._internal();

  final Telephony _telephony = Telephony.instance;

  // Send WhatsApp message
  Future<bool> sendWhatsApp(String phoneNumber, String message) async {
    try {
      final link = WhatsAppUnilink(
        phoneNumber: phoneNumber,
        text: message,
      );
      final url = link.asUri();
      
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
  Future<bool> sendSMS(String phoneNumber, String message, {bool sendDirectly = false}) async {
    try {
      if (sendDirectly && Platform.isAndroid) {
        bool? permissionsGranted = await _telephony.requestPhoneAndSmsPermissions;
        if (permissionsGranted ?? false) {
          await _telephony.sendSms(
            to: phoneNumber,
            message: message,
          );
          return true;
        }
      }

      // Fallback to integrated SMS plugin (usually opens SMS app with message)
      await sms_plugin.sendSMS(
        message: message,
        recipients: [phoneNumber],
      );
      return true;
    } catch (e) {
      debugPrint('Error sending SMS: $e');
      // Final fallback to simple url_launcher
      final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
      final encodedMessage = Uri.encodeComponent(message);
      final url = Uri.parse('sms:$cleanNumber?body=$encodedMessage');
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        return true;
      }
      return false;
    }
  }

  // Send Email
  Future<bool> sendEmail(String email, String subject, String body, {bool sendDirectly = false}) async {
    try {
      if (sendDirectly) {
        final settings = await SettingsService().getSmtpSettings();
        if (await SettingsService().hasSmtpConfigured()) {
          final smtpServer = SmtpServer(
            settings['host'],
            port: settings['port'],
            username: settings['user'],
            password: settings['pass'],
          );

          final message = Message()
            ..from = Address(settings['user'], settings['senderName'])
            ..recipients.add(email)
            ..subject = subject
            ..text = body;

          await send(message, smtpServer);
          return true;
        }
      }

      // Fallback to url_launcher (opens email app)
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

  // Show message options dialog
  Future<void> showMessageOptions(
    BuildContext context,
    BirthdayPerson person,
  ) async {
    final hasSmtp = await SettingsService().hasSmtpConfigured();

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
            
            // WhatsApp Option
            if (person.phoneNumber.isNotEmpty)
              _MessageOptionTile(
                icon: Icons.chat,
                iconColor: Colors.green,
                title: 'WhatsApp',
                subtitle: 'Open WhatsApp',
                onTap: () async {
                  Navigator.pop(context);
                  final success = await sendWhatsApp(
                    person.phoneNumber,
                    person.message,
                  );
                  if (!success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Could not open WhatsApp')),
                    );
                  }
                },
              ),
            
            // SMS Option
            if (person.phoneNumber.isNotEmpty)
              _MessageOptionTile(
                icon: Icons.sms,
                iconColor: Colors.blue,
                title: 'SMS',
                subtitle: Platform.isAndroid ? 'Send Direct or Open App' : 'Open SMS App',
                onTap: () async {
                  Navigator.pop(context);
                  // For Android, we can show another choice or just try direct if possible
                  // For now, let's try direct on Android, fallback to app
                  final success = await sendSMS(
                    person.phoneNumber,
                    person.message,
                    sendDirectly: Platform.isAndroid,
                  );
                  if (!success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Failed to send SMS')),
                    );
                  }
                },
              ),
            
            // Email Option
            if (person.email != null && person.email!.isNotEmpty)
              _MessageOptionTile(
                icon: Icons.email,
                iconColor: Colors.orange,
                title: 'Email',
                subtitle: hasSmtp ? 'Send Directly' : 'Open Email App',
                onTap: () async {
                  Navigator.pop(context);
                  final success = await sendEmail(
                    person.email!,
                    '🎉 Happy Birthday ${person.name}!',
                    person.message,
                    sendDirectly: hasSmtp,
                  );
                  if (!success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Failed to send Email')),
                    );
                  }
                },
              ),
            
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class _MessageOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MessageOptionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: iconColor),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    );
  }
}