import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../models/sermon.dart';

/// Outcome of saving a bundled sermon audio file to the phone's Downloads folder.
enum SaveResult { saved, permissionNeeded, failed }

/// Extracts bundled sermon audio files for offline playback and exports copies
/// to the device's public Downloads folder so users can share them freely.
class AudioFiles extends ChangeNotifier {
  static const MethodChannel _channel = MethodChannel('sermons_almawi/files');

  late Directory _dir;
  final Set<int> _saving = <int>{};
  final Set<int> _savedThisSession = <int>{};

  Future<void> init() async {
    final base = await getApplicationSupportDirectory();
    _dir = Directory('${base.path}/audio');
    if (!await _dir.exists()) {
      await _dir.create(recursive: true);
    }
  }

  bool isSaving(int n) => _saving.contains(n);

  bool wasSaved(int n) => _savedThisSession.contains(n);

  /// Returns a verified local file for [sermon], extracting from APK assets on first use.
  Future<File> ensureLocalFile(Sermon sermon) async {
    final file = File('${_dir.path}/${sermon.fileName}');
    if (await file.exists() && await file.length() == sermon.sizeBytes) {
      return file;
    }

    final ByteData data = await rootBundle.load(sermon.assetPath);
    if (data.lengthInBytes != sermon.sizeBytes) {
      throw StateError(
        'Bundled audio ${sermon.fileName} has ${data.lengthInBytes} bytes, '
        'expected ${sermon.sizeBytes}',
      );
    }

    final tmp = File('${file.path}.tmp');
    await tmp.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    if (await file.exists()) {
      await file.delete();
    }
    await tmp.rename(file.path);
    return file;
  }

  /// Saves a copy of [sermon] to Downloads/خطب الماوي as "<title>.m4a".
  Future<SaveResult> saveToPhone(Sermon sermon) async {
    if (_saving.contains(sermon.n)) return SaveResult.failed;
    _saving.add(sermon.n);
    notifyListeners();
    try {
      final file = await ensureLocalFile(sermon);
      final String? status = await _channel.invokeMethod<String>(
        'saveToDownloads',
        <String, dynamic>{
          'path': file.path,
          'fileName': _safeFileName(sermon),
          'mime': 'audio/mp4',
        },
      );
      if (status == 'permission_needed') return SaveResult.permissionNeeded;
      if (status == 'ok') {
        _savedThisSession.add(sermon.n);
        return SaveResult.saved;
      }
      return SaveResult.failed;
    } catch (_) {
      return SaveResult.failed;
    } finally {
      _saving.remove(sermon.n);
      notifyListeners();
    }
  }

  String _safeFileName(Sermon sermon) {
    var name = sermon.title
        .replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001f]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (name.length > 80) {
      name = name.substring(0, 80).trim();
    }
    if (name.isEmpty) name = 'خطبة ${sermon.n}';
    return '$name.${sermon.ext}';
  }
}
