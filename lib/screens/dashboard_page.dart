import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/transaction_model.dart';
import 'transaction_form_page.dart';
import 'credit_list_page.dart';
import 'transaction_detail_page.dart';
import 'report_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<TransactionModel> _transactions = [];
  bool _isLoading = true;

  // Variabel untuk ringkasan uang
  double _totalIncome = 0;
  double _totalExpense = 0;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  // Fungsi Format Rupiah
  String _formatRupiah(double amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  IconData _getCategoryIcon(String categoryName) {
    switch (categoryName) {
      case 'Makan & Minum':
        return Icons.fastfood;
      case 'Transportasi':
        return Icons.directions_car;
      case 'Belanja':
        return Icons.shopping_bag;
      case 'Tagihan':
        return Icons.receipt_long;
      case 'Gaji':
        return Icons.monetization_on;
      case 'Bonus':
        return Icons.star;
      case 'Cicilan':
        return Icons.credit_card;
      default:
        return Icons.category;
    }
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);

    final List<TransactionModel> loadedData = await DatabaseHelper.instance.getTransactions();

    // 3. Hitung Total Pemasukan & Pengeluaran
    double income = 0;
    double expense = 0;

    for (var item in loadedData) {
      if (item.type == 1) { // 1 = Pemasukan
        income += item.amount;
      } else { // 0 = Pengeluaran
        expense += item.amount;
      }
    }

    setState(() {
      _transactions = loadedData;
      _totalIncome = income;
      _totalExpense = expense;
      _isLoading = false;
    });
  }

  // Fungsi Hapus Data
  void _deleteData(int id) async {
    await DatabaseHelper.instance.deleteTransaction(id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaksi dihapus!')),
    );
    _loadTransactions(); // Refresh setelah hapus
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ditau Keuangan', style: TextStyle(fontWeight: FontWeight.bold)),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(25),
            bottomRight: Radius.circular(25),
          )
        ),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          // Tombol Laporan
          IconButton(
            icon: const Icon(Icons.pie_chart),
            tooltip: 'Laporan',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ReportPage()),
              );
            },
          ),
          // Tombol Navigasi ke Cicilan
          IconButton(
            icon: const Icon(Icons.card_membership),
            tooltip: 'Lihat Cicilan',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CreditListPage()),
              );
              _loadTransactions();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // --- KARTU RINGKASAN SALDO ---
          Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.shade800,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))
              ],
            ),
            child: Column(
              children: [
                const Text('Total Saldo', style: TextStyle(color: Colors.white70)),
                Text(
                  _formatRupiah(_totalIncome - _totalExpense),
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Kolom Pemasukan
                    Row(
                      children: [
                        const Icon(Icons.arrow_downward, color: Colors.greenAccent),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Pemasukan', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            Text(_formatRupiah(_totalIncome), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                    // Kolom Pengeluaran
                    Row(
                      children: [
                        const Icon(Icons.arrow_upward, color: Colors.redAccent),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Pengeluaran', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            Text(_formatRupiah(_totalExpense), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ],
                )
              ],
            ),
          ),

          // --- DAFTAR TRANSAKSI ---
          Expanded(
            child: _transactions.isEmpty
                ? const Center(child: Text("Belum ada transaksi"))
                : ListView.builder(
              itemCount: _transactions.length,
              itemBuilder: (context, index) {
                final item = _transactions[index];
                final isIncome = item.type == 1;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isIncome ? Colors.green.shade100 : Colors.red.shade100,
                      child: Icon(
                        _getCategoryIcon(item.categoryName ?? 'Umum'),
                        // isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                        color: isIncome ? Colors.green : Colors.red,
                      ),
                    ),
                    // JUDUL JADI NAMA KATEGORI
                    title: Text(
                      item.categoryName ?? 'Umum', // Kalau null, tulis Umum
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    // SUBTITLE GABUNGAN TANGGAL & KETERANGAN
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.description), // Keterangan user (misal: beli nasi padang)
                        Text(item.date.split(' ')[0], style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    trailing: Text(
                      _formatRupiah(item.amount),
                      style: TextStyle(
                        color: isIncome ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    onTap: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TransactionDetailPage(transaction: item),
                        ),
                      );

                      if (result == true) {
                        _loadTransactions();
                      }
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),

      // Tombol Tambah Transaksi
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () async {
          // Navigasi ke Form dan tunggu hasilnya
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const TransactionFormPage(),
            ),
          );

          // Refresh data setelah kembali dari form
          _loadTransactions();
        },
      ),
    );
  }
}