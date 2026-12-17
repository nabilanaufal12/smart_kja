import 'csv_exporter_stub.dart' if (dart.library.io) 'csv_exporter_io.dart';

/// Saves [content] as a UTF-8 BOM CSV file named [filename].
/// Returns the saved file path on IO platforms, or `null` on web.
Future<String?> saveCsvFile(String filename, String content) {
  return saveCsvFileImpl(filename, content);
}
