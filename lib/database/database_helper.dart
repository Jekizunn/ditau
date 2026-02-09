import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/transaction_model.dart';


class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('ditau_v2.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    // 1. Tabel Transactions
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        description TEXT,
        amount REAL,
        date TEXT,
        type INTEGER,
        category_id INTEGER
      )
    ''');

    // 2. Tabel Credits
    await db.execute('''
      CREATE TABLE credits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        amount REAL,
        tenure INTEGER,      
        paid_months INTEGER, 
        due_date TEXT,
        is_paid INTEGER,
        created_at TEXT
      )
    ''');

    // 3. Tabel Categories
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        type INTEGER
      )
    ''');

    //seeding
    await db.insert('categories', {'name': 'Makan & Minum', 'type': 0}); // 0 = Pengeluaran
    await db.insert('categories', {'name': 'Transportasi', 'type': 0});
    await db.insert('categories', {'name': 'Belanja', 'type': 0});
    await db.insert('categories', {'name': 'Tagihan', 'type': 0});
    await db.insert('categories', {'name': 'Gaji', 'type': 1}); // 1 = Pemasukan
    await db.insert('categories', {'name': 'Bonus', 'type': 1});
    await db.insert('categories', {'name': 'Cicilan', 'type': 0});
  }

  // --- TRANSAKSI ---
  Future<int> createTransaction(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('transactions', row);
  }

  Future<List<TransactionModel>> getTransactions() async {
    final db = await instance.database;

    final result = await db.rawQuery('''
      SELECT t.*, c.name as category_name 
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      ORDER BY t.date DESC
    ''');

    return result.map((e) => TransactionModel.fromMap(e)).toList();
  }

  Future<int> updateTransaction(Map<String, dynamic> row) async {
    final db = await instance.database;
    int id = row['id'];
    return await db.update(
      'transactions',
      row,
      where: 'id = ?',
      whereArgs: [id],
    );
  }


  Future<int> deleteTransaction(int id) async {
    final db = await instance.database;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // --- KREDIT / CICILAN ---
  Future<int> createCredit(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('credits', row);
  }

  Future<List<Map<String, dynamic>>> getCredits() async {
    final db = await instance.database;
    return await db.query('credits', orderBy: 'is_paid ASC, due_date ASC');
  }

  // --- KATEGORI ---
  Future<List<Map<String, dynamic>>> getCategories(int type) async {
    final db = await instance.database;
    return await db.query('categories', where: 'type = ?', whereArgs: [type]);
  }

  Future<int> createCategory(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('categories', row);
  }


  // FUNGSI BAYAR CICILAN
  Future<int> payInstallment(int id, int currentPaidMonths, int tenure) async {
    final db = await instance.database;

    int newPaidMonths = currentPaidMonths + 1;
    int isPaid = (newPaidMonths >= tenure) ? 1 : 0; // Kalau bulan == tenor, berarti Lunas

    return await db.update(
      'credits',
      {
        'paid_months': newPaidMonths,
        'is_paid': isPaid
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // LAPORAN
  Future<List<Map<String, dynamic>>> getExpenseReport(String monthYear) async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT c.name, SUM(t.amount) as total
      FROM transactions t
      JOIN categories c ON t.category_id = c.id
      WHERE t.type = 0 AND t.date LIKE '$monthYear%'
      GROUP BY c.name
      ORDER BY total DESC
    ''');
  }
}