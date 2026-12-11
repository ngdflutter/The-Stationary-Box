import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

/// Shown in place of a section's content when its request failed, so the
/// user is never left looking at a loader that will not finish.
///
/// Use [compact] inside a card or a short section; the full version is for a
/// screen's main area.
class LoadErrorView extends StatelessWidget {
  const LoadErrorView({
    Key? key,
    required this.onRetry,
    this.title = 'Couldn’t load this',
    this.message = 'Check your internet connection and try again.',
    this.compact = false,
    this.centered = false,
  }) : super(key: key);

  final VoidCallback onRetry;
  final String title;
  final String message;
  final bool compact;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton.icon(
      onPressed: onRetry,
      icon: const Icon(Icons.refresh_rounded, size: 18),
      label: const Text('Try again'),
      style: OutlinedButton.styleFrom(
        foregroundColor: MyTheme.accent_color,
        side: BorderSide(color: MyTheme.accent_color.withOpacity(.4)),
        padding: EdgeInsets.symmetric(
            horizontal: 5.w, vertical: compact ? .8.h : 1.2.h),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w700),
      ),
    );

    if (compact) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 1.5.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded,
                color: MyTheme.medium_grey, size: 7.w),
            SizedBox(height: .8.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: MyTheme.font_grey,
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 1.h),
            button,
          ],
        ),
      );
    }

    return EmptyState(
      centered: centered,
      icon: Icons.wifi_off_rounded,
      title: title,
      subtitle: message,
      action: button,
    );
  }
}
