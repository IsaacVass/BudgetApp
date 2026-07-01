import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/category.dart';
import '../../state/budget_state.dart';

class CategoryDialog extends StatefulWidget {
  final BudgetState state;
  final Category? categoryToEdit;

  const CategoryDialog({
    super.key,
    required this.state,
    this.categoryToEdit,
  });

  @override
  State<CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<CategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final descController = TextEditingController();
  final emojiController = TextEditingController();
  final commentController = TextEditingController();

  final List<String> _popularEmojis = [
    '🍕', '🍔', '🛒', '🏠', '🚗', '🍿', '🎮', '✈️', '👕', '🏥', '📚', '💰', '🐷', '💡', '🛡️', '🎁'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.categoryToEdit != null) {
      nameController.text = widget.categoryToEdit!.name;
      descController.text = widget.categoryToEdit!.description;
      emojiController.text = widget.categoryToEdit!.emoji;
    } else {
      emojiController.text = '📁';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.categoryToEdit != null;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      title: Text(
        isEditing ? 'Edit Category' : 'Create Category',
        style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Emoji Field with Quick Selectors
              Text(
                'ICON / EMOJI',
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
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Center(
                      child: Text(
                        emojiController.text,
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: emojiController,
                      decoration: InputDecoration(
                        hintText: 'Enter emoji',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                      ),
                      maxLength: 2,
                      style: GoogleFonts.outfit(),
                      onChanged: (val) {
                        setState(() {});
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8.0),
              // Quick emojis grid
              Wrap(
                spacing: 8.0,
                runSpacing: 4.0,
                children: _popularEmojis.map((emoji) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(4.0),
                    onTap: () {
                      setState(() {
                        emojiController.text = emoji;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Text(
                        emoji,
                        style: const TextStyle(fontSize: 20.0),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16.0),

              // Category Name
              Text(
                'CATEGORY NAME',
                style: GoogleFonts.outfit(
                  fontSize: 10.0,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF9CA3AF),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8.0),
              TextFormField(
                controller: nameController,
                decoration: InputDecoration(
                  hintText: 'e.g., Subscriptions',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                style: GoogleFonts.outfit(),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Enter a category name';
                  return null;
                },
              ),
              const SizedBox(height: 16.0),

              // Description
              Text(
                'DESCRIPTION',
                style: GoogleFonts.outfit(
                  fontSize: 10.0,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF9CA3AF),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8.0),
              TextFormField(
                controller: descController,
                decoration: InputDecoration(
                  hintText: 'e.g., Netflix, Spotify, gym, etc.',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                style: GoogleFonts.outfit(),
                maxLines: 2,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Enter a description';
                  return null;
                },
              ),
              const SizedBox(height: 16.0),

              // Commit Message input (since adding/editing categories changes allocations)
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
                  hintText: isEditing
                      ? 'e.g., Updated descriptions'
                      : 'e.g., Initialized new tracking target',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                style: GoogleFonts.outfit(),
              ),

              if (!isEditing) ...[
                const SizedBox(height: 12.0),
                Text(
                  '* New categories initialize with a starting balance of \$0.00 and 0% target allocation. You can reallocate percentages on the dashboard.',
                  style: GoogleFonts.outfit(
                    fontSize: 11.0,
                    fontStyle: FontStyle.italic,
                    color: const Color(0xFF4B5563),
                  ),
                ),
              ],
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
            backgroundColor: const Color(0xFF4361EE),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
          ),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final name = nameController.text;
              final desc = descController.text;
              final emoji = emojiController.text;
              final comment = commentController.text;

              if (isEditing) {
                widget.state.editCategory(
                  widget.categoryToEdit!,
                  name,
                  desc,
                  emoji,
                  widget.categoryToEdit!.allocationPercentage,
                  comment,
                );
              } else {
                widget.state.addCategory(name, desc, emoji, 0.0, comment);
              }
              Navigator.pop(context);
            }
          },
          child: Text(
            isEditing ? 'Save Changes' : 'Create & Commit',
            style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
