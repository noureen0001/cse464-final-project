import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/firebase_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this.service);
  final FirebaseService service;
  User? get user => service.auth.currentUser;
  Stream<User?> get authChanges => service.auth.authStateChanges();
  Stream<DocumentSnapshot<Map<String, dynamic>>>? get profile =>
      user == null ? null : service.me(user!.uid).snapshots();
  Future<void> register(String name, String email, String password) =>
      service.register(name, email, password);
  Future<void> login(String email, String password) => service.auth
      .signInWithEmailAndPassword(email: email.trim(), password: password);
  Future<void> logout() => service.auth.signOut();
}

class EventProvider extends ChangeNotifier {
  String search = '', category = 'All', period = 'Upcoming';
  bool agenda = false;
  void setSearch(String value) {
    search = value.toLowerCase().trim();
    notifyListeners();
  }

  void setCategory(String value) {
    category = value;
    notifyListeners();
  }

  void setPeriod(String value) {
    period = value;
    notifyListeners();
  }

  void setAgenda(bool value) {
    agenda = value;
    notifyListeners();
  }

  Stream<List<EventModel>> discover(FirebaseService service) {
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subscription;
    Timer? clock;
    List<EventModel> currentEvents = [];
    late StreamController<List<EventModel>> controller;

    void emitFiltered() {
      final now = DateTime.now();
      final results = currentEvents
          .where((event) => period == 'Upcoming'
              ? event.endAt.isAfter(now)
              : !event.endAt.isAfter(now))
          .where((event) => category == 'All' || event.category == category)
          .where((event) => event.title.toLowerCase().contains(search))
          .toList()
        ..sort((a, b) => a.startAt.compareTo(b.startAt));
      if (!controller.isClosed) controller.add(results);
    }

    controller = StreamController<List<EventModel>>(
      onListen: () {
        subscription = service.events
            .where('status', isEqualTo: 'active')
            .snapshots()
            .listen((snapshot) {
          currentEvents = snapshot.docs.map(EventModel.fromDoc).toList();
          emitFiltered();
        }, onError: controller.addError);
        // Snapshot streams only emit when data changes. Re-evaluate the date
        // filter so events move from Upcoming to Past when their end time passes.
        clock =
            Timer.periodic(const Duration(minutes: 1), (_) => emitFiltered());
      },
      onCancel: () async {
        clock?.cancel();
        await subscription?.cancel();
      },
    );
    return controller.stream;
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> event(
          FirebaseService s, String id) =>
      s.events.doc(id).snapshots();
}

class RsvpProvider extends ChangeNotifier {
  RsvpProvider(this.service);
  final FirebaseService service;
  Future<String> join(EventModel event, String uid, String name) =>
      service.join(event, uid, name);
  Future<void> leave(EventModel event, String uid) => service.leave(event, uid);
  Stream<QuerySnapshot<Map<String, dynamic>>> mine(String uid) =>
      service.me(uid).collection('myEvents').snapshots();
  Stream<QuerySnapshot<Map<String, dynamic>>> attendees(String id) =>
      service.events.doc(id).collection('attendees').snapshots();
  Future<bool> overlaps(
      String uid, DateTime start, DateTime end, String exceptId) async {
    final docs = await service
        .me(uid)
        .collection('myEvents')
        .where('state', isEqualTo: 'going')
        .get();
    for (final doc in docs.docs) {
      if (doc.id == exceptId) continue;
      final ev = await service.events.doc(doc.id).get();
      if (!ev.exists) continue;
      final data = ev.data()!;
      final a = (data['startAt'] as Timestamp).toDate(),
          b = (data['endAt'] as Timestamp).toDate();
      if (start.isBefore(b) && end.isAfter(a)) return true;
    }
    return false;
  }
}

class OrganizerProvider extends ChangeNotifier {
  OrganizerProvider(this.service);
  final FirebaseService service;
  Stream<QuerySnapshot<Map<String, dynamic>>> organizing(String uid) =>
      service.events.where('organizerId', isEqualTo: uid).snapshots();
  Stream<QuerySnapshot<Map<String, dynamic>>> attendees(String id) =>
      service.events.doc(id).collection('attendees').snapshots();
  Future<void> create(Map<String, dynamic> data, String uid) =>
      service.createEvent(data, uid);
  Future<void> cancel(EventModel event) => service.cancel(event);
  Future<void> edit(
          EventModel event, String uid, Map<String, dynamic> changes) =>
      service.editEvent(event, uid, changes);
  Future<void> checkIn(String event, String attendee, bool value) =>
      service.checkIn(event, attendee, value);
}
