import 'package:csv/csv.dart';

/// CSV 工具类
/// 封装 CSV 解析与生成的统一接口
class CsvUtils {
  CsvUtils._();

  static const ListToCsvConverter _listToCsv = ListToCsvConverter();

  /// 统一按 \n 分行解析，兼容 Windows(\r\n) 与 Unix(\n) 换行，
  /// 并关闭数字自动识别，避免纯数字单词/释义被转成 num。
  static const CsvToListConverter _csvToList = CsvToListConverter(
    eol: '\n',
    shouldParseNumbers: false,
  );

  /// 将数据列表转换为 CSV 字符串
  /// [rows] 每行是一个字符串列表，首行建议为表头
  static String encode(List<List<String>> rows) {
    return _listToCsv.convert(rows);
  }

  /// 将 CSV 字符串解析为数据列表
  /// 返回 List<List<dynamic>>，外层为行，内层为列
  static List<List<dynamic>> decode(String csvString) {
    if (csvString.trim().isEmpty) return [];
    final normalized = csvString.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    return _csvToList.convert(normalized);
  }

  /// 解析导入的单词 CSV
  /// 期望格式：term,phonetic,definition,example
  /// 返回 List<Map>，每个 Map 包含 term/phonetic/definition/example
  static List<Map<String, String>> parseWordImport(String csvString) {
    final rows = decode(csvString);
    if (rows.isEmpty) return [];

    final results = <Map<String, String>>[];

    // 检测首行是否为表头
    int startIndex = 0;
    final firstRow = rows.first.map((e) => e.toString().trim().toLowerCase()).toList();
    if (firstRow.contains('term') || firstRow.contains('word') || firstRow.contains('单词')) {
      startIndex = 1;
    }

    for (int i = startIndex; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) continue;

      final term = row.isNotEmpty ? row[0].toString().trim() : '';
      if (term.isEmpty) continue;

      results.add({
        'term': term,
        'phonetic': row.length > 1 ? row[1].toString().trim() : '',
        'definition': row.length > 2 ? row[2].toString().trim() : '',
        'example': row.length > 3 ? row[3].toString().trim() : '',
      });
    }

    return results;
  }

  /// 将单词列表编码为 CSV 字符串
  /// 格式：term,phonetic,definition,example
  static String encodeWordExport(List<Map<String, String?>> words) {
    final rows = <List<String>>[
      ['term', 'phonetic', 'definition', 'example'],
    ];

    for (final word in words) {
      rows.add([
        word['term'] ?? '',
        word['phonetic'] ?? '',
        word['definition'] ?? '',
        word['example'] ?? '',
      ]);
    }

    return encode(rows);
  }
}
