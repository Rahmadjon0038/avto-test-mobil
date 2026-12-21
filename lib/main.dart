import 'package:avto_test_mobil/app/road_test_app.dart';
import 'package:avto_test_mobil/services/api_client.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.loadDeviceId();
  runApp(const TopshirdiApp());
}
