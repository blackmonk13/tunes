import 'package:flutter/material.dart';
import 'package:tunes/utils/search_text.dart';

/// The letter a name is filed under: its first letter without accents, or '#'
/// when it does not start with one.
String sectionLetter(String name) {
  final folded = foldForSearch(name.trim());
  if (folded.isEmpty) return '#';
  final first = String.fromCharCode(folded.runes.first);
  return RegExp(r'\p{L}', unicode: true).hasMatch(first)
      ? first.toUpperCase()
      : '#';
}

/// A handle beside a long list that drags through it, showing beside the handle
/// what [labelBuilder] gives for the item reached.
///
/// The list must use the controller given to [builder], and its items should
/// all be the same height so that a jump does not lay out everything between.
class FastScroll extends StatefulWidget {
  const FastScroll({
    super.key,
    required this.itemCount,
    required this.builder,
    this.labelBuilder,
  });

  final int itemCount;
  final Widget Function(ScrollController controller) builder;
  final Widget Function(int index)? labelBuilder;

  static const handleKey = ValueKey('fastScrollHandle');
  static const handleHeight = 48.0;

  @override
  State<FastScroll> createState() => _FastScrollState();
}

class _FastScrollState extends State<FastScroll> {
  final _controller = ScrollController();

  /// How far down the list is, from 0 to 1.
  double _fraction = 0;
  bool _long = false;
  bool _dragging = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _follow(ScrollMetrics metrics) {
    if (metrics.axis != Axis.vertical) return;
    // A list of a few screens is quicker to flick through.
    final long = metrics.maxScrollExtent > metrics.viewportDimension * 2;
    final fraction = metrics.maxScrollExtent <= 0
        ? 0.0
        : (metrics.pixels / metrics.maxScrollExtent).clamp(0.0, 1.0);
    if (long == _long && fraction == _fraction) return;
    setState(() {
      _long = long;
      // While dragging, the finger decides where the handle is.
      if (!_dragging) _fraction = fraction;
    });
  }

  void _drag(double delta, double track) {
    if (track <= 0 || !_controller.hasClients) return;
    setState(() => _fraction = (_fraction + delta / track).clamp(0.0, 1.0));
    _controller.jumpTo(_fraction * _controller.position.maxScrollExtent);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final track = constraints.maxHeight - FastScroll.handleHeight;
        final top = track > 0 ? _fraction * track : 0.0;
        final index = (_fraction * (widget.itemCount - 1)).round();

        return Stack(
          children: [
            NotificationListener<ScrollMetricsNotification>(
              onNotification: (notification) {
                _follow(notification.metrics);
                return false;
              },
              child: NotificationListener<ScrollUpdateNotification>(
                onNotification: (notification) {
                  _follow(notification.metrics);
                  return false;
                },
                child: widget.builder(_controller),
              ),
            ),
            if (_long)
              Positioned(
                top: top,
                right: 0,
                child: GestureDetector(
                  key: FastScroll.handleKey,
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (_) => setState(() => _dragging = true),
                  onVerticalDragUpdate: (details) =>
                      _drag(details.delta.dy, track),
                  onVerticalDragEnd: (_) => setState(() => _dragging = false),
                  onVerticalDragCancel: () => setState(() => _dragging = false),
                  child: SizedBox(
                    width: 24,
                    height: FastScroll.handleHeight,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: _dragging ? 10 : 6,
                        decoration: BoxDecoration(
                          color: _dragging ? colors.primary : colors.outline,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (_dragging && widget.labelBuilder != null)
              Positioned(
                top: top,
                right: 40,
                child: Material(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(24),
                  child: SizedBox.square(
                    dimension: 48,
                    child: Center(
                      child: DefaultTextStyle(
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge!
                            .copyWith(color: colors.onPrimary),
                        child: widget.labelBuilder!(index),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
