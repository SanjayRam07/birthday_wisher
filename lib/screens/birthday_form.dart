import 'package:flutter/material.dart';
import '../models/birthday.dart';
import '../services/birthday_service.dart';

class AddBirthdayForm extends StatefulWidget {
  const AddBirthdayForm({super.key});

  @override
  State<AddBirthdayForm> createState() => _AddBirthdayFormState();
}

class _AddBirthdayFormState extends State<AddBirthdayForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  DateTime? _selectedDate;

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _saveBirthday() async {
    if (_formKey.currentState!.validate() && _selectedDate != null) {
      final newBirthday = Birthday(
        name: _nameController.text.trim(),
        date: _selectedDate!,
        phone: _phoneController.text.trim(),
      );

      await BirthdayService.addBirthday(newBirthday);

      _nameController.clear();
      _phoneController.clear();
      setState(() {
        _selectedDate = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Birthday saved!")),
      );
    } else {
      if (_selectedDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select a date")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Birthday")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey, 
          child: Column(
            children: [
              // Name field
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Name"),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Please enter a name";
                  }
                  if (value.trim().length < 2) {
                    return "Name must be at least 2 characters";
                  }
                  return null;
                },
              ),

              // Phone field
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: "Phone"),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Please enter a phone number";
                  }
                  if (!RegExp(r'^[0-9]{10}$').hasMatch(value)) {
                    return "Enter a valid 10-digit number";
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Date picker
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _selectedDate == null
                          ? "No date chosen!"
                          : "Picked: ${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}",
                    ),
                  ),
                  TextButton(
                    onPressed: () => _pickDate(context),
                    child: const Text("Choose Date"),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Save button
              ElevatedButton(
                onPressed: _saveBirthday,
                child: const Text("Save"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}