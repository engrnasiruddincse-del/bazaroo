import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../utils/bn_format.dart';
import 'common.dart';

/// Five stars and a few words. Shows them read-only once [rating] is given.
class RatingForm extends StatefulWidget {
  const RatingForm({
    super.key,
    required this.question,
    required this.rating,
    required this.review,
    required this.onSend,
  });

  final String question;
  final int? rating;
  final String review;
  final Future<void> Function(int stars, String review) onSend;

  @override
  State<RatingForm> createState() => _RatingFormState();
}

class _RatingFormState extends State<RatingForm> {
  int _stars = 0;
  final _review = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    await widget.onSend(_stars, _review.text.trim());
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (widget.rating case final rating?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('আপনার রেটিং', style: t.titleSmall),
          RatingStars(rating: rating.toDouble(), size: 26),
          if (widget.review.isNotEmpty)
            Text(widget.review, style: t.bodyMedium),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.question, style: t.titleSmall),
        const SizedBox(height: 4),
        FittedBox(
          child: Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '${Bn.digits(i)} তারা',
                  onPressed: () => setState(() => _stars = i),
                  icon: Icon(
                    i <= _stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 40,
                    color: AppColors.secondary,
                  ),
                ),
            ],
          ),
        ),
        if (_stars > 0) ...[
          TextField(
            controller: _review,
            decoration: const InputDecoration(
              labelText: 'কিছু বলতে চান? (ঐচ্ছিক)',
            ),
          ),
          const SizedBox(height: 10),
          AppButton(label: 'রেটিং দিন', loading: _busy, onPressed: _send),
        ],
      ],
    );
  }
}
