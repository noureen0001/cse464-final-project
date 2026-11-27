import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/models.dart';

class FirebaseService {
  FirebaseFirestore get db => FirebaseFirestore.instance;
  FirebaseAuth get auth => FirebaseAuth.instance;
  CollectionReference<Map<String, dynamic>> get events =>
      db.collection('events');
  DocumentReference<Map<String, dynamic>> me(String uid) =>
      db.collection('users').doc(uid);

  Future<void> register(String name, String email, String password) async {
    final result = await auth.createUserWithEmailAndPassword(
        email: email, password: password);
    await me(result.user!.uid).set({
      'name': name.trim(),
      'email': email.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'attendedCount': 0
    });
  }

  Future<void> createEvent(Map<String, dynamic> data, String uid) async {
    if ((data['capacity'] as int) > 200) {
      throw Exception('Capacity cannot exceed 200 for this academic app.');
    }
    final ref = events.doc();
    final batch = db.batch();
    batch.set(ref, {
      ...data,
      'organizerId': uid,
      'goingCount': 0,
      'waitingCount': 0,
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp()
    });
    batch.set(me(uid).collection('myEvents').doc(ref.id), {
      'title': data['title'],
      'startAt': data['startAt'],
      'state': 'organizing'
    });
    await batch.commit();
  }

  /// All attendee and counter writes happen atomically. Sequential wait positions
  /// make admission order explicit and straightforward to maintain.
  Future<String> join(EventModel event, String uid, String name) async {
    final eventRef = events.doc(event.id),
        attendeeRef = events.doc(event.id).collection('attendees').doc(uid);
    final myRef = me(uid).collection('myEvents').doc(event.id);
    return db.runTransaction((tx) async {
      final ev = await tx.get(eventRef), old = await tx.get(attendeeRef);
      if (!ev.exists) throw Exception('This event no longer exists.');
      final d = ev.data()!;
      if (old.exists)
        throw Exception('You already have an RSVP for this event.');
      if (d['status'] != 'active' ||
          (d['endAt'] as Timestamp).toDate().isBefore(DateTime.now()))
        throw Exception('This event has ended or was cancelled.');
      final going = (d['goingCount'] as num).toInt(),
          capacity = (d['capacity'] as num).toInt();
      final waiting = (d['waitingCount'] as num).toInt();
      if (going + waiting >= 200) {
        throw Exception('This event has reached its 200-person RSVP limit.');
      }
      final state = going < capacity ? 'going' : 'waiting';
      tx.set(attendeeRef, {
        'userName': name,
        'state': state,
        if (state == 'waiting') 'waitPosition': waiting + 1,
        'joinedAt': FieldValue.serverTimestamp(),
        'checkedIn': false,
        'checkedInAt': null
      });
      tx.set(myRef,
          {'title': d['title'], 'startAt': d['startAt'], 'state': state});
      tx.update(eventRef, {
        'goingCount': going + (state == 'going' ? 1 : 0),
        'waitingCount': waiting + (state == 'waiting' ? 1 : 0)
      });
      return state;
    });
  }

