import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common.dart';
import '../../products/widgets/product_actions.dart';

const _faqs = [
  ('কীভাবে পণ্য বিক্রি করব?',
      'নিচের মাঝের ➕ বোতামে চাপ দিয়ে "পণ্য বিক্রি করুন" বেছে নিন। ছবি দিন, তারপর মাইকে চাপ দিয়ে বলুন, যেমন: "আমার ২০টি ডিম আছে, প্রতিটি ১২ টাকা"। চাইলে লিখতেও পারেন। ঠিক আছে দেখে "প্রকাশ করুন" চাপুন।'),
  ('কাছের পণ্য কীভাবে দেখব?',
      'হোম পেজের উপরে আপনার এলাকা দেখানো আছে। লোকেশন চালু করলে "আপনার আশেপাশের পণ্য" অংশে দূরত্বসহ কাছের পণ্য দেখাবে।'),
  ('টাকা কীভাবে দেব?',
      'এই সংস্করণে ক্যাশ অন ডেলিভারি – পণ্য হাতে পেয়ে টাকা দিন। পণ্য না পেয়ে অগ্রিম টাকা পাঠাবেন না।'),
  ('অর্ডার কীভাবে বাতিল করব?',
      'নিচের "অর্ডার" চেপে কেনাকাটা থেকে অর্ডারটি খুলুন। বিক্রেতা পণ্য প্রস্তুত করার আগে "অর্ডার বাতিল করুন" চাপুন।'),
  ('পাসওয়ার্ড ভুলে গেলে কী করব?',
      'প্রবেশ পাতায় "পাসওয়ার্ড ভুলে গেছেন?" চাপুন। মোবাইল নম্বরে OTP যাচাই করে নতুন পাসওয়ার্ড দিন।'),
  ('গাড়ির ভাড়া কীভাবে ঠিক হয়?',
      'দূরত্ব দেখে অ্যাপ একটি ভাড়া বলে দেয়। আপনি একটু কম বা বেশি বলতে পারেন। চালকেরা রাজি হন বা নিজের দাম বলেন। একজনকে বেছে নিলে ভাড়া আর বদলায় না।'),
  ('ডেলিভারি চার্জ কীভাবে হিসাব হয়?',
      'কাছে হলে দূরত্ব ও ওজন দেখে। ভারী পণ্য ভ্যান বা ট্রাকে যায়। অন্য জেলায় কুরিয়ারে যায়, তখন ওজন দেখে চার্জ হয়।'),
  ('অ্যাকাউন্ট কীভাবে মুছব?',
      'প্রোফাইল থেকে সেটিংসে যান, সবার নিচে "অ্যাকাউন্ট মুছে ফেলুন" চাপুন।'),
  ('প্রতারণা দেখলে কী করব?',
      'পণ্যের পাতার নিচে "পণ্যটি রিপোর্ট করুন" চাপুন। দোকান বা মিস্ত্রির পাতায় উপরের পতাকা চিহ্নে চাপ দিয়ে অভিযোগ করুন। আমরা দ্রুত ব্যবস্থা নেব।'),
  ('রাজমিস্ত্রি বা রং মিস্ত্রি কীভাবে নেব?',
      'সেবা পাতায় "মিস্ত্রি" থেকে বেছে নিন। দিন হিসাবে লোক নিতে পারেন, অথবা "এসে দেখে দাম বলুন" চাপুন। মিস্ত্রি দেখে দাম পাঠাবেন, রাজি হলে তবেই কাজ শুরু। বড় কাজে সব টাকা আগে দেবেন না।'),
  ('আমার দোকানে "যাচাই করা" চিহ্ন কীভাবে পাব?',
      'প্রোফাইল থেকে "পরিচয় যাচাই (এনআইডি)" খুলুন। কার্ডের দুই পাশের ছবি আর নিজের একটি ছবি দিন। বাজারুর লোক মিলিয়ে দেখে চিহ্ন দেবেন।'),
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('আমরা সাহায্য করতে প্রস্তুত 🤝', style: t.titleMedium),
                const SizedBox(height: 4),
                Text('প্রতিদিন সকাল ৯টা থেকে রাত ৯টা', style: t.bodySmall),
                const SizedBox(height: 12),
                AppButton(
                  label: 'এক চাপে কল করুন',
                  icon: Icons.call_rounded,
                  onPressed: () => openDialer(
                      context, 'বাজারু হেল্পলাইন', AppConstants.supportPhone),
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
