import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

// يحفظ صور الجولة في مجلد shots.
Future<void> main() => integrationDriver(
      onScreenshot: (name, bytes, [args]) async {
        final file = File('shots/$name.png');
        await file.create(recursive: true);
        await file.writeAsBytes(bytes);
        return true;
      },
    );
