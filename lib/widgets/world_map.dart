import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:nothing_clock/providers/theme_provider.dart';
import 'package:nothing_clock/providers/worldclocks_provider.dart';
import 'package:nothing_clock/services/dot_map_converter.dart';
import 'package:nothing_clock/services/location_manager.dart';
import 'package:provider/provider.dart';

class WorldMap extends StatelessWidget {
  const WorldMap({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final worldClocksProvider = Provider.of<WorldClocksProvider>(context);
    final locationManager = LocationManager();

    final otherLocationPinColor = themeProvider.isDarkMode
        ? const Color.fromARGB(255, 255, 255, 255)
        : const Color.fromARGB(255, 250, 134, 2);

    return ListenableBuilder(
      listenable: locationManager,
      builder: (context, _) {
        final currentPosition = locationManager.currentPosition;
        final hasLocation = currentPosition?.latitude != null &&
            currentPosition?.longitude != null;

        Offset currentLocationCoords = hasLocation
            ? DotMapConverter.convertCoordsToMapCoords(
                currentPosition!.latitude!, currentPosition.longitude!)
            : DotMapConverter.convertCoordsToMapCoords(0, 0);

        return Stack(
          children: [
            Container(
              color: Colors.transparent,
              child: SvgPicture.asset(
                width: 370,
                "lib/assets/map/map.svg",
                colorFilter: ColorFilter.mode(
                  themeProvider.isDarkMode
                      ? const Color.fromARGB(255, 59, 59, 59)
                      : Colors.black,
                  BlendMode.srcIn,
                ),
              ),
            ),
            // Add current location dot (red) if location is available
            if (hasLocation)
              _addDotToMap(
                currentLocationCoords.dx - 1, 
                currentLocationCoords.dy - 2, 
                true, 
                const Color(0xFFD71921),
                otherLocationPinColor
              ),
            
            // Add dots for all world clocks (white / orange)
            ...worldClocksProvider.worldClocks.map((clock) {
              final clockCoords = DotMapConverter.convertCoordsToMapCoords(
                clock.latitude, 
                clock.longitude
              );
              return _addDotToMap(
                clockCoords.dx - 1, 
                clockCoords.dy - 2, 
                false, 
                const Color(0xFFD71921),
                otherLocationPinColor
              );
            }),
          ],
        );
      },
    );
  }
}

Positioned _addDotToMap(double xCoord, double yCoord, bool isCurrentLocation,
    Color currentLocationColor, Color otherLocationColor) {
  return Positioned(
    left: xCoord * 6,
    top: yCoord * 6,
    child: Container(
      width: isCurrentLocation ? 12 : 8,
      height: isCurrentLocation ? 12 : 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isCurrentLocation ? currentLocationColor : otherLocationColor,
      ),
    ),
  );
}
