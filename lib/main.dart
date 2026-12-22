import 'package:avto_test_mobil/app/road_test_app.dart';
import 'package:avto_test_mobil/services/api_client.dart';
import 'package:avto_test_mobil/services/theme_mode_store.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.loadDeviceId();
  runApp(TopshirdiApp(initialThemeMode: await ThemeModeStore.load()));
}
