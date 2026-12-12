import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/cardiolens_app.dart';
import 'core/memory/memory_manager.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize centralized memory bounds & GC pressure observer
  MemoryManager.instance.initialize();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFFFFFEFE),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const CardioLensApp());
}
