import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/bn_format.dart';
import '../../data/models/service.dart';
import '../products/share_product.dart';

/// What a friend receives: who it is, a few prices, how to call and where
/// to find it in the app.
String businessMessage(Business b, ServiceCategory? category) => [
      '${category?.emoji ?? '🛠️'} ${b.name}',
      if (category != null) category.name,
      if (b.isVerified) '✅ বাজারুতে যাচাই করা',
      if (b.reviewCount > 0)
        '★ ${Bn.digits(b.rating.toStringAsFixed(1))} (${Bn.digits(b.reviewCount)} জনের মত)',
      '📍 ${b.locationLabel}',
      for (final o in b.offerings.take(3))
        '• ${o.name}: ${Bn.currency(o.price)}${o.unit.isEmpty ? '' : ' / ${o.unit}'}',
      '📞 ${Bn.digits(b.phone)}',
      '',
      'বাজারু অ্যাপে "${b.name}" লিখে খুঁজুন:',
      AppConstants.downloadLink,
    ].join('\n');

Future<void> shareBusiness(
        BuildContext context, Business b, ServiceCategory? category) =>
    shareText(context, businessMessage(b, category));
