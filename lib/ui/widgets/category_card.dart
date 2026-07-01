import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/category.dart';

class CategoryCard extends StatefulWidget {
  final Category category;
  final double totalBudget;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onQuickDeposit;
  final VoidCallback onQuickExpense;

  const CategoryCard({
    super.key,
    required this.category,
    required this.totalBudget,
    required this.onEdit,
    required this.onDelete,
    required this.onQuickDeposit,
    required this.onQuickExpense,
  });

  @override
  State<CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<CategoryCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final percentageOfTotal = widget.totalBudget > 0 
        ? (widget.category.balance / widget.totalBudget)
        : 0.0;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        transform: _isHovered 
            ? Matrix4.translationValues(0.0, -4.0, 0.0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: _isHovered ? const Color(0xFF4361EE) : const Color(0xFFE5E7EB), 
            width: 1,
          ),
          borderRadius: BorderRadius.circular(12.0),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: const Color(0xFF4361EE).withAlpha(15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Emoji & Actions (Edit, Delete)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Center(
                      child: Text(
                        widget.category.emoji,
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Edit Category',
                        onPressed: widget.onEdit,
                        color: const Color(0xFF6B7280),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 16),
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Delete Category',
                        onPressed: widget.onDelete,
                        color: const Color(0xFFD90429),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8.0),

              // Title and Description
              Text(
                widget.category.name,
                style: GoogleFonts.outfit(
                  fontSize: 16.0,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1F2937),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2.0),
              Text(
                widget.category.description,
                style: GoogleFonts.outfit(
                  fontSize: 12.0,
                  color: const Color(0xFF6B7280),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),

              // Stats: Balance & Allocation %
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BALANCE',
                        style: GoogleFonts.outfit(
                          fontSize: 10.0,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF9CA3AF),
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        '\$${widget.category.balance.toStringAsFixed(2)}',
                        style: GoogleFonts.firaCode(
                          fontSize: 16.0,
                          fontWeight: FontWeight.bold,
                          color: widget.category.balance >= 0 
                              ? const Color(0xFF1F2937) 
                              : const Color(0xFFD90429),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'ALLOCATION',
                        style: GoogleFonts.outfit(
                          fontSize: 10.0,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF9CA3AF),
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        '${widget.category.allocationPercentage.toStringAsFixed(0)}%',
                        style: GoogleFonts.firaCode(
                          fontSize: 16.0,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF4361EE),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8.0),

              // Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4.0),
                child: LinearProgressIndicator(
                  value: percentageOfTotal.clamp(0.0, 1.0),
                  minHeight: 6.0,
                  backgroundColor: const Color(0xFFF3F4F6),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    widget.category.balance >= 0 
                        ? const Color(0xFF2D6A4F) 
                        : const Color(0xFFD90429),
                  ),
                ),
              ),
              const SizedBox(height: 12.0),

              // Quick Actions footer
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6.0),
                        ),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      onPressed: widget.onQuickDeposit,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add, size: 14, color: Color(0xFF2D6A4F)),
                          const SizedBox(width: 4),
                          Text(
                            'Deposit',
                            style: GoogleFonts.outfit(
                              fontSize: 12, 
                              color: const Color(0xFF1F2937),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6.0),
                        ),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      onPressed: widget.onQuickExpense,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.remove, size: 14, color: Color(0xFFD90429)),
                          const SizedBox(width: 4),
                          Text(
                            'Spend',
                            style: GoogleFonts.outfit(
                              fontSize: 12, 
                              color: const Color(0xFF1F2937),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
