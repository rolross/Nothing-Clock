import 'dart:convert';

import 'package:flutter/services.dart';

class TimeCountry {
  static List<dynamic>? data;

  static Future<List<dynamic>> _loadJsonFromAssets() async {
    String jsonString = await rootBundle
        .loadString("lib/assets/map/data/countries_coords.json");

    List<dynamic> jsonData = json.decode(jsonString);

    return jsonData;
  }

  static Future<List<double>?> getLatLngByCountryName(String countryName) async {
    if (data == null) {
      await init();
    }

    for (var country in data!) {
      String commonName = country['name']['common'].toString().toLowerCase();
      String officialName =
          country['name']['official'].toString().toLowerCase();

      if (countryName.toLowerCase() == commonName ||
          countryName.toLowerCase() == officialName) {
        return List<double>.from(country['latlng']);
      }
    }

    return null; // Return null if the country is not found
  }

  static Future<List<dynamic>?> getData() async {
    if (data == null) {
      await init();
    }
    return data;
  }

  static Future<void> init() async {
    if (data != null) return;
    data = await _loadJsonFromAssets();
  }
}
