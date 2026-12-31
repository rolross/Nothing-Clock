import 'package:flutter/material.dart';
import 'package:nothing_clock/providers/page_provider.dart';
import 'package:nothing_clock/screens/alarms_screen.dart';
import 'package:nothing_clock/screens/clock_screen.dart';
import 'package:nothing_clock/screens/stopwatch_screen.dart';
import 'package:nothing_clock/screens/timer_screen.dart';
import 'package:nothing_clock/widgets/drawer_popup.dart';
import 'package:nothing_clock/widgets/floating_blur_nav_bar.dart';
import 'package:nothing_clock/widgets/top_bar.dart';
import 'package:provider/provider.dart';

class Router extends StatefulWidget {
  const Router({super.key});

  @override
  State<Router> createState() => _RouterState();
}

class _RouterState extends State<Router> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late PageController _pageController;
  PageProvider? _pageProvider;

  @override
  void initState() {
    super.initState();
    final initialPage = Provider.of<PageProvider>(context, listen: false).selectedIndex;
    _pageController = PageController(initialPage: initialPage);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newProvider = Provider.of<PageProvider>(context, listen: false);
    if (_pageProvider != newProvider) {
      _pageProvider?.removeListener(_onPageProviderChanged);
      _pageProvider = newProvider;
      _pageProvider?.addListener(_onPageProviderChanged);
    }
  }

  void _onPageProviderChanged() {
    final targetPage = _pageProvider?.selectedIndex ?? 0;
    if (_pageController.hasClients && _pageController.page?.round() != targetPage) {
      _pageController.animateToPage(
        targetPage,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _pageProvider?.removeListener(_onPageProviderChanged);
    _pageController.dispose();
    super.dispose();
  }

  static const List<Widget> _screens = [
    ClockScreen(),
    AlarmsScreen(),
    TimerScreen(),
    StopwatchScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final pageProvider = Provider.of<PageProvider>(context);
    final selectedIndex = pageProvider.selectedIndex;

    return Scaffold(
      extendBody: true,
      appBar: TopBar(
        callback: (index) => pageProvider.setPage(index),
        scaffoldKey: _scaffoldKey,
        selectedIndex: selectedIndex,
      ),
      key: _scaffoldKey,
      endDrawer: const DrawerPopup(),
      body: PageView(
        controller: _pageController,
        physics: const ClampingScrollPhysics(),
        onPageChanged: (index) {
          pageProvider.setPage(index);
        },
        children: _screens,
      ),
      bottomNavigationBar: FloatingBlurNavBar(
        selectedIndex: selectedIndex,
        onTap: (index) => pageProvider.setPage(index),
      ),
    );
  }
}
