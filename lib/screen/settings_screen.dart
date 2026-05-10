import 'package:flutter/material.dart';
import 'dart:ui';
import '../services/settings_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  final _senderNameController = TextEditingController();
  
  // Custom fields
  final _hostController = TextEditingController();
  final _portController = TextEditingController();

  String _selectedProvider = 'Gmail';
  final List<String> _providers = ['Gmail', 'Outlook / Hotmail', 'Yahoo', 'Custom'];
  
  bool _isLoading = true;
  bool _obscurePass = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await SettingsService().getSmtpSettings();
    setState(() {
      _userController.text = settings['user'];
      _passController.text = settings['pass'];
      _senderNameController.text = settings['senderName'];
      
      final host = settings['host'];
      if (host == 'smtp.gmail.com' || host.isEmpty) {
        _selectedProvider = 'Gmail';
      } else if (host == 'smtp.office365.com') {
        _selectedProvider = 'Outlook / Hotmail';
      } else if (host == 'smtp.mail.yahoo.com') {
        _selectedProvider = 'Yahoo';
      } else {
        _selectedProvider = 'Custom';
        _hostController.text = host;
        _portController.text = settings['port'].toString();
      }
      
      _isLoading = false;
    });
  }

  Future<void> _saveSettings() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      String host = '';
      int port = 587;

      switch (_selectedProvider) {
        case 'Gmail':
          host = 'smtp.gmail.com';
          port = 465;
          break;
        case 'Outlook / Hotmail':
          host = 'smtp.office365.com';
          port = 587;
          break;
        case 'Yahoo':
          host = 'smtp.mail.yahoo.com';
          port = 465;
          break;
        case 'Custom':
          host = _hostController.text;
          port = int.tryParse(_portController.text) ?? 587;
          break;
      }

      await SettingsService().saveSmtpSettings(
        host: host,
        port: port,
        user: _userController.text.trim(),
        pass: _passController.text.trim(),
        senderName: _senderNameController.text.trim(),
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Settings saved successfully!'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            backgroundColor: Colors.green.shade600,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Email Sender Setup', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF6A11CB), Color(0xFF2575FC)], // Matching Login theme
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.mark_email_read_rounded, size: 60, color: Colors.white),
                      const SizedBox(height: 16),
                      const Text(
                        'Direct Email Setup',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Send birthday wishes straight from the app automatically.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 32),
                      
                      // Glassmorphism Form
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white.withOpacity(0.2)),
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  DropdownButtonFormField<String>(
                                    value: _providers.contains(_selectedProvider) ? _selectedProvider : 'Gmail',
                                    decoration: InputDecoration(
                                      labelText: 'Email Provider',
                                      prefixIcon: const Icon(Icons.dns_rounded, color: Color(0xFF6A11CB)),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    items: _providers.map((String value) {
                                      return DropdownMenuItem<String>(
                                        value: value,
                                        child: Text(value),
                                      );
                                    }).toList(),
                                    onChanged: (newValue) {
                                      setState(() {
                                        _selectedProvider = newValue!;
                                      });
                                    },
                                  ),
                                  
                                  if (_selectedProvider == 'Custom') ...[
                                    const SizedBox(height: 16),
                                    TextFormField(
                                      controller: _hostController,
                                      decoration: InputDecoration(
                                        labelText: 'SMTP Host',
                                        prefixIcon: const Icon(Icons.cloud_rounded),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      validator: (v) => _selectedProvider == 'Custom' && v!.isEmpty ? 'Required' : null,
                                    ),
                                    const SizedBox(height: 16),
                                    TextFormField(
                                      controller: _portController,
                                      decoration: InputDecoration(
                                        labelText: 'SMTP Port',
                                        prefixIcon: const Icon(Icons.numbers_rounded),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      keyboardType: TextInputType.number,
                                      validator: (v) => _selectedProvider == 'Custom' && v!.isEmpty ? 'Required' : null,
                                    ),
                                  ],
                                  
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _userController,
                                    decoration: InputDecoration(
                                      labelText: 'Your Email Address',
                                      prefixIcon: const Icon(Icons.email_rounded, color: Color(0xFF6A11CB)),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _passController,
                                    decoration: InputDecoration(
                                      labelText: _selectedProvider == 'Gmail' ? 'App Password' : 'Password',
                                      prefixIcon: const Icon(Icons.lock_rounded, color: Color(0xFF6A11CB)),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                      suffixIcon: IconButton(
                                        icon: Icon(_obscurePass ? Icons.visibility : Icons.visibility_off),
                                        onPressed: () => setState(() => _obscurePass = !_obscurePass),
                                      ),
                                    ),
                                    obscureText: _obscurePass,
                                    validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _senderNameController,
                                    decoration: InputDecoration(
                                      labelText: 'Sender Name (e.g. John Doe)',
                                      prefixIcon: const Icon(Icons.person_rounded, color: Color(0xFF6A11CB)),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                                  ),
                                  const SizedBox(height: 24),
                                  ElevatedButton(
                                    onPressed: _saveSettings,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF2575FC),
                                      foregroundColor: Colors.white,
                                      elevation: 4,
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      minimumSize: const Size(double.infinity, 50),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text('Save Setup', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      if (_selectedProvider == 'Gmail')
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white.withOpacity(0.3)),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded, color: Colors.amberAccent),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Because Google requires 2-Step Verification, you must use an "App Password" (a 16-digit code) instead of your normal Gmail password. You can generate one in your Google Account Security settings.',
                                  style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                                ),
                              ),
                            ],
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
