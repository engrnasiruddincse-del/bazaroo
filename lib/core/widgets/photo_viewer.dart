import 'package:material_ui/material_ui.dart';

import 'app_image.dart';

/// Opens a photo full screen with pinch-to-zoom.
Future<void> showPhoto(BuildContext context, String source) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
            backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: SizedBox.expand(
          child: InteractiveViewer(
            maxScale: 4,
            child: AppImage(source, fit: BoxFit.contain, fallbackEmoji: '🖼️'),
          ),
        ),
      ),
    ),
  );
}
