import 'dart:convert';
import 'dart:io';

import 'package:active_ecommerce_flutter/data_model/profile_image_update_response.dart';
import 'package:active_ecommerce_flutter/data_model/profile_update_response.dart';
import 'package:active_ecommerce_flutter/helpers/avatar.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/repositories/profile_repository.dart';
import 'package:active_ecommerce_flutter/screens/profile_edit.dart';
import 'package:active_ecommerce_flutter/ui_elements/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_value/shared_value.dart';

class FakePicker extends ImagePicker {
  FakePicker(this.path);
  final String? path;
  final sources = <ImageSource>[];
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    sources.add(source);
    return path == null ? null : XFile(path!);
  }
}

class FakeRepo extends ProfileRepository {
  FakeRepo({this.uploadOk = true});
  final bool uploadOk;
  String? savedName;
  String? uploadedName;
  int uploadedLength = 0;

  @override
  Future<ProfileUpdateResponse> getProfileUpdateResponse(
      String name, String password) async {
    savedName = name;
    return ProfileUpdateResponse(result: true, message: 'Profile updated');
  }

  @override
  Future<ProfileImageUpdateResponse> getProfileImageUpdateResponse(
      String image, String filename) async {
    uploadedName = filename;
    uploadedLength = image.length;
    return uploadOk
        ? ProfileImageUpdateResponse(
            result: true,
            message: 'Image updated',
            path: 'https://example.com/uploads/me.jpg')
        : ProfileImageUpdateResponse(result: false, message: 'Too large');
  }
}

void main() {
  setUpAll(() => SharedValue.wrapApp(const SizedBox()));

  late File photo;
  setUpAll(() async {
    UserAvatar.debugPhotoBuilder = (url, _) => Text('PHOTO $url');
    // The image cache keeps downloaded photos in a temp folder.
    final tmp = Directory.systemTemp.createTempSync().path;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async => tmp);
    photo = File('${Directory.systemTemp.createTempSync().path}/me.jpg')
      // A real 1x1 PNG, so the preview can decode it.
      ..writeAsBytesSync(base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    is_logged_in.$ = true;
    user_name.$ = 'Savan Pipaliya';
    user_phone.$ = '+919876543210';
    user_email.$ = '';
    avatar_original.$ = '';
  });

  Future<void> pump(WidgetTester tester, Widget screen,
      {double width = 360}) async {
    tester.view.physicalSize = Size(width * 3, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ResponsiveSizer(
      builder: (context, o, t) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    ));
    await tester.pump();
  }

  // The upload reads the photo from disk: let real time pass between frames.
  Future<void> settleIo(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> done(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(seconds: 1)); // toast timers
    }
  }

  test('photo links and initials', () {
    expect(avatarImageUrl(''), isNull);
    expect(avatarImageUrl('https://x.com/a.jpg'), 'https://x.com/a.jpg');
    expect(avatarImageUrl('uploads/a.jpg'), endsWith('/uploads/a.jpg'));
    expect(userInitials('Savan Pipaliya'), 'SP');
    expect(userInitials('Pooja'), 'PO');
    expect(userInitials(''), 'U');
  });

  testWidgets('no password fields; name saves and shows everywhere',
      (tester) async {
    final repo = FakeRepo();
    await pump(tester, ProfileEdit(picker: FakePicker(null), repository: repo));
    expect(find.text('Password'), findsNothing);
    expect(find.text('SP'), findsOneWidget); // initials avatar
    expect(find.text('+919876543210'), findsWidgets);

    // Nothing changed: save is off.
    expect(find.text('No changes to save'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Raj  Kumar ');
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump();
    expect(repo.savedName, 'Raj Kumar');
    expect(user_name.$, 'Raj Kumar');
    expect(find.text('RK'), findsOneWidget);
    await done(tester);
  });

  testWidgets('empty name is refused', (tester) async {
    final repo = FakeRepo();
    await pump(tester, ProfileEdit(picker: FakePicker(null), repository: repo));
    await tester.enterText(find.byType(TextField), '  ');
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    expect(find.text('Please enter your name'), findsOneWidget);
    expect(repo.savedName, isNull);
    await done(tester);
  });

  for (final (label, source) in [
    ('Take a photo', ImageSource.camera),
    ('Choose from gallery', ImageSource.gallery),
  ]) {
    testWidgets('$label uploads and the photo replaces the initials',
        (tester) async {
      final picker = FakePicker(photo.path);
      final repo = FakeRepo();
      await pump(tester, ProfileEdit(picker: picker, repository: repo));
      await tester.tap(find.text('Add profile photo'));
      await tester.pumpAndSettle();
      expect(find.text('Take a photo'), findsOneWidget);
      expect(find.text('Choose from gallery'), findsOneWidget);
      await tester.tap(find.text(label));
await settleIo(tester);
      expect(picker.sources, [source]);
      expect(repo.uploadedName, 'me.jpg');
      expect(repo.uploadedLength, greaterThan(0));
      expect(avatar_original.$, 'https://example.com/uploads/me.jpg');
      expect(find.text('PHOTO https://example.com/uploads/me.jpg'),
          findsOneWidget);
      expect(find.text('SP'), findsNothing);
      expect(find.text('Change photo'), findsOneWidget);
      await done(tester);
    });
  }

  testWidgets('failed upload keeps the old avatar', (tester) async {
    final repo = FakeRepo(uploadOk: false);
    await pump(tester,
        ProfileEdit(picker: FakePicker(photo.path), repository: repo));
    await tester.tap(find.text('Add profile photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from gallery'));
    await settleIo(tester);
    expect(avatar_original.$, '');
    expect(find.text('SP'), findsOneWidget);
    await done(tester);
  });

  testWidgets('avatar follows the photo on any screen', (tester) async {
    await pump(tester, const Scaffold(body: Center(child: UserAvatar(size: 64))));
    expect(find.text('SP'), findsOneWidget);
    avatar_original.$ = 'uploads/me.jpg';
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('PHOTO https://'), findsOneWidget);
    expect(find.textContaining('/uploads/me.jpg'), findsOneWidget);
    expect(find.text('SP'), findsNothing);
    avatar_original.$ = '';
    await tester.pump();
    await tester.pump();
    expect(find.text('SP'), findsOneWidget);
    await done(tester);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(
        tester, ProfileEdit(picker: FakePicker(null), repository: FakeRepo()),
        width: 320);
    expect(tester.takeException(), isNull);
    await done(tester);
  });
}
