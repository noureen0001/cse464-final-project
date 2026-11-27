import 'package:cloud_firestore/cloud_firestore.dart';

class EventModel {
  EventModel(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;
  String get title => data['title'] ?? '';
  String get category => data['category'] ?? 'Social';
  String get venue => data['venue'] ?? '';
  String get organizerId => data['organizerId'] ?? '';
  String get organizerName => data['organizerName'] ?? '';
  String get status => data['status'] ?? 'active';
  String get description => data['description'] ?? '';
  int get capacity => (data['capacity'] ?? 0) as int;
  int get goingCount => (data['goingCount'] ?? 0) as int;
  int get waitingCount => (data['waitingCount'] ?? 0) as int;
  DateTime get startAt => _date(data['startAt']);
  DateTime get endAt => _date(data['endAt']);
  static DateTime _date(dynamic value) =>
      value is Timestamp ? value.toDate() : DateTime.now();
  factory EventModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      EventModel(doc.id, doc.data() ?? {});
}

class AttendeeModel {
  AttendeeModel(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;
  String get name => data['userName'] ?? 'Student';
  String get state => data['state'] ?? '';
  int get waitPosition => (data['waitPosition'] ?? 0) as int;
  bool get checkedIn => data['checkedIn'] ?? false;
  factory AttendeeModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      AttendeeModel(doc.id, doc.data() ?? {});
}
