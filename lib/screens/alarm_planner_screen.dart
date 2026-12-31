import 'package:flutter/material.dart';
import 'package:nothing_clock/l10n/app_locale.dart';
import 'package:nothing_clock/models/alarm.dart';
import 'package:nothing_clock/services/alarms_service.dart';
import 'package:nothing_clock/services/sync_service.dart';
import 'package:nothing_clock/utils/date_key.dart';
import 'package:nothing_clock/widgets/alarms/month_calendar.dart';

const Color _card = Color(0xFF1B1B1B);
const Color _gray = Color(0xFFA3A3A3);
const Color _red = Color(0xFFD71921);
const List<String> _keys = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

class AlarmPlannerScreen extends StatefulWidget {
  final Alarm alarm;

  const AlarmPlannerScreen({super.key, required this.alarm});

  @override
  State<AlarmPlannerScreen> createState() => _AlarmPlannerScreenState();
}

class _AlarmPlannerScreenState extends State<AlarmPlannerScreen> {
  DayMark _markOf(DateTime d) {
    final a = widget.alarm;
    if (a.date != null) {
      return dateKey(d) == a.date ? DayMark.rings : DayMark.none;
    }
    if (a.days[_keys[d.weekday - 1]] != true) return DayMark.none;
    return a.skipDates.contains(dateKey(d)) ? DayMark.skipped : DayMark.rings;
  }

  Future<void> _onTap(DateTime d) async {
    final a = widget.alarm;
    final k = dateKey(d);
    if (a.date != null) {
      a.date = k;
    } else {
      if (a.days[_keys[d.weekday - 1]] != true) return;
      final list = List<String>.from(a.skipDates);
      if (list.contains(k)) {
        list.remove(k);
      } else {
        list.add(k);
      }
      final today = dateKey(DateTime.now());
      list.removeWhere((e) => e.compareTo(today) < 0);
      a.skipDates = list;
    }
    await a.save();
    final svc = AlarmsService();
    if (a.isEnabled) {
      await svc.cancelAlarm(a);
      await svc.scheduleAlarmAt(a);
    }
    a.uiRev++;
    AlarmsService.changes.value++;
    SyncService.markDirty();
    if (mounted) setState(() {});
  }

  Widget _legend(Widget dot, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          dot,
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(color: _gray, fontSize: 12, letterSpacing: 1.5)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = widget.alarm;
    final hh = a.time.hour.toString().padLeft(2, '0');
    final mm = a.time.minute.toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('CALENDAR'), style: theme.textTheme.bodyMedium),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
          children: [
            Center(
              child: Text(
                '$hh:$mm',
                style: TextStyle(
                    fontFamily: 'NDot', fontSize: 46, color: theme.colorScheme.onSurface),
              ),
            ),
            if (a.label.isNotEmpty)
              Center(
                child: Text(a.label.toUpperCase(),
                    style: const TextStyle(color: _gray, fontSize: 12, letterSpacing: 3)),
              ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(15),
              ),
              child: MonthCalendar(markOf: _markOf, onTap: _onTap),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _legend(
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: theme.colorScheme.onSurface, width: 1.2),
                    ),
                  ),
                  tr('RINGS'),
                ),
                if (a.date == null) ...[
                  const SizedBox(width: 24),
                  _legend(
                    Container(
                      width: 14,
                      height: 14,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: _red),
                    ),
                    tr('SKIPPED'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                a.date != null
                    ? tr('Tap a day to move the alarm')
                    : tr('Tap a day to skip the alarm'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: _gray, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
