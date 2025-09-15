import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/expense.dart';
import 'package:intl/intl.dart';

class ExportService {
  final DateFormat dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  Future<bool> exportToCSV(List<Expense> expenses) async {
    try {
      final hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        throw Exception('Storage permission denied');
      }

      final csvData = _generateCSVData(expenses);
      final csvString = const ListToCsvConverter().convert(csvData);

      final directory = await _getDownloadsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'pengeluaran_$timestamp.csv';
      final file = File('${directory.path}/$fileName');

      await file.writeAsString(csvString);
      return true;
    } catch (e) {
      print('Error exporting CSV: $e');
      return false;
    }
  }

  List<List<dynamic>> _generateCSVData(List<Expense> expenses) {
    List<List<dynamic>> csvData = [];

    csvData.add([
      'Tanggal',
      'Judul',
      'Kategori',
      'Jumlah',
      'Akun',
      'Keterangan',
    ]);

    for (final expense in expenses) {
      csvData.add([
        dateFormat.format(expense.date),
        expense.title,
        expense.category,
        expense.amount,
        expense.account,
        expense.description ?? '',
      ]);
    }

    return csvData;
  }

  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      final androidInfo = await _getAndroidVersion();

      if (androidInfo >= 33) {
        return true;
      } else if (androidInfo >= 30) {
        final status = await Permission.manageExternalStorage.request();
        return status.isGranted;
      } else {
        final status = await Permission.storage.request();
        return status.isGranted;
      }
    }
    return true;
  }

  Future<int> _getAndroidVersion() async {
    try {
      final androidInfo = await Process.run('getprop', [
        'ro.build.version.sdk',
      ]);
      return int.tryParse(androidInfo.stdout.toString().trim()) ?? 0;
    } catch (e) {
      return 0;
    }
  }

  Future<Directory> _getDownloadsDirectory() async {
    if (Platform.isAndroid) {
      return Directory('/storage/emulated/0/Download');
    } else {
      final directory = await getApplicationDocumentsDirectory();
      return directory;
    }
  }

  Future<bool> exportBudgetReport(List<Map<String, dynamic>> budgetData) async {
    try {
      final hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        throw Exception('Storage permission denied');
      }

      final csvData = _generateBudgetCSVData(budgetData);
      final csvString = const ListToCsvConverter().convert(csvData);

      final directory = await _getDownloadsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'laporan_budget_$timestamp.csv';
      final file = File('${directory.path}/$fileName');

      await file.writeAsString(csvString);
      return true;
    } catch (e) {
      print('Error exporting budget report: $e');
      return false;
    }
  }

  List<List<dynamic>> _generateBudgetCSVData(
    List<Map<String, dynamic>> budgetData,
  ) {
    List<List<dynamic>> csvData = [];

    csvData.add([
      'Kategori',
      'Budget',
      'Terpakai',
      'Sisa',
      'Persentase',
      'Status',
      'Periode',
    ]);

    for (final data in budgetData) {
      csvData.add([
        data['category'],
        data['budget'],
        data['spent'],
        data['remaining'],
        '${data['percentage']}%',
        data['status'],
        data['period'],
      ]);
    }

    return csvData;
  }

  Future<bool> exportCategoryReport(Map<String, double> categoryTotals) async {
    try {
      final hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        throw Exception('Storage permission denied');
      }

      final csvData = _generateCategoryCSVData(categoryTotals);
      final csvString = const ListToCsvConverter().convert(csvData);

      final directory = await _getDownloadsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'laporan_kategori_$timestamp.csv';
      final file = File('${directory.path}/$fileName');

      await file.writeAsString(csvString);
      return true;
    } catch (e) {
      print('Error exporting category report: $e');
      return false;
    }
  }

  List<List<dynamic>> _generateCategoryCSVData(
    Map<String, double> categoryTotals,
  ) {
    List<List<dynamic>> csvData = [];
    final total = categoryTotals.values.fold(0.0, (sum, value) => sum + value);

    csvData.add(['Kategori', 'Jumlah', 'Persentase']);

    final sortedEntries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (final entry in sortedEntries) {
      final percentage = total > 0 ? (entry.value / total * 100) : 0;
      csvData.add([
        entry.key,
        entry.value,
        '${percentage.toStringAsFixed(1)}%',
      ]);
    }

    return csvData;
  }
}
