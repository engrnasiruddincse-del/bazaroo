import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/category_visuals.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/product.dart';
import '../../products/products_controller.dart';

enum _Action { edit, toggle, delete, view }

/// Seller's own product with edit / pause / delete actions.
class MyProductTile extends ConsumerWidget {
  const MyProductTile({super.key, required this.product});
  final Product product;

  Future<void> _handle(BuildContext context, WidgetRef ref, _Action a) async {
    final ctrl = ref.read(productsControllerProvider.notifier);
    try {
      switch (a) {
        case _Action.view:
          context.push('/product/${product.id}');
        case _Action.edit:
          context.push('/edit-product/${product.id}');
        case _Action.toggle:
          final pause = product.status == ProductStatus.active;
          await ctrl.setStatus(
              product.id, pause ? ProductStatus.paused : ProductStatus.active);
          if (context.mounted) {
            showAppSnack(
              context,
              pause ? 'পণ্যটি সাময়িক বন্ধ করা হয়েছে' : 'পণ্যটি আবার চালু করা হয়েছে',
              kind: SnackKind.success,
            );
          }
        case _Action.delete:
          final ok = await showConfirmDialog(
            context,
            title: 'পণ্য মুছে ফেলবেন?',
            message: '"${product.name}" স্থায়ীভাবে মুছে যাবে।',
            confirmLabel: 'মুছে ফেলুন',
            destructive: true,
            icon: Icons.delete_outline_rounded,
          );
          if (!ok) return;
          await ctrl.delete(product.id);
          if (context.mounted) {
            showAppSnack(context, 'পণ্য মুছে ফেলা হয়েছে', kind: SnackKind.success);
          }
      }
    } catch (e) {
      if (context.mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final active = product.status == ProductStatus.active;
    return SurfaceCard(
      padding: const EdgeInsets.all(10),
      onTap: () => _handle(context, ref, _Action.view),
      child: Row(
        children: [
          Opacity(
            opacity: active ? 1 : 0.5,
            child: AppImage(product.primaryImage,
                width: 72,
                height: 72,
                borderRadius: BorderRadius.circular(Radii.md),
                fallbackEmoji: emojiFor(product.categoryId)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall),
                Text('${Bn.currency(product.price)} / ${product.unit}',
                    style: t.bodyMedium?.copyWith(
                        color: AppColors.primaryDark, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    StatusChip(
                      label: product.status.label,
                      color: active ? AppColors.success : AppColors.warning,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'মজুদ ${Bn.number(product.quantity)} • ${Bn.digits(product.views)} বার দেখা',
                        style: t.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<_Action>(
            tooltip: 'আরও',
            onSelected: (a) => _handle(context, ref, a),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _Action.edit,
                child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('পণ্য সম্পাদনা করুন'),
                    contentPadding: EdgeInsets.zero),
              ),
              PopupMenuItem(
                value: _Action.toggle,
                child: ListTile(
                    leading: Icon(active
                        ? Icons.pause_circle_outline
                        : Icons.play_circle_outline),
                    title: Text(active ? 'পণ্য সাময়িক বন্ধ করুন' : 'আবার চালু করুন'),
                    contentPadding: EdgeInsets.zero),
              ),
              const PopupMenuItem(
                value: _Action.delete,
                child: ListTile(
                    leading: Icon(Icons.delete_outline, color: AppColors.error),
                    title: Text('পণ্য মুছে ফেলুন',
                        style: TextStyle(color: AppColors.error)),
                    contentPadding: EdgeInsets.zero),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
