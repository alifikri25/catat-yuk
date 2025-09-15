import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/expense.dart';
import '../models/category.dart';
import '../database/database_helper.dart';
import 'package:intl/intl.dart';

class ReportsScreen extends StatefulWidget {
  @override
  _ReportsScreenState createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with TickerProviderStateMixin {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  List<Category> _categories = [];
  Map<String, double> _categoryTotals = {};
  Map<String, double> _monthlyTotals = {};
  String _selectedPeriod = 'Bulan Ini';
  String _selectedAccount = 'Semua';
  bool _isLoading = true;

  late TabController _tabController;
  final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    await _loadCategories();
    await _loadCategoryTotals();
    await _loadMonthlyTotals();

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _loadCategories() async {
    final categories = await _dbHelper.getAllCategories();
    setState(() {
      _categories = categories;
    });
  }

  Future<void> _loadCategoryTotals() async {
    final dateRange = _getDateRange();
    Map<String, double> totals;

    if (_selectedAccount == 'Semua') {
      totals = await _dbHelper.getCategoryTotals(
        dateRange['start']!,
        dateRange['end']!,
      );
    } else {
      final expenses = await _dbHelper.getExpensesByAccount(_selectedAccount);
      totals = {};

      for (final expense in expenses) {
        if (expense.date.isAfter(dateRange['start']!) &&
            expense.date.isBefore(dateRange['end']!)) {
          totals[expense.category] =
              (totals[expense.category] ?? 0) + expense.amount;
        }
      }
    }

    setState(() {
      _categoryTotals = totals;
    });
  }

  Future<void> _loadMonthlyTotals() async {
    final Map<String, double> monthlyTotals = {};
    final now = DateTime.now();

    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final nextMonth = DateTime(now.year, now.month - i + 1, 0, 23, 59, 59);
      final monthKey = DateFormat('MMM yyyy', 'id_ID').format(month);

      double total;
      if (_selectedAccount == 'Semua') {
        total = await _dbHelper.getTotalExpensesByDateRange(month, nextMonth);
      } else {
        final expenses = await _dbHelper.getExpensesByAccount(_selectedAccount);
        total = expenses
            .where((e) => e.date.isAfter(month) && e.date.isBefore(nextMonth))
            .fold(0.0, (sum, e) => sum + e.amount);
      }

      monthlyTotals[monthKey] = total;
    }

    setState(() {
      _monthlyTotals = monthlyTotals;
    });
  }

