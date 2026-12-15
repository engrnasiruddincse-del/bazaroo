import '../models/post.dart';
import '../models/seller.dart';
import 'mock_images.dart';
import 'mock_sellers.dart';

Seller? _byName(String name) =>
    mockSellers.where((s) => s.name == name).firstOrNull;

/// DEMO posts written by the demo sellers.
List<Post> seedPosts() {
  final now = DateTime.now();
  Post p(String id, String sellerId, PostType type, int hoursAgo, int likes,
      String text,
      {String image = '', String? productId, List<(String, String)> comments = const []}) {
    final s = mockSellers.firstWhere((s) => s.id == sellerId);
    final at = now.subtract(Duration(hours: hoursAgo));
    return Post(
      id: id,
      authorId: s.id,
      authorName: s.name,
      authorAvatar: s.avatarUrl,
      area: s.area,
      district: s.district,
      type: type,
      text: text,
      image: image,
      productId: productId,
      likes: likes,
      createdAt: at,
      comments: [
        for (final (i, c) in comments.indexed)
          PostComment(
            id: '${id}_c$i',
            authorName: c.$1,
            authorId: _byName(c.$1)?.id,
            authorAvatar: _byName(c.$1)?.avatarUrl ?? '',
            text: c.$2,
            createdAt: at.add(Duration(minutes: 12 * (i + 1))),
          ),
      ],
    );
  }

  return [
    p('w1', 's1', PostType.advice, 1, 24,
        'শীতের সবজিতে সকালে পানি দিন, বিকালে নয়। রাতে পাতা ভেজা থাকলে ছত্রাক দ্রুত ছড়ায়।',
        image: Img.vegetables,
        comments: [('ফাতেমা বেগম', 'খুব কাজের কথা, ধন্যবাদ ভাই।')]),
    p('w2', 's2', PostType.need, 3, 9,
        'পিঠার জন্য ১০ কেজি খাঁটি খেজুরের গুড় লাগবে। বছিলার আশেপাশে কারো কাছে থাকলে জানাবেন।',
        comments: [('আব্দুল জব্বার', 'আমার পরিচিত একজনের কাছে আছে, ইনবক্স করুন।')]),
    p('w3', 's3', PostType.question, 6, 13,
        'সোনালি মুরগির বাচ্চা শীতে কত তাপমাত্রায় রাখেন? অভিজ্ঞ কেউ থাকলে বলবেন।',
        image: Img.chicken),
    p('w4', 's7', PostType.general, 11, 31,
        'শ্রীমঙ্গলে আজ প্রথম কুয়াশা। চায়ের বাগান এই সময়েই সবচেয়ে সুন্দর।'),
    p('w5', 's9', PostType.question, 20, 5,
        'মিরপুরে ভালো এসি মেকানিক কে আছেন? গরম আসার আগেই সার্ভিস করাতে চাই।',
        comments: [('করিম পোল্ট্রি ফার্ম', 'অ্যাপের "সেবা" পাতায় দেখতে পারেন।')]),
    p('w6', 's5', PostType.advice, 30, 42,
        'আম গাছে মুকুল আসার আগে সার দেওয়া শেষ করুন। মুকুল ফোটার সময় কীটনাশক দেবেন না, মৌমাছি মারা যায়।',
        image: Img.mango),
    p('w11', 's15', PostType.need, 5, 4,
        'দোকানের জন্য প্রতিদিন ২০ ডজন দেশি ডিম লাগবে। নিয়মিত দিতে পারবেন এমন কেউ থাকলে কল করুন।'),
    p('w12', 's13', PostType.need, 26, 3,
        'গরুর জন্য ১০ মণ শুকনা খড় লাগবে। দাম জানাবেন।'),
    p('w7', 's1', PostType.general, 50, 18,
        'আজকের টমেটো। ভোরে তোলা, দুপুরের মধ্যে বাজারে।', image: Img.tomato),
    p('w8', 's1', PostType.general, 98, 27,
        'এ বছর লাল শাকের ফলন ভালো হয়েছে, আলহামদুলিল্লাহ।', image: Img.greens),
    p('w9', 's2', PostType.general, 54, 36,
        'শীত মানেই পিঠা! আজ সারাদিন পিঠা বানালাম।', image: Img.pitha),
    p('w10', 's4', PostType.advice, 72, 22,
        'ইলিশ কেনার সময় চোখ আর কানকো দেখুন। চোখ উজ্জ্বল আর কানকো লাল হলে মাছ টাটকা।',
        image: Img.fish),
  ];
}
