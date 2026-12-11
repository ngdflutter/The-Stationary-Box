import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    Key? key,
    required this.title,
    this.subtitle,
    this.icon = Icons.inventory_2_outlined,
    this.compact = false,
    this.centered = false,
    this.action,
  }) : super(key: key);

  final String title;
  final String? subtitle;
  final IconData icon;
  final bool compact;
  final bool centered;

  /// Optional button shown under the text (e.g. "Try again").
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 10.w : 17.w;
    final content = Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 20.w : 30.w,
              height: compact ? 20.w : 30.w,
              decoration: BoxDecoration(
                color: MyTheme.soft_accent_color,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: iconSize, color: MyTheme.accent_color),
            ),
            SizedBox(height: compact ? 1.8.h : 2.2.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: MyTheme.font_grey,
                fontSize: compact ? 16.sp : 18.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (subtitle != null) ...[
              SizedBox(height: 0.8.h),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.medium_grey,
                  fontSize: compact ? 13.5.sp : 14.sp,
                  height: 1.35,
                ),
              ),
            ],
            if (action != null) ...[
              SizedBox(height: 2.2.h),
              action!,
            ],
          ],
        ),
      );

    if (!centered) return Center(child: content);

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : MediaQuery.sizeOf(context).height * .72;
        return SizedBox(
          height: height,
          child: Center(child: content),
        );
      },
    );
  }
}
