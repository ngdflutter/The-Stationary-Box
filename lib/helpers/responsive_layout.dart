import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

SliverGridDelegate productGridDelegate() {
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    crossAxisSpacing: 2.w,
    mainAxisSpacing: 2.w,
    // Image height follows the card width, with only a compact info section.
    mainAxisExtent: (45.w + 10.h).clamp(230.0, 340.0).toDouble(),
  );
}
