import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String id;
  final String itemId;
  final String itemName;
  final String renterId;
  final String renterName;
  final String ownerId;
  final DateTime startDate;
  final DateTime endDate;
  final double totalPrice;
  final DateTime createdAt;
  final String status; // 'pending', 'accepted', 'rejected', 'cancelled'

  const Booking({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.renterId,
    required this.renterName,
    this.ownerId = '',
    required this.startDate,
    required this.endDate,
    required this.totalPrice,
    required this.createdAt,
    this.status = 'pending',
  });

  int get durationDays => endDate.difference(startDate).inDays;

  String get dateRangeShort {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    final start = '${startDate.day} ${months[startDate.month - 1]}';
    final end = '${endDate.day} ${months[endDate.month - 1]}';
    return '$start – $end';
  }

  factory Booking.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Booking(
      id: doc.id,
      itemId: data['itemId'] as String? ?? '',
      itemName: data['itemName'] as String? ?? '',
      renterId: data['renterId'] as String? ?? '',
      renterName: data['renterName'] as String? ?? '',
      ownerId: data['ownerId'] as String? ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      totalPrice: (data['totalPrice'] as num?)?.toDouble() ?? 0.0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: data['status'] as String? ?? 'pending',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'itemId': itemId,
      'itemName': itemName,
      'renterId': renterId,
      'renterName': renterName,
      'ownerId': ownerId,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'totalPrice': totalPrice,
      'createdAt': Timestamp.fromDate(createdAt),
      'status': status,
    };
  }
}
