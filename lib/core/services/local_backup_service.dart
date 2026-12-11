import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/damchin_database.dart';

class LocalBackupService {
  final DamchinDatabase _db;
  const LocalBackupService(this._db);

  Future<File> exportLocalJsonBackup({bool openShareSheet = true}) async {
    final jsonString = await _db.exportAllToJsonString();
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(p.join(dir.path, 'damchin_backup_$stamp.json'));
    await file.writeAsString(jsonString);

    if (openShareSheet) {
      await Share.shareXFiles([XFile(file.path)], text: 'Damchin Local Backup');
    }
    return file;
  }

  Future<bool> pickAndRestoreJsonBackup() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final filePath = picked?.files.single.path;
    if (filePath == null) return false;

    final raw = await File(filePath).readAsString();
    await _db.restoreFromJsonString(raw);
    return true;
  }
}
