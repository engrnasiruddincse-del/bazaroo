import '../../core/utils/bn_format.dart';

/// What could be understood from a spoken sentence such as
/// "আমার ২০টি ডিম আছে, প্রতিটি ১২ টাকা". Anything not heard stays null and
/// the seller fills it in.
class SpokenProduct {
  const SpokenProduct({this.name = '', this.quantity, this.unit, this.price});
  final String name;
  final double? quantity;
  final String? unit;

  /// Price of one [unit].
  final double? price;
}

const _units = <String, String>{
  'কেজি': 'কেজি', 'কিলো': 'কেজি', 'কেজির': 'কেজি',
  'গ্রাম': 'গ্রাম',
  'টি': 'পিস', 'টা': 'পিস', 'টির': 'পিস', 'টার': 'পিস', 'পিস': 'পিস',
  'পিছ': 'পিস', 'খানা': 'পিস', 'প্রতিটি': 'পিস', 'প্রতিটা': 'পিস',
  'ডজন': 'ডজন', 'হালি': 'হালি', 'লিটার': 'লিটার', 'বস্তা': 'বস্তা',
  'মণ': 'মণ', 'মন': 'মণ', 'আঁটি': 'আঁটি',
};

/// Size of a unit in its base (piece or kg), to convert between units.
const _size = <String, (String, double)>{
  'পিস': ('p', 1), 'হালি': ('p', 4), 'ডজন': ('p', 12),
  'গ্রাম': ('w', 0.001), 'কেজি': ('w', 1), 'মণ': ('w', 40),
};

const _filler = {
  'আমার', 'আমাদের', 'আমি', 'কাছে', 'আছে', 'আছেন', 'বিক্রি', 'করব', 'করবো',
  'করতে', 'চাই', 'দাম', 'দর', 'প্রতি', 'মোট', 'করে', 'হবে', 'এখন', 'আজ',
  'টাকা', 'টাকায়', 'টাকার', 'এর', 'আর', 'এবং', 'সব', 'মিলিয়ে', 'মাত্র',
  'ঘরে', 'হলো', 'হল', 'এটা', 'এটার',
};

const _taka = {'টাকা', 'টাকায়', 'টাকার'};

const _numbers = <String, double>{
  'আধা': 0.5, 'হাফ': 0.5, 'এক': 1, 'দেড়': 1.5, 'দুই': 2, 'দু': 2,
  'আড়াই': 2.5, 'তিন': 3, 'চার': 4, 'পাঁচ': 5, 'ছয়': 6, 'সাত': 7, 'আট': 8,
  'নয়': 9, 'দশ': 10, 'এগারো': 11, 'এগার': 11, 'বারো': 12, 'বার': 12,
  'তেরো': 13, 'চৌদ্দ': 14, 'পনেরো': 15, 'পনের': 15, 'ষোলো': 16, 'ষোল': 16,
  'সতেরো': 17, 'আঠারো': 18, 'উনিশ': 19, 'বিশ': 20, 'কুড়ি': 20, 'একুশ': 21,
  'বাইশ': 22, 'চব্বিশ': 24, 'পঁচিশ': 25, 'ত্রিশ': 30, 'তিরিশ': 30,
  'পঁয়ত্রিশ': 35, 'চল্লিশ': 40, 'পঁয়তাল্লিশ': 45, 'পঞ্চাশ': 50,
  'পঞ্চান্ন': 55, 'ষাট': 60, 'পঁয়ষট্টি': 65, 'সত্তর': 70, 'পঁচাত্তর': 75,
  'আশি': 80, 'পঁচাশি': 85, 'নব্বই': 90, 'পঁচানব্বই': 95,
};

const _multipliers = <String, double>{
  'শ': 100, 'শো': 100, 'শত': 100, 'হাজার': 1000, 'লাখ': 100000,
};

/// Reads "20", "বিশ" and one-word hundreds such as "একশ" or "দুইশো".
double? _number(String w) {
  if (_numbersN[w] case final n?) return n;
  for (final s in const ['শত', 'শো', 'শ']) {
    if (w.length > s.length && w.endsWith(s)) {
      if (_numbersN[w.substring(0, w.length - s.length)] case final n?) {
        return n * 100;
      }
    }
  }
  return double.tryParse(w);
}

