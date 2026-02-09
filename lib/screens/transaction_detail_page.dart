import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../database/database_helper.dart';
import 'transaction_form_page.dart';

class TransactionDetailPage extends StatefulWidget {
  final TransactionModel transaction;

  const TransactionDetailPage({super.key, required this.transaction});

  @override
  State<TransactionDetailPage> createState() => _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<TransactionDetailPage> {
  late TransactionModel _trx;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _trx = widget.transaction;
  }

  // Format Rupiah
  String _formatRupiah(double amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  // Cek apakah ini transaksi Cicilan (Kategori ID 7)
  bool get _isInstallment => _trx.categoryId == 7;

  // Fungsi Hapus
  void _deleteTransaction() async {
    // Tampilkan Dialog Konfirmasi
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(_isInstallment
            ? 'Hati-hati! Menghapus pembayaran ini TIDAK akan otomatis mengembalikan status hutang menjadi belum lunas.'
            : 'Data yang dihapus tidak bisa dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.deleteTransaction(_trx.id!);
      if (mounted) {
        Navigator.pop(context, true); // Kembali ke Dashboard dengan sinyal "refresh"
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = _trx.type == 1;
    final color = isIncome ? Colors.green : Colors.red;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        backgroundColor: color,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- KARTU UTAMA ---
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: color.withOpacity(0.1),
                    child: Icon(
                      _isInstallment
                          ? Icons.card_membership // Ikon khusus Cicilan
                          : (isIncome ? Icons.arrow_downward : Icons.arrow_upward),
                      size: 40,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _formatRupiah(_trx.amount),
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: color),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: _isInstallment ? Colors.orange.shade100 : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      _trx.categoryName ?? 'Umum',
                      style: TextStyle(
                          color: _isInstallment ? Colors.orange.shade800 : Colors.grey.shade800,
                          fontWeight: FontWeight.bold,
                          fontSize: 24
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // --- INFO DETAIL ---
            const Text("Keterangan", style: TextStyle(color: Colors.grey)),
            Text(_trx.description, style: const TextStyle(fontSize: 18)),
            const Divider(height: 30),

            const Text("Tanggal", style: TextStyle(color: Colors.grey)),
            Text(_trx.date.split(' ')[0], style: const TextStyle(fontSize: 18)), // Ambil tanggal saja
            const Divider(height: 30),

            const Text("Tipe", style: TextStyle(color: Colors.grey)),
            Text(isIncome ? "Pemasukan" : "Pengeluaran", style: const TextStyle(fontSize: 18)),

            const Spacer(),

            // --- TOMBOL AKSI ---
            Row(
              children: [
                // Tombol Hapus (Selalu ada)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _deleteTransaction,
                    icon: const Icon(Icons.delete),
                    label: const Text("Hapus"),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Tombol Edit (Hanya untuk Transaksi Biasa)
                if (!_isInstallment)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TransactionFormPage(transaction: _trx),
                          ),
                        );
                        if (result == true && mounted) {
                          Navigator.pop(context, true);
                        }
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text("Edit"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  )
                else
                // Info Khusus Cicilan
                  const Expanded(
                    child: Text(
                      "Pembayaran cicilan tidak bisa diedit di sini.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
              ],
            )
          ],
        ),
      ),
    );
  }
}