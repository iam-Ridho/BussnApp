import 'package:bussnapp/data/dummy.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/models/app_models.dart';

/// Layanan notifikasi lokal (PRD B2-06 & C-02):
/// 1. Pengingat catat harian pukul 17:00 waktu lokal bila belum ada transaksi hari ini.
/// 2. Peringatan stok tipis maksimal 1x per bahan per hari.
class LocalNotificationsService {
  LocalNotificationsService._();

  static final LocalNotificationsService instance =
      LocalNotificationsService._();

  static const int _dailyReminderId = 1001;
  static const int _lowStockBaseId = 2000;
  static const String _lowStockPrefsPrefix = 'bussn_low_stock_notified_';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );
      await _plugin.initialize(settings);
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _initialized = true;
    } catch (_) {
      // Abaikan pada environment test/desktop tanpa channel notifikasi.
    }
  }

  /// Jadwalkan pengingat pukul 17:00 hari ini bila belum mencatat, atau besok bila sudah.
  Future<void> syncDailyReminder({
    required bool hasLoggedToday,
    int hour = 17,
    int minute = 0,
  }) async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancel(_dailyReminderId);
      final now = tz.TZDateTime.now(tz.local);
      var target = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      if (hasLoggedToday || !target.isAfter(now)) {
        target = target.add(const Duration(days: 1));
      }

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'bussn_daily_reminder',
          'Pengingat Catat Harian',
          channelDescription:
              'Mengingatkan pencatatan transaksi harian pukul 17:00.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );

      await _plugin.zonedSchedule(
        _dailyReminderId,
        'Belum ada catatan usaha hari ini',
        'Yuk catat penjualan atau pengeluaran hari ini agar skor usahamu tetap terjaga.',
        target,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }

  /// Kirim maksimal 1 notifikasi stok tipis per bahan per hari (PRD C-02).
  Future<void> notifyLowStockItems(List<StockItemData> items) async {
    if (!_initialized || kIsWeb) return;
    final lowItems = items
        .where(
          (i) =>
              i.status == StockLevelStatus.tipis ||
              i.status == StockLevelStatus.minus,
        )
        .toList();
    if (lowItems.isEmpty) return;

    try {
      final now = DateTime.now();
      final todayKey =
          '$_lowStockPrefsPrefix${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final prefs = await SharedPreferences.getInstance();
      final notifiedIds = (prefs.getStringList(todayKey) ?? const []).toSet();

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'bussn_low_stock',
          'Peringatan Stok Tipis',
          channelDescription:
              'Memberi tahu bahan baku yang hampir habis (maks 1x per hari).',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );

      bool changed = false;
      for (final item in lowItems) {
        if (notifiedIds.contains(item.id)) continue;
        final notifId = _lowStockBaseId + (item.id.hashCode.abs() % 900);
        await _plugin.show(
          notifId,
          'Stok ${item.name} menipis',
          'Sisa ${item.quantity} ${item.unit}. Segera belanja atau sesuaikan stok.',
          details,
        );
        notifiedIds.add(item.id);
        changed = true;
      }

      if (changed) {
        await prefs.setStringList(todayKey, notifiedIds.toList());
      }
    } catch (_) {}
  }
}
