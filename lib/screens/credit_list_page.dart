import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/credit_model.dart';
import '../models/transaction_model.dart';
import 'credit_form_page.dart';

class CreditListPage extends StatefulWidget {
  const CreditListPage({super.key});

  @override
  State<CreditListPage> createState() => _CreditListPageState();
}

class _CreditListPageState extends State<CreditListPage> {
  List<CreditModel> _credits = [];
  bool _isLoading = true;
  double _totalUnpaid = 0;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  String _formatRupiah(double amount) {
    return NumberFormat.currency(
        locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0
    ).format(amount);
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    final dataList = await DatabaseHelper.instance.getCredits();

    final List<CreditModel> loadedData = dataList.map((item) =>
        CreditModel.fromMap(item)
    ).toList();

    // Hitung Sisa Hutang
    double totalSisa = 0;
    for (var item in loadedData) {
      if (item.isPaid == 0) {
        double cicilanPerBulan = item.amount / item.tenure;
        double sudahBayar = cicilanPerBulan * item.paidMonths;
        totalSisa += (item.amount - sudahBayar);
      }
    }

    setState(() {
      _credits = loadedData;
      _totalUnpaid = totalSisa;
      _isLoading = false;
    });
  }

  // FUNGSI BAYAR CICILAN
  void _payInstallment(CreditModel item) async {
    await DatabaseHelper.instance
        .payInstallment(item.id!, item.paidMonths, item.tenure);

    final nominalBayar = item.amount / item.tenure;

    final transaction = TransactionModel(
      description: "Cicilan ${item.title}",
      amount: nominalBayar,
      date: DateTime.now().toString(),
      type: 0,
      categoryId: 7,
    );

    await DatabaseHelper.instance
        .createTransaction(transaction.toMap());

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Cicilan berhasil dibayar')),
    );

    _refreshData();
  }




  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Cicilan', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // KARTU SISA HUTANG
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.shade800,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: Column(
              children: [
                const Text('Sisa Hutang Saya', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 5),
                Text(_formatRupiah(_totalUnpaid), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              ],
            ),
          ),

          // LIST DAFTAR CICILAN
          Expanded(
            child: _credits.isEmpty
                ? const Center(child: Text("Tidak ada cicilan aktif."))
                : ListView.builder(
              itemCount: _credits.length,
              itemBuilder: (context, index) {
                final item = _credits[index];
                final bool isPaid = item.isPaid == 1;

                // Hitung nominal per bulan
                double cicilanPerBulan = item.amount / item.tenure;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  color: isPaid ? Colors.grey.shade200 : Colors.white,
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: CircleAvatar(
                      backgroundColor: isPaid ? Colors.green : Colors.orange,
                      child: Icon(isPaid ? Icons.check : Icons.percent, color: Colors.white),
                    ),
                    title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),

                    // PROGRESS BAR CICILAN
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 5),
                        LinearProgressIndicator(
                          value: item.paidMonths / item.tenure, // Rumus Progress
                          backgroundColor: Colors.grey.shade300,
                          color: Colors.orange,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("${item.paidMonths}/${item.tenure} Bulan", style: const TextStyle(fontSize: 12)),
                            Text("Per bulan: ${_formatRupiah(cicilanPerBulan)}", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        )
                      ],
                    ),

                    // TOMBOL BAYAR
                    trailing: isPaid
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10)),
                      onPressed: () => _payInstallment(item),
                      child: const Text("Bayar"),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (context) => const CreditFormPage()));
          _refreshData();
        },
      ),
    );
  }
}