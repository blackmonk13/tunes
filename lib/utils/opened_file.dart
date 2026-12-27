import 'package:flutter/services.dart';

/// A file another app asked Tunes to open.
class OpenedFile {
  const OpenedFile({required this.uri, this.name, this.size, this.path});

  final String uri;
  final String? name;
  final int? size;

  /// Where the file is, when the other app says.
  final String? path;
}

const openedFilesChannel = MethodChannel('tunes/opened_files');

/// The file waiting to be opened, if any. Each one is given out once.
Future<OpenedFile?> takeOpenedFile() async {
  try {
    final file =
        await openedFilesChannel.invokeMapMethod<String, Object?>('takeOpened');
    if (file == null) return null;
    return OpenedFile(
      uri: file['uri']! as String,
      name: file['name'] as String?,
      size: file['size'] as int?,
      path: file['path'] as String?,
    );
  } on MissingPluginException {
    // Only Android hands files over.
    return null;
  }
}
