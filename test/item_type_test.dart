import 'package:flutter_test/flutter_test.dart';
import 'package:root_notes/DataBase/item.dart';

void main() {
  group('ItemType Helper Tests', () {
    test('buildFileType creates correct format', () {
      final fileType = ItemType.buildFileType(5);
      expect(fileType, 'File w?=1 p?=5');
    });

    test('isMainFolder identifies main folders correctly', () {
      expect(ItemType.isMainFolder('MainFolder'), true);
      expect(ItemType.isMainFolder('File w?=1 p?=5'), false);
      expect(ItemType.isMainFolder('SomethingElse'), false);
    });

    test('isFile identifies files correctly', () {
      expect(ItemType.isFile('File w?=1 p?=5'), true);
      expect(ItemType.isFile('File w?=1 p?=123'), true);
      expect(ItemType.isFile('MainFolder'), false);
      expect(ItemType.isFile('SomethingElse'), false);
    });

    test('extractParentId parses parent ID correctly', () {
      expect(ItemType.extractParentId('File w?=1 p?=5'), 5);
      expect(ItemType.extractParentId('File w?=1 p?=123'), 123);
      expect(ItemType.extractParentId('File w?=1 p?=0'), 0);
    });

    test('extractParentId returns null for invalid formats', () {
      expect(ItemType.extractParentId('MainFolder'), null);
      expect(ItemType.extractParentId('File'), null);
      expect(ItemType.extractParentId('SomethingElse'), null);
      expect(ItemType.extractParentId('File w?=1'), null);
    });

    test('extractParentId handles edge cases', () {
      // Multiple digit IDs
      expect(ItemType.extractParentId('File w?=1 p?=999999'), 999999);
    });
  });
}