  Future<void> leave(EventModel event, String uid) async {
    final eventRef = events.doc(event.id),
        attendeeCol = events.doc(event.id).collection('attendees');
    // Firestore transactions cannot query. Fetch candidate references first, then
    // read every candidate in the transaction before making any writes.
    final queueQuery = await attendeeCol
        .where('state', isEqualTo: 'waiting')
        .orderBy('waitPosition')
        .get();
    await db.runTransaction((tx) async {
      final ev = await tx.get(eventRef),
          meDoc = await tx.get(attendeeCol.doc(uid));
      final queueDocs = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final doc in queueQuery.docs) {
        queueDocs.add(await tx.get(doc.reference));
      }
      if (!ev.exists || !meDoc.exists) return;
      final d = ev.data()!, state = meDoc.data()!['state'];
      final currentWaiting = queueDocs
          .where((doc) => doc.exists && doc.data()!['state'] == 'waiting')
          .length;
      if (currentWaiting != (d['waitingCount'] as num).toInt()) {
        throw Exception('The waiting list changed. Please try leaving again.');
      }
      var going = (d['goingCount'] as num).toInt(),
          waiting = (d['waitingCount'] as num).toInt();
      if (state == 'going') {
        going--;
        final ordered = queueDocs
            .where((doc) => doc.exists && doc.data()!['state'] == 'waiting')
            .toList()
          ..sort((a, b) => ((a.data()!['waitPosition'] as num?) ?? 0)
              .compareTo((b.data()!['waitPosition'] as num?) ?? 0));
        if (ordered.isNotEmpty) {
          final first = ordered.first;
          tx.update(first.reference,
              {'state': 'going', 'waitPosition': FieldValue.delete()});
          tx.set(me(first.id).collection('myEvents').doc(event.id),
              {'title': d['title'], 'startAt': d['startAt'], 'state': 'going'});
          going++;
          waiting--;
          for (final doc in ordered.skip(1)) {
            tx.update(doc.reference, {
              'waitPosition': (doc.data()!['waitPosition'] as num).toInt() - 1
            });
          }
        }
      } else if (state == 'waiting') {
        waiting--;
        final leavingPosition =
            (meDoc.data()!['waitPosition'] as num?)?.toInt() ?? 0;
        for (final doc in queueDocs) {
          if (doc.exists &&
              doc.data()!['state'] == 'waiting' &&
              ((doc.data()!['waitPosition'] as num?)?.toInt() ?? 0) >
                  leavingPosition) {
            tx.update(doc.reference, {
              'waitPosition': ((doc.data()!['waitPosition'] as num).toInt() - 1)
            });
          }
        }
      }
      tx.delete(attendeeCol.doc(uid));
      tx.delete(me(uid).collection('myEvents').doc(event.id));
      tx.update(eventRef, {'goingCount': going, 'waitingCount': waiting});
    });
  }

  Future<void> cancel(EventModel event) async {
    await events.doc(event.id).update({'status': 'cancelled'});
  }

  Future<void> editEvent(
      EventModel event, String uid, Map<String, dynamic> changes) async {
    final eventRef = events.doc(event.id),
        attendees = eventRef.collection('attendees');
    final attendeeQuery = await attendees.get();
    await db.runTransaction((tx) async {
      final current = await tx.get(eventRef);
      if (!current.exists || current.data()!['organizerId'] != uid)
        throw Exception('Only the organizer can edit this event.');
      final capacity = (changes['capacity'] as int),
          going = (current.data()!['goingCount'] as num).toInt();
      if (capacity > 200) {
        throw Exception('Capacity cannot exceed 200 for this academic app.');
      }
      if (capacity < going)
        throw Exception(
            'Capacity cannot be lower than the current number of attendees.');
      final newSeats = capacity - going;
      final attendeeDocs = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final doc in attendeeQuery.docs) {
        attendeeDocs.add(await tx.get(doc.reference));
      }
      final queue = attendeeDocs
          .where((doc) => doc.exists && doc.data()!['state'] == 'waiting')
          .toList()
        ..sort((a, b) => ((a.data()!['waitPosition'] as num?) ?? 0)
            .compareTo((b.data()!['waitPosition'] as num?) ?? 0));
      final currentWaiting = queue.length;
      if (currentWaiting != (current.data()!['waitingCount'] as num).toInt()) {
        throw Exception(
            'The waiting list changed. Please save your event edit again.');
      }
      final promoted = queue.take(newSeats).toList();
      // All reads finish before transaction writes; event capacity and promotions commit together.
      tx.update(eventRef, {
        ...changes,
        'titleLower': (changes['title'] as String).toLowerCase(),
        'waitingCount': ((current.data()!['waitingCount'] as num).toInt() -
            promoted.length),
        'goingCount': going + promoted.length
      });
      for (final doc in promoted) {
        tx.update(doc.reference,
            {'state': 'going', 'waitPosition': FieldValue.delete()});
      }
      final promotedIds = promoted.map((doc) => doc.id).toSet();
      for (final doc in queue) {
        if (doc.exists &&
            doc.data()!['state'] == 'waiting' &&
            !promotedIds.contains(doc.id)) {
          tx.update(doc.reference, {
            'waitPosition':
                (doc.data()!['waitPosition'] as num).toInt() - promoted.length
          });
        }
      }
      for (final doc in attendeeDocs) {
        if (doc.exists) {
          final state =
              promotedIds.contains(doc.id) ? 'going' : doc.data()!['state'];
          tx.set(me(doc.id).collection('myEvents').doc(event.id), {
            'title': changes['title'],
            'startAt': changes['startAt'],
            'state': state
          });
        }
      }
      final myEvents = me(uid).collection('myEvents').doc(event.id);
      tx.set(myEvents, {
        'title': changes['title'],
        'startAt': changes['startAt'],
        'state': 'organizing'
      });
    });
  }

  Future<void> checkIn(String eventId, String attendeeId, bool checked) async {
    await db.runTransaction((tx) async {
      final ref = events.doc(eventId).collection('attendees').doc(attendeeId),
          userRef = db.collection('users').doc(attendeeId);
      final attendee = await tx.get(ref);
      if (!attendee.exists) return;
      final old = attendee.data()!['checkedIn'] == true;
      if (old == checked) return;
      tx.update(ref, {
        'checkedIn': checked,
        'checkedInAt': checked ? FieldValue.serverTimestamp() : null
      });
      tx.update(userRef, {
        'attendedCount': FieldValue.increment(checked ? 1 : -1),
        'lastCheckInEventId': eventId
      });
    });
  }
}
