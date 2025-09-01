import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/birthday.dart';
import '../services/birthday_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  DateTime? _selectedDate;

  void _addBirthday() async {
    if (_nameController.text.isEmpty || _selectedDate == null) return;

    final birthday = Birthday(
      name: _nameController.text,
      date: _selectedDate!,
      phone: _phoneController.text,
    );

    await BirthdayService.addBirthday(birthday);

    _nameController.clear();
    _phoneController.clear();
    setState(() {});
  }

  void _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Birthday Wisher")),
      body: ValueListenableBuilder(
        valueListenable: Hive.box<Birthday>('birthdays').listenable(),
        builder: (context, Box<Birthday> box, _) {
          final birthdays = box.values.toList();

          return ListView.builder(
            itemCount: birthdays.length,
            itemBuilder: (context, index) {
              final b = birthdays[index];
              return ListTile(
                title: Text(b.name),
                subtitle: Text(
                  "${b.date.toLocal().toString().split(' ')[0]} • ${b.phone}",
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    await BirthdayService.deleteBirthdayAt(index);
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Birthday"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _nameController, decoration: const InputDecoration(labelText: "Name")),
            TextField(controller: _phoneController, decoration: const InputDecoration(labelText: "Phone")),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _pickDate,
              child: Text(_selectedDate == null ? "Pick Date" : _selectedDate!.toLocal().toString().split(' ')[0]),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(onPressed: () { _addBirthday(); Navigator.pop(context); }, child: const Text("Save")),
        ],
      ),
    );
  }
}