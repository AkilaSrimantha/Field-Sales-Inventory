class OutletEntity {
  const OutletEntity({
    required this.id,
    required this.code,
    required this.name,
    this.ownerName,
    this.phone,
    required this.address,
    this.city,
    this.routeName,
    this.latitude,
    this.longitude,
  });

  final int id;
  final String code;
  final String name;
  final String? ownerName;
  final String? phone;
  final String address;
  final String? city;
  final String? routeName;
  final double? latitude;
  final double? longitude;
}
