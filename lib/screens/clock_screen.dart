import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nothing_clock/l10n/app_locale.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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

  // Initialize state, add lifecycle observer, and schedule a callback to check alarm permission after the first frame.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowExactAlarmPopupRequest();
    });

    _loadAlarms();
    // El permiso de ubicación lo pide LocationManager
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAndShowExactAlarmPopupRequest();
    }
  }

  void _loadAlarms() async {
    final alarms = await AlarmsService().loadAlarms();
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

    debugPrint("Should show exact alarm permission request: $shouldShow");

    if (shouldShow) {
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
                    debugPrint("Opening exact alarm settings");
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

    double cellPadding = 10;
    double clockContainerSize =
        (MediaQuery.of(context).size.width - 40 - cellPadding) / 2;

    final pageProvider = Provider.of<PageProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final worldClocksProvider = Provider.of<WorldClocksProvider>(context);

    return Scaffold(
      body: SafeArea(
          child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const ClockStreamWidget(),
              const LocationInfo(),
              const SizedBox(
                height: 40,
              ),
              const WorldMap(),
              const SizedBox(
                height: 40,
              ),
              Row(
                children: [
                  InfoDisplayClock(
                    foregroundColor: Colors.white,
                    color: theme.colorScheme.tertiary,
                    text: formattedDate,
                  ),
                  const SizedBox(
                    width: 10,
                  ),
                  InfoDisplayClock(
                    outlineColor: themeProvider.isDarkMode
                        ? null
                        : theme.colorScheme.onSurface,
                    color: themeProvider.isDarkMode ? Colors.white : Colors.transparent,
                    foregroundColor: themeProvider.isDarkMode ? Colors.black : theme.colorScheme.onSecondary,
                    text:
                        "$numberOfAlarms ${numberOfAlarms <= 1 ? tr("Alarm") : tr("Alarms")}",
                    icon: FontAwesomeIcons.chevronRight,
                    onTap: () {
                      print("Go to alarms");
                      pageProvider.setPage(1);
                    },
                  )
                ],
              ),
              const SizedBox(
                height: 20,
              ),
              SizedBox(
                  height: ((worldClocksProvider.worldClocks.length + 1) ~/ 2) * (clockContainerSize + 10),
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10),
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: worldClocksProvider.worldClocks.length,
                    // In ClockScreen.dart
                    itemBuilder: (context, index) {
                      return ChangeNotifierProvider<WorldClockData>.value(
                        value: worldClocksProvider.worldClocks[index],
                        child: TimeZoneClock(
                          data: worldClocksProvider.worldClocks[index],
                        ),
                      );
                    },
                  ))
            ],
          ),
        ),
      )),
    );
  }
}

class LocationInfo extends StatefulWidget {
  const LocationInfo({
    super.key,
  });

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
                  color: theme.colorScheme.onSurface.withOpacity(0.8),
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
                style: const TextStyle(fontSize: 16),
              ),
              Text(
                "${pos.latitude?.toStringAsFixed(4)}, ${pos.longitude?.toStringAsFixed(4)}",
                style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withOpacity(0.8)),
              )
            ],
          );
        }
      },
    );
  }
}
