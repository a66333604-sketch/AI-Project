/// Formats ISO-8601 backend timestamps into compact clinician-friendly labels.
abstract final class DateFormatter {
  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static DateTime parseIso(String raw) {
    return DateTime.tryParse(raw)?.toLocal() ?? DateTime.now();
  }

  /// e.g. `Today 09:50`, `Yesterday`, `2 days ago`, or `Nov 19, 2026`.
  static String formatRelativeTimestamp(DateTime dateTime, {DateTime? now}) {
    final reference = (now ?? DateTime.now()).toLocal();
    final local = dateTime.toLocal();

    final refDay = DateTime(reference.year, reference.month, reference.day);
    final itemDay = DateTime(local.year, local.month, local.day);
    final diffDays = refDay.difference(itemDay).inDays;

    if (diffDays == 0) {
      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      return 'Today $hh:$mm';
    }
    if (diffDays == 1) {
      return 'Yesterday';
    }
    if (diffDays > 1 && diffDays <= 6) {
      return '$diffDays days ago';
    }
    return formatShortDate(local);
  }

  /// e.g. `Nov 19, 2026`.
  static String formatShortDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    final month = _months[(local.month - 1).clamp(0, 11)];
    return '$month ${local.day}, ${local.year}';
  }

  /// Formats `patient_id` from backend (e.g. `"1038"` -> `"Patient #1038"`).
  static String formatPatientLabel(String rawPatientId) {
    final trimmed = rawPatientId.trim();
    if (trimmed.isEmpty) return 'Patient';
    if (trimmed.toLowerCase().startsWith('patient')) return trimmed;
    if (trimmed.startsWith('#')) return 'Patient $trimmed';
    return 'Patient #$trimmed';
  }

  /// Extracts digits-only query for `GET /api/assessments?patient_id=...`
  /// which requires `^[0-9]+$`. Returns `null` if no digits are present.
  static String? extractDigitsOnly(String query) {
    final digits = query.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : digits;
  }
}
