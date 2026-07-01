import 'package:flutter/foundation.dart' hide Category;
import '../models/category.dart';
import '../models/transaction_commit.dart';
import '../services/firebase_service.dart';

class BudgetState extends ChangeNotifier {
  List<Category> _categories = [];
  List<TransactionCommit> _commits = [];
  
  // Firebase Integration State
  final FirebaseService _firebaseService = FirebaseService();
  bool _isOnline = false;
  bool _isSyncing = false;
  bool _isGuestMode = false;

  bool get isOnline => _isOnline;
  bool get isSyncing => _isSyncing;
  bool get isGuestMode => _isGuestMode;
  FirebaseService get firebaseService => _firebaseService;

  void setGuestMode(bool value) {
    _isGuestMode = value;
    notifyListeners();
  }

  // Local state for pending redistribution when a category is deleted
  double _pendingRedistributionAmount = 0.0;
  String _pendingRedistributionCategoryName = '';

  List<Category> get categories => _categories;
  List<TransactionCommit> get commits => _commits;
  double get pendingRedistributionAmount => _pendingRedistributionAmount;
  String get pendingRedistributionCategoryName => _pendingRedistributionCategoryName;

  double get totalBalance => _categories.fold(0.0, (sum, item) => sum + item.balance);
  double get totalAllocationPercentage => _categories.fold(0.0, (sum, item) => sum + item.allocationPercentage);

  BudgetState() {
    _loadInitialData();
    _initAuthListener();
  }

  void _initAuthListener() {
    _firebaseService.initialize().then((available) {
      if (available) {
        _firebaseService.authStateChanges.listen((user) async {
          if (user != null) {
            _isOnline = true;
            await syncWithFirebase();
          } else {
            _isOnline = false;
            _loadInitialData(); // Reset to default mock data on sign out
          }
          notifyListeners();
        });
      }
    });
  }

