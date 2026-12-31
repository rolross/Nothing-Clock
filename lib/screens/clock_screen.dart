import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nothing_clock/l10n/app_locale.dart';
import 'package:intl/intl.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:nothing_clock/models/world_clock_data.dart';
import 'package:nothing_clock/providers/page_provider.dart';
import 'package:nothing_clock/providers/theme_provider.dart';
import 'package:nothing_clock/providers/worldclocks_provider.dart';
import 'package:nothing_clock/services/alarms_service.dart';
import 'package:nothing_clock/services/location_manager.dart';
import 'package:nothing_clock/widgets/clock_stream_widget.dart';
import 'package:nothing_clock/widgets/time_zone_clock.dart';
import 'package:nothing_clock/widgets/world_map.dart';
import 'package:provider/provider.dart';

import '../widgets/info_display_clock.dart';

class ClockScreen extends StatefulWidget {
  const ClockScreen({super.key});

  @override
  State<ClockScreen> createState() => _ClockScreenState();
}

class _ClockScreenState extends State<ClockScreen> with WidgetsBindingObserver {
  int numberOfAlarms = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowExactAlarmPopupRequest();
    });

    _loadAlarms();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAndShowExactAlarmPopupRequest();
    }
  }

  void _loadAlarms() async {
    final alarms = await AlarmsService().loadAlarms();
    if (!mounted) return;
    setState(() {
      numberOfAlarms = alarms.where((a) => !a.isSleep).length;
    });
  }

  Future<bool> _checkExactAlarmPermission() async {
    bool canSchedule = await AlarmsService().canScheduleExactAlarms();
    return canSchedule;
  }

  Future<void> _checkAndShowExactAlarmPopupRequest() async {
    bool shouldShow = !(await _checkExactAlarmPermission());

    if (shouldShow && mounted) {
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text(tr("Alarm Permission Required")),
            content: Text(tr(
                "To schedule alarms, please enable the SCHEDULE_EXACT_ALARM permission in your system settings.")),
            actions: [
              TextButton(
                  onPressed: () {
                    AlarmsService.openExactAlarmSettings();
                    Navigator.pop(context);
                  },
                  child: Text(tr("Go to settings")))
            ],
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ThemeData theme = Theme.of(context);
    DateTime now = DateTime.now();
    String formattedDate = DateFormat("EEE, MMM dd", AppLocale.code).format(now);

    final pageProvider = Provider.of<PageProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final worldClocksProvider = Provider.of<WorldClocksProvider>(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ListView(
        padding: const EdgeInsets.only(top: 10, bottom: 100),
        children: [
          const ClockStreamWidget(),
          const LocationInfo(),
          const SizedBox(height: 30),
          const WorldMap(),
          const SizedBox(height: 30),
          Row(
            children: [
              InfoDisplayClock(
                foregroundColor: Colors.white,
                color: theme.colorScheme.tertiary,
                text: formattedDate,
              ),
              const SizedBox(width: 10),
              InfoDisplayClock(
                outlineColor: themeProvider.isDarkMode
                    ? null
                    : theme.colorScheme.onSurface,
                color: themeProvider.isDarkMode ? Colors.white : Colors.transparent,
                foregroundColor: themeProvider.isDarkMode ? Colors.black : theme.colorScheme.onSecondary,
                text:
                    "$numberOfAlarms ${numberOfAlarms <= 1 ? tr("Alarm") : tr("Alarms")}",
                icon: Icons.chevron_right,
                onTap: () {
                  pageProvider.setPage(1);
                },
              )
            ],
          ),
          const SizedBox(height: 20),
          if (worldClocksProvider.worldClocks.isNotEmpty)
            GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.0,
              ),
              itemCount: worldClocksProvider.worldClocks.length,
              itemBuilder: (context, index) {
                return ChangeNotifierProvider<WorldClockData>.value(
                  value: worldClocksProvider.worldClocks[index],
                  child: TimeZoneClock(
                    data: worldClocksProvider.worldClocks[index],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class LocationInfo extends StatefulWidget {
  const LocationInfo({super.key});

  @override
  State<LocationInfo> createState() => _LocationInfoState();
}

class _LocationInfoState extends State<LocationInfo> {
  late LocationManager locationManager;

  @override
  void initState() {
    super.initState();
    locationManager = LocationManager();
  }

  @override
  Widget build(BuildContext context) {
    ThemeData theme = Theme.of(context);

    return ListenableBuilder(
      listenable: locationManager,
      builder: (context, _) {
        if (locationManager.isRefreshing &&
            locationManager.currentPosition == null) {
          return LoadingAnimationWidget.horizontalRotatingDots(
              color: theme.colorScheme.onSurface, size: 15);
        } else if (locationManager.currentPosition?.latitude == null) {
          final isBlocked = locationManager.lastError
                  ?.contains("denied forever") ??
              false;
          return GestureDetector(
            onTap: () async {
              if (isBlocked) {
                await locationManager.openSettingsIfBlocked();
              } else {
                await locationManager.refresh();
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Text(
                locationManager.lastError == null
                    ? tr("No location available")
                    : '${tr("No location available")}\n${locationManager.lastError}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                ),
              ),
            ),
          );
        } else {
          final pos = locationManager.currentPosition!;
          final locality = pos.placemark?.locality ??
              pos.placemark?.subAdministrativeArea ??
              pos.placemark?.administrativeArea ??
              tr('Unknown location');
          final utcStr = pos.utcOffset != null
              ? (pos.utcOffset! >= 0 ? "+${pos.utcOffset}" : "${pos.utcOffset}")
              : "";
          return Column(
            children: [
              Text(
                "$locality | UTC $utcStr",
                style: TextStyle(
                  fontSize: 16,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              Text(
                "${pos.latitude?.toStringAsFixed(4)}, ${pos.longitude?.toStringAsFixed(4)}",
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                ),
              )
            ],
          );
        }
      },
    );
  }
}
