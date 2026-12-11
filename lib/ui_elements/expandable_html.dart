import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';

/// HTML text that is cut to [collapsedHeight] with a "Show more" / "Show less"
/// toggle. The toggle (and the fade) only appear when the text really is
/// taller than the collapsed box; short text is shown in full with no toggle.
class ExpandableHtml extends StatefulWidget {
  final String html;
  final double collapsedHeight;
  final String showMoreLabel;
  final String showLessLabel;
  final String emptyText;

  const ExpandableHtml({
    Key? key,
    required this.html,
    this.collapsedHeight = 110,
    this.showMoreLabel = 'Show more',
    this.showLessLabel = 'Show less',
    this.emptyText = 'No description available.',
  }) : super(key: key);

  @override
  State<ExpandableHtml> createState() => _ExpandableHtmlState();
}

class _ExpandableHtmlState extends State<ExpandableHtml> {
  final GlobalKey _contentKey = GlobalKey();
  bool _expanded = false;
  bool _overflows = false;

  bool get _isEmpty =>
      widget.html.replaceAll(RegExp(r'<[^>]*>|&nbsp;'), '').trim().isEmpty;

  /// Measures the full height of the text (it is laid out unclipped inside
  /// a non-scrolling scroll view) and decides whether a toggle is needed.
  void _measure([Duration? _]) {
    if (!mounted) return;
    final box = _contentKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    // A few pixels of slack so rounding never shows a pointless toggle.
    final overflows = box.size.height > widget.collapsedHeight + 4;
    if (overflows != _overflows) setState(() => _overflows = overflows);
  }

  @override
  void didUpdateWidget(ExpandableHtml oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.html != widget.html) _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    if (_isEmpty) {
      return Text(widget.emptyText,
          style: TextStyle(color: MyTheme.medium_grey, fontSize: 14));
    }

    WidgetsBinding.instance.addPostFrameCallback(_measure);

    final content = NotificationListener<SizeChangedLayoutNotification>(
      // Images inside the description can load later and grow the text.
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback(_measure);
        return false;
      },
      child: SizeChangedLayoutNotifier(
        child: KeyedSubtree(
          key: _contentKey,
          child: Html(
            data: widget.html,
            style: {
              'body': Style(
                margin: Margins.zero,
                padding: HtmlPaddings.zero,
                fontSize: FontSize(14),
                lineHeight: const LineHeight(1.5),
                color: MyTheme.font_grey,
              ),
              'p': Style(margin: Margins.only(bottom: 6)),
            },
          ),
        ),
      ),
    );

    final collapsed = !_expanded;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: collapsed
              ? Stack(
                  children: [
                    ConstrainedBox(
                      constraints:
                          BoxConstraints(maxHeight: widget.collapsedHeight),
                      child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: content,
                      ),
                    ),
                    if (_overflows)
                      // Fades the last line so it is clear there is more.
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 36,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withOpacity(0),
                                  Colors.white,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                )
              : content,
        ),
        if (_overflows)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                foregroundColor: MyTheme.accent_color,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(
                _expanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 20,
              ),
              label: Text(
                _expanded ? widget.showLessLabel : widget.showMoreLabel,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
      ],
    );
  }
}
