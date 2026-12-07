import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const _server = String.fromEnvironment(
  'JAYA_SERVER_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

/// Bandingkan "1.2.0" dengan "1.10.0" angka demi angka. Hasil <0: a lebih lama.
int _compare(String a, String b) {
  List<int> parse(String v) =>
      v.split('+').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final x = parse(a), y = parse(b);
  for (var i = 0; i < 3; i++) {
    final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
    if (p != q) return p.compareTo(q);
  }
  return 0;
}

/// Tanya server versi terbaru. Gagal (offline, dll) = diam saja untuk kasir,
/// alasannya hanya dicatat di log.
Future<void> checkForUpdate(BuildContext context) async {
  try {
    final res = await Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      responseType: ResponseType.plain,
      headers: {'Accept': 'application/json'},
    )).get('$_server/api/v1/app-version');

    final raw = res.data;
    final data = (raw is String ? jsonDecode(raw) : raw) as Map;

    final latest = (data['latest'] ?? '').toString();
    final min = (data['min'] ?? '0.0.0').toString();
    final url = data['url']?.toString();
    final notes = data['notes']?.toString();
    if (latest.isEmpty || url == null || url.isEmpty) return;

    final current = (await PackageInfo.fromPlatform()).version;
    final mustUpdate = _compare(current, min) < 0;
    final canUpdate = _compare(current, latest) < 0;
    debugPrint('Cek pembaruan: terpasang $current, terbaru $latest, minimum $min');
    if (!canUpdate && !mustUpdate) return;
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: !mustUpdate,
      builder: (ctx) => PopScope(
        canPop: !mustUpdate,
        child: AlertDialog(
          title: Text(mustUpdate ? 'Perlu pembaruan' : 'Pembaruan tersedia'),
          content: Text(
            'Versi terpasang $current, versi terbaru $latest.'
            '${notes != null && notes.isNotEmpty ? '\n\n$notes' : ''}'
            '${mustUpdate ? '\n\nAplikasi harus diperbarui sebelum bisa dipakai.' : ''}',
          ),
          actions: [
            if (!mustUpdate)
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Nanti')),
            FilledButton(
              onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
              child: const Text('Perbarui'),
            ),
          ],
        ),
      ),
    );
  } catch (e) {
    // Offline atau server bermasalah: lewati, jangan ganggu kasir.
    debugPrint('Cek pembaruan gagal: $e');
  }
}