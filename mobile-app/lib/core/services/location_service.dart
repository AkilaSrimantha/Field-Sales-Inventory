import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../../data/local/app_database.dart';
import '../utils/uuid_generator.dart';

class LocationService {
  LocationService(this._db);

  final AppDatabase _db;
  StreamSubscription<Position>? _subscription;

  Future<bool> ensurePermissions() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  Future<void> startBackgroundTracking() async {
    if (!await ensurePermissions()) return;
    await _subscription?.cancel();

    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 150,
    );

    _subscription = Geolocator.getPositionStream(locationSettings: settings)
        .listen((position) async {
      await _db.insertGpsLog(
        clientUuid: UuidGenerator.v4(),
        latitude: position.latitude,
        longitude: position.longitude,
        speed: position.speed,
        eventType: 'tracking',
      );
    });
  }

  Future<void> recordOutletCheckIn({
    required int outletId,
    String eventType = 'check_in',
  }) async {
    if (!await ensurePermissions()) return;
    final position = await Geolocator.getCurrentPosition();

    await _db.insertGpsLog(
      clientUuid: UuidGenerator.v4(),
      outletId: outletId,
      latitude: position.latitude,
      longitude: position.longitude,
      speed: position.speed,
      eventType: eventType,
    );
  }

  Future<void> stopTracking() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
