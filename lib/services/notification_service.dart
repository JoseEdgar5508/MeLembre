import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    // Ajuste para o fuso de Brasília
    tz.setLocalLocation(tz.getLocation('America/Fortaleza'));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    _initialized = true;
  }

  /// Agenda uma notificação local para [dataHora]
  static Future<void> agendar({
    required int id,
    required String titulo,
    required String? corpo,
    required DateTime dataHora,
  }) async {
    await init();

    final agendadoPara = tz.TZDateTime.from(dataHora, tz.local);

    // Só agenda se ainda está no futuro
    if (agendadoPara.isBefore(tz.TZDateTime.now(tz.local))) return;

    await _plugin.zonedSchedule(
      id,
      titulo,
      corpo ?? '',
      agendadoPara,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'melembre_channel',
          'MeLembre',
          channelDescription: 'Lembretes agendados',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Cancela uma notificação agendada pelo id
  static Future<void> cancelar(int id) async {
    await init();
    await _plugin.cancel(id);
  }
}
