import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../my_theme.dart';
import 'main.dart';

/// The one support number, used for calls and WhatsApp.
class SupportContact {
  SupportContact._();

  static const String phone = '+919099003535';
  static const String displayPhone = '+91 90990 03535';
  static const String hoursLabel = 'Monday to Saturday · 11 AM – 7 PM';

  /// Support hours: Monday–Saturday, 11:00–19:00 (phone's local time).
  static bool isOpen(DateTime now) =>
      now.weekday != DateTime.sunday && now.hour >= 11 && now.hour < 19;

  static Uri callUri() => Uri(scheme: 'tel', path: phone);

  static Uri whatsAppUri() => Uri.https('wa.me', '/${phone.substring(1)}',
      {'text': 'Hello, I need help with my Stationery Box account.'});
}

class ContactUsScreen extends StatefulWidget {
  ContactUsScreen({Key? key, this.from_checkout = false, DateTime? now})
      : now = now,
        super(key: key);
  bool? from_checkout;

  /// Tests pass a fixed time; the app uses the phone's clock.
  final DateTime? now;

  @override
  _ContactUsScreenState createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  static const Color _whatsAppGreen = Color(0xff1fa855);

  void _goBack() {
    if (widget.from_checkout == true) {
      Navigator.pushAndRemoveUntil(
          context, MaterialPageRoute(builder: (_) => Main()), (r) => false);
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _open(Uri uri, String failMessage) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not open $uri: $e');
    }
    if (!opened && mounted) {
      ToastComponent.showDialog(failMessage, context);
    }
  }

  Future<void> _copyNumber() async {
    await Clipboard.setData(
        const ClipboardData(text: SupportContact.displayPhone));
    if (mounted) ToastComponent.showDialog('Number copied', context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.from_checkout != true,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xfff4f6fb),
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: MyTheme.accent_color),
            onPressed: _goBack,
          ),
          title: Text(
            'Contact Us',
            style: TextStyle(
                fontSize: 18,
                color: MyTheme.accent_color,
                fontWeight: FontWeight.w600),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _buildIntroCard(),
            const SizedBox(height: 14),
            _buildNumberCard(),
            const SizedBox(height: 14),
            _buildHelpTopics(),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [MyTheme.accent_color, const Color(0xff2a5aa8)],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.support_agent_rounded,
                color: Colors.white, size: 30),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'We’re here to help',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 6),
                Text(
                  'Questions about an order, payment, your account or a '
                  'product? Call or WhatsApp our support team.',
                  style: TextStyle(
                      color: Color(0xffdbe5f5), fontSize: 13.5, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberCard() {
    final open = SupportContact.isOpen(widget.now ?? DateTime.now());
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Support number',
              style: TextStyle(color: MyTheme.medium_grey, fontSize: 13)),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    SupportContact.displayPhone,
                    style: TextStyle(
                        color: MyTheme.accent_color,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .3),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copy number',
                onPressed: _copyNumber,
                style: IconButton.styleFrom(
                    backgroundColor: MyTheme.soft_accent_color),
                icon: Icon(Icons.copy_rounded,
                    size: 18, color: MyTheme.accent_color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _chip(
                icon: Icons.circle,
                iconSize: 9,
                label: open ? 'Open now' : 'Closed now',
                color: open ? const Color(0xff1e8e3e) : const Color(0xffc0392b),
                background:
                    open ? const Color(0xffe6f4ea) : const Color(0xfffdecea),
              ),
              _chip(
                icon: Icons.schedule_rounded,
                iconSize: 15,
                label: SupportContact.hoursLabel,
                color: MyTheme.accent_color,
                background: MyTheme.soft_accent_color,
              ),
            ],
          ),
          if (!open) ...[
            const SizedBox(height: 10),
            Text(
              'You can still send a WhatsApp message now; we’ll reply '
              'when we’re back.',
              style: TextStyle(
                  color: MyTheme.medium_grey, fontSize: 12.5, height: 1.35),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _actionButton(
                  label: 'Call',
                  icon: Icons.call_rounded,
                  color: MyTheme.accent_color,
                  onTap: () => _open(SupportContact.callUri(),
                      'Could not open the phone app.'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _actionButton(
                  label: 'WhatsApp',
                  icon: Icons.chat_rounded,
                  color: _whatsAppGreen,
                  onTap: () => _open(SupportContact.whatsAppUri(),
                      'Could not open WhatsApp.'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHelpTopics() {
    const topics = [
      (Icons.local_shipping_outlined, 'Orders and delivery'),
      (Icons.payments_outlined, 'Payments and refunds'),
      (Icons.person_outline_rounded, 'Account and sign-in'),
      (Icons.inventory_2_outlined, 'Products and pricing'),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('We can help with',
              style: TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 15,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          for (final topic in topics)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: MyTheme.soft_accent_color,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(topic.$1,
                        size: 19, color: MyTheme.accent_color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(topic.$2,
                        style: TextStyle(
                            color: MyTheme.font_grey, fontSize: 14.5)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip({
    required IconData icon,
    required double iconSize,
    required String label,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label,
                style: TextStyle(
                    color: color, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: Icon(icon, size: 20),
        label: Text(label,
            maxLines: 1,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
  }
}