class _Token {
  _Token(this.word, [this.number]);
  final String word;
  final double? number;
}

/// Both ways of storing য়/ড়/ঢ় (one or two code points) become the same.
String _compose(String s) => s
    .replaceAll('য়', 'য়')
    .replaceAll('ড়', 'ড়')
    .replaceAll('ঢ়', 'ঢ়');

final _unitsN = {for (final e in _units.entries) _compose(e.key): e.value};
final _numbersN = {for (final e in _numbers.entries) _compose(e.key): e.value};
final _fillerN = _filler.map(_compose).toSet();
final _takaN = _taka.map(_compose).toSet();

List<_Token> _tokens(String text) {
  final clean = Bn.toLatinDigits(_compose(text))
      .replaceAll(RegExp(r'(?<=\d),(?=\d)'), '')
      .replaceAllMapped(RegExp(r'৳\s*(\d+(?:\.\d+)?)'), (m) => '${m[1]} টাকা')
      // "20টি" and "60টাকা" are a number and a word.
      .replaceAllMapped(
          RegExp(r'(\d)(?=[^\d\s.,])'), (m) => '${m[1]} ')
      .replaceAll(RegExp(r'[।,;:!?\-–/()"]|\.(?!\d)'), ' ');
  final out = <_Token>[];
  for (final w in clean.split(RegExp(r'\s+'))) {
    if (w.isEmpty) continue;
    // "বিশটি" → "বিশ" + "টি"
    if (w.length > 2 && (w.endsWith('টি') || w.endsWith('টা'))) {
      final n = _number(w.substring(0, w.length - 2));
      if (n != null) {
        out
          ..add(_Token('', n))
          ..add(_Token(w.substring(w.length - 2)));
        continue;
      }
    }
    final m = _multipliers[w];
    final n = _number(w);
    final last = out.isEmpty ? null : out.last.number;
    if (m != null && last != null) {
      out[out.length - 1] = _Token('', last * m);
    } else if (n != null && last != null && last >= 100 && n < 100) {
      out[out.length - 1] = _Token('', last + n); // "একশ বিশ"
    } else if (n != null && last != null && last >= 1000 && n < 1000) {
      out[out.length - 1] = _Token('', last + n); // "এক হাজার দুইশ"
    } else {
      out.add(_Token(w, n));
    }
  }
  return out;
}

SpokenProduct parseSpokenProduct(String text) {
  final t = _tokens(text);
  final used = <int>{};
  String? unitAt(int i) =>
      i >= 0 && i < t.length && t[i].number == null ? _unitsN[t[i].word] : null;

  double? price;
  String? priceUnit;
  for (var i = 1; i < t.length; i++) {
    if (!_takaN.contains(t[i].word) || t[i - 1].number == null) continue;
    price = t[i - 1].number;
    used.addAll([i, i - 1]);
    // "প্রতি কেজি ৬০ টাকা" or "৬০ টাকা কেজি"
    if (unitAt(i - 2) case final u?) {
      // "১০ কেজি ৬০ টাকা": the unit belongs to the quantity too.
      priceUnit = u;
      final before = i - 3 >= 0 ? t[i - 3].number : null;
      if (before == 1) used.add(i - 3);
      if (before == null || before == 1) used.add(i - 2);
    } else if (unitAt(i + 1) case final u?) {
      priceUnit = u;
      used.add(i + 1);
    }
    break;
  }

  double? quantity;
  String? quantityUnit;
  for (var i = 0; i < t.length; i++) {
    if (used.contains(i) || t[i].number == null) continue;
    quantity = t[i].number;
    used.add(i);
    quantityUnit = unitAt(i + 1);
    if (quantityUnit != null) used.add(i + 1);
    break;
  }

  if (price != null &&
      quantity != null &&
      quantity > 0 &&
      t.any((e) => e.word == 'মোট')) {
    price = price / quantity;
    priceUnit = quantityUnit;
  }

  final unit = priceUnit ?? quantityUnit;
  if (quantity != null &&
      quantityUnit != null &&
      unit != null &&
      unit != quantityUnit) {
    final from = _size[quantityUnit], to = _size[unit];
    quantity = from != null && to != null && from.$1 == to.$1
        ? quantity * from.$2 / to.$2
        : null;
  }

  final name = [
    for (final (i, e) in t.indexed)
      if (!used.contains(i) &&
          e.number == null &&
          !_unitsN.containsKey(e.word) &&
          !_fillerN.contains(e.word))
        e.word,
  ].join(' ');
  return SpokenProduct(
      name: name, quantity: quantity, unit: unit, price: price);
}

