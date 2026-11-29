import 'auth_service.dart';
import 'timetable_api.dart';

/// Mobile service composition root. The default origin is HTTPS-only;
/// initialization fails if the host does not provide HTTPS service.
class HzuServiceFactory {
  HzuServiceFactory({Uri? apiBaseUri, HzuTimetableApi? timetableApi})
    : apiBaseUri =
          apiBaseUri ?? Uri(scheme: 'https', host: 'jwglxt.hzxy.edu.cn'),
      _timetableApiOverride = timetableApi;

  final Uri apiBaseUri;
  final HzuTimetableApi? _timetableApiOverride;

  CampusAuthService createAuthService() => const CampusAuthService();

  HzuTimetableApi createTimetableApi() =>
      _timetableApiOverride ?? HzuTimetableApi(baseUri: apiBaseUri);
}
