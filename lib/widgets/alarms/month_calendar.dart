import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nothing_clock/l10n/app_locale.dart';

enum DayMark { none, rings, skipped, selected }

const Color _red = Color(0xFFD71921);
const List<String> _keys = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Calendario mensual (fondo oscuro). Los días anteriores a hoy no se pueden tocar.
class MonthCalendar extends StatefulWidget {
  final DayMark Function(DateTime) markOf;
  final void Function(DateTime) onTap;
  final DateTime? initialMonth;

  const MonthCalendar({
    super.key,
    required this.markOf,
    required this.onTap,
    this.initialMonth,
  });

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final i = widget.initialMonth ?? DateTime.now();
    _month = DateTime(i.year, i.month, 1);
  }

  DateTime get _thisMonth {
    final n = DateTime.now();
    return DateTime(n.year, n.month, 1);
  }

  bool get _canPrev => _month.isAfter(_thisMonth);
  bool get _canNext =>
      _month.isBefore(DateTime(_thisMonth.year, _thisMonth.month + 12, 1));

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = _month.weekday - 1;
    final rows = ((offset + daysInMonth) / 7).ceil();
    final title =
        DateFormat('MMMM yyyy', AppLocale.code).format(_month).toUpperCase();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: _canPrev
                  ? () => setState(
                      () => _month = DateTime(_month.year, _month.month - 1, 1))
                  : null,
              icon: const Icon(Icons.chevron_left),
              color: Colors.white,
              disabledColor: Colors.white24,
            ),
            Expanded(
              child: Center(
                child: Text(
                  title,
                  style: const TextStyle(
                      fontFamily: 'NDot', fontSize: 20, color: Colors.white),
                ),
              ),
            ),
            IconButton(
              onPressed: _canNext
                  ? () => setState(
                      () => _month = DateTime(_month.year, _month.month + 1, 1))
                  : null,
              icon: const Icon(Icons.chevron_right),
              color: Colors.white,
              disabledColor: Colors.white24,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final k in _keys)
              Expanded(
                child: Center(
                  child: Text(trInitial(k),
                      style: const TextStyle(color: Color(0xFFA3A3A3), fontSize: 12)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(child: _cell(r * 7 + c - offset + 1, daysInMonth, today)),
            ],
          ),
      ],
    );
  }

  Widget _cell(int day, int daysInMonth, DateTime today) {
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 44);
    final date = DateTime(_month.year, _month.month, day);
    final disabled = date.isBefore(today);
    final mark = disabled ? DayMark.none : widget.markOf(date);

    Color? fill;
    Color textColor = disabled ? const Color(0xFF555555) : Colors.white;
    Border? border;
    switch (mark) {
      case DayMark.rings:
        border = Border.all(color: Colors.white, width: 1.2);
        break;
      case DayMark.skipped:
        fill = _red;
        break;
      case DayMark.selected:
        fill = Colors.white;
        textColor = Colors.black;
        break;
      case DayMark.none:
        if (_sameDay(date, today)) {
          border = Border.all(color: Colors.white38, width: 0.8);
        }
        break;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: disabled ? null : () => widget.onTap(date),
      child: Container(
        height: 40,
        margin: const EdgeInsets.all(2),
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: fill, border: border),
        child: Text(
          '$day',
          style: TextStyle(
            color: textColor,
            fontSize: 14,
            decoration: mark == DayMark.skipped ? TextDecoration.lineThrough : null,
            decorationColor: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Selector de fecha con el mismo calendario (devuelve el día tocado).
Future<DateTime?> showNothingDatePicker(BuildContext context, {DateTime? initial}) {
  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: const Color(0xFF1B1B1B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: MonthCalendar(
          initialMonth: initial,
          markOf: (d) => (initial != null && _sameDay(d, initial))
              ? DayMark.selected
              : DayMark.none,
          onTap: (d) => Navigator.pop(ctx, d),
        ),
      ),
    ),
  );
}
