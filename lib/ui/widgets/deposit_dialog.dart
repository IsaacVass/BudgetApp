import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/category.dart';
import '../../state/budget_state.dart';

class DepositDialog extends StatefulWidget {
  final BudgetState state;
  final Category? initialCategory;

  const DepositDialog({
    super.key,
    required this.state,
    this.initialCategory,
  });

  @override
  State<DepositDialog> createState() => _DepositDialogState();
}

class _DepositDialogState extends State<DepositDialog> {
  final _formKey = GlobalKey<FormState>();
  final amountController = TextEditingController();
  final commentController = TextEditingController();
  
  bool _isAllocated = true;
  Category? _selectedCategory;

  @override
  void initState() {
    super.initState();
    // If a prefilled amount is set in BudgetState, use it!
    if (widget.state.pendingRedistributionAmount > 0) {
      amountController.text = widget.state.pendingRedistributionAmount.toStringAsFixed(2);
      commentController.text = 'Redistributed funds from deleted category "${widget.state.pendingRedistributionCategoryName}"';
    }

    if (widget.initialCategory != null) {
      _isAllocated = false;
      _selectedCategory = widget.initialCategory;
    } else if (widget.state.categories.isNotEmpty) {
      _selectedCategory = widget.state.categories.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.state.categories;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      title: Text(
        'Add Money (Deposit)',
        style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pending redistribution warning banner if active
              if (widget.state.pendingRedistributionAmount > 0) ...[
                Container(
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE5EC),
                    border: Border.all(color: const Color(0xFFD90429)),
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFD90429)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Redistributing \$${widget.state.pendingRedistributionAmount.toStringAsFixed(2)} from deleted "${widget.state.pendingRedistributionCategoryName}". Please deposit this full amount using the allocated split.',
                          style: GoogleFonts.outfit(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFFD90429),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16.0),
              ],

              // Deposit Type Selector
              Text(
                'DEPOSIT METHOD',
                style: GoogleFonts.outfit(
                  fontSize: 10.0,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF9CA3AF),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8.0),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Text('Allocated Split', style: GoogleFonts.outfit()),
                      selected: _isAllocated,
                      onSelected: (selected) {
                        if (widget.state.pendingRedistributionAmount > 0) {
                          // Force allocated if redistributing (to enforce full rebalance)
                          return;
                        }
                        setState(() => _isAllocated = true);
                      },
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: ChoiceChip(
                      label: Text('Direct Category', style: GoogleFonts.outfit()),
                      selected: !_isAllocated,
                      onSelected: (selected) {
                        if (widget.state.pendingRedistributionAmount > 0) {
                          // Force allocated if redistributing
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please use Allocated Split to redistribute funds across all current targets.')),
                          );
                          return;
                        }
                        setState(() => _isAllocated = false);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16.0),

              // Category Selector (if direct is selected)
              if (!_isAllocated) ...[
                Text(
                  'SELECT TARGET CATEGORY',
                  style: GoogleFonts.outfit(
                    fontSize: 10.0,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF9CA3AF),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8.0),
                DropdownButtonFormField<Category>(
                  initialValue: _selectedCategory,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12.0),
                  ),
                  items: categories.map((cat) {
                    return DropdownMenuItem<Category>(
                      value: cat,
                      child: Text('${cat.emoji} ${cat.name} (${cat.allocationPercentage.toStringAsFixed(0)}%)'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => _selectedCategory = val);
                  },
                ),
                const SizedBox(height: 16.0),
              ],

              // Allocated percentages mini summary (if allocated is selected)
              if (_isAllocated) ...[
                Text(
                  'CURRENT SPLIT RATIO',
                  style: GoogleFonts.outfit(
                    fontSize: 10.0,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF9CA3AF),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8.0),
                Container(
                  padding: const EdgeInsets.all(12.0),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: categories.map((cat) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${cat.emoji} ${cat.name}',
                              style: GoogleFonts.outfit(fontSize: 12.0),
                            ),
                            Text(
                              '${cat.allocationPercentage.toStringAsFixed(0)}%',
                              style: GoogleFonts.firaCode(fontSize: 12.0, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16.0),
              ],

              // Amount Input
              Text(
                'AMOUNT',
                style: GoogleFonts.outfit(
                  fontSize: 10.0,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF9CA3AF),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8.0),
              TextFormField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  prefixText: '\$ ',
                  hintText: '0.00',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                style: GoogleFonts.firaCode(fontSize: 18, fontWeight: FontWeight.bold),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Enter an amount';
                  final amt = double.tryParse(val);
                  if (amt == null || amt <= 0) return 'Enter a valid positive number';
                  return null;
                },
              ),
              const SizedBox(height: 16.0),

              // Comment Input
              Text(
                'COMMIT COMMENT (OPTIONAL)',
                style: GoogleFonts.outfit(
                  fontSize: 10.0,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF9CA3AF),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8.0),
              TextFormField(
                controller: commentController,
                decoration: InputDecoration(
                  hintText: _isAllocated 
                      ? 'e.g., Paycheck allocation / monthly deposit'
                      : 'e.g., Target fund boost / gift',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                style: GoogleFonts.outfit(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            if (widget.state.pendingRedistributionAmount > 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please complete the redistribution before closing.')),
              );
              return;
            }
            Navigator.pop(context);
          },
          child: Text('Cancel', style: GoogleFonts.outfit()),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2D6A4F), // Forest green
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
          ),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final amt = double.parse(amountController.text);
              final comment = commentController.text;

              if (_isAllocated) {
                widget.state.depositAllocated(amt, comment);
              } else {
                if (_selectedCategory != null) {
                  widget.state.depositSpecific(_selectedCategory!, amt, comment);
                }
              }
              Navigator.pop(context);
            }
          },
          child: Text(
            'Deposit & Commit',
            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
