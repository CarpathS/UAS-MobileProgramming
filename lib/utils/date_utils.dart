// import 'package:intl/intl.dart';
// import 'package:intl/date_symbol_data_local.dart';

// class AppDate {
//   static bool _initialized = false;

//   static Future<void> init() async {
//     if (_initialized) return;
//     await initializeDateFormatting('id_ID', null);
//     Intl.defaultLocale = 'id_ID';
//     _initialized = true;
//   }

//   static String date(DateTime dt) {
//     return DateFormat('d MMMM yyyy', 'id_ID').format(dt);
//   }

//   static String time(DateTime dt) {
//     return DateFormat('HH:mm', 'id_ID').format(dt);
//   }
// }
