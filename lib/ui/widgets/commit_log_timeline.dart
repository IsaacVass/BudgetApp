import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/transaction_commit.dart';
import '../../state/budget_state.dart';

class CommitLogTimeline extends StatelessWidget {
  final List<TransactionCommit> commits;
  final BudgetState state;

  const CommitLogTimeline({
    super.key,
    required this.commits,
    required this.state,
  });

  Color _getCommitColor(CommitType type) {
    switch (type) {
      case CommitType.depositSpecific:
      case CommitType.depositAllocated:
        return const Color(0xFF2D6A4F); // Forest green
      case CommitType.expenseSpecific:
      case CommitType.expenseSplit:
        return const Color(0xFFD90429); // Vibrant red
      case CommitType.allocationChange:
      case CommitType.initialSetup:
        return const Color(0xFF4361EE); // Tech indigo
    }
  }

  IconData _getCommitIcon(CommitType type) {
    switch (type) {
      case CommitType.depositSpecific:
        return Icons.arrow_downward;
      case CommitType.depositAllocated:
        return Icons.call_split;
      case CommitType.expenseSpecific:
        return Icons.arrow_upward;
      case CommitType.expenseSplit:
        return Icons.call_merge;
      case CommitType.allocationChange:
        return Icons.percent;
      case CommitType.initialSetup:
        return Icons.rocket_launch_outlined;
    }
  }

  String _getCommitTypeName(CommitType type) {
    switch (type) {
      case CommitType.depositSpecific:
        return 'DEPOSIT';
      case CommitType.depositAllocated:
        return 'ALLOCATED_DEPOSIT';
      case CommitType.expenseSpecific:
        return 'EXPENSE';
      case CommitType.expenseSplit:
        return 'SPLIT_EXPENSE';
      case CommitType.allocationChange:
        return 'ALLOCATION_CHANGE';
      case CommitType.initialSetup:
        return 'INIT';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (commits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            'No commit history yet.',
            style: GoogleFonts.outfit(color: Colors.grey[500]),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: commits.length,
      itemBuilder: (context, index) {
        final commit = commits[index];
        final isLast = index == commits.length - 1;
        final color = _getCommitColor(commit.type);

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Git Graph Line Column
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    // Dot
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: color.withAlpha(25),
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 2),
                      ),
                      child: Center(
                        child: Icon(
                          _getCommitIcon(commit.type),
                          size: 12,
                          color: color,
                        ),
                      ),
                    ),
                    // Line
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: const Color(0xFFE5E7EB),
                        ),
                      ),
                  ],
                ),
              ),

              // Commit Content Column
              Expanded(
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 20.0),
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header: Hash, Date, Revert Button
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                // Hash
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6.0,
                                    vertical: 2.0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3F4F6),
                                    borderRadius: BorderRadius.circular(4.0),
                                  ),
                                  child: Text(
                                    commit.shortHash,
                                    style: GoogleFonts.firaCode(
                                      fontSize: 12.0,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF4B5563),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8.0),
                                // Type badge
                                Text(
                                  _getCommitTypeName(commit.type),
                                  style: GoogleFonts.firaCode(
                                    fontSize: 10.0,
                                    fontWeight: FontWeight.bold,
                                    color: color,
                                  ),
                                ),
                              ],
                            ),
                            // Date / Time
                            Text(
                              _formatDate(commit.timestamp),
                              style: GoogleFonts.outfit(
                                fontSize: 12.0,
                                color: const Color(0xFF9CA3AF),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8.0),

                        // System Description
                        Text(
                          commit.description,
                          style: GoogleFonts.outfit(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(height: 4.0),

                        // User message (Commit Comment)
                        Row(
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 12.0,
                              color: Color(0xFF9CA3AF),
                            ),
                            const SizedBox(width: 6.0),
                            Expanded(
                              child: Text(
                                '"${commit.comment}"',
                                style: GoogleFonts.outfit(
                                  fontSize: 13.0,
                                  fontStyle: FontStyle.italic,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Action / Revert row for financial entries
                        if (commit.type != CommitType.initialSetup &&
                            commit.type != CommitType.allocationChange) ...[
                          const Divider(height: 24, color: Color(0xFFF3F4F6)),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Amount net flow
                              Text(
                                '${commit.amount >= 0 ? '+' : ''}\$${commit.amount.abs().toStringAsFixed(2)}',
                                style: GoogleFonts.firaCode(
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.bold,
                                  color: commit.amount >= 0
                                      ? const Color(0xFF2D6A4F)
                                      : const Color(0xFFD90429),
                                ),
                              ),
                              // Revert Button
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8.0,
                                    vertical: 4.0,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => _showRevertDialog(context, commit),
                                icon: const Icon(Icons.undo, size: 14.0),
                                label: Text(
                                  'Revert Commit',
                                  style: GoogleFonts.outfit(fontSize: 12.0),
                                ),
                              ),
                            ],
                          ),
                        ]
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRevertDialog(BuildContext context, TransactionCommit commit) {
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
          title: Text(
            'Revert Commit ${commit.shortHash}',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This will log a manual counter-transaction to reverse the effect of this commit.',
                style: GoogleFonts.outfit(fontSize: 14.0, color: const Color(0xFF4B5563)),
              ),
              const SizedBox(height: 16.0),
              TextField(
                controller: commentController,
                decoration: InputDecoration(
                  labelText: 'Reversion Comment',
                  hintText: 'e.g., Refund for overcharge / wrong entry correction',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  labelStyle: GoogleFonts.outfit(),
                  hintStyle: GoogleFonts.outfit(color: Colors.grey[400]),
                ),
                style: GoogleFonts.outfit(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: GoogleFonts.outfit()),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4361EE),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              onPressed: () {
                state.manualCounterTransaction(commit, commentController.text);
                Navigator.pop(context);
              },
              child: Text(
                'Confirm Revert',
                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  String _formatDate(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final sec = dt.second.toString().padLeft(2, '0');
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} $hour:$min:$sec';
  }
}
