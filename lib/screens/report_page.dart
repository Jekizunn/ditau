import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../database/database_helper.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  List<Map<String, dynamic>> _data = [];
  bool _isLoading = true;
  double _totalExpense = 0;
  DateTime _currentMonth = DateTime.now();

  final List<Color> _colorList = [
    Colors.blue,
    Colors.red,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.pink,
    Colors.amber,
    Colors.indigo,
    Colors.brown,
  ];

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null).then((_) {
      _loadReport();
    });
  }

  String _formatCurrency(double amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);

    String monthStr = DateFormat('yyyy-MM').format(_currentMonth);

    final result = await DatabaseHelper.instance.getExpenseReport(monthStr);

    double total = 0;
    for (var item in result) {
      total += (item['total'] as num).toDouble();
    }

    setState(() {
      _data = result;
      _totalExpense = total;
      _isLoading = false;
    });
  }

  void _changeMonth(int offset) {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + offset);
    });
    _loadReport();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Laporan Pengeluaran"),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // --- PILIH BULAN ---
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.purple.shade50,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => _changeMonth(-1)),
                Text(
                  DateFormat('MMMM yyyy', 'id_ID').format(_currentMonth),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => _changeMonth(1)),
              ],
            ),
          ),

          // --- CHART & LIST ---
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _data.isEmpty
                ? const Center(child: Text("Belum ada pengeluaran bulan ini."))
                : Column(
              children: [
                const SizedBox(height: 20),
                // BAGIAN CHART
                SizedBox(
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sections: _data.asMap().map((index, item) {
                            final double value = (item['total'] as num).toDouble();
                            final double percentage = (value / _totalExpense) * 100;

                            final color = _colorList[index % _colorList.length];

                            return MapEntry(index, PieChartSectionData(
                              color: color,
                              value: value,
                              showTitle: false,
                              radius: 50,
                            ));
                          }).values.toList(),
                          sectionsSpace: 2,
                          centerSpaceRadius: 60,
                        ),
                      ),
                      // Total di tengah
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text("Total", style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text(_formatCurrency(_totalExpense), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        ],
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // BAGIAN LIST DETAIL (DENGAN PERSEN & WARNA)
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _data.length,
                    separatorBuilder: (context, index) => const Divider(),
                    itemBuilder: (context, index) {
                      final item = _data[index];
                      final double value = (item['total'] as num).toDouble();

                      // Hitung Persentase
                      final double percentage = (value / _totalExpense) * 100;

                      // Ambil warna yang sama dengan chart
                      final color = _colorList[index % _colorList.length];

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        // Bagian Kiri: Persen & Warna
                        leading: Container(
                          width: 70, // Lebar area kiri
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: color),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "${percentage.toStringAsFixed(1)}%",
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: Colors.white
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Bagian Tengah: Nama Kategori
                        title: Text(
                            item['name'],
                            style: const TextStyle(fontWeight: FontWeight.bold)
                        ),
                        // Bagian Kanan: Nominal Rupiah
                        trailing: Text(
                          _formatCurrency(value),
                          style: const TextStyle(fontSize: 14),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}