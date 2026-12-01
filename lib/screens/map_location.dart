import 'package:flutter/material.dart';

// NOTE: The Google Maps place-picker feature is disabled in this build
// (OtherConfig.USE_GOOGLE_MAP == false), so this screen is never shown.
//
// The original implementation used the `google_maps_place_picker_mb` package,
// which transitively pins Kotlin Gradle plugin 1.4.20. That is rejected by the
// Android Gradle Plugin this machine requires (it only has JDK 21/25, forcing a
// modern AGP that needs Kotlin >= 1.5.20). This lightweight stub keeps the
// MapLocation public API so callers (lib/screens/address.dart) still compile.
//
// To re-enable the map picker: restore this file from the original and re-add
// `google_maps_place_picker_mb` to pubspec.yaml on a toolchain that supports it.
class MapLocation extends StatefulWidget {
  MapLocation({Key? key, this.address}) : super(key: key);
  var address;

  @override
  State<MapLocation> createState() => MapLocationState();
}

class MapLocationState extends State<MapLocation> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Location')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'Map location picker is currently unavailable.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