  Future<void> syncWithFirebase() async {
    _isSyncing = true;
    notifyListeners();
    try {
      final defaultCats = [
        const Category(
          id: 'cat_housing',
          name: 'Housing & Bills',
          description: 'Rent, utilities, insurance, and internet',
          emoji: '🏠',
          allocationPercentage: 50.0,
          balance: 0.0,
        ),
        const Category(
          id: 'cat_needs',
          name: 'Needs & Dining',
          description: 'Groceries, transport, health, and dining',
          emoji: '🍕',
          allocationPercentage: 30.0,
          balance: 0.0,
        ),
        const Category(
          id: 'cat_wants',
          name: 'Fun & Wants',
          description: 'Entertainment, shopping, hobbies, and subscriptions',
          emoji: '🎮',
          allocationPercentage: 20.0,
          balance: 0.0,
        ),
      ];

      final defaultCommits = [
        TransactionCommit(
          id: TransactionCommit.generateHash(),
          timestamp: DateTime.now(),
          type: CommitType.initialSetup,
          amount: 0.0,
          description: 'Initialized budget with default categories (50% Housing, 30% Needs, 20% Fun)',
          comment: 'Initial repository setup',
        ),
      ];

      // 1. Initial user setup in Firestore if empty
      await _firebaseService.initializeUserData(defaultCats, defaultCommits);

      // 2. Fetch user's data from Firebase
      final cats = await _firebaseService.fetchCategories();
      final comms = await _firebaseService.fetchCommits();

      if (cats.isNotEmpty) {
        _categories = cats;
      }
      if (comms.isNotEmpty) {
        _commits = comms;
      }
    } catch (e) {
      debugPrint("BudgetState: Error syncing with Firebase: $e");
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  void _loadInitialData() {
    // Starting mock categories that sum to 100%
    _categories = [
      const Category(
        id: 'cat_housing',
        name: 'Housing & Bills',
        description: 'Rent, utilities, insurance, and internet',
        emoji: '🏠',
        allocationPercentage: 50.0,
        balance: 0.0,
      ),
      const Category(
        id: 'cat_needs',
        name: 'Needs & Dining',
        description: 'Groceries, transport, health, and dining',
        emoji: '🍕',
        allocationPercentage: 30.0,
        balance: 0.0,
      ),
      const Category(
        id: 'cat_wants',
        name: 'Fun & Wants',
        description: 'Entertainment, shopping, hobbies, and subscriptions',
        emoji: '🎮',
        allocationPercentage: 20.0,
        balance: 0.0,
      ),
    ];

    // Initial setup commit
    final initialCommit = TransactionCommit(
      id: TransactionCommit.generateHash(),
      timestamp: DateTime.now(),
      type: CommitType.initialSetup,
      amount: 0.0,
      description: 'Initialized budget with default categories (50% Housing, 30% Needs, 20% Fun)',
      comment: 'Initial repository setup',
    );

    _commits = [initialCommit];
    notifyListeners();
  }

  // Set pending redistribution state
  void setPendingRedistribution(double amount, String categoryName) {
    _pendingRedistributionAmount = amount;
    _pendingRedistributionCategoryName = categoryName;
    notifyListeners();
  }

  // Clear pending redistribution state
  void clearPendingRedistribution() {
    _pendingRedistributionAmount = 0.0;
    _pendingRedistributionCategoryName = '';
    notifyListeners();
  }

  // 🟢 Specific Deposit
  void depositSpecific(Category category, double amount, String comment) {
    if (amount <= 0) return;

    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index == -1) return;

    final updatedCategory = _categories[index].copyWith(
      balance: _categories[index].balance + amount,
    );

    _categories[index] = updatedCategory;

    final cleanComment = comment.trim().isEmpty ? 'Direct deposit into ${category.name}' : comment;
    
    final commit = TransactionCommit(
      id: TransactionCommit.generateHash(),
      timestamp: DateTime.now(),
      type: CommitType.depositSpecific,
      amount: amount,
      description: 'Deposited \$${amount.toStringAsFixed(2)} directly into ${category.emoji} ${category.name}',
      comment: cleanComment,
      metadata: {'categoryId': category.id, 'amount': amount},
    );

    _commits.insert(0, commit);

    if (_isOnline) {
      _firebaseService.saveCategory(updatedCategory);
      _firebaseService.saveCommit(commit);
    }

    notifyListeners();
  }

  // 🟢 Allocated Deposit (split by preset percentages)
  void depositAllocated(double amount, String comment) {
    if (amount <= 0 || _categories.isEmpty) return;

    // Verify sum equals 100%
    if ((totalAllocationPercentage - 100.0).abs() > 0.01) {
      return;
    }

    final Map<String, double> splits = {};
    for (int i = 0; i < _categories.length; i++) {
      final cat = _categories[i];
      final share = amount * (cat.allocationPercentage / 100.0);
      splits[cat.id] = share;
      
      _categories[i] = cat.copyWith(
        balance: cat.balance + share,
      );

      if (_isOnline) {
        _firebaseService.saveCategory(_categories[i]);
      }
    }

    final cleanComment = comment.trim().isEmpty ? 'Allocated deposit split across categories' : comment;

    final commit = TransactionCommit(
      id: TransactionCommit.generateHash(),
      timestamp: DateTime.now(),
      type: CommitType.depositAllocated,
      amount: amount,
      description: 'Deposited \$${amount.toStringAsFixed(2)} split across ${_categories.length} categories',
      comment: cleanComment,
      metadata: {'splits': splits, 'amount': amount},
    );

    _commits.insert(0, commit);
    
    if (_isOnline) {
      _firebaseService.saveCommit(commit);
    }

    // Clear pending redistribution if this is fulfilling it
    if (_pendingRedistributionAmount > 0 && (amount - _pendingRedistributionAmount).abs() < 0.01) {
      clearPendingRedistribution();
    }

    notifyListeners();
  }

  // 🔴 Specific Expense (deduct from single category)
  bool expenseSpecific(Category category, double amount, String comment) {
    if (amount <= 0) return false;

    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index == -1) return false;

    final updated = _categories[index].copyWith(
      balance: _categories[index].balance - amount,
    );
    _categories[index] = updated;

    final cleanComment = comment.trim().isEmpty ? 'Expense from ${category.name}' : comment;

    final commit = TransactionCommit(
      id: TransactionCommit.generateHash(),
      timestamp: DateTime.now(),
      type: CommitType.expenseSpecific,
      amount: -amount,
      description: 'Spent \$${amount.toStringAsFixed(2)} from ${category.emoji} ${category.name}',
      comment: cleanComment,
      metadata: {'categoryId': category.id, 'amount': amount},
    );

    _commits.insert(0, commit);

    if (_isOnline) {
      _firebaseService.saveCategory(updated);
      _firebaseService.saveCommit(commit);
    }

    notifyListeners();
    return true;
  }

