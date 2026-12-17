import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/order.dart';
import 'order_steps.dart';

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, required this.asSeller});
  final Order order;
  final bool asSeller;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push('/order/${order.id}'),
      child: Column(
        children: [
          Row(
            children: [
              Text('অর্ডার ${Bn.digits(order.code)}', style: t.titleSmall),
              const Spacer(),
              StatusChip(
                label: order.status.label,
                color: order.status.color,
                icon: order.status.icon,
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              AppImage(order.productImage,
                  width: 64,
                  height: 64,
                  borderRadius: BorderRadius.circular(Radii.md)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall),
                    Text(
                      order.moreItems.isEmpty
                          ? '${Bn.number(order.quantity)} ${order.unit} × ${Bn.currency(order.unitPrice)}'
                          : 'ও আরও ${Bn.digits(order.moreItems.length)}টি পণ্য',
                      style: t.bodySmall,
                    ),
                    Text(
                      asSeller
                          ? 'ক্রেতা: ${order.buyerName}'
                          : 'বিক্রেতা: ${order.sellerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Bn.currency(order.total),
                      style: t.titleMedium
                          ?.copyWith(color: AppColors.primaryDark)),
                  Text(Bn.relative(order.createdAt), style: t.bodySmall),
                ],
              ),
            ],
          ),
          if (asSeller && order.status.isOpen) ...[
            const SizedBox(height: 12),
            OrderSteps(status: order.status, asSeller: true),
            const SizedBox(height: 12),
            SellerOrderActions(order: order),
          ],
        ],
      ),
    );
  }
}
