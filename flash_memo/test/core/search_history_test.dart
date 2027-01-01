import 'package:flash_memo/data/repositories/search_history_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SearchHistoryRepository.isValidKeyword', () {
    test('过短关键词被拒绝', () {
      expect(SearchHistoryRepository.isValidKeyword(''), isFalse);
      expect(SearchHistoryRepository.isValidKeyword('a'), isFalse);
      expect(SearchHistoryRepository.isValidKeyword('  a  '), isFalse);
    });

    test('纯数字、纯标点被拒绝', () {
      expect(SearchHistoryRepository.isValidKeyword('12'), isFalse);
      expect(SearchHistoryRepository.isValidKeyword('12 34'), isFalse);
      expect(SearchHistoryRepository.isValidKeyword('--'), isFalse);
      expect(SearchHistoryRepository.isValidKeyword('...'), isFalse);
    });

    test('字母组成且长度达标的输入被接受', () {
      expect(SearchHistoryRepository.isValidKeyword('go'), isTrue);
      expect(SearchHistoryRepository.isValidKeyword('apple'), isTrue);
      expect(SearchHistoryRepository.isValidKeyword('  break up  '), isTrue);
    });

    test('至少包含两个字母/汉字字符', () {
      expect(SearchHistoryRepository.isValidKeyword('a1'), isFalse);
      expect(SearchHistoryRepository.isValidKeyword('ab1'), isTrue);
      expect(SearchHistoryRepository.isValidKeyword('你好'), isTrue);
    });
  });
}
