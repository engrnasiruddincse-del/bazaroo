import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../products/widgets/product_actions.dart';

const _faqs = [
  ('কীভাবে পণ্য বিক্রি করব?',
      'নিচের মাঝের "বিক্রি করুন" বোতামে চাপ দিন। ছবি, নাম, দাম ও এলাকা দিয়ে "পণ্য প্রকাশ করুন" চাপলেই আপনার পণ্য সবাই দেখতে পাবে।'),
  ('কাছের পণ্য কীভাবে দেখব?',
      'হোম পেজের উপরে আপনার এলাকা দেখানো আছে। লোকেশন চালু করলে "আপনার আশেপাশের পণ্য" অংশে দূরত্বসহ কাছের পণ্য দেখাবে।'),
  ('টাকা কীভাবে দেব?',
      'এই সংস্করণে ক্যাশ অন ডেলিভারি – পণ্য হাতে পেয়ে টাকা দিন। পণ্য না পেয়ে অগ্রিম টাকা পাঠাবেন না।'),
  ('অর্ডার কীভাবে বাতিল করব?',
      'অর্ডার → আমার কেনাকাটা থেকে অর্ডারটি খুলুন। বিক্রেতা প্রস্তুত শুরু করার আগে "অর্ডার বাতিল করুন" চাপুন।'),
  ('পাসওয়ার্ড ভুলে গেলে কী করব?',
      'প্রবেশ পাতায় "পাসওয়ার্ড ভুলে গেছেন?" চাপুন। মোবাইল নম্বরে OTP যাচাই করে নতুন পাসওয়ার্ড দিন।'),
  ('প্রতারণা দেখলে কী করব?',
      'পণ্যের পাতার নিচে "পণ্যটি রিপোর্ট করুন" চাপুন। আমরা দ্রুত ব্যবস্থা নেব।'),
];

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('সাহায্য ও যোগাযোগ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('আমরা সাহায্য করতে প্রস্তুত 🤝', style: t.titleMedium),
                const SizedBox(height: 4),
                Text('প্রতিদিন সকাল ৯টা থেকে রাত ৯টা', style: t.bodySmall),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => confirmAndCall(
                            context, 'বাজারু হেল্পলাইন', AppConstants.supportPhone),
                        icon: const Icon(Icons.call_rounded),
                        label: const Text('হেল্পলাইনে কল'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showAppSnack(context,
                            'ইমেইল: help@bazaroo.com.bd (ডেমো)'),
                        icon: const Icon(Icons.email_outlined),
                        label: const Text('ইমেইল'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('সাধারণ প্রশ্ন', style: t.titleMedium),
          const SizedBox(height: 8),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (q, a) in _faqs)
                  Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      leading: const Icon(Icons.help_outline_rounded,
                          color: AppColors.primary),
                      title: Text(q, style: t.titleSmall),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      children: [Text(a, style: t.bodyMedium)],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
