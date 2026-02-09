import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../database/database_helper.dart';
import '../models/transaction_model.dart';
import '../models/category_model.dart';
import '../widgets/currency_format.dart';

class TransactionFormPage extends StatefulWidget {
  final TransactionModel? transaction;

  const TransactionFormPage({super.key, this.transaction});

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _dateController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  int _type = 0;
  List<CategoryModel> _categories = [];
  int? _selectedCategoryId;

  // Cek apakah ini mode Edit?
  bool get _isEdit => widget.transaction != null;

  @override
  void initState() {
    super.initState();

    if (_isEdit) {
      final trx = widget.transaction!;
      _descriptionController.text = trx.description;
      _amountController.text = trx.amount.toInt().toString();
      _selectedDate = DateTime.parse(trx.date);
      _type = trx.type;
      _selectedCategoryId = trx.categoryId;
    }

    _dateController.text = "${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}";
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final data = await DatabaseHelper.instance.getCategories(_type);
    setState(() {
      _categories = data.map((e) => CategoryModel.fromMap(e)).toList();

      if (!_isEdit && _selectedCategoryId == null) {
        _selectedCategoryId = null;
      }
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Color get _activeColor => _type == 0 ? Colors.red : Colors.green;

  Future<void> _saveTransaction() async {
    if (_descriptionController.text.isEmpty ||
        _amountController.text.isEmpty ||
        _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua field wajib diisi')),
      );
      return;
    }

    try {
      final cleanAmount = _amountController.text.replaceAll('.', '').replaceAll(',', '');

      final transaction = TransactionModel(
        id: widget.transaction?.id,
        description: _descriptionController.text,
        amount: double.parse(cleanAmount),
        date: _selectedDate.toString(),
        type: _type,
        categoryId: _selectedCategoryId!,
      );

      if (_isEdit) {
        await DatabaseHelper.instance.updateTransaction(transaction.toMap());
      } else {
        await DatabaseHelper.instance.createTransaction(transaction.toMap());
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint('Gagal simpan: $e');
    }
  }

  // Fungsi Dialog Tambah Kategori
  void _showAddCategoryDialog() {
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Tambah Kategori Baru"),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(hintText: "Nama Kategori (misal: Skincare)"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                // Simpan ke database
                // type: _type mengikuti tombol yang sedang aktif (Pengeluaran/Pemasukan)
                await DatabaseHelper.instance.createCategory({
                  'name': nameController.text,
                  'type': _type
                });

                // Refresh dropdown & tutup dialog
                _loadCategories();
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text("Simpan"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Transaksi' : 'Tambah Transaksi'), // <--- 8. JUDUL DINAMIS
        backgroundColor: _activeColor,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Toggle Type
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _type == 0 ? Colors.red : Colors.grey.shade300,
                    foregroundColor: _type == 0 ? Colors.white : Colors.black,
                  ),
                  onPressed: () {
                    setState(() {
                      _type = 0;
                      _selectedCategoryId = null; // Reset kategori kalau ganti tipe
                    });
                    _loadCategories();
                  },
                  child: const Text('Pengeluaran'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _type == 1 ? Colors.green : Colors.grey.shade300,
                    foregroundColor: _type == 1 ? Colors.white : Colors.black,
                  ),
                  onPressed: () {
                    setState(() {
                      _type = 1;
                      _selectedCategoryId = null;
                    });
                    _loadCategories();
                  },
                  child: const Text('Pemasukan'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Dropdown Kategori
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _selectedCategoryId,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: _categories.map((CategoryModel category) {
                    return DropdownMenuItem<int>(
                      value: category.id,
                      child: Text(category.name),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => _selectedCategoryId = value),
                  hint: const Text("Pilih Kategori"),
                ),
              ),
              const SizedBox(width: 8),

              // TOMBOL TAMBAH KATEGORI
              Container(
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconButton(
                  icon: const Icon(Icons.add, color: Colors.green),
                  tooltip: "Tambah Kategori Baru",
                  onPressed: _showAddCategoryDialog,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Date Picker
          TextField(
            controller: _dateController,
            readOnly: true,
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
              );
              if (picked != null) {
                setState(() {
                  _selectedDate = picked;
                  _dateController.text = "${picked.day}/${picked.month}/${picked.year}";
                });
              }
            },
            decoration: const InputDecoration(
              labelText: 'Tanggal',
              border: OutlineInputBorder(),
              suffixIcon: Icon(Icons.calendar_today),
            ),
          ),
          const SizedBox(height: 16),

          // Nominal
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              CurrencyInputFormatter(),
            ],
            decoration: const InputDecoration(
              labelText: 'Nominal',
              prefixText: 'Rp ',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),

          // Keterangan
          TextField(
            controller: _descriptionController,
            decoration: const InputDecoration(
              labelText: 'Keterangan',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),

          // Tombol Simpan
          SizedBox(
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _activeColor,
                foregroundColor: Colors.white,
              ),
              onPressed: _saveTransaction,
              child: Text(
                _isEdit ? 'UPDATE TRANSAKSI' : 'SIMPAN', // Judul Tombol Dinamis
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}