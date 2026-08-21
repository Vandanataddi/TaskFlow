class OrganizationModel {
  final String id;
  final String name;
  final String createdAt;

  const OrganizationModel({required this.id, required this.name, required this.createdAt});

  factory OrganizationModel.fromJson(Map<String, dynamic> json) => OrganizationModel(
        id: json['id'] as String,
        name: json['name'] as String,
        createdAt: json['created_at'] as String,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'created_at': createdAt};
}
