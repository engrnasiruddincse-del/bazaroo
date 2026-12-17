import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/common.dart';

/// Change this when the text below changes.
const _updated = '১৭ ডিসেম্বর ২০২৬';

const _terms = <(String, String)>[
  ('বাজারু কী করে',
      'বাজারু ক্রেতা, বিক্রেতা, সেবাদাতা, রাইডার ও চালকদের এক জায়গায় আনে। পণ্য বা সেবা বিক্রি করেন বিক্রেতা বা সেবাদাতা নিজে, বাজারু নয়।'),
  ('আপনার অ্যাকাউন্ট',
      'নিজের মোবাইল নম্বর ও সঠিক নাম দিন। পাসওয়ার্ড বা OTP কাউকে দেবেন না, বাজারুর লোক পরিচয় দিলেও না।'),
  ('বিক্রি করতে হলে',
      'পণ্যের ছবি, দাম, পরিমাণ ও বিবরণ সত্যি হতে হবে। অর্ডার নিলে সময়মতো পণ্য দিন। পণ্য না থাকলে "বিক্রি শেষ" চাপুন।'),
  ('যা বিক্রি করা যাবে না',
      'মাদক, অস্ত্র, বিস্ফোরক, চোরাই বা নকল পণ্য, বন্যপ্রাণী, মেয়াদ শেষ খাবার বা ওষুধ এবং দেশের আইনে নিষিদ্ধ যেকোনো কিছু।'),
  ('কিনতে হলে',
      'পণ্য হাতে পেয়ে, দেখে তারপর টাকা দিন। পণ্য না পেয়ে অগ্রিম টাকা পাঠাবেন না। নেবেন না জানলে বিক্রেতা পণ্য প্রস্তুত করার আগেই অর্ডার বাতিল করুন।'),
  ('ডেলিভারি ও যাত্রা',
      'রাইডার ও চালক নিজেরা কাজ নেন। যাত্রী ও চালক একই দামে রাজি হলে ভাড়া চূড়ান্ত হয়, এরপর কেউ বদলাতে পারবেন না। ডেলিভারি খরচ অর্ডার নিশ্চিত করার আগেই দেখানো হয়। কাজ করে আয় করলে বাজারুর কমিশন "আমার আয়" পাতায় দেখা যাবে।'),
  ('ভালো ব্যবহার',
      'গালাগালি, হুমকি, প্রতারণা, মিথ্যা রেটিং বা অন্যের ছবি নিজের বলে দেওয়া যাবে না। এমন হলে পোস্ট সরানো বা অ্যাকাউন্ট বন্ধ করা হতে পারে।'),
  ('সমস্যা হলে',
      'আগে অন্য পক্ষের সঙ্গে কথা বলুন। না মিটলে "সাহায্য ও যোগাযোগ" পাতা থেকে আমাদের জানান।'),
];

const _privacy = <(String, String)>[
  ('এখন তথ্য কোথায় থাকে',
      'এটি বাজারুর পরীক্ষামূলক সংস্করণ। আপনার নাম, নম্বর, ঠিকানা, পণ্য, অর্ডার, মেসেজ ও ছবি শুধু এই ফোনে থাকে। বাজারুর কোনো সার্ভারে যায় না। সার্ভার চালু হলে এই পাতা বদলাবে এবং আগে জানানো হবে।'),
  ('কী কী তথ্য লাগে',
      'মোবাইল নম্বর ও নাম অ্যাকাউন্টের জন্য, ঠিকানা ডেলিভারির জন্য এবং এলাকা কাছের পণ্য দেখানোর জন্য।'),
  ('লোকেশন',
      'আপনি অনুমতি দিলে এবং অ্যাপ খোলা থাকলেই লোকেশন নেওয়া হয়। অনুমতি না দিলে এলাকা নিজে বেছে নিতে পারবেন।'),
  ('ক্যামেরা, ছবি ও মাইক',
      'শুধু আপনি ছবি তুললে, ছবি বাছলে বা মাইকে চাপ দিলে ব্যবহার হয়।'),
  ('বাইরের যে সেবা ব্যবহার হয়',
      'কথা থেকে লেখা বানায় আপনার ফোনের ভয়েস সেবা (সাধারণত Google)। ম্যাপ ও রাস্তা আসে OpenStreetMap ভিত্তিক সেবা থেকে, আবহাওয়া Open-Meteo থেকে। এর জন্য তাদের কাছে আপনার কথা বা জায়গার অবস্থান যেতে পারে।'),
  ('অন্যরা কী দেখেন',
      'পণ্য বা সেবা দিলে আপনার নাম, এলাকা, ছবি ও যোগাযোগ নম্বর দেখা যায়। পাসওয়ার্ড কেউ দেখতে পান না।'),
  ('তথ্য বিক্রি',
      'আপনার তথ্য আমরা কারও কাছে বিক্রি করি না।'),
  ('তথ্য মুছতে চাইলে',
      'সেটিংস থেকে "অ্যাকাউন্ট মুছে ফেলুন" চাপুন। এই ফোনে রাখা আপনার সব তথ্য মুছে যাবে।'),
];

/// Terms of use or privacy policy, in plain Bangla.
class LegalScreen extends StatelessWidget {
  const LegalScreen.terms({super.key})
      : _title = 'ব্যবহারের শর্তাবলি',
        _sections = _terms;
  const LegalScreen.privacy({super.key})
      : _title = 'গোপনীয়তা নীতি',
        _sections = _privacy;

  final String _title;
  final List<(String, String)> _sections;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('সর্বশেষ পরিবর্তন: $_updated', style: t.bodySmall),
          const SizedBox(height: 10),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, (title, body)) in _sections.indexed) ...[
                  if (i > 0) const SizedBox(height: 16),
                  Text(title, style: t.titleMedium),
                  const SizedBox(height: 4),
                  Text(body, style: t.bodyMedium?.copyWith(height: 1.55)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "By continuing you agree", with both pages one tap away.
class LegalConsent extends StatelessWidget {
  const LegalConsent({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Column(
      children: [
        Text('এগিয়ে গেলে আপনি নিচের দুটিতে সম্মতি দিচ্ছেন',
            textAlign: TextAlign.center, style: style),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              onPressed: () => context.push('/terms'),
              child: const Text('ব্যবহারের শর্তাবলি'),
            ),
            TextButton(
              onPressed: () => context.push('/privacy'),
              child: const Text('গোপনীয়তা নীতি'),
            ),
          ],
        ),
      ],
    );
  }
}
