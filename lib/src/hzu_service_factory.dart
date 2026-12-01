import 'auth_service.dart';
import 'timetable_api.dart';

/// Composes the CAS login client and timetable API for the observed school flow.
class HzuServiceFactory {
  HzuServiceFactory({Uri? apiBaseUri, HzuTimetableApi? timetableApi})
    : apiBaseUri =
          apiBaseUri ?? CampusAuthService.defaultTeachingBaseUri,
      _timetableApiOverride = timetableApi;

  final Uri apiBaseUri;
  final HzuTimetableApi? _timetableApiOverride;

  CampusAuthService createAuthService() => CampusAuthService();

  HzuTimetableApi createTimetableApi() =>
      _timetableApiOverride ?? HzuTimetableApi(baseUri: apiBaseUri);
}
