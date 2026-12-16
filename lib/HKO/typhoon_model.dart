import 'dart:convert';
import 'dart:io';

import 'package:chilicizz/HKO/typhoon/dummy_typhoon.dart';
import 'package:chilicizz/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class Typhoon {
  final int id;
  final String englishName;
  final String chineseName;

  Typhoon(
      {required this.id, required this.chineseName, required this.englishName});
}

class TyphoonTrack {
  final TyphoonBulletin bulletin;
  final List<TyphoonPosition> past;
  final List<TyphoonPosition> forecast;
  final TyphoonPosition current;

  TyphoonTrack(this.bulletin, this.current, this.past, this.forecast);

  factory TyphoonTrack.fromJson(dynamic json) {
    final TyphoonBulletin bulletin;
    final List<TyphoonPosition> past = [];
    final List<TyphoonPosition> forecast = [];
    TyphoonPosition? current;

    String name = json['bulletinName'] ?? '';
    String provider = json['bulletinProvider'] ?? '';
    DateTime time = DateTime.tryParse(json['bulletinTime']) ?? DateTime.now();
    bulletin = TyphoonBulletin(name, provider, time);

    if (json['track'] is List) {
      for (dynamic entry in json['track']) {
        try {
          TyphoonPosition position = TyphoonPosition.fromJson(entry);
          switch (position.timePeriod) {
            case TimePeriod.past:
              past.add(position);
              break;
            case TimePeriod.current:
              current = position;
              break;
            case TimePeriod.forecast:
              forecast.add(position);
              break;
            default:
              debugPrint(
                  "Unknown time period for position: ${position.index}, ${position.latitude}, ${position.longitude}");
          }
        } catch (e) {
          debugPrint("Failed to parse position entry: $entry, error: $e");
          continue; // skip invalid entries
        }
      }
    } else {
      throw Exception("Invalid track data format");
    }

    forecast.sort((a, b) {
      return a.index.compareTo(b.index);
    });
    // oldest first
    past.sort((a, b) {
      return a.index.compareTo(b.index);
    });
    if (current == null) {
      throw Exception("Current position not found in track data");
    }
    past.add(current); // add latest for easy reference
    return TyphoonTrack(bulletin, current, past, forecast);
  }
}

enum TimePeriod {
  past,
  current,
  forecast;

  String get name {
    switch (this) {
      case TimePeriod.past:
        return "PAST";
      case TimePeriod.current:
        return "CURRENT";
      case TimePeriod.forecast:
        return "FORECAST";
    }
  }

  static TimePeriod? fromString(String? value) {
    if (value == null) return null;
    switch (value.toLowerCase().trim()) {
      case 'past':
        return TimePeriod.past;
      case 'current':
        return TimePeriod.current;
      case 'forecast':
        return TimePeriod.forecast;
      default:
        return null;
    }
  }
}

class TyphoonPosition {
  final int index;
  final String? intensity;
  final double? maximumWind; // km/h
  final DateTime? time; // if no time then interpolated position
  final double latitude; // N
  final double longitude; // E
  final TyphoonClass typhoonClass;
  final TimePeriod? timePeriod;

  TyphoonPosition(
    this.index,
    this.intensity,
    this.maximumWind,
    this.time,
    this.latitude,
    this.longitude,
    this.typhoonClass,
    this.timePeriod, // optional
  );

  factory TyphoonPosition.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      double latitude =
          double.tryParse(removeNonNumeric(json['latitude'] ?? '')) ??
              double.nan; // N
      double longitude =
          double.tryParse(removeNonNumeric(json['longitude'] ?? '')) ??
              double.nan; // E
      double? maximumWind =
          double.tryParse(removeNonNumeric(json["maximumWind"] ?? '')) ??
              double.nan; // km/h
      int index = json['index'] is int
          ? json["index"]
          : int.tryParse(json['index']) ?? 0;
      if (latitude.isNaN || longitude.isNaN) {
        throw Exception("Failed to parse position $json");
      }
      TyphoonClass typhoonClass = TyphoonClass.fromMaximumWind(maximumWind);
      TimePeriod? timePeriod = TimePeriod.fromString(json["timePeriod"]);
      DateTime? time =
          json['time'] != null ? DateTime.tryParse(json['time']) : null;
      String? intensity =
          json['intensity'] is String ? json['intensity'] : null;
      return TyphoonPosition(index, intensity, maximumWind, time, latitude,
          longitude, typhoonClass, timePeriod);
    }
    throw Exception("Failed to parse position $json");
  }

  LatLng getLatLng({double latitudeOffset = 0, double longitudeOffset = 0}) {
    return LatLng(latitude + latitudeOffset, longitude + longitudeOffset);
  }
}

