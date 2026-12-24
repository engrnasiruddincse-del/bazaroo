/// Turns words typed in English letters into the Bangla the app's data uses:
/// "alu" → আলু, "rong mistri" → রং মিস্ত্রি, "egg" → ডিম.
///
/// Many people type Bangla with an English keyboard, each in their own
/// spelling, so the words are first brought to a rough sound ("chaal",
/// "chal" and "chall" are the same) and then looked up. Words it does not
/// know are left as typed, since some names in the app are English.
String toBanglaQuery(String query) {
  if (!_latin.hasMatch(query)) return query;
  return query
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map((w) => _latin.hasMatch(w) ? _dictionary[_sound(w)] ?? w : w)
      .join(' ');
}

final _latin = RegExp('[a-zA-Z]');

String _sound(String word) {
  var s = word
      .toLowerCase()
      .replaceAll(RegExp('[^a-z]'), '')
      .replaceAll('oo', 'u')
      .replaceAll('ee', 'i')
      .replaceAll('sh', 's')
      .replaceAll('ph', 'f')
      .replaceAll('bh', 'v')
      .replaceAll('z', 'j');
  // Doubled letters: "chaal", "mishtti".
  s = s.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);
  return s;
}

/// Bangla word → the ways it is typed in English letters, and English words
/// for it.
const _words = <String, String>{
  // Food and groceries
  'চাল': 'chal rice', 'আলু': 'alu potato potatoes',
  'পেঁয়াজ': 'piyaj peyaj piaj peyaj onion onions',
  'রসুন': 'rosun rasun garlic', 'আদা': 'ada ginger',
  'ডিম': 'dim egg eggs', 'মাছ': 'mach mas fish',
  'মাংস': 'mangso mangsho mangsa meat', 'মুরগি': 'murgi murghi chicken hen',
  'গরু': 'goru gorur cow beef', 'খাসি': 'khasi goat mutton',
  'ছাগল': 'chagol sagol', 'হাঁস': 'has hans duck',
  'কবুতর': 'kobutor pigeon', 'ডাল': 'dal lentil lentils',
  'তেল': 'tel oil', 'লবণ': 'lobon lobon salt', 'চিনি': 'chini sugar',
  'আটা': 'ata atta flour', 'ময়দা': 'moyda maida',
  'দুধ': 'dudh dud milk', 'দই': 'doi dohi curd yogurt',
  'ঘি': 'ghi ghee', 'মধু': 'modhu modu honey', 'গুড়': 'gur jaggery',
  'মুড়ি': 'muri', 'চিড়া': 'chira', 'মিষ্টি': 'misti mishti sweet sweets',
  'পিঠা': 'pitha pita', 'কেক': 'cake kek', 'রসমালাই': 'rosmalai rasmalai',
  'আম': 'am mango mangoes', 'কলা': 'kola banana bananas',
  'লিচু': 'lichu litchi lychee', 'কাঁঠাল': 'kathal jackfruit',
  'ডাব': 'dab coconut', 'নারকেল': 'narikel narkel',
  'পেয়ারা': 'peyara guava', 'ফল': 'fol fal fruit fruits',
  'টমেটো': 'tomato tometo', 'বেগুন': 'begun eggplant brinjal',
  'লাউ': 'lau gourd', 'শাক': 'sak shak spinach', 'মরিচ': 'morich chili chilli',
  'হলুদ': 'holud turmeric', 'সবজি': 'sobji sabji vegetable vegetables',
  'ইলিশ': 'ilis ilish hilsa', 'রুই': 'rui', 'চিংড়ি': 'chingri shrimp prawn',
  'পাঙ্গাস': 'pangas', 'তেলাপিয়া': 'telapia tilapia', 'শুঁটকি': 'sutki shutki',
  // Farm
  'ধান': 'dhan paddy', 'গম': 'gom wheat', 'ভুট্টা': 'vuta bhutta corn maize',
  'পাট': 'pat jute', 'সার': 'sar fertilizer', 'বীজ': 'bij beej seed seeds',
  'চারা': 'chara sapling', 'গাছ': 'gach tree trees',
  // Things
  'শাড়ি': 'sari saree shari', 'জামা': 'jama shirt', 'লুঙ্গি': 'lungi',
  'নকশি': 'noksi nakshi noksi', 'কাঁথা': 'katha kantha',
  'মোবাইল': 'mobile mobil phone',
  // Work and services
  'মিস্ত্রি': 'mistri mistry mestri mistiri',
  'রং': 'rong rang paint painter painting',
  'রাজমিস্ত্রি': 'rajmistri mason', 'কাঠমিস্ত্রি': 'kathmistri carpenter',
  'কাঠ': 'kath wood', 'টাইলস': 'tiles tile tails',
  'ইলেকট্রিক': 'electric electrician ilektrik',
  'প্লাম্বার': 'plumber plambar', 'এসি': 'ac', 'ফ্রিজ': 'fridge frij',
  'টিভি': 'tv', 'বাইক': 'bike', 'মেকানিক': 'mechanic mekanik',
  'পার্লার': 'parlour parlor', 'সেলুন': 'salon selun saloon',
  'দর্জি': 'dorji darji tailor', 'সেলাই': 'selai',
  'কাটা': 'kata', 'কাটার': 'katar', 'মাটি': 'mati soil', 'লোক': 'lok',
  'কাজ': 'kaj kaz work job', 'লাগবে': 'lagbe lagve', 'দরকার': 'dorkar darkar',
  'চাই': 'chai', 'আছে': 'ache ase', 'একজন': 'ekjon', 'জন': 'jon',
  'মজুর': 'mojur majur labour labor worker workers',
  'দিনমজুর': 'dinmojur dinmajur', 'ট্রাক্টর': 'tractor trakter',
  'সেচ': 'sech irrigation', 'পুকুর': 'pukur pond',
  'পশু': 'vet', 'বাড়ি': 'bari house building', 'ঘর': 'ghor ghar',
  'নির্মাণ': 'nirman construction', 'ঠিকাদার': 'thikadar contractor',
  'গ্রিল': 'grill gril', 'ওয়েল্ডিং': 'welding', 'টিন': 'tin',
  'টিউবওয়েল': 'tubewell tubwel', 'পরিষ্কার': 'clean cleaning',
  'লন্ড্রি': 'laundry', 'ইস্ত্রি': 'istri iron', 'রান্না': 'ranna cook',
  'বাবুর্চি': 'baburchi', 'ডেকোরেটর': 'decorator', 'বুয়া': 'bua maid',
  'শিক্ষক': 'teacher tutor master', 'কোরআন': 'quran koran',
  'দারোয়ান': 'daroyan guard', 'ড্রেন': 'drain dren',
  'রাইড': 'ride', 'সিএনজি': 'cng', 'ভ্যান': 'van', 'ট্রাক': 'truck',
  'অ্যাম্বুলেন্স': 'ambulance', 'হোটেল': 'hotel', 'মুদি': 'mudi grocery',
  'বেকারি': 'bakery bekari', 'খাবার': 'khabar food',
};

final Map<String, String> _dictionary = {
  for (final e in _words.entries)
    for (final typed in e.value.split(' ')) _sound(typed): e.key,
};
