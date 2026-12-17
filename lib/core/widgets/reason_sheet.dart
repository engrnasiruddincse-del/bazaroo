import 'package:material_ui/material_ui.dart';

/// Asks why something is being cancelled. Null when the user changes their
/// mind.
Future<String?> askCancelReason(
  BuildContext context, {
  required List<String> reasons,
  String title = 'কেন বাতিল করছেন?',
  String? note,
}) =>
    showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title,
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.titleLarge),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                  child: Text(note, textAlign: TextAlign.center),
                ),
              const SizedBox(height: 8),
              for (final r in [...reasons, 'অন্য কারণ'])
                ListTile(title: Text(r), onTap: () => Navigator.pop(ctx, r)),
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('বাতিল করব না')),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
