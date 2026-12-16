import 'package:chilicizz/HKO/typhoon_model.dart';

Typhoon dummyTyphoon() {
  return Typhoon(id: 2102, chineseName: '舒力基', englishName: 'SURIGAE');
}

Future<TyphoonTrack?> dummyTrack() async {
  final past = TyphoonPosition(
    1,
    'Tropical Depression',
    45,
    DateTime.parse('2021-04-25T07:00:00+08:00'),
    12.0,
    114.0,
    TyphoonClass.fromMaximumWind(45),
    TimePeriod.past,
  );
  final current = TyphoonPosition(
    2,
    'Tropical Storm',
    65,
    DateTime.parse('2021-04-25T13:00:00+08:00'),
    13.0,
    115.0,
    TyphoonClass.fromMaximumWind(65),
    TimePeriod.current,
  );
  final forecast = TyphoonPosition(
    3,
    'Tropical Storm',
    65,
    DateTime.parse('2021-04-25T19:00:00+08:00'),
    14.0,
    116.0,
    TyphoonClass.fromMaximumWind(65),
    TimePeriod.forecast,
  );
  return TyphoonTrack(
    TyphoonBulletin(
      'Tropical Cyclone Track',
      'Hong Kong Observatory',
      DateTime.parse('2021-04-25T13:00:10+08:00'),
    ),
    current,
    [past, current],
    [forecast],
  );
}
