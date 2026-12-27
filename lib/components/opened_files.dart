import 'package:flutter/material.dart';
import 'package:tunes/utils/opened_file.dart';

/// Calls [onOpened] with each file opened from another app, both the one that
/// started Tunes and those sent to it later.
class OpenedFiles extends StatefulWidget {
  const OpenedFiles({super.key, required this.onOpened, required this.child});

  final Future<void> Function(OpenedFile file) onOpened;
  final Widget child;

  @override
  State<OpenedFiles> createState() => _OpenedFilesState();
}

class _OpenedFilesState extends State<OpenedFiles> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Opening a file brings the app forward, which is when to look for one.
    _lifecycle = AppLifecycleListener(onResume: _take);
    _take();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _take() async {
    final file = await takeOpenedFile();
    if (file != null && mounted) await widget.onOpened(file);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
