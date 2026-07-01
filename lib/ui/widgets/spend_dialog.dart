import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/category.dart';
import '../../state/budget_state.dart';

class SpendDialog extends StatefulWidget {
  final BudgetState state;
  final Category? initialCategory;

  const SpendDialog({
    super.key,
    required this.state,
    this.initialCategory,
  });

  @override
  State<SpendDialog> createState() => _SpendDialogState();
}

class _SpendDialogState extends State<SpendDialog> {
  final _formKey = GlobalKey<FormState>();
  final amountController = TextEditingController();
  final commentController = TextEditingController();

  bool _isSplit = false;
  Category? _selectedCategory;

  // Split management state
  final Map<String, bool> _splitSelection = {};
  final Map<String, double> _splitPercentages = {};

  @override
  void initState() {
    super.initState();
    final categories = widget.state.categories;

    // Initialize specific category selection
    if (widget.initialCategory != null) {
      _selectedCategory = widget.initialCategory;
    } else if (categories.isNotEmpty) {
      _selectedCategory = categories.first;
    }

    // Initialize splits
    for (var cat in categories) {
      _splitSelection[cat.id] = false;
      _splitPercentages[cat.id] = 0.0;
    }

    // Pre-check the first two categories if they exist for splits as defaults
    if (categories.length >= 2) {
      _splitSelection[categories[0].id] = true;
      _splitSelection[categories[1].id] = true;
      _splitPercentages[categories[0].id] = 50.0;
      _splitPercentages[categories[1].id] = 50.0;
    }
  }

  double get activeSplitPercentageSum {
    double sum = 0.0;
    _splitSelection.forEach((id, isSelected) {
      if (isSelected) {
        sum += _splitPercentages[id] ?? 0.0;
      }
    });
    return sum;
  }

