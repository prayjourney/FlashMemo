import 'package:flash_memo/core/utils/csv_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CsvUtils.encode / decode', () {
    test('空字符串解析为空列表', () {
      expect(CsvUtils.decode(''), isEmpty);
      expect(CsvUtils.decode('   '), isEmpty);
    });

    test('编码后再解码保持数据一致', () {
      final rows = [
        ['term', 'phonetic', 'definition', 'example'],
        ['apple', '/ˈæpl/', '苹果', 'I ate an apple.'],
      ];
      final csv = CsvUtils.encode(rows);
      final decoded = CsvUtils.decode(csv);
      expect(decoded.length, 2);
      expect(decoded[0], ['term', 'phonetic', 'definition', 'example']);
      expect(decoded[1][0], 'apple');
      expect(decoded[1][2], '苹果');
    });

    test('包含逗号和换行的字段可正确往返', () {
      final rows = [
        ['term', 'definition'],
        ['break up', '结束, 分手\n打碎'],
      ];
      final decoded = CsvUtils.decode(CsvUtils.encode(rows));
      expect(decoded[1][1], '结束, 分手\n打碎');
    });
  });

  group('CsvUtils.parseWordImport', () {
    test('自动跳过表头并解析各行', () {
      const csv = 'term,phonetic,definition,example\n'
          'apple,/æpl/,苹果,I ate an apple.\n'
          'book,/bʊk/,书,Read a book.';
      final result = CsvUtils.parseWordImport(csv);
      expect(result.length, 2);
      expect(result[0]['term'], 'apple');
      expect(result[0]['definition'], '苹果');
      expect(result[1]['term'], 'book');
    });

    test('兼容无表头 CSV 与缺失列', () {
      const csv = 'alpha,/ælfə/,阿尔法\nbeta';
      final result = CsvUtils.parseWordImport(csv);
      expect(result.length, 2);
      expect(result[0]['term'], 'alpha');
      expect(result[0]['example'], '');
      expect(result[1]['term'], 'beta');
      expect(result[1]['phonetic'], '');
      expect(result[1]['definition'], '');
    });

    test('过滤空行与空单词行', () {
      const csv = 'term,definition\n\napple,苹果\n   ,空\nbanana,香蕉\n';
      final result = CsvUtils.parseWordImport(csv);
      expect(result.map((e) => e['term']).toList(), ['apple', 'banana']);
    });

    test('识别中文表头', () {
      const csv = '单词,音标,释义\napple,/æpl/,苹果';
      final result = CsvUtils.parseWordImport(csv);
      expect(result.length, 1);
      expect(result[0]['term'], 'apple');
    });
  });

  group('CsvUtils.encodeWordExport', () {
    test('输出首行表头与单词列', () {
      final csv = CsvUtils.encodeWordExport([
        {
          'term': 'apple',
          'phonetic': '/æpl/',
          'definition': '苹果',
          'example': 'An apple a day.',
        },
        {'term': 'book'},
      ]);
      final decoded = CsvUtils.decode(csv);
      expect(decoded.length, 3);
      expect(decoded[0], ['term', 'phonetic', 'definition', 'example']);
      expect(decoded[1], ['apple', '/æpl/', '苹果', 'An apple a day.']);
      expect(decoded[2], ['book', '', '', '']);
    });
  });
}
