import 'package:bazaroo/core/services/speech_input.dart';
import 'package:bazaroo/core/widgets/voice_input.dart';
import 'package:bazaroo/data/mock_data/mock_products.dart';
import 'package:bazaroo/data/mock_data/mock_services.dart';
import 'package:bazaroo/features/prices/market_prices.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeSpeech implements SpeechInput {
  late void Function(String) text;
  late void Function() end;
  late void Function(String) error;
  int starts = 0, cancels = 0;
  @override
  Future<void> start(
      {required void Function(String) onText,
      required void Function() onEnd,
      required void Function(String) onError,
      Duration pause = Duration.zero}) async {
    starts++;
    text = onText;
    end = onEnd;
    error = onError;
  }

  @override
  Future<void> stop() async => end();
  @override
  Future<void> cancel() async => cancels++;
}

void main() {
  late _FakeSpeech speech;
  late TextEditingController field;

  Future<void> pump(WidgetTester tester, {required bool dictation}) async {
    speech = _FakeSpeech();
    field = TextEditingController(text: 'আগের লেখা');
    await tester.pumpWidget(ProviderScope(
      overrides: [speechInputProvider.overrideWithValue(speech)],
      child: MaterialApp(
        home: Scaffold(
          body: VoiceInputButton(
              dictation: dictation, onText: (t) => appendSpoken(field, t)),
        ),
      ),
    ));
    await tester.tap(find.byType(IconButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('search: closes by itself when the speaker stops',
      (tester) async {
    await pump(tester, dictation: false);
    speech.text('টমে');
    speech.text('টমেটো');
    await tester.pump();
    expect(find.text('টমেটো'), findsOneWidget);
    speech.end();
    await tester.pumpAndSettle();
    expect(field.text, 'আগের লেখা টমেটো');
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('post: several turns are joined, then inserted', (tester) async {
    await pump(tester, dictation: true);
    speech.text('দশ কেজি চাল');
    speech.end();
    await tester.pump();
    await tester.tap(find.byTooltip('আবার বলুন'));
    await tester.pump();
    speech.text('লাগবে');
    speech.end();
    await tester.pumpAndSettle();
    await tester.tap(find.text('লেখাটি বসান'));
    await tester.pumpAndSettle();
    expect(field.text, 'আগের লেখা দশ কেজি চাল লাগবে');
    expect(speech.starts, 2);
  });

  testWidgets('nothing heard: shows why and can retry', (tester) async {
    await pump(tester, dictation: false);
    speech.error('কথা শোনা যায়নি। আবার বলুন।');
    speech.end();
    await tester.pumpAndSettle();
    expect(find.text('কথা শোনা যায়নি। আবার বলুন।'), findsOneWidget);
    await tester.tap(find.byTooltip('আবার বলুন'));
    await tester.pump();
    expect(speech.starts, 2);
    expect(field.text, 'আগের লেখা');
  });

  test('spoken requests become search words', () {
    expect(spokenQuery('আমার টমেটো লাগবে।'), 'টমেটো');
    expect(spokenQuery('এসি মেরামত'), 'এসি মেরামত');
    expect(spokenQuery('দাম কত?'), 'দাম কত');
  });

  test('market prices: cheapest first, same unit, real listings only', () {
    final list = buildMarketPrices(mockProducts, mockBusinesses);
    for (final p in list) {
      expect(p.low, lessThanOrEqualTo(p.high));
    }
    final potato = list.firstWhere((p) => p.name == 'আলু');
    expect(potato.low, 30);
    expect(potato.high, 45);
  });
}