  int get selectedCategoriesCount {
    return _splitSelection.values.where((v) => v).length;
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.state.categories;
    final splitSum = activeSplitPercentageSum;
    final isSplitValid = !_isSplit || (selectedCategoriesCount >= 2 && (splitSum - 100.0).abs() < 0.01);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      title: Text(
        'Log Expense (Spend)',
        style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Spend Type Selector
              Text(
                'SPENDING METHOD',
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
                      label: Text('Single Category', style: GoogleFonts.outfit()),
                      selected: !_isSplit,
                      onSelected: (selected) {
                        setState(() => _isSplit = false);
                      },
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: ChoiceChip(
                      label: Text('Manual Split', style: GoogleFonts.outfit()),
                      selected: _isSplit,
                      onSelected: (selected) {
                        setState(() => _isSplit = true);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16.0),

              // Total Expense Amount Input
              Text(
                'TOTAL EXPENSE AMOUNT',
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
                onChanged: (val) {
                  // Trigger state refresh to update display math
                  setState(() {});
                },
              ),
              const SizedBox(height: 16.0),

              // Single Category Section
              if (!_isSplit) ...[
                Text(
                  'DEDUCT FROM CATEGORY',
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
                      child: Text('${cat.emoji} ${cat.name} (Balance: \$${cat.balance.toStringAsFixed(2)})'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() => _selectedCategory = val);
                  },
                ),
                const SizedBox(height: 16.0),
              ],

              // Manual Split Section
              if (_isSplit) ...[
                Text(
                  'SELECT & SPLIT DEDUCTION PERCENTAGES',
                  style: GoogleFonts.outfit(
                    fontSize: 10.0,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF9CA3AF),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8.0),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final isChecked = _splitSelection[cat.id] ?? false;
                    final currentPercent = _splitPercentages[cat.id] ?? 0.0;
                    final totalExpense = double.tryParse(amountController.text) ?? 0.0;
                    final shareAmount = totalExpense * (currentPercent / 100.0);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8.0),
                      padding: const EdgeInsets.all(8.0),
                      decoration: BoxDecoration(
                        color: isChecked ? const Color(0xFFF9FAFB) : Colors.transparent,
                        border: Border.all(
                          color: isChecked ? const Color(0xFFE5E7EB) : Colors.transparent,
                        ),
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      child: Column(
                        children: [
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '${cat.emoji} ${cat.name}',
                              style: GoogleFonts.outfit(
                                fontWeight: isChecked ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            subtitle: Text(
                              'Balance: \$${cat.balance.toStringAsFixed(2)}',
                              style: GoogleFonts.outfit(fontSize: 12.0),
                            ),
                            value: isChecked,
                            onChanged: (val) {
                              setState(() {
                                _splitSelection[cat.id] = val ?? false;
                                if (!(val ?? false)) {
                                  _splitPercentages[cat.id] = 0.0;
                                }
                              });
                            },
                          ),
                          if (isChecked) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: Slider(
                                    value: currentPercent,
                                    min: 0,
                                    max: 100,
                                    divisions: 100,
                                    label: '${currentPercent.toStringAsFixed(0)}%',
                                    onChanged: (val) {
                                      setState(() {
                                        _splitPercentages[cat.id] = val.roundToDouble();
                                      });
                                    },
                                  ),
                                ),
                                Container(
                                  width: 80,
                                  alignment: Alignment.centerRight,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${currentPercent.toStringAsFixed(0)}%',
                                        style: GoogleFonts.firaCode(
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF4361EE),
                                        ),
                                      ),
                                      if (totalExpense > 0)
                                        Text(
                                          '\$${shareAmount.toStringAsFixed(2)}',
                                          style: GoogleFonts.firaCode(
                                            fontSize: 10.0,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12.0),

                // Live Validation Check
                Container(
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(
                    color: isSplitValid
                        ? const Color(0xFFD8F3DC).withAlpha(100)
                        : const Color(0xFFFFE5EC),
                    border: Border.all(
                      color: isSplitValid ? const Color(0xFF2D6A4F) : const Color(0xFFD90429),
                    ),
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isSplitValid ? Icons.check_circle : Icons.warning_amber,
                            color: isSplitValid ? const Color(0xFF2D6A4F) : const Color(0xFFD90429),
                            size: 18,
                          ),
                          const SizedBox(width: 8.0),
                          Expanded(
                            child: Text(
                              selectedCategoriesCount < 2
                                  ? 'Select at least 2 categories'
                                  : isSplitValid
                                      ? 'Valid 100% split!'
                                      : 'Split sum must equal 100%',
                              style: GoogleFonts.outfit(
                                fontSize: 12.0,
                                fontWeight: FontWeight.bold,
                                color: isSplitValid ? const Color(0xFF2D6A4F) : const Color(0xFFD90429),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${splitSum.toStringAsFixed(0)}% / 100%',
                        style: GoogleFonts.firaCode(
                          fontWeight: FontWeight.bold,
                          color: isSplitValid ? const Color(0xFF2D6A4F) : const Color(0xFFD90429),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16.0),
              ],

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
                  hintText: _isSplit 
                      ? 'e.g., Grocery & entertainment weekly split'
                      : 'e.g., Starbuck coffee / utility bill payment',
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
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: GoogleFonts.outfit()),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFD90429), // Red accent for expense
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
          ),
          onPressed: isSplitValid
              ? () {
                  if (_formKey.currentState!.validate()) {
                    final totalAmt = double.parse(amountController.text);
                    final comment = commentController.text;

                    if (!_isSplit) {
                      if (_selectedCategory != null) {
                        widget.state.expenseSpecific(_selectedCategory!, totalAmt, comment);
                      }
                    } else {
                      final Map<String, double> splits = {};
                      _splitSelection.forEach((id, isSelected) {
                        if (isSelected) {
                          final pct = _splitPercentages[id] ?? 0.0;
                          final shareVal = totalAmt * (pct / 100.0);
                          splits[id] = double.parse(shareVal.toStringAsFixed(2));
                        }
                      });
                      widget.state.expenseSplit(splits, totalAmt, comment);
                    }
                    Navigator.pop(context);
                  }
                }
              : null,
          child: Text(
            'Record Expense',
            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
