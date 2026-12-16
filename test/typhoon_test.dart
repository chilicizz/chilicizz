import 'package:chilicizz/HKO/typhoon_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TyphoonTrack JSON', () {
    final payload = {
      'bulletinName': 'Tropical Cyclone Track',
      'bulletinProvider': 'Hong Kong Observatory',
      'bulletinTime': '2026-12-16T12:00:00+08:00',
      'track': [
        {
          'index': 1,
          'timePeriod': 'PAST',
          'intensity': 'Tropical Depression',
          'maximumWind': '45 km/h',
          'time': '2026-12-16T06:00:00+08:00',
          'latitude': '20.0N',
          'longitude': '115.0E',
        },
        {
          'index': 2,
          'timePeriod': 'CURRENT',
          'intensity': 'Tropical Storm',
          'maximumWind': '65 km/h',
          'time': '2026-12-16T12:00:00+08:00',
          'latitude': '21.0N',
          'longitude': '116.0E',
        },
        {
          'index': 3,
          'timePeriod': 'FORECAST',
          'intensity': 'Tropical Storm',
          'maximumWind': '65 km/h',
          'time': '2026-12-16T18:00:00+08:00',
          'latitude': '22.0N',
          'longitude': '117.0E',
        },
      ],
    };

    test('parses bulletin and ordered track positions', () {
      final track = TyphoonTrack.fromJson(payload);

      expect(track.bulletin.name, 'Tropical Cyclone Track');
      expect(track.current.latitude, 21.0);
      expect(track.past.map((position) => position.index), [1, 2]);
      expect(track.forecast.single.index, 3);
    });

    test('rejects tracks without a current position', () {
      expect(
        () => TyphoonTrack.fromJson({...payload, 'track': []}),
        throwsException,
      );
    });
  });
}
