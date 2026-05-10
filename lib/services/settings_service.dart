import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static final SettingsService _instance = SettingsService._internal();
  factory SettingsService() => _instance;
  SettingsService._internal();

  static const String _keySmtpHost = 'smtp_host';
  static const String _keySmtpPort = 'smtp_port';
  static const String _keySmtpUser = 'smtp_user';
  static const String _keySmtpPass = 'smtp_pass';
  static const String _keySenderName = 'sender_name';

  Future<void> saveSmtpSettings({
    required String host,
    required int port,
    required String user,
    required String pass,
    required String senderName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySmtpHost, host);
    await prefs.setInt(_keySmtpPort, port);
    await prefs.setString(_keySmtpUser, user);
    await prefs.setString(_keySmtpPass, pass);
    await prefs.setString(_keySenderName, senderName);
  }

  Future<Map<String, dynamic>> getSmtpSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'host': prefs.getString(_keySmtpHost) ?? '',
      'port': prefs.getInt(_keySmtpPort) ?? 587,
      'user': prefs.getString(_keySmtpUser) ?? '',
      'pass': prefs.getString(_keySmtpPass) ?? '',
      'senderName': prefs.getString(_keySenderName) ?? 'Birthday Wisher',
    };
  }

  Future<bool> hasSmtpConfigured() async {
    final settings = await getSmtpSettings();
    return settings['host'].isNotEmpty && 
           settings['user'].isNotEmpty && 
           settings['pass'].isNotEmpty;
  }
}
