import 'package:url_launcher/url_launcher.dart';

import '../models/pickup_point.dart';

class PickupDirectionsService {
  /// Try the phone's native map app first, then a browser-based directions link.
  Future<bool> open(PickupPoint point) async {
    final coordinates = '${point.lat},${point.lng}';
    final query = Uri.encodeComponent('$coordinates(${point.name})');
    final geo = Uri.parse('geo:$coordinates?q=$query');

    try {
      if (await launchUrl(geo, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (_) {
      // No app handles geo: on this device; try the web fallback.
    }

    final web = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': coordinates,
    });
    try {
      return await launchUrl(web, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
