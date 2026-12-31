import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:nothing_clock/providers/theme_provider.dart';
import 'package:provider/provider.dart';

/// Compact floating bottom navigation bar pill with smooth sliding selection circle.
class FloatingBlurNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const FloatingBlurNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 300),
            margin: const EdgeInsets.symmetric(horizontal: 24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(36),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                child: Container(
                  height: 58,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF141416).withValues(alpha: 0.78)
                        : Colors.white.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(36),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.12),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Exact mathematical alignment for 4-item row: -1.0 + index * (2/3)
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment(
                          -1.0 + (selectedIndex * (2.0 / 3.0)),
                          0,
                        ),
                        child: FractionallySizedBox(
                          widthFactor: 0.25,
                          child: Center(
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.20)
                                    : Colors.black.withValues(alpha: 0.12),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Row of icons
                      Row(
                        children: [
                          _NavBarItem(
                            icon: Icons.access_time_filled_rounded,
                            unselectedIcon: Icons.access_time_rounded,
                            isSelected: selectedIndex == 0,
                            onTap: () => onTap(0),
                          ),
                          _NavBarItem(
                            icon: Icons.notifications_active_rounded,
                            unselectedIcon: Icons.notifications_outlined,
                            isSelected: selectedIndex == 1,
                            onTap: () => onTap(1),
                          ),
                          _NavBarItem(
                            icon: Icons.hourglass_bottom_rounded,
                            unselectedIcon: Icons.hourglass_empty_rounded,
                            isSelected: selectedIndex == 2,
                            onTap: () => onTap(2),
                          ),
                          _NavBarItem(
                            icon: Icons.timer_rounded,
                            unselectedIcon: Icons.timer_outlined,
                            isSelected: selectedIndex == 3,
                            onTap: () => onTap(3),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final IconData unselectedIcon;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.unselectedIcon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;
    final activeColor = isDark ? Colors.white : Colors.black;
    final inactiveColor = isDark
        ? Colors.white.withValues(alpha: 0.45)
        : Colors.black.withValues(alpha: 0.45);

    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Center(
          child: AnimatedScale(
            scale: isSelected ? 1.05 : 1.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: Icon(
              isSelected ? icon : unselectedIcon,
              color: isSelected ? activeColor : inactiveColor,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
