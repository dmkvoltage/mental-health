import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'recording_storage_exception.dart';

Future<String> createRecordingPath() async {
  try {
    final directory = await getTemporaryDirectory();
    final separator = Platform.pathSeparator;
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    return '${directory.path}${separator}mindcare-$timestamp.wav';
  } on FileSystemException {
    throw const RecordingStorageException();
  }
}

Future<Uint8List> readRecording(String path) async {
  try {
    return await File(path).readAsBytes();
  } on FileSystemException {
    throw const RecordingStorageException();
  }
}

Future<void> discardRecording(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  } on FileSystemException {
    throw const RecordingStorageException();
  }
}
