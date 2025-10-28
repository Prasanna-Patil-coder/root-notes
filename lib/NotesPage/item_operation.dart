import '../DataBase/item.dart';

class ItemOperation {
  List<Item> relist(List<Item> item) {
    item.sort((Item a, Item b) {
      int A = a.pos;
      int B = b.pos;
      return A > B ? 1 : -1;
    });
    return item;
  }
}
