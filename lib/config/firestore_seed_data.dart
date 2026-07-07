/// Firestore Seed Data for Wargency App
/// 
/// This file contains default categories and utility functions to initialize
/// the Firestore database with seed data on first app launch.
/// 
/// Usage:
/// ```dart
/// await FirestoreSeedData.initializeCategories();
/// ```

import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreSeedData {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Default categories for the Wargency app
  /// These are pre-defined issue types that citizens can select when reporting
  static final List<Map<String, dynamic>> defaultCategories = [
    {
      'name': 'Environmental Pollution',
      'description': 'Issues related to air, water, or soil pollution',
      'icon': '🌍',
      'color': '#FF5722',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    },
    {
      'name': 'Traffic and Roads',
      'description': 'Road maintenance, traffic incidents, blocked roads',
      'icon': '🚗',
      'color': '#2196F3',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    },
    {
      'name': 'Public Safety Issues',
      'description': 'Crime, accidents, emergency situations',
      'icon': '🚨',
      'color': '#F44336',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    },
    {
      'name': 'Fire Incidents',
      'description': 'Fire hazards, fire safety concerns',
      'icon': '🔥',
      'color': '#FF6F00',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    },
    {
      'name': 'Water Supply Issues',
      'description': 'Water quality, supply interruptions, leaks',
      'icon': '💧',
      'color': '#00BCD4',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    },
    {
      'name': 'Electricity and Power',
      'description': 'Power outages, damaged power lines',
      'icon': '⚡',
      'color': '#FFEB3B',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    },
    {
      'name': 'Waste Management',
      'description': 'Garbage collection, illegal dumping, waste concerns',
      'icon': '♻️',
      'color': '#4CAF50',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    },
    {
      'name': 'Building and Infrastructure',
      'description': 'Building damage, infrastructure failure, maintenance issues',
      'icon': '🏢',
      'color': '#9C27B0',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    },
  ];

  /// Initialize default categories in Firestore
  /// 
  /// This function checks if categories already exist. If not, it creates
  /// all default categories. Safe to call multiple times - only creates
  /// categories if the collection is empty.
  /// 
  /// Returns true if categories were initialized, false if they already existed
  /// 
  /// Throws: FirebaseException on database errors
  static Future<bool> initializeCategories() async {
    try {
      final categoriesRef = _db.collection('categories');

      // Check if categories already exist
      final snapshot = await categoriesRef.limit(1).get();
      if (snapshot.docs.isNotEmpty) {
        print('Categories already initialized. Skipping seed data.');
        return false;
      }

      // Categories don't exist, create them
      print('Initializing default categories...');
      for (final category in defaultCategories) {
        await categoriesRef.add(category);
      }

      print('Successfully created ${defaultCategories.length} categories');
      return true;
    } catch (e) {
      print('Error initializing categories: $e');
      rethrow;
    }
  }

  /// Get all active categories from Firestore
  /// 
  /// Returns a list of all active category documents
  static Future<List<QueryDocumentSnapshot>> getActiveCategories() async {
    try {
      final snapshot = await _db
          .collection('categories')
          .where('isActive', isEqualTo: true)
          .get();
      return snapshot.docs;
    } catch (e) {
      print('Error fetching categories: $e');
      rethrow;
    }
  }

  /// Delete all categories (useful for testing/reset)
  /// 
  /// WARNING: This is destructive and should only be used in development
  /// 
  /// Returns the number of categories deleted
  static Future<int> deleteAllCategories() async {
    try {
      final snapshot = await _db.collection('categories').get();
      int count = 0;

      for (final doc in snapshot.docs) {
        await doc.reference.delete();
        count++;
      }

      print('Deleted $count categories');
      return count;
    } catch (e) {
      print('Error deleting categories: $e');
      rethrow;
    }
  }

  /// Reset categories to defaults
  /// 
  /// This deletes all existing categories and recreates the defaults
  /// Useful for testing or resetting the database
  /// 
  /// WARNING: This is destructive in production
  static Future<void> resetCategories() async {
    try {
      await deleteAllCategories();
      await initializeCategories();
      print('Categories reset to defaults');
    } catch (e) {
      print('Error resetting categories: $e');
      rethrow;
    }
  }
}
