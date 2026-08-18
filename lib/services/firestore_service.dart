import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/item_model.dart';
import '../models/booking_model.dart';
import '../core/utils/booking_date_utils.dart';
import 'fcm_service.dart';

class CreateBookingResult {
  final bool isSuccess;
  final String? bookingId;
  final String? errorMessage;

  CreateBookingResult.success(this.bookingId)
      : isSuccess = true,
        errorMessage = null;

  CreateBookingResult.failure(this.errorMessage)
      : isSuccess = false,
        bookingId = null;
}

class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── Collections ────────────────────────────────────────────────────────────

  CollectionReference<Map<String, dynamic>> get _items =>
      _db.collection('items');

  CollectionReference<Map<String, dynamic>> _bookings(String itemId) =>
      _items.doc(itemId).collection('bookings');

  // ─── Items ──────────────────────────────────────────────────────────────────

  /// Stream of all items, ordered by creation date.
  Stream<List<RentalItem>> streamItems() {
    return _items
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(RentalItem.fromFirestore).toList());
  }

  /// Stream of items filtered by category.
  Stream<List<RentalItem>> streamItemsByCategory(String category) {
    return _items
        .where('category', isEqualTo: category)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(RentalItem.fromFirestore).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Stream of items posted by the current user.
  Stream<List<RentalItem>> streamMyItems() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Stream.empty();
    return _items
        .where('ownerId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(RentalItem.fromFirestore).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Add a new item document and return the auto-generated document ID.
  Future<String> addItem(RentalItem item) async {
    final ref = await _items.add(item.toFirestore());
    return ref.id;
  }

  /// Fetch a single item by ID.
  Future<RentalItem?> getItem(String itemId) async {
    final doc = await _items.doc(itemId).get();
    if (!doc.exists) return null;
    return RentalItem.fromFirestore(doc);
  }

  /// Update the FCM token stored on an item document.
  Future<void> updateOwnerFcmToken(String itemId, String token) async {
    await _items.doc(itemId).update({'ownerFcmToken': token});
  }

  /// Fetch the FCM token for a user by their UID from the users collection.
  Future<String> getUserFcmToken(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      return doc.data()?['fcmToken'] as String? ?? '';
    } catch (_) {
      return '';
    }
  }

  // ─── Bookings ────────────────────────────────────────────────────────────────

  /// Stream of all bookings for an item.
  Stream<List<Booking>> streamBookings(String itemId) {
    return _bookings(itemId)
        .orderBy('startDate')
        .snapshots()
        .map((snap) => snap.docs.map(Booking.fromFirestore).toList());
  }

  /// Stream of all bookings made by the current user (as renter).
  Stream<List<Booking>> streamMyBookings([String? renterId]) {
    final uid = renterId ??
        FirebaseAuth.instance.currentUser?.uid ??
        'demo_renter';
    return _db
        .collection('bookings_flat')
        .where('renterId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(Booking.fromFirestore).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Stream of booking requests for items owned by the current user.
  Stream<List<Booking>> streamOwnerBookingRequests() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Stream.empty();
    return _db
        .collection('bookings_flat')
        .where('ownerId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(Booking.fromFirestore).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Attempts to create a booking.
  /// Returns `CreateBookingResult` with `isSuccess` and `bookingId`.
  Future<CreateBookingResult> createBooking(Booking booking) async {
    // 1. Fetch all existing bookings for this item.
    final snap = await _bookings(booking.itemId).get();
    final existing = snap.docs.map(Booking.fromFirestore).toList();

    // 2. Check for overlap.
    for (final b in existing) {
      if (BookingDateUtils.hasOverlap(
        newStart: booking.startDate,
        newEnd: booking.endDate,
        existingStart: b.startDate,
        existingEnd: b.endDate,
      )) {
        return CreateBookingResult.failure(
          'These dates are already booked '
          '(${BookingDateUtils.formatDate(b.startDate)} – '
          '${BookingDateUtils.formatDate(b.endDate)}). '
          'Please select different dates.',
        );
      }
    }

    // 3. Get owner info for the item (to include ownerId in booking flat doc)
    final itemDoc = await _items.doc(booking.itemId).get();
    final ownerId = itemDoc.data()?['ownerId'] as String? ?? '';

    // 4. No overlap — write both under item subcollection and flat collection.
    final batch = _db.batch();
    final itemBookingRef = _bookings(booking.itemId).doc();
    final flatRef = _db.collection('bookings_flat').doc(itemBookingRef.id);

    final data = {
      ...booking.toFirestore(),
      'ownerId': ownerId,
    };

    batch.set(itemBookingRef, data);
    batch.set(flatRef, data);
    await batch.commit();

    // 5. Create in-app notification record for the owner
    if (ownerId.isNotEmpty) {
      await createNotification(
        recipientUid: ownerId,
        title: '📅 New Booking Request',
        message: '${booking.renterName} requested to book "${booking.itemName}"',
        type: 'new_booking',
        bookingId: itemBookingRef.id,
      );
    }

    return CreateBookingResult.success(itemBookingRef.id);
  }

  /// Writes a document to `booking_notifications` collection which triggers
  /// the Firebase Cloud Function to send the FCM push notification to the owner.
  Future<void> sendBookingNotificationTrigger({
    required String ownerFcmToken,
    required String renterName,
    required String itemName,
    required String bookingId,
  }) async {
    try {
      await _db.collection('booking_notifications').add({
        'ownerFcmToken': ownerFcmToken,
        'renterName': renterName,
        'itemName': itemName,
        'bookingId': bookingId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[FirestoreService] Error creating booking_notification trigger doc: $e');
    }
  }

  /// Create an in-app notification record in Firestore for a user.
  Future<void> createNotification({
    required String recipientUid,
    required String title,
    required String message,
    required String type,
    String? bookingId,
  }) async {
    if (recipientUid.isEmpty) return;
    try {
      await _db
          .collection('users')
          .doc(recipientUid)
          .collection('notifications')
          .add({
        'title': title,
        'message': message,
        'type': type,
        'bookingId': bookingId,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
    } catch (e) {
      debugPrint('[FirestoreService] Error creating in-app notification doc: $e');
    }
  }

  /// Update booking status (for accept/reject by owner) and send notification to renter.
  Future<void> updateBookingStatus(String bookingId, String status) async {
    // 1. Update in bookings_flat
    await _db
        .collection('bookings_flat')
        .doc(bookingId)
        .update({'status': status});

    // 2. Fetch booking details to update item subcollection & notify renter
    try {
      final doc = await _db.collection('bookings_flat').doc(bookingId).get();
      if (doc.exists) {
        final data = doc.data()!;
        final renterId = data['renterId'] as String? ?? '';
        final itemName = data['itemName'] as String? ?? 'item';
        final itemId = data['itemId'] as String? ?? '';

        // Update item subcollection document if present
        if (itemId.isNotEmpty) {
          try {
            await _bookings(itemId).doc(bookingId).update({'status': status});
          } catch (_) {}
        }

        if (renterId.isNotEmpty) {
          final isAccepted = status == 'accepted';
          final title = isAccepted ? '✅ Booking Accepted!' : '❌ Booking Rejected';
          final message = isAccepted
              ? 'Your booking request for "$itemName" has been accepted by the owner.'
              : 'Your booking request for "$itemName" was rejected by the owner.';

          // In-app notification for renter
          await createNotification(
            recipientUid: renterId,
            title: title,
            message: message,
            type: status,
            bookingId: bookingId,
          );

          // Trigger FCM Push notification via Cloud Function
          final renterFcmToken = await getUserFcmToken(renterId);
          await FcmService.instance.sendBookingStatusNotification(
            renterId: renterId,
            targetFcmToken: renterFcmToken,
            itemName: itemName,
            status: status,
            bookingId: bookingId,
          );
        }
      }
    } catch (e) {
      debugPrint('[FirestoreService] Error in updateBookingStatus: $e');
    }
  }
}
