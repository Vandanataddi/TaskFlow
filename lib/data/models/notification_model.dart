class NotificationModel {
  final String id;
  final String userId;
  final String type;
  final String taskId;
  final String message;
  final bool read;
  final String createdAt;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.taskId,
    required this.message,
    required this.read,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        type: json['type'] as String,
        taskId: json['task_id'] as String,
        message: json['message'] as String,
        read: json['read'] as bool? ?? false,
        createdAt: json['created_at'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'type': type,
        'task_id': taskId,
        'message': message,
        'read': read,
        'created_at': createdAt,
      };

  NotificationModel copyWith({bool? read}) => NotificationModel(
        id: id,
        userId: userId,
        type: type,
        taskId: taskId,
        message: message,
        read: read ?? this.read,
        createdAt: createdAt,
      );
}
