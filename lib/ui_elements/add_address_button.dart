import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:flutter/material.dart';

/// White "Add a new address" button with a navy outline, used on the
/// checkout Address screen and the Address book.
class AddAddressButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const AddAddressButton({Key? key, required this.onPressed})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(Icons.add_location_alt_outlined,
            size: 22, color: MyTheme.accent_color),
        label: const Text(
          'Add a new address',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: MyTheme.accent_color,
          side: BorderSide(color: MyTheme.accent_color.withOpacity(.3)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}
