import 'json_read.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.body,
    required this.senderName,
    required this.fromCustomer,
    required this.isOwn,
    required this.isRead,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: readInt(json, 'id'),
        body: readString(json, 'body'),
        senderName: readString(json, 'sender_name'),
        fromCustomer: json['from_customer'] == true,
        isOwn: json['is_own'] == true,
        isRead: json['is_read'] == true,
        createdAt: readDateTime(json, 'created_at'),
      );

  final int id;
  final String body;

  /// Customer's full name, or "BROVIAL" for staff.
  final String senderName;
  final bool fromCustomer;
  final bool isOwn;
  final bool isRead;
  final DateTime createdAt;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.isRead,
    required this.createdAt,
    this.body,
    this.link,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: readInt(json, 'id'),
        type: readString(json, 'type'),
        title: readString(json, 'title'),
        isRead: json['is_read'] == true,
        createdAt: readDateTime(json, 'created_at'),
        body: readStringOrNull(json, 'body'),
        link: readStringOrNull(json, 'link'),
      );

  final int id;
  final String type;
  final String title;
  final bool isRead;
  final DateTime createdAt;
  final String? body;

  /// In-app path, e.g. "/angebote/5" or "/anfragen/3/chat".
  final String? link;

  AppNotification read() => AppNotification(
        id: id, type: type, title: title, isRead: true, createdAt: createdAt, body: body, link: link,
      );
}
