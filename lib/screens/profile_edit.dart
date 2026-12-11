import 'dart:convert';
import 'dart:io';

import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/repositories/profile_repository.dart';
import 'package:active_ecommerce_flutter/ui_elements/button_loader.dart';
import 'package:active_ecommerce_flutter/ui_elements/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/app_localizations.dart';

/// Edit Profile: profile photo (camera or gallery) and name. Sign-in is by
/// mobile OTP, so the number is shown but not editable and there is no
/// password to change.
class ProfileEdit extends StatefulWidget {
  const ProfileEdit({Key? key, this.picker, this.repository}) : super(key: key);

  /// For tests.
  final ImagePicker? picker;
  final ProfileRepository? repository;

  @override
  _ProfileEditState createState() => _ProfileEditState();
}

class _ProfileEditState extends State<ProfileEdit> {
  late final TextEditingController _nameController =
      TextEditingController(text: user_name.$.trim());
  late final ImagePicker _picker = widget.picker ?? ImagePicker();
  late final ProfileRepository _repository =
      widget.repository ?? ProfileRepository();

  File? _pendingPhoto; // shown while it uploads
  bool _isUploadingImage = false;
  bool _isSaving = false;
  String? _nameError;

  bool get _nameChanged => _nameController.text.trim() != user_name.$.trim();

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() {
      if (_nameError != null) _nameError = null;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _toast(String message) => ToastComponent.showDialog(message, context,
      gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);

  //-------------------------------------------------------------- photo

  Future<void> _showPhotoOptions() async {
    if (_isUploadingImage) return;
    FocusScope.of(context).unfocus();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _PhotoSourceSheet(),
    );
    if (source != null) await _pickAndUpload(source);
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 82,
        preferredCameraDevice: CameraDevice.front,
      );
    } on PlatformException catch (e) {
      debugPrint('Pick photo failed: ${e.code} ${e.message}');
      if (!mounted) return;
      if (e.code.contains('access_denied')) {
        _showPermissionHelp(source);
      } else {
        _toast(source == ImageSource.camera
            ? 'Could not open the camera.'
            : 'Could not open your photos.');
      }
      return;
    } catch (e) {
      debugPrint('Pick photo failed: $e');
      if (mounted) _toast('Could not open your photos.');
      return;
    }
    if (picked == null || !mounted) return; // cancelled

    final file = File(picked.path);
    setState(() {
      _pendingPhoto = file;
      _isUploadingImage = true;
    });

    dynamic response;
    try {
      final bytes = await file.readAsBytes();
      final name = picked.name.isNotEmpty
          ? picked.name
          : 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      response = await _repository.getProfileImageUpdateResponse(
          base64Encode(bytes), name);
    } catch (e) {
      debugPrint('Profile image upload failed: $e');
    }
    if (!mounted) return;

    final ok = response != null &&
        response.result == true &&
        (response.path ?? '').toString().isNotEmpty;
    if (ok) {
      avatar_original.$ = response.path.toString();
      await avatar_original.save();
    }
    if (!mounted) return;
    setState(() {
      _isUploadingImage = false;
      _pendingPhoto = null;
    });
    _toast(ok
        ? 'Profile photo updated'
        : (response?.message?.toString().isNotEmpty == true
            ? response.message.toString()
            : 'Could not upload the photo. Please try again.'));
  }

  void _showPermissionHelp(ImageSource source) {
    final what = source == ImageSource.camera ? 'camera' : 'photos';
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Allow $what access'),
        content: Text(
            'To set a profile photo, allow The Stationery Box to use your '
            '$what in Settings.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  //-------------------------------------------------------------- name

  Future<void> _save() async {
    final name = _nameController.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) {
      setState(() => _nameError = 'Please enter your name');
      return;
    }
    if (name.length < 2) {
      setState(() => _nameError = 'Name is too short');
      return;
    }
    if (_isSaving || !_nameChanged) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    dynamic response;
    try {
      response = await _repository.getProfileUpdateResponse(name, '');
    } catch (e) {
      debugPrint('Profile update failed: $e');
    }
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (response == null) {
      _toast('Could not update your profile. Please try again.');
      return;
    }
    if (response.result == false) {
      _toast(response.message?.toString().isNotEmpty == true
          ? response.message.toString()
          : 'Could not update your profile. Please try again.');
      return;
    }
    user_name.$ = name;
    await user_name.save();
    if (!mounted) return;
    _nameController.text = name;
    _toast('Profile updated');
    setState(() {});
  }

  //-------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xfff7f8fc),
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: MyTheme.accent_color),
            onPressed: () => Navigator.of(context).pop(true),
          ),
          title: Text(
            AppLocalizations.of(context)!.profile_edit_screen_edit_profile,
            style: TextStyle(
                fontSize: 18,
                color: MyTheme.accent_color,
                fontWeight: FontWeight.w700),
          ),
        ),
        body: is_logged_in.$ != true
            ? Center(
                child: Text(
                  AppLocalizations.of(context)!
                      .profile_edit_screen_login_warning,
                  style: TextStyle(color: MyTheme.font_grey),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  _buildPhotoCard(),
                  const SizedBox(height: 14),
                  _buildDetailsCard(),
                ],
              ),
        bottomNavigationBar: is_logged_in.$ != true ? null : _buildSaveBar(),
      ),
    );
  }

  BoxDecoration get _card => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.08)),
      );

  Widget _buildPhotoCard() {
    final hasPhoto = avatar_original.of(context).trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
      decoration: _card,
      child: Column(
        children: [
          GestureDetector(
            onTap: _showPhotoOptions,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                UserAvatar(
                  size: 112,
                  shadow: true,
                  localFile: _pendingPhoto,
                  border: Border.all(color: Colors.white, width: 4),
                ),
                if (_isUploadingImage)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(.4),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const ButtonLoader(size: 28),
                    ),
                  ),
                Positioned(
                  right: 0,
                  bottom: 2,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: MyTheme.accent_color,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Icon(Icons.photo_camera_rounded,
                        color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            user_name.of(context).trim().isEmpty
                ? 'Your profile'
                : user_name.of(context).trim(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: MyTheme.font_grey,
                fontSize: 19,
                fontWeight: FontWeight.w800),
          ),
          if (user_phone.$.trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(user_phone.$.trim(),
                style: TextStyle(color: MyTheme.medium_grey, fontSize: 13.5)),
          ],
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _isUploadingImage ? null : _showPhotoOptions,
            style: TextButton.styleFrom(
              foregroundColor: MyTheme.accent_color,
              backgroundColor: MyTheme.soft_accent_color,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            icon: Icon(
                hasPhoto ? Icons.edit_rounded : Icons.add_a_photo_outlined,
                size: 18),
            label: Text(
              _isUploadingImage
                  ? 'Uploading photo…'
                  : hasPhoto
                      ? 'Change photo'
                      : 'Add profile photo',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard() {
    final phone = user_phone.$.trim();
    final email = user_email.$.trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: _card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Personal details',
              style: TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          _label('Full name'),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            maxLength: 60,
            onSubmitted: (_) => _save(),
            style: TextStyle(color: MyTheme.font_grey, fontSize: 15),
            decoration: _inputDecoration(
              icon: Icons.person_outline_rounded,
              hint: 'Enter your name',
            ).copyWith(errorText: _nameError, counterText: ''),
          ),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 16),
            _label('Mobile number'),
            _readOnlyField(Icons.phone_iphone_rounded, phone),
            const SizedBox(height: 6),
            Text('Used to sign in with OTP. It can\'t be changed here.',
                style: TextStyle(color: MyTheme.medium_grey, fontSize: 12)),
          ],
          if (email.isNotEmpty) ...[
            const SizedBox(height: 16),
            _label('Email'),
            _readOnlyField(Icons.mail_outline_rounded, email),
          ],
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(text,
            style: TextStyle(
                color: MyTheme.accent_color,
                fontSize: 13.5,
                fontWeight: FontWeight.w700)),
      );

  InputDecoration _inputDecoration(
      {required IconData icon, required String hint}) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: MyTheme.medium_grey, fontSize: 14),
      prefixIcon: Icon(icon, color: MyTheme.accent_color, size: 21),
      filled: true,
      fillColor: const Color(0xfff7f8fc),
      contentPadding: const EdgeInsets.symmetric(vertical: 15),
      enabledBorder: border(MyTheme.accent_color.withOpacity(.12)),
      focusedBorder: border(MyTheme.accent_color, 1.4),
      errorBorder: border(const Color(0xffc0392b)),
      focusedErrorBorder: border(const Color(0xffc0392b), 1.4),
    );
  }

  Widget _readOnlyField(IconData icon, String value) => Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xfff1f3f8),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: MyTheme.medium_grey, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: MyTheme.font_grey, fontSize: 15)),
            ),
            Icon(Icons.lock_outline_rounded,
                color: MyTheme.medium_grey, size: 17),
          ],
        ),
      );

  Widget _buildSaveBar() {
    final enabled = _nameChanged && !_isSaving;
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SizedBox(
        height: 52,
        width: double.infinity,
        child: ElevatedButton(
          onPressed: enabled ? _save : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: MyTheme.accent_color,
            foregroundColor: Colors.white,
            disabledBackgroundColor: MyTheme.accent_color.withOpacity(.35),
            disabledForegroundColor: Colors.white,
            elevation: 0,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: _isSaving
              ? const ButtonLoader(size: 22)
              : Text(_nameChanged ? 'Save changes' : 'No changes to save',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

/// Bottom sheet: Take a photo / Choose from gallery.
class _PhotoSourceSheet extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget option(IconData icon, String title, String subtitle,
            ImageSource source) =>
        Material(
          color: const Color(0xfff7f8fc),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.pop(context, source),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: MyTheme.soft_accent_color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: MyTheme.accent_color, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 15,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(subtitle,
                            style: TextStyle(
                                color: MyTheme.medium_grey, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: MyTheme.medium_grey),
                ],
              ),
            ),
          ),
        );

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
          18, 10, 18, 18 + MediaQuery.of(context).padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xffd5dae5),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Profile photo',
              style: TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Choose how to add your photo',
              style: TextStyle(color: MyTheme.medium_grey, fontSize: 13)),
          const SizedBox(height: 16),
          option(Icons.photo_camera_outlined, 'Take a photo',
              'Use your camera', ImageSource.camera),
          const SizedBox(height: 10),
          option(Icons.photo_library_outlined, 'Choose from gallery',
              'Pick a photo from your phone', ImageSource.gallery),
        ],
      ),
    );
  }
}
