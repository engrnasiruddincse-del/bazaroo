import 'package:material_ui/material_ui.dart';

import 'feedback.dart';

/// Asks before the back button throws away what was typed in a form.
///
/// [changed] is asked only when the user tries to leave, so the form does
/// not have to rebuild on every key. Saving and then calling `pop` leaves
/// without asking.
class LeaveGuard extends StatelessWidget {
  const LeaveGuard({super.key, required this.changed, required this.child});
  final bool Function() changed;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          final navigator = Navigator.of(context);
          if (changed() &&
              !await showConfirmDialog(
                context,
                title: 'না রেখে বের হবেন?',
                message: 'যা লিখেছেন বা বদলেছেন, তা রাখা হয়নি। বের হলে মুছে যাবে।',
                confirmLabel: 'বের হয়ে যান',
                cancelLabel: 'থাকুন',
                destructive: true,
                icon: Icons.edit_note_rounded,
              )) {
            return;
          }
          navigator.pop(result);
        },
        child: child,
      );
}
