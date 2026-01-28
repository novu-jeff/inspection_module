import 'package:geolocator/geolocator.dart';

class GeolocationService {
  static Future<Position> getCurrentPosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check service
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Location service disabled.');
    }

    // Check permission
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permission denied.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error(
          'Location permission permanently denied. Enable in settings.');
    }

    // USE GPS-ONLY, OFFLINE-SAFE MODE
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high, // forces GPS chip
      timeLimit: Duration(seconds: 12), // prevents freezing
    );
  }
}
