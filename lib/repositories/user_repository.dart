import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wargency_app/core/utils/logger.dart';
import '../models/user_model.dart';
import 'base_repository.dart';

/// Repository for user data operations
/// Handles CRUD operations for user documents in Firestore
class UserRepository extends BaseRepository {
  static final UserRepository _instance = UserRepository._internal();

  factory UserRepository() => _instance;

  UserRepository._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionName = 'users';

  /// Create a new user document in Firestore
  /// Called after successful authentication
  /// Default role is 'citizen' for new users
  Future<void> createUser({
    required String uid,
    required String email,
    required String displayName,
    String? profilePhotoUrl,
    String role = 'citizen',
  }) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'Creating user document: $uid',
      );

      final userData = {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'role': role.toLowerCase(), // Normalize role to lowercase
        'profilePhotoUrl': profilePhotoUrl,
        'location': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'isActive': true,
      };

      await _firestore.collection(_collectionName).doc(uid).set(userData);

      AppLogger.info(
        LogTags.firestore,
        'User document created successfully: $uid',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to create user document: $uid',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Retrieve user by UID
  Future<UserModel?> getUserById(String uid) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'Fetching user: $uid',
      );

      final doc = await _firestore.collection(_collectionName).doc(uid).get();

      if (doc.exists) {
        AppLogger.info(
          LogTags.firestore,
          'User fetched successfully: $uid',
        );
        return UserModel.fromFirestore(doc);
      }

      AppLogger.warning(
        LogTags.firestore,
        'User not found: $uid',
      );
      return null;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to fetch user: $uid',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Stream user data for real-time updates
  /// Useful for displaying current user information
  Stream<UserModel?> watchUser(String uid) {
    return _firestore
        .collection(_collectionName)
        .doc(uid)
        .snapshots()
        .map((doc) {
          if (doc.exists) {
            return UserModel.fromFirestore(doc);
          }
          return null;
        })
        .handleError((e, stackTrace) {
          AppLogger.error(
            LogTags.firestore,
            'Error watching user: $uid',
            exception: e,
            stackTrace: stackTrace,
          );
          return null;
        });
  }

  /// Update user profile information
  /// Only updateable fields are passed
  Future<void> updateUser(
    String uid, {
    String? displayName,
    String? profilePhotoUrl,
    GeoPoint? location,
  }) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'Updating user: $uid',
      );

      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (displayName != null) {
        updateData['displayName'] = displayName;
      }
      if (profilePhotoUrl != null) {
        updateData['profilePhotoUrl'] = profilePhotoUrl;
      }
      if (location != null) {
        updateData['location'] = location;
      }

      await _firestore.collection(_collectionName).doc(uid).update(updateData);

      AppLogger.info(
        LogTags.firestore,
        'User updated successfully: $uid',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to update user: $uid',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Update user role (admin only operation)
  Future<void> updateUserRole(String uid, String newRole) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'Updating user role: $uid to $newRole',
      );

      await _firestore.collection(_collectionName).doc(uid).update({
        'role': newRole.toLowerCase(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      AppLogger.info(
        LogTags.firestore,
        'User role updated successfully: $uid',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to update user role: $uid',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Deactivate user account
  Future<void> deactivateUser(String uid) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'Deactivating user: $uid',
      );

      await _firestore.collection(_collectionName).doc(uid).update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      AppLogger.info(
        LogTags.firestore,
        'User deactivated successfully: $uid',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to deactivate user: $uid',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Reactivate user account
  Future<void> reactivateUser(String uid) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'Reactivating user: $uid',
      );

      await _firestore.collection(_collectionName).doc(uid).update({
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      AppLogger.info(
        LogTags.firestore,
        'User reactivated successfully: $uid',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to reactivate user: $uid',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Delete user document (typically called when user deletes account)
  Future<void> deleteUser(String uid) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'Deleting user document: $uid',
      );

      await _firestore.collection(_collectionName).doc(uid).delete();

      AppLogger.info(
        LogTags.firestore,
        'User document deleted successfully: $uid',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to delete user document: $uid',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Query all users (admin only)
  Future<List<UserModel>> getAllUsers({
    int limit = 50,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'Fetching all users',
      );

      Query query = _firestore
          .collection(_collectionName)
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      final users = snapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();

      AppLogger.info(
        LogTags.firestore,
        'Fetched ${users.length} users',
      );

      return users;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to fetch all users',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Query users by role (admin only)
  Future<List<UserModel>> getUsersByRole(
    String role, {
    int limit = 50,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'Fetching users with role: $role',
      );

      Query query = _firestore
          .collection(_collectionName)
          .where('role', isEqualTo: role.toLowerCase())
          .orderBy('role')
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      final users = snapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();

      AppLogger.info(
        LogTags.firestore,
        'Fetched ${users.length} users with role: $role',
      );

      return users;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to fetch users by role: $role',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Check if user exists
  Future<bool> userExists(String uid) async {
    try {
      final doc =
          await _firestore.collection(_collectionName).doc(uid).get();
      return doc.exists;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to check user existence: $uid',
        exception: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Verify user email exists in Firestore
  Future<bool> emailExists(String email) async {
    try {
      final query = await _firestore
          .collection(_collectionName)
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      return query.docs.isNotEmpty;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to check email existence: $email',
        exception: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Get user count by role
  Future<int> getUserCountByRole(String role) async {
    try {
      final query = await _firestore
          .collection(_collectionName)
          .where('role', isEqualTo: role.toLowerCase())
          .count()
          .get();

      return query.count ?? 0;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to get user count by role: $role',
        exception: e,
        stackTrace: stackTrace,
      );
      return 0;
    }
  }

  /// Get total user count
  Future<int> getTotalUserCount() async {
    try {
      final query =
          await _firestore.collection(_collectionName).count().get();
      return query.count ?? 0;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to get total user count',
        exception: e,
        stackTrace: stackTrace,
      );
      return 0;
    }
  }

  /// Get active users count
  Future<int> getActiveUserCount() async {
    try {
      final query = await _firestore
          .collection(_collectionName)
          .where('isActive', isEqualTo: true)
          .count()
          .get();

      return query.count ?? 0;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to get active user count',
        exception: e,
        stackTrace: stackTrace,
      );
      return 0;
    }
  }
}
