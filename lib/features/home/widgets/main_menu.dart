import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/common.dart';
import '../../../core/widgets/pastel_tile.dart';

/// The main parts of the app, one tap from home.
class MainMenu extends StatelessWidget {
  const MainMenu({super.key});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          const SectionHeader(title: 'কী করতে চান?'),
          PastelGrid(children: [
            for (final (i, (emoji, title, subtitle, open))
                in <(String, String, String, VoidCallback)>[
              ('🧺', 'বাজার', 'পণ্য কিনুন', () => context.push('/categories')),
              ('🛠️', 'সেবা', 'কাজ করান', () => context.push('/services')),
              ('🛵', 'পরিবহন', 'গাড়ি বুক', () => context.push('/transport')),
              ('📊', 'বাজারদর', 'আজকের দাম', () => context.push('/prices')),
              ('🌱', 'কৃষি পরামর্শ', 'জানুন, জানান',
                  () => context.push('/advice')),
              ('🌦️', 'আবহাওয়া', 'বৃষ্টির খবর', () => context.push('/weather')),
            ].indexed)
              PastelTile(
                  emoji: emoji,
                  title: title,
                  subtitle: subtitle,
                  color: pastels[i % pastels.length],
                  onTap: open),
          ]),
        ],
      );
}
