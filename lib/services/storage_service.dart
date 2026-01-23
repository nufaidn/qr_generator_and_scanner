import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/scan_history.dart';

class StorageService {
  static const String _scanHistoryKey = 'scan_history';
  static const String _savedQrKey = 'saved_qr';

  static Future<void> saveScanHistory(ScanHistory history) async {
    final prefs = await SharedPreferences.getInstance();
    final historyList = await getScanHistory();
    historyList.add(history);

    final historyJson = historyList.map((h) => h.toJson()).toList();
    await prefs.setString(_scanHistoryKey, jsonEncode(historyJson));
  }

  static Future<List<ScanHistory>> getScanHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyString = prefs.getString(_scanHistoryKey);
    if (historyString == null) return [];

    final historyJson = jsonDecode(historyString) as List;
    return historyJson.map((h) => ScanHistory.fromJson(h)).toList();
  }

  static Future<void> clearScanHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_scanHistoryKey);
  }

  static Future<void> saveSavedQr(ScanHistory qr) async {
    final prefs = await SharedPreferences.getInstance();
    final qrList = await getSavedQr();
    qrList.add(qr);

    final qrJson = qrList.map((q) => q.toJson()).toList();
    await prefs.setString(_savedQrKey, jsonEncode(qrJson));
  }

  static Future<List<ScanHistory>> getSavedQr() async {
    final prefs = await SharedPreferences.getInstance();
    final qrString = prefs.getString(_savedQrKey);
    if (qrString == null) return [];

    final qrJson = jsonDecode(qrString) as List;
    return qrJson.map((q) => ScanHistory.fromJson(q)).toList();
  }

  static Future<void> clearSavedQr() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_savedQrKey);
  }

  static Future<void> deleteSavedQr(ScanHistory qr) async {
    final prefs = await SharedPreferences.getInstance();
    final qrList = await getSavedQr();
    qrList.removeWhere((q) => q.data == qr.data && q.timestamp == qr.timestamp);

    final qrJson = qrList.map((q) => q.toJson()).toList();
    await prefs.setString(_savedQrKey, jsonEncode(qrJson));
  }
}
