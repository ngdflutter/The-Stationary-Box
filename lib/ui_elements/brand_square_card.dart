import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/screens/brand_products.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

/// Brand tile for the Brands grid: logo on a soft panel, name underneath.
class BrandSquareCard extends StatelessWidget {
  const BrandSquareCard({Key? key, this.id, this.image, this.name})
      : super(key: key);

  final int? id;
  final String? image;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final hasImage = image != null && image!.trim().isNotEmpty;
    final radius = BorderRadius.circular(18);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        border: Border.all(color: const Color(0xffe3e8f2)),
        boxShadow: [
          BoxShadow(
            color: MyTheme.accent_color.withOpacity(.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            FocusScope.of(context).unfocus();
            Navigator.push(context, MaterialPageRoute(builder: (context) {
              return BrandProducts(id: id, brand_name: name);
            }));
          },
          child: Padding(
            padding: EdgeInsets.all(2.w),
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(2.5.w),
                    decoration: BoxDecoration(
                      color: const Color(0xfff6f8fc),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: hasImage
                        ? AppNetworkImage(
                            placeholder: 'assets/placeholder.png',
                            image: AppConfig.BASE_PATH + image!,
                            fit: BoxFit.contain,
                          )
                        : Icon(Icons.sell_outlined,
                            color: MyTheme.accent_color.withOpacity(.5),
                            size: 9.w),
                  ),
                ),
                SizedBox(height: 1.h),
                SizedBox(
                  height: 13.sp * 1.15 * 2 + 2,
                  child: Center(
                    child: Text(
                      name ?? '',
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                      style: TextStyle(
                        color: MyTheme.font_grey,
                        fontSize: 13.sp,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
