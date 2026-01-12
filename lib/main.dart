import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:sleepy_pandas/splashscreen.dart';
import 'package:intl/date_symbol_data_local.dart';

//ALFYO SANJAYA - 4182301036 :D
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox('userBox');
  await Hive.openBox('sleepBox');
  await Alarm.init();

  await initializeDateFormatting('id_ID', null);

  runApp(const SleepyPandasApp());
}

class SleepyPandasApp extends StatelessWidget {
  const SleepyPandasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SplashScreen(),
    );
  }
}

//ALFYO SANJAYA - 4182301036 :D