  Map<String, DateTime> _getDateRange() {
    final now = DateTime.now();
    DateTime start, end;

    switch (_selectedPeriod) {
      case 'Hari Ini':
        start = DateTime(now.year, now.month, now.day);
        end = DateTime(now.year, now.month, now.day, 23, 59, 59);
        break;
      case 'Minggu Ini':
        final weekday = now.weekday;
        start = now.subtract(Duration(days: weekday - 1));
        start = DateTime(start.year, start.month, start.day);
        end = DateTime(now.year, now.month, now.day, 23, 59, 59);
        break;
      case 'Bulan Ini':
        start = DateTime(now.year, now.month, 1);
        end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        break;
      case '3 Bulan Terakhir':
        start = DateTime(now.year, now.month - 2, 1);
        end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        break;
      case '6 Bulan Terakhir':
        start = DateTime(now.year, now.month - 5, 1);
        end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        break;
      case 'Tahun Ini':
        start = DateTime(now.year, 1, 1);
        end = DateTime(now.year, 12, 31, 23, 59, 59);
        break;
      default:
        start = DateTime(now.year, now.month, 1);
        end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        break;
    }

    return {'start': start, 'end': end};
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Filter Laporan'),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: _selectedPeriod,
                decoration: InputDecoration(
                  labelText: 'Periode',
                  border: OutlineInputBorder(),
                ),
                items:
                    [
                          'Hari Ini',
                          'Minggu Ini',
                          'Bulan Ini',
                          '3 Bulan Terakhir',
                          '6 Bulan Terakhir',
                          'Tahun Ini',
                        ]
                        .map(
                          (period) => DropdownMenuItem(
                            value: period,
                            child: Text(period),
                          ),
                        )
                        .toList(),
                onChanged: (value) {
                  setDialogState(() {
                    _selectedPeriod = value!;
                  });
                },
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedAccount,
                decoration: InputDecoration(
                  labelText: 'Akun',
                  border: OutlineInputBorder(),
                ),
                items: ['Semua', 'Pribadi', 'Bisnis']
                    .map(
                      (account) => DropdownMenuItem(
                        value: account,
                        child: Text(account),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setDialogState(() {
                    _selectedAccount = value!;
                  });
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _loadData();
            },
            child: Text('Terapkan'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Laporan'),
        actions: [
          IconButton(
            onPressed: _showFilterDialog,
            icon: Icon(Icons.filter_list),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'Kategori'),
            Tab(text: 'Tren'),
            Tab(text: 'Ringkasan'),
          ],
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildCategoryReport(),
                _buildTrendReport(),
                _buildSummaryReport(),
              ],
            ),
    );
  }

  Widget _buildCategoryReport() {
    if (_categoryTotals.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pie_chart, size: 64, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              'Tidak ada data untuk periode ini',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    final total = _categoryTotals.values.fold(0.0, (sum, value) => sum + value);
    final sortedCategories = _categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Pengeluaran per Kategori',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    _selectedPeriod,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 250,
                    child: PieChart(
                      PieChartData(
                        sections: sortedCategories.take(6).map((entry) {
                          final category = _categories.firstWhere(
                            (cat) => cat.name == entry.key,
                            orElse: () => Category(
                              name: entry.key,
                              iconName: 'category',
                              color: Colors.grey,
                            ),
                          );
                          final percentage = (entry.value / total) * 100;

                          return PieChartSectionData(
                            color: category.color,
                            value: entry.value,
                            title: '${percentage.toStringAsFixed(1)}%',
                            radius: 60,
                            titleStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          );
                        }).toList(),
                        centerSpaceRadius: 40,
                        sectionsSpace: 2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),

          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Detail per Kategori',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 12),
                  ...sortedCategories.map((entry) {
                    final category = _categories.firstWhere(
                      (cat) => cat.name == entry.key,
                      orElse: () => Category(
                        name: entry.key,
                        iconName: 'category',
                        color: Colors.grey,
                      ),
                    );
                    final percentage = (entry.value / total) * 100;

                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: category.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(child: Text(entry.key)),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                currencyFormat.format(entry.value),
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${percentage.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendReport() {
    if (_monthlyTotals.isEmpty || _monthlyTotals.values.every((v) => v == 0)) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.show_chart, size: 64, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              'Tidak ada data untuk menampilkan tren',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    final maxY = _monthlyTotals.values.fold(
      0.0,
      (max, value) => value > max ? value : max,
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Tren Pengeluaran 6 Bulan Terakhir',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  if (_selectedAccount != 'Semua')
                    Text(
                      'Akun: $_selectedAccount',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  SizedBox(height: 20),
                  Container(
                    height: 250,
                    child: LineChart(
                      LineChartData(
                        gridData: FlGridData(show: true),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                return Text(
                                  currencyFormat
                                      .format(value)
                                      .replaceAll('Rp ', ''),
                                  style: TextStyle(fontSize: 10),
                                );
                              },
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                final months = _monthlyTotals.keys.toList();
                                if (index >= 0 && index < months.length) {
                                  final parts = months[index].split(' ');
                                  return Text(
                                    parts[0],
                                    style: TextStyle(fontSize: 10),
                                  );
                                }
                                return Text('');
                              },
                            ),
                          ),
                          topTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        borderData: FlBorderData(show: true),
                        lineBarsData: [
                          LineChartBarData(
                            spots: _monthlyTotals.entries
                                .toList()
                                .asMap()
                                .entries
                                .map((entry) {
                                  return FlSpot(
                                    entry.key.toDouble(),
                                    entry.value.value,
                                  );
                                })
                                .toList(),
                            isCurved: true,
                            color: Colors.blue,
                            barWidth: 3,
                            dotData: FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              color: Colors.blue.withOpacity(0.1),
                            ),
                          ),
                        ],
                        maxY: maxY * 1.1,
                        minY: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),

          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Detail Bulanan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 12),
                  ..._monthlyTotals.entries.map((entry) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(entry.key),
                          Text(
                            currencyFormat.format(entry.value),
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryReport() {
    final dateRange = _getDateRange();
    final totalExpenses = _categoryTotals.values.fold(
      0.0,
      (sum, value) => sum + value,
    );
    final avgDaily =
        totalExpenses /
        (dateRange['end']!.difference(dateRange['start']!).inDays + 1);
    final topCategory = _categoryTotals.isEmpty
        ? null
        : _categoryTotals.entries.reduce((a, b) => a.value > b.value ? a : b);

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ringkasan $_selectedPeriod',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  if (_selectedAccount != 'Semua')
                    Text(
                      'Akun: $_selectedAccount',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  SizedBox(height: 20),

                  _buildSummaryItem(
                    'Total Pengeluaran',
                    currencyFormat.format(totalExpenses),
                    Icons.money_off,
                    Colors.red,
                  ),
                  _buildSummaryItem(
                    'Rata-rata Harian',
                    currencyFormat.format(avgDaily),
                    Icons.today,
                    Colors.orange,
                  ),
                  _buildSummaryItem(
                    'Total Kategori',
                    '${_categoryTotals.length} kategori',
                    Icons.category,
                    Colors.blue,
                  ),
                  if (topCategory != null)
                    _buildSummaryItem(
                      'Kategori Tertinggi',
                      '${topCategory.key}\n${currencyFormat.format(topCategory.value)}',
                      Icons.trending_up,
                      Colors.green,
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),

          if (_categoryTotals.isNotEmpty)
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Analisis Pengeluaran',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),

                    if (topCategory != null)
                      _buildAnalysisItem(
                        'Pengeluaran terbesar pada kategori ${topCategory.key}',
                        '${((topCategory.value / totalExpenses) * 100).toStringAsFixed(1)}% dari total',
                        Colors.red,
                        Icons.warning,
                      ),

                    if (avgDaily > 100000)
                      _buildAnalysisItem(
                        'Pengeluaran harian cukup tinggi',
                        'Rata-rata ${currencyFormat.format(avgDaily)} per hari',
                        Colors.orange,
                        Icons.info,
                      ),

                    if (_categoryTotals.length <= 3)
                      _buildAnalysisItem(
                        'Variasi kategori terbatas',
                        'Hanya ${_categoryTotals.length} kategori digunakan',
                        Colors.blue,
                        Icons.lightbulb,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                Text(
                  value,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisItem(
    String title,
    String subtitle,
    Color color,
    IconData icon,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
