import 'package:flutter/material.dart';
import '../models/expense.dart';
import '../models/category.dart';
import '../database/database_helper.dart';
import 'add_expense_screen.dart';
import 'history_screen.dart';
import 'budget_screen.dart';
import 'reports_screen.dart';
import '../widgets/expense_card.dart';
import 'package:intl/intl.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Expense> _recentExpenses = [];
  List<Category> _categories = [];
  double _todayTotal = 0.0;
  double _monthTotal = 0.0;
  String _selectedAccount = 'Semua';
  List<String> _accounts = ['Semua'];
  int _selectedIndex = 0;
  final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _loadAccounts();
    await _loadCategories();
    await _loadRecentExpenses();
    await _loadTotals();
  }

  Future<void> _loadAccounts() async {
    final accounts = await _dbHelper.getDistinctAccounts();
    setState(() {
      _accounts = ['Semua', ...accounts];
      if (!_accounts.contains(_selectedAccount)) {
        _selectedAccount = 'Semua';
      }
    });
  }

  Future<void> _loadCategories() async {
    final categories = await _dbHelper.getAllCategories();
    setState(() {
      _categories = categories;
    });
  }

  Future<void> _loadRecentExpenses() async {
    List<Expense> expenses;
    if (_selectedAccount == 'Semua') {
      expenses = await _dbHelper.getAllExpenses();
    } else {
      expenses = await _dbHelper.getExpensesByAccount(_selectedAccount);
    }

    setState(() {
      _recentExpenses = expenses.take(5).toList();
    });
  }

  Future<void> _loadTotals() async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

    double todayTotal, monthTotal;

    if (_selectedAccount == 'Semua') {
      todayTotal = await _dbHelper.getTotalExpensesByDateRange(
        todayStart,
        todayEnd,
      );
      monthTotal = await _dbHelper.getTotalExpensesByDateRange(
        monthStart,
        monthEnd,
      );
    } else {
      final todayExpenses = await _dbHelper.getExpensesByAccount(
        _selectedAccount,
      );
      final monthExpenses = await _dbHelper.getExpensesByAccount(
        _selectedAccount,
      );

      todayTotal = todayExpenses
          .where((e) => e.date.isAfter(todayStart) && e.date.isBefore(todayEnd))
          .fold(0.0, (sum, e) => sum + e.amount);

      monthTotal = monthExpenses
          .where((e) => e.date.isAfter(monthStart) && e.date.isBefore(monthEnd))
          .fold(0.0, (sum, e) => sum + e.amount);
    }

    setState(() {
      _todayTotal = todayTotal;
      _monthTotal = monthTotal;
    });
  }

  Future<void> _refreshData() async {
    await _loadData();
  }

  void _navigateToAddExpense() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AddExpenseScreen()),
    );
    if (result == true) {
      _refreshData();
    }
  }

  void _onBottomNavTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });

    switch (index) {
      case 0:
        break;
      case 1:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => HistoryScreen()),
        ).then((_) => _refreshData());
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => BudgetScreen()),
        ).then((_) => _refreshData());
        break;
      case 3:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ReportsScreen()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Catatyuk'),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.account_balance_wallet),
            onSelected: (String value) {
              setState(() {
                _selectedAccount = value;
              });
              _refreshData();
            },
            itemBuilder: (BuildContext context) {
              return _accounts.map((String account) {
                return PopupMenuItem<String>(
                  value: account,
                  child: Row(
                    children: [
                      Icon(
                        _selectedAccount == account
                            ? Icons.check
                            : Icons.account_balance_wallet,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(account),
                    ],
                  ),
                );
              }).toList();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCards(),
              SizedBox(height: 24),
              _buildQuickActions(),
              SizedBox(height: 24),
              _buildRecentExpenses(),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddExpense,
        child: Icon(Icons.add),
        tooltip: 'Tambah Pengeluaran',
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onBottomNavTapped,
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Riwayat'),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance),
            label: 'Budget',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Laporan',
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hari Ini',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                      SizedBox(height: 8),
                      Text(
                        currencyFormat.format(_todayTotal),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.red[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bulan Ini',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                      SizedBox(height: 8),
                      Text(
                        currencyFormat.format(_monthTotal),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.red[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_selectedAccount != 'Semua')
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Akun: $_selectedAccount',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aksi Cepat',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildQuickActionButton(
              icon: Icons.add,
              label: 'Tambah',
              color: Colors.green,
              onTap: _navigateToAddExpense,
            ),
            _buildQuickActionButton(
              icon: Icons.history,
              label: 'Riwayat',
              color: Colors.blue,
              onTap: () => _onBottomNavTapped(1),
            ),
            _buildQuickActionButton(
              icon: Icons.account_balance,
              label: 'Budget',
              color: Colors.orange,
              onTap: () => _onBottomNavTapped(2),
            ),
            _buildQuickActionButton(
              icon: Icons.bar_chart,
              label: 'Laporan',
              color: Colors.purple,
              onTap: () => _onBottomNavTapped(3),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentExpenses() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Pengeluaran Terbaru',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () => _onBottomNavTapped(1),
              child: Text('Lihat Semua'),
            ),
          ],
        ),
        SizedBox(height: 12),
        _recentExpenses.isEmpty
            ? Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long,
                          size: 48,
                          color: Colors.grey[400],
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Belum ada pengeluaran',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Tap tombol + untuk menambah',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: _recentExpenses.length,
                itemBuilder: (context, index) {
                  final expense = _recentExpenses[index];
                  final category = _categories.firstWhere(
                    (cat) => cat.name == expense.category,
                    orElse: () => Category(
                      name: expense.category,
                      iconName: 'category',
                      color: Colors.grey,
                    ),
                  );
                  return ExpenseCard(
                    expense: expense,
                    category: category,
                    onTap: () => _refreshData(),
                  );
                },
              ),
      ],
    );
  }
}
