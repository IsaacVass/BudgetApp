import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/category.dart';
import '../state/budget_state.dart';
import 'widgets/category_card.dart';
import 'widgets/category_dialog.dart';
import 'widgets/deposit_dialog.dart';
import 'widgets/spend_dialog.dart';
import 'widgets/allocation_slider_panel.dart';
import 'commit_history_screen.dart';

class DashboardScreen extends StatefulWidget {
  final BudgetState state;

  const DashboardScreen({super.key, required this.state});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _reallocationModalOpened = false;
  
  @override
  void initState() {
    super.initState();
    widget.state.addListener(_stateListener);
    // Add a post frame callback to auto-open redistribution or rebalance on load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPendingRedistributionOrRebalance();
    });
  }

  @override
  void dispose() {
    widget.state.removeListener(_stateListener);
    super.dispose();
  }

  void _stateListener() {
    if (!mounted) return;
    _checkPendingRedistributionOrRebalance();
  }

  void _checkPendingRedistributionOrRebalance() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.state.totalAllocationPercentage != 100.0) {
        // 1. Prompt reallocation first so new percentages are active
        if (!_reallocationModalOpened) {
          _reallocationModalOpened = true;
          _showAllocationPanel();
        }
      } else if (widget.state.pendingRedistributionAmount > 0) {
        // 2. Prompt money distribution after allocations are valid
        _showDepositDialog(initialCategory: null);
      } else {
        _reallocationModalOpened = false;
      }
    });
  }

  void _showDepositDialog({Category? initialCategory}) {
    showDialog(
      context: context,
      barrierDismissible: widget.state.pendingRedistributionAmount == 0,
      builder: (context) {
        return ListenableBuilder(
          listenable: widget.state,
          builder: (context, _) {
            return DepositDialog(
              state: widget.state,
              initialCategory: initialCategory,
            );
          },
        );
      },
    );
  }

  void _showSpendDialog({Category? initialCategory}) {
    showDialog(
      context: context,
      builder: (context) {
        return ListenableBuilder(
          listenable: widget.state,
          builder: (context, _) {
            return SpendDialog(
              state: widget.state,
              initialCategory: initialCategory,
            );
          },
        );
      },
    );
  }

  void _showCategoryDialog({Category? categoryToEdit}) {
    showDialog(
      context: context,
      builder: (context) {
        return ListenableBuilder(
          listenable: widget.state,
          builder: (context, _) {
            return CategoryDialog(
              state: widget.state,
              categoryToEdit: categoryToEdit,
            );
          },
        );
      },
    );
  }

  void _showAllocationPanel() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: ListenableBuilder(
            listenable: widget.state,
            builder: (context, _) {
              return AllocationSliderPanel(
                state: widget.state,
                onSaved: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Target allocations updated and committed!')),
                  );
                },
              );
            },
          ),
        );
      },
    ).then((_) {
      if (mounted) {
        setState(() {
          // Stay marked as opened if allocation is still invalid, so it doesn't loop open
          _reallocationModalOpened = widget.state.totalAllocationPercentage != 100.0;
        });
      }
    });
  }

  void _confirmDeleteCategory(Category category) {
    if (category.balance > 0) {
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
            title: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFFD90429)),
                const SizedBox(width: 8),
                Text(
                  'Delete non-empty category?',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: Text(
              '"${category.name}" contains \$${category.balance.toStringAsFixed(2)}. Deleting this category will delete it and force you to reallocate/deposit the remaining \$${category.balance.toStringAsFixed(2)} to other active categories.',
              style: GoogleFonts.outfit(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel', style: GoogleFonts.outfit()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD90429),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.state.deleteCategory(category);
                  // Automatically trigger redistribution popup
                  _showDepositDialog(initialCategory: null);
                },
                child: Text(
                  'Delete & Redistribute',
                  style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      );
    } else {
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
            title: Text(
              'Delete category?',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            content: Text(
              'Are you sure you want to delete "${category.name}"?',
              style: GoogleFonts.outfit(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel', style: GoogleFonts.outfit()),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD90429),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.state.deleteCategory(category);
                },
                child: Text(
                  'Delete',
                  style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.state.categories;
    final totalBalance = widget.state.totalBalance;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          children: [
            // Redistribution Banner
            if (widget.state.pendingRedistributionAmount > 0)
              Material(
                elevation: 2.0,
                color: const Color(0xFFFFE5EC),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: Row(
                    children: [
                      const Icon(Icons.warning, color: Color(0xFFD90429)),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Text(
                          'PENDING REDISTRIBUTION: You have \$${widget.state.pendingRedistributionAmount.toStringAsFixed(2)} that needs to be distributed across remaining categories.',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFD90429),
                          ),
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD90429),
                        ),
                        onPressed: () => _showDepositDialog(initialCategory: null),
                        child: Text(
                          'Redistribute Now',
                          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Premium Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF4361EE), size: 24),
                          const SizedBox(width: 8.0),
                          Text(
                            'Budget_App',
                            style: GoogleFonts.outfit(
                              fontSize: 20.0,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1F2937),
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2.0),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: widget.state.isOnline ? const Color(0xFF2D6A4F) : Colors.orange,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6.0),
                          Text(
                            widget.state.isOnline
                                ? 'Cloud Sync Mode (Firebase Active)'
                                : 'Local Sandbox Mode (Offline)',
                            style: GoogleFonts.outfit(
                              fontSize: 11.0,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  // User info / Profile tag with sign out popup menu
                  PopupMenuButton<String>(
                    tooltip: 'Account Settings',
                    onSelected: (value) {
                      if (value == 'sign_out') {
                        widget.state.firebaseService.signOut();
                      } else if (value == 'connect') {
                        widget.state.setGuestMode(false);
                      }
                    },
                    itemBuilder: (context) {
                      return [
                        if (widget.state.isOnline)
                          PopupMenuItem<String>(
                            value: 'sign_out',
                            child: Row(
                              children: [
                                const Icon(Icons.logout, size: 18, color: Color(0xFFD90429)),
                                const SizedBox(width: 8),
                                Text('Sign Out', style: GoogleFonts.outfit()),
                              ],
                            ),
                          )
                        else
                          PopupMenuItem<String>(
                            value: 'connect',
                            child: Row(
                              children: [
                                const Icon(Icons.cloud_upload_outlined, size: 18, color: Color(0xFF4361EE)),
                                const SizedBox(width: 8),
                                Text('Connect Cloud (Sign In)', style: GoogleFonts.outfit()),
                              ],
                            ),
                          ),
                      ];
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                        borderRadius: BorderRadius.circular(20.0),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: widget.state.isOnline
                                ? const Color(0xFF2D6A4F)
                                : const Color(0xFF4361EE),
                            child: const Icon(Icons.person, size: 12, color: Colors.white),
                          ),
                          const SizedBox(width: 8.0),
                          Text(
                            widget.state.isOnline ? 'User' : 'Guest // Sandbox',
                            style: GoogleFonts.firaCode(
                              fontSize: 12.0,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF4B5563),
                            ),
                          ),
                          const SizedBox(width: 4.0),
                          const Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFF4B5563)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Main Body (Responsive dynamic grid layout, single column-friendly)
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 1000), // Centers nicely on wide screens
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSummarySection(totalBalance),
                        const SizedBox(height: 24.0),
                        _buildCategoriesHeader(),
                        const SizedBox(height: 16.0),
                        _buildCategoriesGrid(categories, totalBalance),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummarySection(double totalBalance) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TOTAL NET VALUE',
            style: GoogleFonts.outfit(
              fontSize: 11.0,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF9CA3AF),
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            '\$${totalBalance.toStringAsFixed(2)}',
            style: GoogleFonts.firaCode(
              fontSize: 32.0,
              fontWeight: FontWeight.bold,
              color: totalBalance >= 0 ? const Color(0xFF1F2937) : const Color(0xFFD90429),
            ),
          ),
          const SizedBox(height: 20.0),
          // Action Buttons Bar
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D6A4F), // Forest green
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                  onPressed: () => _showDepositDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(
                    'Deposit',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD90429), // Red
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                  onPressed: () => _showSpendDialog(),
                  icon: const Icon(Icons.remove, size: 18),
                  label: Text(
                    'Spend',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          // Timeline Navigation Button (opens history on another page)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14.0),
                side: const BorderSide(color: Color(0xFF4361EE)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CommitHistoryScreen(state: widget.state),
                  ),
                );
              },
              icon: const Icon(Icons.history_rounded, size: 18, color: Color(0xFF4361EE)),
              label: Text(
                'View Commit History Log',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold, 
                  fontSize: 13, 
                  color: const Color(0xFF4361EE),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Budget Categories',
              style: GoogleFonts.outfit(
                fontSize: 18.0,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1F2937),
              ),
            ),
            // Show percentage allocation total warning if needed
            Text(
              'Sum allocations: ${widget.state.totalAllocationPercentage.toStringAsFixed(0)}% / 100%',
              style: GoogleFonts.outfit(
                fontSize: 12.0,
                color: (widget.state.totalAllocationPercentage - 100.0).abs() < 0.01
                    ? const Color(0xFF2D6A4F)
                    : const Color(0xFFD90429),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        Row(
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF4361EE)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              onPressed: _showAllocationPanel,
              icon: const Icon(Icons.tune_rounded, size: 16, color: Color(0xFF4361EE)),
              label: Text(
                'Reallocate',
                style: GoogleFonts.outfit(
                  color: const Color(0xFF4361EE),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4361EE),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              onPressed: () => _showCategoryDialog(),
              icon: const Icon(Icons.add, size: 16, color: Colors.white),
              label: Text(
                'Add Category',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoriesGrid(List<Category> categories, double totalBalance) {
    if (categories.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(40.0),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE5E7EB)),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Column(
          children: [
            const Icon(Icons.folder_open, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              'No categories defined.',
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Create custom categories to organize your funds and set up deposit splits.',
              style: GoogleFonts.outfit(fontSize: 12.0, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: categories.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 450.0,
        crossAxisSpacing: 16.0,
        mainAxisSpacing: 16.0,
        mainAxisExtent: 250.0, // Fixed height completely prevents card overflows
      ),
      itemBuilder: (context, index) {
        final cat = categories[index];
        return CategoryCard(
          category: cat,
          totalBudget: totalBalance,
          onEdit: () => _showCategoryDialog(categoryToEdit: cat),
          onDelete: () => _confirmDeleteCategory(cat),
          onQuickDeposit: () => _showDepositDialog(initialCategory: cat),
          onQuickExpense: () => _showSpendDialog(initialCategory: cat),
        );
      },
    );
  }
}
