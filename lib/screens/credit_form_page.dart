import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/credit_model.dart';
import '../widgets/currency_format.dart';

class CreditFormPage extends StatefulWidget {
  const CreditFormPage({super.key});

  @override
  State<CreditFormPage> createState() => _CreditFormPageState();
}

class _CreditFormPageState extends State<CreditFormPage> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _tenureController = TextEditingController();
  final _dueDateController = TextEditingController();

  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _dueDateController.text = DateFormat('yyyy-MM-dd').format(_selectedDate);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _tenureController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dueDateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _saveCredit() async {
    // Validasi input kosong
    if (_titleController.text.isEmpty ||
        _amountController.text.isEmpty ||
        _tenureController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Judul, Nominal, dan Tenor harus diisi!')),
      );
      return;
    }

    try {
      String cleanAmount = _amountController.text.replaceAll('.', '');

      final newCredit = CreditModel(
        title: _titleController.text,
        amount: double.parse(cleanAmount),
        tenure: int.parse(_tenureController.text),
        paidMonths: 0,
        dueDate: _dueDateController.text,
        isPaid: 0,
        createdAt: DateTime.now().toString(),
      );

      await DatabaseHelper.instance.createCredit(newCredit.toMap());

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cicilan berhasil dicatat!')),
      );
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Gagal menyimpan kredit: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Cicilan'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Input Judul
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Nama Barang / Cicilan',
              hintText: 'Misal: Motor Vario',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.label_outline),
            ),
          ),
          const SizedBox(height: 16),

          // INPUT NOMINAL
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              CurrencyInputFormatter(),
            ],
            decoration: const InputDecoration(
              labelText: 'Total Harga (Rp)',
              border: OutlineInputBorder(),
              prefixText: 'Rp ',
            ),
          ),
          const SizedBox(height: 16),

          // INPUT TENOR (BULAN)
          TextField(
            controller: _tenureController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Tenor (Bulan)',
              hintText: 'Contoh: 12',
              suffixText: 'Bulan',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.timelapse),
            ),
          ),
          const SizedBox(height: 16),

          // Input Tanggal
          TextField(
            controller: _dueDateController,
            readOnly: true,
            onTap: () => _selectDate(context),
            decoration: const InputDecoration(
              labelText: 'Jatuh Tempo Awal',
              border: OutlineInputBorder(),
              suffixIcon: Icon(Icons.calendar_today),
            ),
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
              onPressed: _saveCredit,
              child: const Text(
                'SIMPAN CICILAN',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}