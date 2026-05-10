import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/birthday_person.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await initDatabase();
    return _database!;
  }

  Future<Database> initDatabase() async {
    String path = join(await getDatabasesPath(), 'birthdays.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE birthdays(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phoneNumber TEXT,
            email TEXT,
            birthDate TEXT NOT NULL,
            message TEXT,
            preferredMethod TEXT DEFAULT 'sms'
          )
        ''');
      },
    );
  }

  Future<int> insertBirthday(BirthdayPerson person) async {
    final db = await database;
    return await db.insert('birthdays', person.toMap());
  }

  Future<List<BirthdayPerson>> getAllBirthdays() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('birthdays');
    return List.generate(maps.length, (i) => BirthdayPerson.fromMap(maps[i]));
  }

  Future<int> updateBirthday(BirthdayPerson person) async {
    final db = await database;
    return await db.update(
      'birthdays',
      person.toMap(),
      where: 'id = ?',
      whereArgs: [person.id],
    );
  }

  Future<int> deleteBirthday(int id) async {
    final db = await database;
    return await db.delete(
      'birthdays',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}