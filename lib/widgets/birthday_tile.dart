import 'package:birthday_wisher/models/birthday.dart';
import 'package:birthday_wisher/services/birthday_service.dart';
import 'package:flutter/material.dart';

class BirthdayTile extends StatelessWidget {
  final Birthday birthday;
  final int index;
  final VoidCallback onEdit;

  const BirthdayTile({
    super.key,
    required this.birthday,
    required this.index,
    required this.onEdit,
  });
  
  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(birthday.name),
      subtitle: Text(
          "${birthday.date.day}-${birthday.date.month}-${birthday.date.year} | ${birthday.phone}"
          ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: onEdit,
          ),
          IconButton(
            icon: Icon(Icons.delete, color: Colors.red),
            onPressed: () async {
              BirthdayService.deleteBirthdayAt(index);
            },
          ),
        ],
      ),
    );
  }

  
}