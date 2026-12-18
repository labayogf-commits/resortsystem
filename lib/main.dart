import 'package:flutter/material.dart';

import 'app.dart';
import 'services/resort_api.dart';
import 'state/resort_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = ResortController(ResortApi());
  runApp(ResortSystemApp(controller: controller));
}
