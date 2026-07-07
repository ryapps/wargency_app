import 'package:cloud_firestore/cloud_firestore.dart';

/// User data model representing a Wargency user
/// 
/// Fields:
/// - uid: Firebase Authentication unique identifier
/// - email: User's email address
/// - displayName: User's display name
/// - role: User's role (citizen, officer, admin)
/// - profilePhotoUrl: URL to user's profile photo (optional)
/// - location: User's geographic location (GeoPoint)
/// - createdAt: Account creation timestamp
/// - updatedAt: Last update timestamp
/// - isActive: Whether the user account is active
class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String role;
  final String? profilePhotoUrl;
  final GeoPoint? location;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  const UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    this.profilePhotoUrl,
    this.location,
    required this.createdAt,
    required this.updatedAt,
    required this.isActive,
  });

  /// Create UserModel from Firestore document snapshot
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String? ?? 'User',
      role: data['role'] as String? ?? 'citizen',
      profilePhotoUrl: data['profilePhotoUrl'] as String?,
      location: data['location'] as GeoPoint?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  /// Create UserModel from JSON map
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['displayName'] as String? ?? 'User',
      role: json['role'] as String? ?? 'citizen',
      profilePhotoUrl: json['profilePhotoUrl'] as String?,
      location: json['location'] as GeoPoint?,
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : (json['createdAt'] is DateTime
              ? json['createdAt'] as DateTime
              : DateTime.now()),
      updatedAt: json['updatedAt'] is Timestamp
          ? (json['updatedAt'] as Timestamp).toDate()
          : (json['updatedAt'] is DateTime
              ? json['updatedAt'] as DateTime
              : DateTime.now()),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  /// Convert UserModel to JSON for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'role': role,
      'profilePhotoUrl': profilePhotoUrl,
      'location': location,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'isActive': isActive,
    };
  }

  /// Convert UserModel to JSON map
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'role': role,
      'profilePhotoUrl': profilePhotoUrl,
      'location': location,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'isActive': isActive,
    };
  }

  /// Create a copy of UserModel with modified fields
  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? role,
    String? profilePhotoUrl,
    GeoPoint? location,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      location: location ?? this.location,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Check if user is a citizen
  bool get isCitizen => role.toLowerCase() == 'citizen';

  /// Check if user is an officer
  bool get isOfficer => role.toLowerCase() == 'officer';

  /// Check if user is an admin
  bool get isAdmin => role.toLowerCase() == 'admin';

  @override
  String toString() {
    return 'UserModel(uid: $uid, email: $email, displayName: $displayName, '
        'role: $role, isActive: $isActive)';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserModel &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          email == other.email &&
          displayName == other.displayName &&
          role == other.role &&
          profilePhotoUrl == other.profilePhotoUrl &&
          location == other.location &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          isActive == other.isActive;

  @override
  int get hashCode =>
      uid.hashCode ^
      email.hashCode ^
      displayName.hashCode ^
      role.hashCode ^
      profilePhotoUrl.hashCode ^
      location.hashCode ^
      createdAt.hashCode ^
      updatedAt.hashCode ^
      isActive.hashCode;
}
