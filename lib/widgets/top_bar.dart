import 'package:flutter/material.dart';
import 'package:nothing_clock/l10n/app_locale.dart';
import 'package:nothing_clock/screens/city_search_screen.dart';
import 'package:nothing_clock/screens/settings_screen.dart';

class TopBar extends StatelessWidget implements PreferredSizeWidget {
  final GlobalKey<ScaffoldState>? scaffoldKey;
  final Function(int) callback;
  final int selectedIndex;

  const TopBar({
    super.key,
    this.scaffoldKey,
    required this.callback,
    required this.selectedIndex,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  String _getTitle(int index) {
    switch (index) {
      case 0:
        return tr("CLOCK");
      case 1:
        return tr("ALARMS");
      case 2:
        return tr("TIMER");
      case 3:
        return tr("STOPWATCH");
      default:
        return tr("CLOCK");
    }
  }

  @override
  Widget build(BuildContext context) {
    ThemeData theme = Theme.of(context);

    return AppBar(
      backgroundColor: theme.colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: true,
      leading: selectedIndex == 0
          ? IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CitySearchScreen(),
                  ),
                );
              },
              icon: Icon(Icons.add, color: theme.colorScheme.onSurface),
            )
          : const SizedBox(width: 48),
      title: Text(
        _getTitle(selectedIndex),
        style: TextStyle(
          fontFamily: 'NDot',
          fontSize: 22,
          letterSpacing: 2.0,
          color: theme.colorScheme.onSurface,
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.settings_outlined, color: theme.colorScheme.onSurface),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsScreen()),
            );
          },
        ),
      ],
    );
  }
}
