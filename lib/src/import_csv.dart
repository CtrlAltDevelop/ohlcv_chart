import 'entity/k_line_entity.dart';

/// Reads candles from CSV, such as the output of `candlesToCsv`.
///
/// The first row names the columns, in any order and any case: `time` (or
/// `date`, `timestamp`), `open`, `high`, `low`, `close`, and optionally
/// `volume` (or `vol`). Other columns are ignored. A time is ISO 8601 or epoch
/// milliseconds (read as UTC); eight digits are read as a `yyyyMMdd` date. Rows
/// are returned in the order given.
///
/// Throws a [FormatException] naming the row when a column is missing or a
/// value cannot be read.
List<KLineEntity> candlesFromCsv(String csv) {
  final rows = _parse(csv.startsWith('\uFEFF') ? csv.substring(1) : csv);
  if (rows.isEmpty) return [];
  final header = [for (final name in rows.first) name.trim().toLowerCase()];

  int column(List<String> names) => header.indexWhere(names.contains);
  int required(List<String> names) {
    final at = column(names);
    if (at < 0) throw FormatException('CSV has no ${names.first} column');
    return at;
  }

  final time = required(['time', 'date', 'timestamp']);
  final open = required(['open']);
  final high = required(['high']);
  final low = required(['low']);
  final close = required(['close']);
  final volume = column(['volume', 'vol']);

  return [
    for (var row = 1; row < rows.length; row++)
      () {
        final cells = rows[row];
        String cell(int at) => at < cells.length ? cells[at].trim() : '';
        Never fail(int at) => throw FormatException(
          'CSV row ${row + 1}: cannot read ${header[at]} "${cell(at)}"',
        );
        double number(int at) {
          final value = double.tryParse(cell(at));
          return value != null && value.isFinite ? value : fail(at);
        }

        // Eight digits are a yyyyMMdd date, not milliseconds into 1970.
        final millis = cell(time).length == 8 ? null : int.tryParse(cell(time));
        final at = millis == null
            ? DateTime.tryParse(cell(time))
            : millis.abs() <= 8640000000000000
            ? DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true)
            : null;
        return KLineEntity.fromCustom(
          dateTime: at ?? fail(time),
          open: number(open),
          high: number(high),
          low: number(low),
          close: number(close),
          vol: volume < 0 || cell(volume).isEmpty ? 0 : number(volume),
        );
      }(),
  ];
}

/// Splits CSV into rows of cells, honouring quotes. Blank lines are dropped.
List<List<String>> _parse(String csv) {
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;

  void endRow() {
    row.add(cell.toString());
    cell.clear();
    if (row.length > 1 || row.first.trim().isNotEmpty) rows.add(row);
    row = <String>[];
  }

  for (var i = 0; i < csv.length; i++) {
    final char = csv[i];
    if (quoted) {
      if (char != '"') {
        cell.write(char);
      } else if (i + 1 < csv.length && csv[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (char == '"') {
      quoted = true;
    } else if (char == ',') {
      row.add(cell.toString());
      cell.clear();
    } else if (char == '\n') {
      endRow();
    } else if (char != '\r') {
      cell.write(char);
    }
  }
  if (quoted) throw const FormatException('CSV ends inside a quoted value');
  if (cell.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}
