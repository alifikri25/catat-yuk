class Budget {
  final int? id;
  final String category;
  final double amount;
  final String period;
  final DateTime startDate;
  final DateTime endDate;
  final String account;
  final bool isActive;

  Budget({
    this.id,
    required this.category,
    required this.amount,
    required this.period,
    required this.startDate,
    required this.endDate,
    this.account = 'Pribadi',
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'amount': amount,
      'period': period,
      'startDate': startDate.millisecondsSinceEpoch,
      'endDate': endDate.millisecondsSinceEpoch,
      'account': account,
      'isActive': isActive ? 1 : 0,
    };
  }

  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'],
      category: map['category'],
      amount: map['amount'],
      period: map['period'],
      startDate: DateTime.fromMillisecondsSinceEpoch(map['startDate']),
      endDate: DateTime.fromMillisecondsSinceEpoch(map['endDate']),
      account: map['account'] ?? 'Pribadi',
      isActive: map['isActive'] == 1,
    );
  }

  Budget copyWith({
    int? id,
    String? category,
    double? amount,
    String? period,
    DateTime? startDate,
    DateTime? endDate,
    String? account,
    bool? isActive,
  }) {
    return Budget(
      id: id ?? this.id,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      period: period ?? this.period,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      account: account ?? this.account,
      isActive: isActive ?? this.isActive,
    );
  }

  bool isCurrentlyActive() {
    final now = DateTime.now();
    return isActive && now.isAfter(startDate) && now.isBefore(endDate);
  }

  double getProgressPercentage(double spentAmount) {
    if (amount <= 0) return 0.0;
    return (spentAmount / amount) * 100;
  }

  double getRemainingAmount(double spentAmount) {
    return amount - spentAmount;
  }

  bool isOverBudget(double spentAmount) {
    return spentAmount > amount;
  }

  int getDaysRemaining() {
    final now = DateTime.now();
    if (now.isAfter(endDate)) return 0;
    return endDate.difference(now).inDays;
  }

  @override
  String toString() {
    return 'Budget{id: $id, category: $category, amount: $amount, period: $period, account: $account, isActive: $isActive}';
  }

  static List<String> getPeriodOptions() {
    return ['Harian', 'Mingguan', 'Bulanan', 'Tahunan', 'Custom'];
  }

  static DateTime getEndDateFromPeriod(String period, DateTime startDate) {
    switch (period) {
      case 'Harian':
        return startDate.add(Duration(days: 1));
      case 'Mingguan':
        return startDate.add(Duration(days: 7));
      case 'Bulanan':
        return DateTime(startDate.year, startDate.month + 1, startDate.day);
      case 'Tahunan':
        return DateTime(startDate.year + 1, startDate.month, startDate.day);
      default:
        return startDate.add(Duration(days: 30));
    }
  }
}
