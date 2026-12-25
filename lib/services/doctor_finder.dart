import 'package:url_launcher/url_launcher.dart';

/// Opens Google Maps (app or browser) with a search for nearby skin doctors.
/// Maps uses the phone's location, so the app itself needs no GPS permission.
class DoctorFinder {
  static Future<bool> searchNearby(String query) {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> dermatologists() =>
      searchNearby('dermatologist near me');

  static Future<bool> skinHospitals() =>
      searchNearby('skin specialist hospital near me');
}
