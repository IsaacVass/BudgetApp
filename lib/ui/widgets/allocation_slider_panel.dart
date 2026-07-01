import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/category.dart';
import '../../state/budget_state.dart';

class AllocationSliderPanel extends StatefulWidget {
  final BudgetState state;
  final VoidCallback onSaved;

  const AllocationSliderPanel({
    super.key,
    required this.state,
    required this.onSaved,
  });

  @override
  State<AllocationSliderPanel> createState() => _AllocationSliderPanelState();
}

class _AllocationSliderPanelState extends State<AllocationSliderPanel> {
  final Map<String, double> _tempAllocations = {};
  final Map<String, TextEditingController> _controllers = {};
  final commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Copy current allocations and create text controllers
    for (var cat in widget.state.categories) {
      _tempAllocations[cat.id] = cat.allocationPercentage;
      _controllers[cat.id] = TextEditingController(
        text: cat.allocationPercentage.toStringAsFixed(0),
      );
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    commentController.dispose();
    super.dispose();
  }

  double get currentSum => _tempAllocations.values.fold(0.0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    final sum = currentSum;
    final isSumValid = (sum - 100.0).abs() < 0.01;
    final List<Category> categories = widget.state.categories;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Adjust Target Allocations',
                style: GoogleFonts.outfit(
                  fontSize: 20.0,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1F2937),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              )
            ],
          ),
          const SizedBox(height: 8.0),
          Text(
            'The sum of all category allocations must equal exactly 100%. Changing these allocations affects future deposits only.',
            style: GoogleFonts.outfit(
              fontSize: 14.0,
              color: const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 24.0),

          // Categories Sliders and Inputs
          if (categories.isEmpty)
            Center(
              child: Text(
                'No categories to allocate.',
                style: GoogleFonts.outfit(color: Colors.grey[500]),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final cat = categories[index];
                final currentVal = _tempAllocations[cat.id] ?? 0.0;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Container(
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  cat.emoji,
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  cat.name,
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1F2937),
                                  ),
                                ),
                              ],
                            ),
                            
                            // Text percentage input field (Allows manual typing)
                            SizedBox(
                              width: 80,
                              height: 36,
                              child: TextFormField(
                                controller: _controllers[cat.id],
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(3),
                                ],
                                textAlign: TextAlign.center,
                                style: GoogleFonts.firaCode(
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF4361EE),
                                  fontSize: 14.0,
                                ),
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 8.0),
                                  isDense: true,
                                  suffixText: '%',
                                  suffixStyle: GoogleFonts.firaCode(
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF4361EE),
                                    fontSize: 12.0,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(6.0),
                                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(6.0),
                                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(6.0),
                                    borderSide: const BorderSide(color: Color(0xFF4361EE), width: 1.5),
                                  ),
                                ),
                                onChanged: (val) {
                                  final numVal = double.tryParse(val) ?? 0.0;
                                  final clamped = numVal.clamp(0.0, 100.0);
                                  setState(() {
                                    _tempAllocations[cat.id] = clamped;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8.0),
                        Row(
                          children: [
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  activeTrackColor: const Color(0xFF4361EE),
                                  inactiveTrackColor: const Color(0xFFE5E7EB),
                                  thumbColor: const Color(0xFF4361EE),
                                  overlayColor: const Color(0xFF4361EE).withAlpha(30),
                                  valueIndicatorColor: const Color(0xFF4361EE),
                                  valueIndicatorTextStyle: GoogleFonts.firaCode(
                                    color: Colors.white,
                                    fontSize: 12.0,
                                  ),
                                ),
                                child: Slider(
                                  value: currentVal,
                                  min: 0,
                                  max: 100,
                                  divisions: 100,
                                  label: '${currentVal.toStringAsFixed(0)}%',
                                  onChanged: (newValue) {
                                    setState(() {
                                      final roundedVal = newValue.roundToDouble();
                                      _tempAllocations[cat.id] = roundedVal;
                                      _controllers[cat.id]?.text = roundedVal.toStringAsFixed(0);
                                    });
                                  },
                                ),
                              ),
                            ),
                            
                            // Plus/Minus Buttons for micro-adjustments
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline, size: 20),
                              onPressed: currentVal > 0
                                  ? () {
                                      setState(() {
                                        final newValue = (currentVal - 1).clamp(0.0, 100.0);
                                        _tempAllocations[cat.id] = newValue;
                                        _controllers[cat.id]?.text = newValue.toStringAsFixed(0);
                                      });
                                    }
                                  : null,
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline, size: 20),
                              onPressed: currentVal < 100
                                  ? () {
                                      setState(() {
                                        final newValue = (currentVal + 1).clamp(0.0, 100.0);
                                        _tempAllocations[cat.id] = newValue;
                                        _controllers[cat.id]?.text = newValue.toStringAsFixed(0);
                                      });
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

          const SizedBox(height: 16.0),

          // Live Sum Indicator
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: isSumValid
                  ? const Color(0xFFD8F3DC).withAlpha(100) // soft light green
                  : const Color(0xFFFFE5EC), // soft light red
              border: Border.all(
                color: isSumValid ? const Color(0xFF2D6A4F) : const Color(0xFFD90429),
              ),
              borderRadius: BorderRadius.circular(8.0),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isSumValid ? Icons.check_circle : Icons.warning,
                      color: isSumValid ? const Color(0xFF2D6A4F) : const Color(0xFFD90429),
                    ),
                    const SizedBox(width: 8.0),
                    Text(
                      isSumValid
                          ? 'Total allocation equals exactly 100%!'
                          : 'Allocation sum must be 100%!',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        color: isSumValid ? const Color(0xFF2D6A4F) : const Color(0xFFD90429),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${sum.toStringAsFixed(0)}% / 100%',
                  style: GoogleFonts.firaCode(
                    fontWeight: FontWeight.bold,
                    fontSize: 16.0,
                    color: isSumValid ? const Color(0xFF2D6A4F) : const Color(0xFFD90429),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24.0),

          // Commit Comment Field
          TextField(
            controller: commentController,
            decoration: InputDecoration(
              labelText: 'Commit Comment',
              hintText: 'e.g., rebalance savings allocation / adjustment',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
              ),
              labelStyle: GoogleFonts.outfit(),
              hintStyle: GoogleFonts.outfit(color: Colors.grey[400]),
            ),
            style: GoogleFonts.outfit(),
          ),

          const SizedBox(height: 24.0),

          // Save / Cancel Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Cancel',
                  style: GoogleFonts.outfit(),
                ),
              ),
              const SizedBox(width: 12.0),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4361EE),
                  disabledBackgroundColor: const Color(0xFFE5E7EB),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                onPressed: isSumValid
                    ? () {
                        widget.state.updateAllocations(
                          _tempAllocations,
                          commentController.text,
                        );
                        widget.onSaved();
                        Navigator.pop(context);
                      }
                    : null,
                child: Text(
                  'Save Allocations',
                  style: GoogleFonts.outfit(
                    color: isSumValid ? Colors.white : Colors.grey[600],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
