class RadioStation {
  final int id;
  final String name;
  final String url;

  const RadioStation({
    required this.id,
    required this.name,
    required this.url,
  });

  factory RadioStation.fromJson(Map<String, dynamic> json) => RadioStation(
        id: (json['id'] as num).toInt(),
        name: (json['name'] ?? '').toString(),
        url: (json['url'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'url': url,
      };
}
