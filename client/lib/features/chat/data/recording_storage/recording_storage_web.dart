import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:cross_file_web/cross_file_web.dart';

import 'recording_storage_exception.dart';

Future<String> createRecordingPath() async {
  return 'mindcare-${DateTime.now().microsecondsSinceEpoch}.wav';
}

Future<Uint8List> readRecording(String path) {
  return _recording(path).readAsBytes().catchError(
    (Object error) => throw const RecordingStorageException(),
  );
}

Future<void> discardRecording(String path) {
  return _recording(path).dispose().catchError(
    (Object error) => throw const RecordingStorageException(),
  );
}

ScopedStorageXFile _recording(String path) {
  return ScopedStorageXFile.fromCreationParams(
    WebScopedStorageXFileCreationParams.fromObjectUrl(objectUrl: path),
  );
}
