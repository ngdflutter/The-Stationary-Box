import 'dart:async';

import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Bottom sheet for sharing a product: a preview of the product, its link
/// with a working Copy button, and a Share button that opens the phone's
/// share menu (WhatsApp, Messages, etc.).
class ProductShareSheet extends StatefulWidget {
  final String name;
  final String price;
  final String? imageUrl;
  final String link;

  /// Opens the system share menu. Tests pass a fake.
  final Future<void> Function(String text) onShare;

  const ProductShareSheet({
    Key? key,
    required this.name,
    required this.price,
    required this.link,
    required this.onShare,
    this.imageUrl,
  }) : super(key: key);

  static Future<void> show(
    BuildContext context, {
    required String name,
    required String price,
    required String link,
    required Future<void> Function(String text) onShare,
    String? imageUrl,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProductShareSheet(
        name: name,
        price: price,
        link: link,
        imageUrl: imageUrl,
        onShare: onShare,
      ),
    );
  }

  @override
  State<ProductShareSheet> createState() => _ProductShareSheetState();
}

class _ProductShareSheetState extends State<ProductShareSheet> {
  bool _copied = false;
  bool _sharing = false;
  Timer? _copiedTimer;

  bool get _hasLink => widget.link.trim().isNotEmpty;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.link));
    if (!mounted) return;
    HapticFeedback.lightImpact();
    setState(() => _copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final text = widget.name.trim().isEmpty
          ? widget.link
          : '${widget.name.trim()}\n${widget.link}';
      await widget.onShare(text);
    } catch (e) {
      debugPrint('Share failed: $e');
      if (mounted) {
        ToastComponent.showDialog(
            'Could not open sharing. Please copy the link instead.', context);
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withOpacity(.15),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Share this product',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.accent_color,
                  ),
                ),
              ),
              Material(
                color: MyTheme.soft_accent_color,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Icon(Icons.close_rounded,
                        size: 20, color: MyTheme.accent_color),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildPreview(),
          const SizedBox(height: 16),
          if (_hasLink) _buildLinkField() else _buildNoLink(),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _hasLink && !_sharing ? _share : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: MyTheme.accent_color,
                foregroundColor: Colors.white,
                disabledBackgroundColor: MyTheme.accent_color.withOpacity(.3),
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              icon: _sharing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.ios_share_rounded, size: 20),
              label: const Text(
                'Share via apps',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xfff4f6fb),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 64,
              height: 64,
              color: Colors.white,
              child: (widget.imageUrl ?? '').isEmpty
                  ? Icon(Icons.image_outlined, color: MyTheme.medium_grey)
                  : AppNetworkImage(
                      placeholder: 'assets/placeholder.png',
                      image: widget.imageUrl!,
                      fit: BoxFit.contain,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: MyTheme.font_grey,
                    height: 1.25,
                  ),
                ),
                if (widget.price.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.price,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: MyTheme.accent_color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkField() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.15)),
      ),
      child: Row(
        children: [
          Icon(Icons.link_rounded, size: 20, color: MyTheme.medium_grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.link,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: MyTheme.medium_grey),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: TextButton.icon(
              key: ValueKey(_copied),
              onPressed: _copy,
              style: TextButton.styleFrom(
                backgroundColor: _copied
                    ? const Color(0xffe6f4ea)
                    : MyTheme.soft_accent_color,
                foregroundColor:
                    _copied ? const Color(0xff1e8e3e) : MyTheme.accent_color,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: Icon(
                  _copied ? Icons.check_rounded : Icons.copy_rounded,
                  size: 17),
              label: Text(
                _copied ? 'Copied' : 'Copy',
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoLink() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xfffff4e5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Text(
        'This product has no share link yet.',
        style: TextStyle(fontSize: 13, color: Color(0xff8a5a00)),
      ),
    );
  }
}