  // 🔴 Split Expense (deduct manually split amount from multiple categories)
  bool expenseSplit(Map<String, double> splits, double totalAmount, String comment) {
    if (totalAmount <= 0) return false;

    // Apply deductions
    splits.forEach((catId, amount) {
      final index = _categories.indexWhere((c) => c.id == catId);
      if (index != -1) {
        final updated = _categories[index].copyWith(
          balance: _categories[index].balance - amount,
        );
        _categories[index] = updated;

        if (_isOnline) {
          _firebaseService.saveCategory(updated);
        }
      }
    });

    final cleanComment = comment.trim().isEmpty ? 'Split expense across categories' : comment;

    final commit = TransactionCommit(
      id: TransactionCommit.generateHash(),
      timestamp: DateTime.now(),
      type: CommitType.expenseSplit,
      amount: -totalAmount,
      description: 'Spent \$${totalAmount.toStringAsFixed(2)} split across ${splits.length} categories',
      comment: cleanComment,
      metadata: {'splits': splits, 'amount': totalAmount},
    );

    _commits.insert(0, commit);

    if (_isOnline) {
      _firebaseService.saveCommit(commit);
    }

    notifyListeners();
    return true;
  }

  // 🟡 Update Allocations (must sum to exactly 100%)
  bool updateAllocations(Map<String, double> newAllocations, String comment) {
    double sum = newAllocations.values.fold(0.0, (a, b) => a + b);
    if ((sum - 100.0).abs() > 0.01) {
      return false; // Validation failed
    }

    final List<String> logDetails = [];

    for (int i = 0; i < _categories.length; i++) {
      final cat = _categories[i];
      final newAlloc = newAllocations[cat.id] ?? 0.0;
      if (newAlloc != cat.allocationPercentage) {
        logDetails.add('${cat.name}: ${cat.allocationPercentage.toStringAsFixed(0)}% ➔ ${newAlloc.toStringAsFixed(0)}%');
        _categories[i] = cat.copyWith(allocationPercentage: newAlloc);
        
        if (_isOnline) {
          _firebaseService.saveCategory(_categories[i]);
        }
      }
    }

    final cleanComment = comment.trim().isEmpty ? 'Updated allocation percentages' : comment;

    final commit = TransactionCommit(
      id: TransactionCommit.generateHash(),
      timestamp: DateTime.now(),
      type: CommitType.allocationChange,
      amount: 0.0,
      description: 'Updated allocations: ${logDetails.isEmpty ? "No changes" : logDetails.join(", ")}',
      comment: cleanComment,
      metadata: {'newAllocations': newAllocations},
    );

    _commits.insert(0, commit);

    if (_isOnline) {
      _firebaseService.saveCommit(commit);
    }

    notifyListeners();
    return true;
  }

