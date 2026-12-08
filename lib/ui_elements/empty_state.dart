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
  }) : super(key: key);

  final String title;
  final String? subtitle;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 9.w : 16.w;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 18.w : 28.w,
              height: compact ? 18.w : 28.w,
              decoration: BoxDecoration(
                color: MyTheme.soft_accent_color,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: iconSize, color: MyTheme.accent_color),
            ),
            SizedBox(height: compact ? 1.5.h : 2.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: MyTheme.font_grey,
                fontSize: compact ? 15.sp : 17.sp,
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
                  fontSize: compact ? 12.5.sp : 13.5.sp,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
