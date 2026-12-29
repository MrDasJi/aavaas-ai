import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';

class NativeBridge {
  static const _channel = MethodChannel('com.ardcorp.aavaas/native');

  static Future<String> _vaultPath() async {
    try {
      final dir = await _channel.invokeMethod<String>('getFilesDir');
      if (dir != null && dir.isNotEmpty) return '$dir/aavaas_vault.json';
    } catch (_) {}
    return '${Directory.systemTemp.path}/aavaas_vault.json';
  }

  static Future<List<Map<String, dynamic>>> loadVault() async {
    try {
      final file = File(await _vaultPath());
      if (!await file.exists()) return [];
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => (e as Map).cast<String, dynamic>()).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<void> saveVault(List<Map<String, dynamic>> items) async {
    try {
      final file = File(await _vaultPath());
      await file.writeAsString(jsonEncode(items));
    } catch (_) {}
  }

  static Future<void> shareText(String text, {String title = 'Aavaas AI · ARD Corp'}) async {
    try {
      await _channel.invokeMethod('shareText', {'text': text, 'title': title});
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
    }
  }

  static Future<({Uint8List bytes, String name})?> pickImage() async {
    try {
      final res = await _channel.invokeMethod<Map<Object?, Object?>>('pickImage');
      if (res == null) return null;
      final bytes = res['bytes'];
      final name = res['name'] as String? ?? 'sketch.jpg';
      if (bytes is Uint8List) return (bytes: bytes, name: name);
    } catch (_) {}
    return null;
  }

  static Future<bool> printBlueprintPdf(String payloadJson) async {
    try {
      final ok = await _channel.invokeMethod<bool>('printBlueprintPdf', {'payload': payloadJson});
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> saveLocalFile(String name, String content) async {
    try {
      return await _channel.invokeMethod<String>('saveLocalFile', {'name': name, 'content': content});
    } catch (_) {
      return null;
    }
  }
}