  // 🔀 Add Category
  bool addCategory(String name, String description, String emoji, double allocationPercentage, String comment) {
    final id = 'cat_${DateTime.now().millisecondsSinceEpoch}';
    final newCategory = Category(
      id: id,
      name: name,
      description: description,
      emoji: emoji.isEmpty ? '📁' : emoji,
      allocationPercentage: allocationPercentage,
      balance: 0.0,
    );

    _categories.add(newCategory);

    final cleanComment = comment.trim().isEmpty ? 'Created category "$name"' : comment;

    final commit = TransactionCommit(
      id: TransactionCommit.generateHash(),
      timestamp: DateTime.now(),
      type: CommitType.allocationChange,
      amount: 0.0,
      description: 'Added category ${newCategory.emoji} ${newCategory.name} @ ${allocationPercentage.toStringAsFixed(0)}%',
      comment: cleanComment,
      metadata: {'categoryId': id},
    );

    _commits.insert(0, commit);

    if (_isOnline) {
      _firebaseService.saveCategory(newCategory);
      _firebaseService.saveCommit(commit);
    }

    notifyListeners();
    return true;
  }

  // 🔀 Edit Category
  void editCategory(Category category, String name, String description, String emoji, double allocationPercentage, String comment) {
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index == -1) return;

    final oldCat = _categories[index];
    final updated = oldCat.copyWith(
      name: name,
      description: description,
      emoji: emoji.isEmpty ? '📁' : emoji,
      allocationPercentage: allocationPercentage,
    );

    _categories[index] = updated;

    final cleanComment = comment.trim().isEmpty ? 'Edited category "$name"' : comment;

    final commit = TransactionCommit(
      id: TransactionCommit.generateHash(),
      timestamp: DateTime.now(),
      type: CommitType.allocationChange,
      amount: 0.0,
      description: 'Edited category "${oldCat.name}" ➔ "${updated.name}"',
      comment: cleanComment,
      metadata: {'categoryId': category.id},
    );

    _commits.insert(0, commit);

    if (_isOnline) {
      _firebaseService.saveCategory(updated);
      _firebaseService.saveCommit(commit);
    }

