import 'package:intl/intl.dart';

class BookingDateUtils {
  BookingDateUtils._();

  static final DateFormat _display = DateFormat('dd MMM yyyy');
  static final DateFormat _short = DateFormat('MMM dd');

  /// Returns formatted date string for display, e.g. "15 Aug 2025"
  static String formatDate(DateTime date) => _display.format(date);

  /// Returns short format, e.g. "Aug 15"
  static String formatShort(DateTime date) => _short.format(date);

  /// Returns number of rental days (inclusive) between [start] and [end].
  static int calculateDays(DateTime start, DateTime end) {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    return e.difference(s).inDays + 1;
  }

  /// Returns true if [newStart, newEnd] overlaps with [existingStart, existingEnd].
  ///
  /// Overlap condition: NOT (newEnd < existingStart OR newStart > existingEnd)
  /// i.e. they overlap when: newStart <= existingEnd AND newEnd >= existingStart
  static bool hasOverlap({
    required DateTime newStart,
    required DateTime newEnd,
    required DateTime existingStart,
    required DateTime existingEnd,
  }) {
    // Strip time to compare only dates
    final ns = DateTime(newStart.year, newStart.month, newStart.day);
    final ne = DateTime(newEnd.year, newEnd.month, newEnd.day);
    final es = DateTime(existingStart.year, existingStart.month, existingStart.day);
    final ee = DateTime(existingEnd.year, existingEnd.month, existingEnd.day);

    return ns.isBefore(ee.add(const Duration(days: 1))) &&
        ne.isAfter(es.subtract(const Duration(days: 1)));
  }

  /// Returns true if [start] is before or equal to [end].
  static bool isValidRange(DateTime start, DateTime end) {
    return !start.isAfter(end);
  }
}
