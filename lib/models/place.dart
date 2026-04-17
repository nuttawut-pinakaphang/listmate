class Place {
  final dynamic id;
  final String name;
  final double latitude;
  final double longitude;

  Place({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  factory Place.fromGoogleJson(Map<String, dynamic> json) {
    return Place(
      id: json['place_id'], 
      name: json['name'] ?? 'ไม่มีชื่อ',
      latitude: json['geometry']['location']['lat'],
      longitude: json['geometry']['location']['lng'],
    );
  }
}