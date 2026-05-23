import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/birthday_person.dart';
import '../providers/birthday_provider.dart';

class AddEditBirthdayScreen extends StatefulWidget {
  final BirthdayPerson? person;

  const AddEditBirthdayScreen({Key? key, this.person}) : super(key: key);

  @override
  State<AddEditBirthdayScreen> createState() => _AddEditBirthdayScreenState();
}

class _AddEditBirthdayScreenState extends State<AddEditBirthdayScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _messageController;
  DateTime? _selectedDate;
  String _preferredMethod = 'sms';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.person?.name ?? '');
    _phoneController = TextEditingController(text: widget.person?.phoneNumber ?? '');
    _emailController = TextEditingController(text: widget.person?.email ?? '');
    _messageController = TextEditingController(
      text: widget.person?.message ?? 'Happy Birthday! 🎉🎂',
    );
    _selectedDate = widget.person != null 
        ? DateTime.parse(widget.person!.birthDate)
        : null;
    _preferredMethod = widget.person?.preferredMethod ?? 'sms';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Select Birthday',
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _saveBirthday() async {
    if (!_formKey.currentState!.validate() || _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    // Validate that at least one contact method is provided
    if (_phoneController.text.trim().isEmpty && _emailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide phone number or email')),
      );
      return;
    }

    // Check for duplicate phone number
    final provider = Provider.of<BirthdayProvider>(context, listen: false);
    if (_phoneController.text.trim().isNotEmpty) {
      if (provider.doesPhoneNumberExist(
        _phoneController.text.trim(),
        excludeId: widget.person?.id,
      )) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This phone number already exists! One number can only have one record.'),
            duration: Duration(seconds: 3),
          ),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    final person = BirthdayPerson(
      id: widget.person?.id,
      name: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      birthDate: DateFormat('yyyy-MM-dd').format(_selectedDate!),
      message: _messageController.text.trim(),
      preferredMethod: _preferredMethod,
    );

    if (widget.person == null) {
      await provider.addBirthday(person);
    } else {
      await provider.updateBirthday(person);
    }

    if (!mounted) return;

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.person == null
              ? 'Birthday added successfully!'
              : 'Birthday updated successfully!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.person == null ? 'Add Birthday' : 'Edit Birthday'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Name *',
                prefixIcon: const Icon(Icons.person),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _phoneController,
              decoration: InputDecoration(
                labelText: 'Phone Number',
                hintText: '+91 1234567890',
                prefixIcon: const Icon(Icons.phone),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                helperText: 'For SMS/WhatsApp (Auto SMS at 7 AM)',
              ),
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value != null && value.trim().isNotEmpty) {
                  // Check if number already exists during validation
                  final provider = Provider.of<BirthdayProvider>(context, listen: false);
                  if (provider.doesPhoneNumberExist(
                    value.trim(),
                    excludeId: widget.person?.id,
                  )) {
                    return 'This phone number already exists!';
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _emailController,
              decoration: InputDecoration(
                labelText: 'Email Address',
                hintText: 'example@email.com',
                prefixIcon: const Icon(Icons.email),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                helperText: 'For email wishes',
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value != null && value.trim().isNotEmpty) {
                  if (!value.contains('@') || !value.contains('.')) {
                    return 'Please enter a valid email';
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            InkWell(
              onTap: _selectDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Birth Date *',
                  prefixIcon: const Icon(Icons.calendar_today),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _selectedDate == null
                      ? 'Select date'
                      : DateFormat('MMM dd, yyyy').format(_selectedDate!),
                  style: TextStyle(
                    color: _selectedDate == null
                        ? Colors.grey.shade600
                        : Colors.black87,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _messageController,
              decoration: InputDecoration(
                labelText: 'Birthday Message *',
                prefixIcon: const Icon(Icons.message),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                hintText: 'Enter custom birthday message',
              ),
              maxLines: 3,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a message';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Preferred Method',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  RadioListTile<String>(
                    title: const Row(
                      children: [
                        Icon(Icons.sms, color: Colors.blue, size: 20),
                        SizedBox(width: 8),
                        Text('SMS'),
                      ],
                    ),
                    value: 'sms',
                    groupValue: _preferredMethod,
                    onChanged: (value) {
                      setState(() => _preferredMethod = value!);
                    },
                    contentPadding: EdgeInsets.zero,
                  ),
                  RadioListTile<String>(
                    title: const Row(
                      children: [
                        Icon(Icons.chat, color: Colors.green, size: 20),
                        SizedBox(width: 8),
                        Text('WhatsApp'),
                      ],
                    ),
                    value: 'whatsapp',
                    groupValue: _preferredMethod,
                    onChanged: (value) {
                      setState(() => _preferredMethod = value!);
                    },
                    contentPadding: EdgeInsets.zero,
                  ),
                  RadioListTile<String>(
                    title: const Row(
                      children: [
                        Icon(Icons.email, color: Colors.orange, size: 20),
                        SizedBox(width: 8),
                        Text('Email'),
                      ],
                    ),
                    value: 'email',
                    groupValue: _preferredMethod,
                    onChanged: (value) {
                      setState(() => _preferredMethod = value!);
                    },
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            ElevatedButton(
              onPressed: _isLoading ? null : _saveBirthday,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      widget.person == null ? 'Add Birthday' : 'Update Birthday',
                      style: const TextStyle(fontSize: 16),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}