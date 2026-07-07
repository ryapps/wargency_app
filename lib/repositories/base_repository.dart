/// Base repository class providing common functionality for all repositories
abstract class BaseRepository {
  /// Handle errors consistently across repositories
  T handleError<T>(dynamic error, {T? defaultValue}) {
    // Error handling logic
    throw error;
  }

  /// Convert Firestore timestamp to DateTime
  DateTime? firestoreTimestampToDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    // Implementation depends on firebase packages
    return null;
  }

  /// Convert DateTime to Firestore timestamp
  dynamic dateTimeToFirestoreTimestamp(DateTime? dateTime) {
    if (dateTime == null) return null;
    // Implementation depends on firebase packages
    return null;
  }
}