const _categoryWords = <String, List<String>>{
  'poultry': ['ডিম', 'মুরগি', 'হাঁস', 'কবুতর'],
  'fish': ['মাছ', 'ইলিশ', 'রুই', 'কাতলা', 'চিংড়ি', 'শুঁটকি', 'পাঙ্গাস',
      'তেলাপিয়া', 'কই', 'শিং', 'মাগুর'],
  'livestock': ['গরু', 'ছাগল', 'ভেড়া', 'মহিষ', 'বাছুর'],
  'dairy': ['দুধ', 'দই', 'ঘি', 'মাখন', 'পনির', 'ছানা'],
  'homefood': ['কেক', 'কাপকেক', 'রসমালাই', 'রসগোল্লা', 'সন্দেশ', 'পায়েস',
      'পুডিং', 'বিস্কুট', 'হালুয়া', 'চানাচুর', 'পিঠা', 'আচার', 'মধু', 'মিষ্টি', 'নাড়ু', 'গুড়', 'মোয়া'],
  'veg': ['আলু', 'পেঁয়াজ', 'টমেটো', 'বেগুন', 'শাক', 'মরিচ', 'লাউ', 'কুমড়া',
      'করলা', 'পটল', 'শসা', 'গাজর', 'মুলা', 'কপি', 'শিম', 'ঢেঁড়স', 'রসুন',
      'আদা', 'সবজি', 'লেবু', 'পেঁপে'],
  'fruit': ['আম', 'কাঁঠাল', 'লিচু', 'কলা', 'পেয়ারা', 'তরমুজ', 'বরই', 'জাম',
      'নারকেল', 'ডাব', 'আনারস'],
  'grain': ['চাল', 'ডাল', 'ধান', 'গম', 'আটা', 'ভুট্টা', 'সরিষা', 'মুড়ি',
      'চিড়া'],
  'fashion': ['শাড়ি', 'জামা', 'পাঞ্জাবি', 'থ্রিপিস', 'জুতা', 'লুঙ্গি'],
  'handicraft': ['কাঁথা', 'নকশি', 'কুশিকাটা', 'নকশিকাঁথা', 'ঝুড়ি', 'মাটির', 'পাটের', 'বেতের'],
  'grocery': ['তেল', 'চিনি', 'লবণ', 'চা', 'সাবান'],
  'agri': ['বীজ', 'চারা', 'সার', 'পাট'],
  'electronics': ['মোবাইল', 'ফোন', 'ফ্যান', 'টিভি'],
};

/// The words of a product name, spelled one way, without filler words.
Set<String> productWords(String name) => {
      for (final w in _compose(name).split(RegExp(r'[\s(),\-–/]+')))
        if (w.isNotEmpty && !_fillerN.contains(w)) w,
    };

/// Words that name a whole group, not one product.
final _groupWords = {'মাছ', 'শাক', 'সবজি', 'মিষ্টি', 'বীজ', 'চারা', 'সার'}
    .map(_compose)
    .toSet();

/// The word that says what is sold: "দেশি টমেটো" → "টমেটো".
String? productKeyword(String name) {
  final words = productWords(name);
  for (final list in _categoryWords.values) {
    for (final w in list.map(_compose)) {
      if (words.contains(w) && !_groupWords.contains(w)) return w;
    }
  }
  return null;
}

/// [price] per [from] as a price per [to], or null when they do not compare.
double? convertUnitPrice(double price, String from, String to) {
  if (from == to) return price;
  final a = _size[from], b = _size[to];
  return a != null && b != null && a.$1 == b.$1 ? price * b.$2 / a.$2 : null;
}

/// Category for a product name, or null when unsure.
String? guessCategory(String name) {
  final words = _compose(name).split(RegExp(r'\s+')).toSet();
  for (final e in _categoryWords.entries) {
    if (e.value.any((w) => words.contains(_compose(w)))) return e.key;
  }
  return null;
}
