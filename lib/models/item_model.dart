import 'package:cloud_firestore/cloud_firestore.dart';

class RentalItem {
  final String id;
  final String name;
  final String description;
  final double pricePerDay;
  final String imageUrl;
  final bool available;
  final String ownerId;
  final String ownerName;
  final String ownerFcmToken;
  final String category;
  final DateTime createdAt;

  const RentalItem({
    required this.id,
    required this.name,
    required this.description,
    required this.pricePerDay,
    required this.imageUrl,
    required this.available,
    required this.ownerId,
    required this.ownerName,
    required this.ownerFcmToken,
    required this.category,
    required this.createdAt,
  });

  factory RentalItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RentalItem(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      pricePerDay: (data['pricePerDay'] as num?)?.toDouble() ?? 0.0,
      imageUrl: data['imageUrl'] as String? ?? '',
      available: data['available'] as bool? ?? true,
      ownerId: data['ownerId'] as String? ?? '',
      ownerName: data['ownerName'] as String? ?? 'Unknown',
      ownerFcmToken: data['ownerFcmToken'] as String? ?? '',
      category: data['category'] as String? ?? 'Other',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'pricePerDay': pricePerDay,
      'imageUrl': imageUrl,
      'available': available,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'ownerFcmToken': ownerFcmToken,
      'category': category,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  RentalItem copyWith({
    String? id,
    String? name,
    String? description,
    double? pricePerDay,
    String? imageUrl,
    bool? available,
    String? ownerId,
    String? ownerName,
    String? ownerFcmToken,
    String? category,
    DateTime? createdAt,
  }) {
    return RentalItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      imageUrl: imageUrl ?? this.imageUrl,
      available: available ?? this.available,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      ownerFcmToken: ownerFcmToken ?? this.ownerFcmToken,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
