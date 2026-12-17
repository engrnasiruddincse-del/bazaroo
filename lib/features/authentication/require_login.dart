import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/feedback.dart';
import 'auth_controller.dart';

/// True when signed in. Otherwise opens the login screen on top, so the person
/// comes back to the same place afterwards.
bool requireLogin(BuildContext context, WidgetRef ref) {
  if (ref.read(signedInProvider)) return true;
  showAppSnack(context, 'এটি করতে আগে প্রবেশ করুন');
  context.push('/login');
  return false;
}
