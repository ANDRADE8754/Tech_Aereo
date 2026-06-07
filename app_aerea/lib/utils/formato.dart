import 'package:flutter/material.dart';

class Formato {
  static const _meses = [
    '', 'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
    'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'
  ];

  /// "2026-06-10" → "10 Jun 2026"
  static String fecha(String iso) {
    final p = iso.split('-');
    if (p.length != 3) return iso;
    final day = int.tryParse(p[2]) ?? 0;
    final month = int.tryParse(p[1]) ?? 0;
    if (month < 1 || month > 12) return iso;
    return "$day ${_meses[month]} ${p[0]}";
  }

  /// "2026-06-10" → "10 Jun"  (sin año, para chips compactos)
  static String fechaCorta(String iso) {
    final p = iso.split('-');
    if (p.length != 3) return iso;
    final day = int.tryParse(p[2]) ?? 0;
    final month = int.tryParse(p[1]) ?? 0;
    if (month < 1 || month > 12) return iso;
    return "$day ${_meses[month]}";
  }

  /// "08:00:00" → "08:00"
  static String hora(String time) {
    final p = time.split(':');
    if (p.length < 2) return time;
    return "${p[0]}:${p[1]}";
  }

  /// Duración entre dos horas, ej. "08:00" y "09:30" → "1h 30m"
  static String duracion(String salida, String llegada) {
    try {
      final s = salida.split(':');
      final l = llegada.split(':');
      final minS = int.parse(s[0]) * 60 + int.parse(s[1]);
      final minL = int.parse(l[0]) * 60 + int.parse(l[1]);
      var diff = minL - minS;
      if (diff <= 0) diff += 24 * 60;
      final h = diff ~/ 60;
      final m = diff % 60;
      if (h == 0) return "${m}m";
      if (m == 0) return "${h}h";
      return "${h}h ${m}m";
    } catch (_) {
      return "";
    }
  }

  /// DateTime → "YYYY-MM-DD"
  static String dateToIso(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-"
      "${d.month.toString().padLeft(2, '0')}-"
      "${d.day.toString().padLeft(2, '0')}";

  /// TimeOfDay → "HH:MM"
  static String timeOfDayToStr(TimeOfDay t) =>
      "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";

  /// "HH:MM" → TimeOfDay (fallback 00:00)
  static TimeOfDay strToTimeOfDay(String s) {
    final p = s.split(':');
    if (p.length < 2) return const TimeOfDay(hour: 0, minute: 0);
    return TimeOfDay(
      hour: int.tryParse(p[0]) ?? 0,
      minute: int.tryParse(p[1]) ?? 0,
    );
  }
}