class TyphoonClass {
  final String name;
  final double minWind;
  final double maxWind;
  final Color color;

  TyphoonClass(
    this.name,
    this.minWind,
    this.maxWind,
    this.color,
  );

  bool within(double speed) {
    return speed >= minWind && speed < maxWind;
  }

  static TyphoonClass unknownClass =
      TyphoonClass("unknown", -1, -1, Colors.grey);

  static List<TyphoonClass> typhoonClasses = [
    TyphoonClass("Extratropical Low", 0, 41, Colors.blue),
    TyphoonClass("Tropical Depression", 41, 62, Colors.lightGreen),
    TyphoonClass("Tropical Storm", 62, 87, Colors.amber),
    TyphoonClass("Severe Tropical Storm", 87, 117, Colors.orange),
    TyphoonClass("Typhoon", 117, 149, Colors.red),
    TyphoonClass("Severe Typhoon", 149, 184, Colors.deepPurple),
    TyphoonClass("Super Typhoon", 184, double.maxFinite, Colors.black),
  ];

  static TyphoonClass fromMaximumWind(double? maximumWind) {
    for (var referenceClass in TyphoonClass.typhoonClasses) {
      double speed = maximumWind ?? -1;
      if (referenceClass.within(speed)) {
        return referenceClass;
      }
    }
    return unknownClass;
  }
}

class TyphoonBulletin {
  final String name;
  final String provider;
  final DateTime time;

  TyphoonBulletin(
    this.name,
    this.provider,
    this.time,
  );

  factory TyphoonBulletin.fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) {
      throw Exception("Invalid JSON format for TyphoonBulletin");
    }
    String name = json['bulletinName'] ?? '';
    String provider = json['bulletinProvider'] ?? '';
    DateTime time = DateTime.tryParse(json['bulletinTime']) ?? DateTime.now();
    return TyphoonBulletin(name, provider, time);
  }
}

class TyphoonHttpClientJson {
  static const typhoonListPath = "/typhoon-json/list";
  static const typhoonTrackPath = "/typhoon-json/track/";

  final String baseUrl;

  TyphoonHttpClientJson(this.baseUrl);

  static Future<List<Typhoon>> dummyTyphoonList() async {
    return [dummyTyphoon()];
  }

  Future<List<Typhoon>> fetchTyphoonFeed() async {
    try {
      var path = Uri.parse(baseUrl + typhoonListPath);
      var response = await http.get(path, headers: {
        HttpHeaders.contentTypeHeader: 'application/json',
        HttpHeaders.accessControlAllowOriginHeader: '*',
        HttpHeaders.accessControlAllowMethodsHeader: 'GET,HEAD,POST,OPTIONS',
        HttpHeaders.accessControlAllowHeadersHeader: '*',
      });
      if (response.statusCode == 200) {
        String payload = const Utf8Decoder().convert(response.bodyBytes);
        dynamic json = jsonDecode(payload);
        if (json is List) {
          return json.map<Typhoon>((item) {
            return Typhoon(
              id: int.parse(item['id'] ?? item['TropicalCycloneID']),
              chineseName: item['chineseName'] ??
                  item['TropicalCycloneChineseName'] ??
                  '',
              englishName: item['englishName'] ??
                  item['TropicalCycloneEnglishName'] ??
                  '',
            );
          }).toList();
        } else {
          throw Exception('Unexpected JSON format: $payload');
        }
      } else {
        throw Exception('Feed returned ${response.body}');
      }
    } catch (e) {
      debugPrint("Failed to fetch typhoon data $e");
      rethrow;
    }
  }

  Future<TyphoonTrack?> fetchTyphoonTrack(String typhoonId) async {
    try {
      Uri uri = Uri.parse("$baseUrl$typhoonTrackPath$typhoonId");
      var response = await http.get(uri, headers: {
        HttpHeaders.contentTypeHeader: 'application/json',
        HttpHeaders.accessControlAllowOriginHeader: '*',
        HttpHeaders.accessControlAllowMethodsHeader: 'GET,HEAD,POST,OPTIONS',
        HttpHeaders.accessControlAllowHeadersHeader: '*',
      });
      if (response.statusCode == 200) {
        String payload = const Utf8Decoder().convert(response.bodyBytes);
        dynamic json = jsonDecode(payload);
        if (json is Map<String, dynamic>) {
          if (json.isNotEmpty) {
            return TyphoonTrack.fromJson(json);
          } else {
            throw Exception('No data found in response');
          }
        } else {
          throw Exception('Unexpected JSON format: $payload');
        }
      }
    } catch (e) {
      debugPrint("Failed to fetch typhoon track data $e");
    }
    return null;
  }
}
