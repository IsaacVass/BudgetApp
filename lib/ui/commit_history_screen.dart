import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/transaction_commit.dart';
import '../state/budget_state.dart';
import 'widgets/commit_log_timeline.dart';

class CommitHistoryScreen extends StatefulWidget {
  final BudgetState state;

  const CommitHistoryScreen({super.key, required this.state});

  @override
  State<CommitHistoryScreen> createState() => _CommitHistoryScreenState();
}

class _CommitHistoryScreenState extends State<CommitHistoryScreen> {
  String _searchQuery = '';
  CommitType? _filterType;

  @override
  Widget build(BuildContext context) {
    final commits = widget.state.commits;
    
    // Filter commits based on search query and type filter
    final filteredCommits = commits.where((commit) {
      final matchesSearch = commit.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          commit.comment.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          commit.id.toLowerCase().contains(_searchQuery.toLowerCase());
      
      final matchesType = _filterType == null || commit.type == _filterType;
      
      return matchesSearch && matchesType;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1F2937), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Commit History',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1F2937),
                fontSize: 18,
              ),
            ),
            Text(
              '${filteredCommits.length} of ${commits.length} commits',
              style: GoogleFonts.firaCode(
                fontSize: 11,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
        shape: const Border(
          bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
        ),
      ),
      body: Column(
        children: [
          // Filter & Search Header Panel
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
              ),
            ),
            child: Column(
              children: [
                // Search Field
                TextField(
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Search commits by hash, message, or category...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 8.0),
                  ),
                  style: GoogleFonts.outfit(fontSize: 14.0),
                ),
                const SizedBox(height: 12.0),
                
                // Horizontal Type Filters
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text('All Commits', style: GoogleFonts.outfit(fontSize: 12)),
                          selected: _filterType == null,
                          onSelected: (selected) {
                            if (selected) setState(() => _filterType = null);
                          },
                        ),
                      ),
                      ...CommitType.values.map((type) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(_getChipLabel(type), style: GoogleFonts.outfit(fontSize: 12)),
                            selected: _filterType == type,
                            onSelected: (selected) {
                              setState(() {
                                _filterType = selected ? type : null;
                              });
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Timeline List
          Expanded(
            child: ListenableBuilder(
              listenable: widget.state,
              builder: (context, _) {
                // Re-evaluate commits in case a revert action happens while viewing history
                final liveCommits = widget.state.commits;
                final liveFilteredCommits = liveCommits.where((commit) {
                  final matchesSearch = commit.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                      commit.comment.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                      commit.id.toLowerCase().contains(_searchQuery.toLowerCase());
                  
                  final matchesType = _filterType == null || commit.type == _filterType;
                  
                  return matchesSearch && matchesType;
                }).toList();

                if (liveFilteredCommits.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.history_toggle_off_rounded, size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text(
                          'No commits found matching filters',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF4B5563),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: CommitLogTimeline(
                    commits: liveFilteredCommits,
                    state: widget.state,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _getChipLabel(CommitType type) {
    switch (type) {
      case CommitType.depositSpecific:
        return 'Direct Deposits';
      case CommitType.depositAllocated:
        return 'Allocated Split';
      case CommitType.expenseSpecific:
        return 'Expenses';
      case CommitType.expenseSplit:
        return 'Split Expenses';
      case CommitType.allocationChange:
        return 'Allocations';
      case CommitType.initialSetup:
        return 'Init';
    }
  }
}
