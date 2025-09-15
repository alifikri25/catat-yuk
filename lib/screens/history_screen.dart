import 'package:flutter/material.dart';
import '../models/expense.dart';
import '../models/category.dart';
import '../database/database_helper.dart';
import '../widgets/expense_card.dart';
import 'add_expense_screen.dart';
import '../services/export_service.dart';
import 'package:intl/intl.dart';

class HistoryScreen extends StatefulWidget {
  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final ExportService _exportService = ExportService();

  List<Expense> _expenses = [];
  List<Expense> _filteredExpenses = [];
  List<Category> _categories = [];

  String _selectedCategory = 'Semua';
  String _selectedAccount = 'Semua';
  DateTimeRange? _selectedDateRange;
  String _sortBy = 'Terbaru';
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();
  final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  final dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_filterExpenses);
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    await _loadCategories();
    await _loadExpenses();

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

  Future<void> _loadExpenses() async {
    final expenses = await _dbHelper.getAllExpenses();
    setState(() {
      _expenses = expenses;
      _filteredExpenses = expenses;
    });
    _filterExpenses();
  }

  void _filterExpenses() {
    List<Expense> filtered = List.from(_expenses);

    // Filter by search
    final searchQuery = _searchController.text.toLowerCase();
    if (searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (expense) =>
                expense.title.toLowerCase().contains(searchQuery) ||
                expense.category.toLowerCase().contains(searchQuery) ||
                (expense.description?.toLowerCase().contains(searchQuery) ??
                    false),
          )
          .toList();
    }

    // Filter by category
    if (_selectedCategory != 'Semua') {
      filtered = filtered
          .where((expense) => expense.category == _selectedCategory)
          .toList();
    }

    // Filter by account
    if (_selectedAccount != 'Semua') {
      filtered = filtered
          .where((expense) => expense.account == _selectedAccount)
          .toList();
    }

    // Filter by date range
    if (_selectedDateRange != null) {
      filtered = filtered
          .where(
            (expense) =>
                expense.date.isAfter(
                  _selectedDateRange!.start.subtract(Duration(days: 1)),
                ) &&
                expense.date.isBefore(
                  _selectedDateRange!.end.add(Duration(days: 1)),
                ),
          )
          .toList();
    }

    // Sort
    switch (_sortBy) {
      case 'Terbaru':
        filtered.sort((a, b) => b.date.compareTo(a.date));
        break;
      case 'Terlama':
        filtered.sort((a, b) => a.date.compareTo(b.date));
        break;
      case 'Jumlah Tertinggi':
        filtered.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case 'Jumlah Terendah':
        filtered.sort((a, b) => a.amount.compareTo(b.amount));
        break;
      case 'Nama A-Z':
        filtered.sort((a, b) => a.title.compareTo(b.title));
        break;
      case 'Nama Z-A':
        filtered.sort((a, b) => b.title.compareTo(a.title));
        break;
    }

    setState(() {
      _filteredExpenses = filtered;
    });
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
      locale: Locale('id', 'ID'),
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
      });
      _filterExpenses();
    }
  }

  void _clearDateRange() {
    setState(() {
      _selectedDateRange = null;
    });
    _filterExpenses();
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filter & Urutkan',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close),
                  ),
                ],
              ),
              SizedBox(height: 20),

              Text('Kategori', style: TextStyle(fontWeight: FontWeight.w600)),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'Semua',
                    child: Text('Semua Kategori'),
                  ),
                  ..._categories.map(
                    (category) => DropdownMenuItem(
                      value: category.name,
                      child: Text(category.name),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setModalState(() {
                    _selectedCategory = value!;
                  });
                },
              ),
              SizedBox(height: 16),

              Text('Akun', style: TextStyle(fontWeight: FontWeight.w600)),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedAccount,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                items: [
                  DropdownMenuItem(value: 'Semua', child: Text('Semua Akun')),
                  DropdownMenuItem(value: 'Pribadi', child: Text('Pribadi')),
                  DropdownMenuItem(value: 'Bisnis', child: Text('Bisnis')),
                ],
                onChanged: (value) {
                  setModalState(() {
                    _selectedAccount = value!;
                  });
                },
              ),
              SizedBox(height: 16),

              Text(
                'Rentang Tanggal',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _selectDateRange,
                      icon: Icon(Icons.date_range),
                      label: Text(
                        _selectedDateRange == null
                            ? 'Pilih Rentang'
                            : '${dateFormat.format(_selectedDateRange!.start)} - ${dateFormat.format(_selectedDateRange!.end)}',
                      ),
                    ),
                  ),
                  if (_selectedDateRange != null)
                    IconButton(
                      onPressed: _clearDateRange,
                      icon: Icon(Icons.clear, color: Colors.red),
                    ),
                ],
              ),
              SizedBox(height: 16),

              Text('Urutkan', style: TextStyle(fontWeight: FontWeight.w600)),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _sortBy,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                items:
                    [
                          'Terbaru',
                          'Terlama',
                          'Jumlah Tertinggi',
                          'Jumlah Terendah',
                          'Nama A-Z',
                          'Nama Z-A',
                        ]
                        .map(
                          (sort) =>
                              DropdownMenuItem(value: sort, child: Text(sort)),
                        )
                        .toList(),
                onChanged: (value) {
                  setModalState(() {
                    _sortBy = value!;
                  });
                },
              ),
              SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setModalState(() {
                          _selectedCategory = 'Semua';
                          _selectedAccount = 'Semua';
                          _selectedDateRange = null;
                          _sortBy = 'Terbaru';
                        });
                      },
                      child: Text('Reset'),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _filterExpenses();
                      },
                      child: Text('Terapkan Filter'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportData() async {
    if (_filteredExpenses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak ada data untuk diekspor'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final success = await _exportService.exportToCSV(_filteredExpenses);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Data berhasil diekspor ke Downloads'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengekspor data: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteExpense(Expense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus Pengeluaran'),
        content: Text('Apakah Anda yakin ingin menghapus "${expense.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _dbHelper.deleteExpense(expense.id!);
        await _loadExpenses();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pengeluaran berhasil dihapus'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  double get _totalFiltered {
    return _filteredExpenses.fold(0.0, (sum, expense) => sum + expense.amount);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Riwayat Pengeluaran'),
        actions: [
          IconButton(
            onPressed: _showFilterBottomSheet,
            icon: Icon(Icons.filter_list),
          ),
          PopupMenuButton(
            icon: Icon(Icons.more_vert),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.file_download),
                    SizedBox(width: 8),
                    Text('Ekspor CSV'),
                  ],
                ),
              ),
            ],
            onSelected: (value) {
              if (value == 'export') {
                _exportData();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Cari pengeluaran...',
                    prefixIcon: Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                            },
                            icon: Icon(Icons.clear),
                          )
                        : null,
                  ),
                ),
                SizedBox(height: 12),
                Card(
                  color: Colors.blue[50],
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total: ${_filteredExpenses.length} transaksi',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        Text(
                          currencyFormat.format(_totalFiltered),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _filteredExpenses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Tidak ada pengeluaran ditemukan',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Coba ubah filter pencarian',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filteredExpenses.length,
                    itemBuilder: (context, index) {
                      final expense = _filteredExpenses[index];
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
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  AddExpenseScreen(expense: expense),
                            ),
                          );
                          if (result == true) {
                            _loadExpenses();
                          }
                        },
                        onLongPress: () => _deleteExpense(expense),
                        showDate: true,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