    notifyListeners();
  }

  // ❌ Delete Category
  void deleteCategory(Category category) {
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index == -1) return;

    final deletedCat = _categories[index];
    final double remainingBalance = deletedCat.balance;

    // Remove category
    _categories.removeAt(index);

    // Log the deletion commit
    final commit = TransactionCommit(
      id: TransactionCommit.generateHash(),
      timestamp: DateTime.now(),
      type: CommitType.allocationChange,
      amount: -remainingBalance,
      description: 'Deleted category ${deletedCat.emoji} ${deletedCat.name} (contained \$${remainingBalance.toStringAsFixed(2)})',
      comment: 'Deleted category and set up for redistribution',
      metadata: {'deletedCategoryId': category.id, 'balanceAtDelete': remainingBalance},
    );
    _commits.insert(0, commit);

    if (_isOnline) {
      _firebaseService.deleteCategory(category.id);
      _firebaseService.saveCommit(commit);
    }

    if (remainingBalance > 0) {
      setPendingRedistribution(remainingBalance, deletedCat.name);
    }

    notifyListeners();
  }

  // Undo / Revert (Adds a manual counter transaction commit)
  void manualCounterTransaction(TransactionCommit commitToRevert, String userComment) {
    final cleanComment = userComment.trim().isEmpty 
        ? 'Manual reversion of commit ${commitToRevert.shortHash}' 
        : userComment;

    TransactionCommit? revertCommit;
    final List<Category> catsToSave = [];

    if (commitToRevert.type == CommitType.depositSpecific) {
      final catId = commitToRevert.metadata['categoryId'] as String?;
      final amount = commitToRevert.metadata['amount'] as num?;
      if (catId != null && amount != null) {
        final catIndex = _categories.indexWhere((c) => c.id == catId);
        if (catIndex != -1) {
          _categories[catIndex] = _categories[catIndex].copyWith(
            balance: _categories[catIndex].balance - amount.toDouble(),
          );
          catsToSave.add(_categories[catIndex]);
        }
        
        revertCommit = TransactionCommit(
          id: TransactionCommit.generateHash(),
          timestamp: DateTime.now(),
          type: CommitType.expenseSpecific,
          amount: -amount.toDouble(),
          description: 'Reverted deposit in ${_categories[catIndex].name}: -\$${amount.toStringAsFixed(2)}',
          comment: cleanComment,
          metadata: {'revertedCommitId': commitToRevert.id},
        );
      }
    } else if (commitToRevert.type == CommitType.expenseSpecific) {
      final catId = commitToRevert.metadata['categoryId'] as String?;
      final amount = commitToRevert.metadata['amount'] as num?;
      if (catId != null && amount != null) {
        final catIndex = _categories.indexWhere((c) => c.id == catId);
        if (catIndex != -1) {
          _categories[catIndex] = _categories[catIndex].copyWith(
            balance: _categories[catIndex].balance + amount.toDouble(),
          );
          catsToSave.add(_categories[catIndex]);
        }

        revertCommit = TransactionCommit(
          id: TransactionCommit.generateHash(),
          timestamp: DateTime.now(),
          type: CommitType.depositSpecific,
          amount: amount.toDouble(),
          description: 'Reverted expense in ${_categories[catIndex].name}: +\$${amount.toStringAsFixed(2)}',
          comment: cleanComment,
          metadata: {'revertedCommitId': commitToRevert.id},
        );
      }
    } else if (commitToRevert.type == CommitType.depositAllocated) {
      final amount = commitToRevert.metadata['amount'] as num?;
      final splits = commitToRevert.metadata['splits'] as Map<String, dynamic>?;
      if (amount != null && splits != null) {
        splits.forEach((catId, val) {
          final catIndex = _categories.indexWhere((c) => c.id == catId);
          if (catIndex != -1) {
            _categories[catIndex] = _categories[catIndex].copyWith(
              balance: _categories[catIndex].balance - (val as num).toDouble(),
            );
            catsToSave.add(_categories[catIndex]);
          }
        });

        revertCommit = TransactionCommit(
          id: TransactionCommit.generateHash(),
          timestamp: DateTime.now(),
          type: CommitType.expenseSplit,
          amount: -amount.toDouble(),
          description: 'Reverted allocated deposit: -\$${amount.toStringAsFixed(2)}',
          comment: cleanComment,
          metadata: {'revertedCommitId': commitToRevert.id},
        );
      }
    } else if (commitToRevert.type == CommitType.expenseSplit) {
      final amount = commitToRevert.metadata['amount'] as num?;
      final splits = commitToRevert.metadata['splits'] as Map<String, dynamic>?;
      if (amount != null && splits != null) {
        splits.forEach((catId, val) {
          final catIndex = _categories.indexWhere((c) => c.id == catId);
          if (catIndex != -1) {
            _categories[catIndex] = _categories[catIndex].copyWith(
              balance: _categories[catIndex].balance + (val as num).toDouble(),
            );
            catsToSave.add(_categories[catIndex]);
          }
        });

        revertCommit = TransactionCommit(
          id: TransactionCommit.generateHash(),
          timestamp: DateTime.now(),
          type: CommitType.depositAllocated,
          amount: amount.toDouble(),
          description: 'Reverted split expense: +\$${amount.toStringAsFixed(2)}',
          comment: cleanComment,
          metadata: {'revertedCommitId': commitToRevert.id},
        );
      }
    }

    if (revertCommit != null) {
      _commits.insert(0, revertCommit);
      
      if (_isOnline) {
        for (var cat in catsToSave) {
          _firebaseService.saveCategory(cat);
        }
        _firebaseService.saveCommit(revertCommit);
      }
    }

    notifyListeners();
  }
}
