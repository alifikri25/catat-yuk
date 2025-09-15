import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../database/database_helper.dart';
import '../widgets/budget_progress.dart';
import 'package:intl/intl.dart';

class BudgetScreen extends StatefulWidget {
  @override
  _BudgetScreenState createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen>
    with TickerProviderStateMixin {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  List<Budget> _budgets = [];
  List<Category> _categories = [];
  Map<String, double> _spentAmounts = {};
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
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    await _loadCategories();
    await _loadBudgets();
    await _loadSpentAmounts();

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

  Future<void> _loadBudgets() async {
    final budgets = await _dbHelper.getAllBudgets();
    setState(() {
      _budgets = budgets;
    });
  }

  Future<void> _loadSpentAmounts() async {
    final Map<String, double> spentAmounts = {};

    for (final budget in _budgets) {
      final spent = await _dbHelper.getTotalExpensesByCategory(
        budget.category,
        budget.startDate,
        budget.endDate,
      );
      spentAmounts[budget.category] = spent;
    }

    setState(() {
      _spentAmounts = spentAmounts;
    });
  }

  void _showAddBudgetDialog() {
    showDialog(
      context: context,
      builder: (context) =>
          _AddBudgetDialog(categories: _categories, onBudgetAdded: _loadData),
    );
  }

  Future<void> _deleteBudget(Budget budget) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus Budget'),
        content: Text(
          'Apakah Anda yakin ingin menghapus budget untuk "${budget.category}"?',
        ),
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
        await _dbHelper.deleteBudget(budget.id!);
        await _loadData();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Budget berhasil dihapus'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus budget: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _editBudget(Budget budget) {
    showDialog(
      context: context,
      builder: (context) => _AddBudgetDialog(
        categories: _categories,
        budget: budget,
        onBudgetAdded: _loadData,
      ),
    );
  }

  List<Budget> get _activeBudgets {
    return _budgets.where((budget) => budget.isCurrentlyActive()).toList()
      ..sort((a, b) => a.startDate.compareTo(b.startDate));
  }

  List<Budget> get _inactiveBudgets {
    return _budgets.where((budget) => !budget.isCurrentlyActive()).toList()
      ..sort((a, b) => b.endDate.compareTo(a.endDate));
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
        title: Text('Budget Management'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'Aktif (${_activeBudgets.length})'),
            Tab(text: 'Tidak Aktif (${_inactiveBudgets.length})'),
          ],
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildBudgetList(_activeBudgets, isActive: true),
                _buildBudgetList(_inactiveBudgets, isActive: false),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddBudgetDialog,
        child: Icon(Icons.add),
        tooltip: 'Tambah Budget',
      ),
    );
  }

  Widget _buildBudgetList(List<Budget> budgets, {required bool isActive}) {
    if (budgets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.account_balance, size: 64, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              isActive
                  ? 'Belum ada budget aktif'
                  : 'Belum ada budget tidak aktif',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            SizedBox(height: 8),
            Text(
              isActive
                  ? 'Tap tombol + untuk menambah budget'
                  : 'Budget yang sudah berakhir akan muncul di sini',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: budgets.length,
        itemBuilder: (context, index) {
          final budget = budgets[index];
          final spent = _spentAmounts[budget.category] ?? 0.0;
          final category = _categories.firstWhere(
            (cat) => cat.name == budget.category,
            orElse: () => Category(
              name: budget.category,
              iconName: 'category',
              color: Colors.grey,
            ),
          );

          return BudgetProgress(
            budget: budget,
            category: category,
            spentAmount: spent,
            onTap: () => _editBudget(budget),
            onLongPress: () => _deleteBudget(budget),
          );
        },
      ),
    );
  }
}

class _AddBudgetDialog extends StatefulWidget {
  final List<Category> categories;
  final Budget? budget;
  final VoidCallback onBudgetAdded;

  _AddBudgetDialog({
    required this.categories,
    this.budget,
    required this.onBudgetAdded,
  });

  @override
  __AddBudgetDialogState createState() => __AddBudgetDialogState();
}

