/// Remote demo photos (Unsplash). Every image widget has a branded
/// fallback, so a missing photo never breaks the layout.
String unsplash(String id, {int w = 800}) =>
    'https://images.unsplash.com/photo-$id?auto=format&fit=crop&w=$w&q=70';

class Img {
  Img._();
  static final vegetables = unsplash('1540420773420-3366772f4999');
  static final vegetables2 = unsplash('1566385101042-1a0aa0c1268c');
  static final tomato = unsplash('1546094096-0df4bcaaa337');
  static final potato = unsplash('1518977676601-b53f82aba655');
  static final onion = unsplash('1618512496248-a07fe83aa8cb');
  static final pumpkin = unsplash('1570586437263-ab629fccc818');
  static final greens = unsplash('1576045057995-568f588f82fb');
  static final chili = unsplash('1588252303782-cb80119abd6d');
  static final rice = unsplash('1586201375761-83865001e31c');
  static final rice2 = unsplash('1536304993881-ff6e9eefa2a6');
  static final lentils = unsplash('1515543904379-3d757afe72e4');
  static final spices = unsplash('1596040033229-a9821ebd058d');
  static final mango = unsplash('1553279768-865429fa0078');
  static final mango2 = unsplash('1601493700631-2b16ec4b4716');
  static final banana = unsplash('1571771894821-ce9b6c11b08e');
  static final litchi = unsplash('1628689469838-524a4a973b8e');
  static final guava = unsplash('1536511132770-e5058c7e8c46');
  static final watermelon = unsplash('1587049352846-4a222e784d38');
  static final fish = unsplash('1544551763-46a013bb70d5');
  static final fish2 = unsplash('1534043464124-3be32fe000c9');
  static final shrimp = unsplash('1565680018434-b513d5e5fd47');
  static final chicken = unsplash('1548550023-2bdb3c5beed7');
  static final hen = unsplash('1612170153139-6f881ff067e0');
  static final duck = unsplash('1555852095-64e7428df0fa');
  static final eggs = unsplash('1582722872445-44dc5f7e3c8f');
  static final cow = unsplash('1570042225831-d98fa7577f1e');
  static final cow2 = unsplash('1546445317-29f4545e9d53');
  static final goat = unsplash('1524024973431-2ad916746881');
  static final milk = unsplash('1563636619-e9143da7973b');
  static final milk2 = unsplash('1550583724-b2692b85b150');
  static final ghee = unsplash('1631209121750-a9f656d28f0b');
  static final yogurt = unsplash('1488477181946-6428a0291777');
  static final honey = unsplash('1558642452-9d2a7deb7f62');
  static final pitha = unsplash('1601050690597-df0568f70950');
  static final pickle = unsplash('1589135233689-1d8d7c4d0c5d');
  static final sweets = unsplash('1606312619070-d48b4c652a52');
  static final saree = unsplash('1610030469983-98e550d6193c');
  static final clothing = unsplash('1489987707025-afc232f7ea0f');
  static final panjabi = unsplash('1617137968427-85924c800a22');
  static final phone = unsplash('1511707171634-5f897ff02aa9');
  static final headphones = unsplash('1505740420928-5e560c06d30e');
  static final fan = unsplash('1617375407633-acd67aba7864');
  static final sofa = unsplash('1555041469-a586c61ea9bc');
  static final table = unsplash('1524758631624-e2822e304c36');
  static final basket = unsplash('1595408076683-5d0c643e4f11');
  static final pottery = unsplash('1565193566173-7a0ee3dbe261');
  static final nakshi = unsplash('1528396518391-cc6fb6dafa4b');
  static final cosmetics = unsplash('1596462502278-27bfdc403348');
  static final soap = unsplash('1600857544200-b2f666a9a2ec');
  static final grocery = unsplash('1542838132-92c53300491e');
  static final oil = unsplash('1474979266404-7eaacbcd87c5');
  static final bicycle = unsplash('1485965120184-e220f721d03e');
  static final market = unsplash('1488459716781-31db52582fe9');
  static final farmer = unsplash('1500937386664-56d1dfef3854');
  static final field = unsplash('1500382017468-9049fed747ef');

  static String avatar(int n) =>
      'https://i.pravatar.cc/200?img=$n';
}
