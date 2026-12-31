import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';

/// A model that represents the user's geographic position, including
/// latitude, longitude, and an optional placemark with detailed address information.
class UserPosition {

  /// The latitude of the user's position.
  final double? latitude;

  /// The longitude of the user's position.
  final double? longitude;

  /// An optional [Placemark] containing address details for the position.
  final Placemark? placemark;

  final int? utcOffset;

  /// Creates a [UserPosition] with the given [latitude], [longitude], and an optional [placemark].
  UserPosition({this.placemark, this.utcOffset, required this.latitude, required this.longitude});

  /// Creates a [UserPosition] from a JSON [Map].
  factory UserPosition.fromJson(Map<String, dynamic> json) {
    return UserPosition(
      latitude: json['latitude'] is double
          ? json['latitude'] as double
          : (json['latitude'] as num?)?.toDouble(),
      longitude: json['longitude'] is double
          ? json['longitude'] as double
          : (json['longitude'] as num?)?.toDouble(),
      utcOffset: json['utcOffset'] as int?,
    );
  }

  /// Serializes the given [placemark] into a JSON string.
  static String serializePlacemark(Placemark? placemark) {
    if (placemark == null) {
      return '{}';
    }

    final Map<String, dynamic> data = {
      'name': placemark.name,
      'street': placemark.street,
      'subLocality': placemark.subLocality,
      'locality': placemark.locality,
      'subAdministrativeArea': placemark.subAdministrativeArea,
      'administrativeArea': placemark.administrativeArea,
      'postalCode': placemark.postalCode,
      'country': placemark.country,
      'isoCountryCode': placemark.isoCountryCode,
    };

    return jsonEncode(data);
  }

  /// Deserializes a JSON string [jsonData] into a [Placemark] object.
  static Placemark deserializePlacemark(String jsonData) {
    try {
      final Map<String, dynamic> data = jsonDecode(jsonData);
      return Placemark(
        name: data['name'],
        street: data['street'],
        subLocality: data['subLocality'],
        locality: data['locality'],
        subAdministrativeArea: data['subAdministrativeArea'],
        administrativeArea: data['administrativeArea'],
        postalCode: data['postalCode'],
        country: data['country'],
        isoCountryCode: data['isoCountryCode'],
      );
    } catch (e) {
      debugPrint("Error deserializing Placemark: $e");
      return const Placemark();
    }
  }

  /// Converts the [UserPosition] into a JSON [Map].
  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'utcOffset': utcOffset,
      };
}
