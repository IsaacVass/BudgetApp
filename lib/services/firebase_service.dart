import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' hide Category;
import '../models/category.dart';
import '../models/transaction_commit.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  // Lazy getters to prevent crashes in environments where Firebase is not initialized (e.g. widget tests)
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  User? get currentUser {
    if (!_isInitialized) return null;
    try {
      return _auth.currentUser;
    } catch (e) {
      return null;
    }
  }

  Stream<User?> get authStateChanges {
    if (!_isInitialized) return Stream.value(null);
    try {
      return _auth.authStateChanges();
    } catch (e) {
      return Stream.value(null);
    }
  }

  // Try verifying Firebase initialization (graceful fallback to offline sandbox mode)
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    try {
      Firebase.app(); // Throws if Firebase has not been initialized
      _isInitialized = true;
      return true;
    } catch (e) {
      _isInitialized = false;
      debugPrint("FirebaseService: Firebase is not configured or initialized: $e");
      return false;
    }
  }

  // Sign Up with Email/Password
  Future<UserCredential> signUpWithEmailAndPassword(String email, String password) async {
    if (!_isInitialized) throw FirebaseException(plugin: 'auth', message: 'Firebase not initialized');
    return await _auth.createUserWithEmailAndPassword(email: email, password: password);
  }

  // Sign In with Email/Password
  Future<UserCredential> signInWithEmailAndPassword(String email, String password) async {
    if (!_isInitialized) throw FirebaseException(plugin: 'auth', message: 'Firebase not initialized');
    return await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  // Sign Out
  Future<void> signOut() async {
    if (!_isInitialized) return;
    await _auth.signOut();
  }

  // Save/Update Category in Firestore
  Future<void> saveCategory(Category category) async {
    final user = currentUser;
    if (user == null || !_isInitialized) return;
    
    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('categories')
        .doc(category.id)
        .set(category.toMap());
  }

  // Delete Category from Firestore
  Future<void> deleteCategory(String categoryId) async {
    final user = currentUser;
    if (user == null || !_isInitialized) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('categories')
        .doc(categoryId)
        .delete();
  }

  // Save Transaction Commit in Firestore
  Future<void> saveCommit(TransactionCommit commit) async {
    final user = currentUser;
    if (user == null || !_isInitialized) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('commits')
        .doc(commit.id)
        .set(commit.toMap());
  }

  // Get Categories from Firestore
  Future<List<Category>> fetchCategories() async {
    final user = currentUser;
    if (user == null || !_isInitialized) return [];

    final snapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('categories')
        .get();

    return snapshot.docs.map((doc) => Category.fromMap(doc.data())).toList();
  }

  // Get Commits from Firestore (sorted by timestamp descending)
  Future<List<TransactionCommit>> fetchCommits() async {
    final user = currentUser;
    if (user == null || !_isInitialized) return [];

    final snapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('commits')
        .orderBy('timestamp', descending: true)
        .get();

    return snapshot.docs.map((doc) => TransactionCommit.fromMap(doc.data())).toList();
  }

  // Initial user setup in Firestore (if collections are empty)
  Future<void> initializeUserData(List<Category> defaultCategories, List<TransactionCommit> initialCommits) async {
    final user = currentUser;
    if (user == null || !_isInitialized) return;

    final categoryCollection = _firestore.collection('users').doc(user.uid).collection('categories');
    final commitsCollection = _firestore.collection('users').doc(user.uid).collection('commits');

    final categoryDocs = await categoryCollection.limit(1).get();
    if (categoryDocs.docs.isEmpty) {
      // Save default categories
      for (var cat in defaultCategories) {
        await categoryCollection.doc(cat.id).set(cat.toMap());
      }
    }

    final commitDocs = await commitsCollection.limit(1).get();
    if (commitDocs.docs.isEmpty) {
      // Save initial commits
      for (var commit in initialCommits) {
        await commitsCollection.doc(commit.id).set(commit.toMap());
      }
    }
  }
}