class __AddBudgetDialogState extends State<_AddBudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  final TextEditingController _amountController = TextEditingController();

  String _selectedCategory = '';
  String _selectedPeriod = 'Bulanan';
  String _selectedAccount = 'Pribadi';
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.categories.isNotEmpty) {
      _selectedCategory = widget.categories.first.name;
    }

    if (widget.budget != null) {
      _populateFields();
    } else {
      _updateEndDate();
    }
  }

  void _populateFields() {
    final budget = widget.budget!;
    _amountController.text = budget.amount.toString();
    _selectedCategory = budget.category;
    _selectedPeriod = budget.period;
    _selectedAccount = budget.account;
    _startDate = budget.startDate;
    _endDate = budget.endDate;
  }

  void _updateEndDate() {
    setState(() {
      _endDate = Budget.getEndDateFromPeriod(_selectedPeriod, _startDate);
    });
  }

  Future<void> _selectStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: Locale('id', 'ID'),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked;
      });
      _updateEndDate();
    }
  }

  Future<void> _selectEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate.add(Duration(days: 30)),
      firstDate: _startDate,
      lastDate: DateTime(2030),
      locale: Locale('id', 'ID'),
    );

    if (picked != null) {
      setState(() {
        _endDate = picked;
        _selectedPeriod = 'Custom';
      });
    }
  }

  Future<void> _saveBudget() async {
    if (!_formKey.currentState!.validate()) return;
    if (_endDate == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final budget = Budget(
        id: widget.budget?.id,
        category: _selectedCategory,
        amount: double.parse(_amountController.text),
        period: _selectedPeriod,
        startDate: _startDate,
        endDate: _endDate!,
        account: _selectedAccount,
        isActive: true,
      );

      if (widget.budget == null) {
        await _dbHelper.insertBudget(budget);
      } else {
        await _dbHelper.updateBudget(budget);
      }

      Navigator.of(context).pop();
      widget.onBudgetAdded();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.budget == null
                ? 'Budget berhasil ditambahkan'
                : 'Budget berhasil diperbarui',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan budget: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy');

    return AlertDialog(
      title: Text(widget.budget == null ? 'Tambah Budget' : 'Edit Budget'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: _selectedCategory.isEmpty ? null : _selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(),
                ),
                items: widget.categories.map((category) {
                  return DropdownMenuItem<String>(
                    value: category.name,
                    child: Row(
                      children: [
                        Icon(Icons.category, color: category.color, size: 20),
                        SizedBox(width: 8),
                        Text(category.name),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (String? value) {
                  setState(() {
                    _selectedCategory = value!;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Pilih kategori';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Jumlah Budget',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Jumlah tidak boleh kosong';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return 'Masukkan jumlah yang valid';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              DropdownButtonFormField<String>(
                value: _selectedPeriod,
                decoration: InputDecoration(
                  labelText: 'Periode',
                  border: OutlineInputBorder(),
                ),
                items: Budget.getPeriodOptions().map((period) {
                  return DropdownMenuItem<String>(
                    value: period,
                    child: Text(period),
                  );
                }).toList(),
                onChanged: (String? value) {
                  setState(() {
                    _selectedPeriod = value!;
                  });
                  if (value != 'Custom') {
                    _updateEndDate();
                  }
                },
              ),
              SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _selectStartDate,
                      child: Column(
                        children: [
                          Text('Mulai', style: TextStyle(fontSize: 12)),
                          Text(dateFormat.format(_startDate)),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _selectedPeriod == 'Custom'
                          ? _selectEndDate
                          : null,
                      child: Column(
                        children: [
                          Text('Berakhir', style: TextStyle(fontSize: 12)),
                          Text(
                            _endDate != null
                                ? dateFormat.format(_endDate!)
                                : '-',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),

              DropdownButtonFormField<String>(
                value: _selectedAccount,
                decoration: InputDecoration(
                  labelText: 'Akun',
                  border: OutlineInputBorder(),
                ),
                items: ['Pribadi', 'Bisnis'].map((account) {
                  return DropdownMenuItem<String>(
                    value: account,
                    child: Text(account),
                  );
                }).toList(),
                onChanged: (String? value) {
                  setState(() {
                    _selectedAccount = value!;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _saveBudget,
          child: _isLoading
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.budget == null ? 'Tambah' : 'Simpan'),
        ),
      ],
    );
  }
}
