import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/offline_banner.dart';

class BazarooApp extends ConsumerWidget {
  const BazarooApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Bazaroo – বাজারু',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      locale: const Locale('bn', 'BD'),
      supportedLocales: const [Locale('bn', 'BD'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        // Keep text readable but prevent extreme scaling from breaking layouts.
        final mq = MediaQuery.of(context);
        final scale = mq.textScaler.clamp(maxScaleFactor: 1.4);
        return MediaQuery(
          data: mq.copyWith(textScaler: scale),
          // Android draws its own buttons (☰ ○ ↩) or gesture bar over the
          // app. Keeping every page, sheet and dialog above them means no
          // button can hide under them, on any phone.
          child: ColoredBox(
            color: AppColors.surface,
            child: SafeArea(
              top: false,
              child: OfflineBanner(child: child ?? const SizedBox.shrink()),
            ),
          ),
        );
      },
    );
  }
}
