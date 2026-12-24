import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/product.dart';

/// What a friend receives. There is no web page to link to yet, so it carries
/// the facts and where to get the app.
String productMessage(Product p) => [
      p.name,
      'দাম: ${Bn.currency(p.price)} / ${p.unit}',
      'বিক্রেতা: ${p.sellerName}, ${p.locationLabel}',
      '',
      'বাজারু অ্যাপে "${p.name}" লিখে খুঁজুন:',
      AppConstants.downloadLink,
    ].join('\n');

/// Opens the phone's share sheet: WhatsApp, Facebook, SMS and so on.
Future<void> shareProduct(BuildContext context, Product p) =>
    shareText(context, productMessage(p));

/// Shares [text]; copies it when the phone cannot share.
Future<void> shareText(BuildContext context, String text) async {
  try {
    await SharePlus.instance.share(ShareParams(text: text));
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      showAppSnack(context, 'শেয়ার খোলা যায়নি। তথ্য কপি হয়েছে, মেসেজে পেস্ট করুন।');
    }
  }
}
