import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

enum SnackKind { info, success, error }

void showAppSnack(BuildContext context, String message,
    {SnackKind kind = SnackKind.info}) {
  final icon = switch (kind) {
    SnackKind.success => Icons.check_circle_rounded,
    SnackKind.error => Icons.error_rounded,
    SnackKind.info => Icons.info_rounded,
  };
  final color = switch (kind) {
    SnackKind.success => AppColors.success,
    SnackKind.error => AppColors.error,
    SnackKind.info => AppColors.text,
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: color,
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

/// Returns true when the user confirms.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'হ্যাঁ, নিশ্চিত',
  String cancelLabel = 'না',
  bool destructive = false,
  IconData icon = Icons.help_outline_rounded,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(icon,
          size: 36, color: destructive ? AppColors.error : AppColors.primary),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(ctx, false),
          style: OutlinedButton.styleFrom(minimumSize: const Size(110, 46)),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            minimumSize: const Size(110, 46),
            backgroundColor: destructive ? AppColors.error : AppColors.primary,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
