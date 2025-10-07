import 'package:flutter/material.dart';
import '../models/note.dart';

class NoteCard extends StatelessWidget {
  final Note note;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onToggleFavorite;

  const NoteCard({
    super.key,
    required this.note,
    required this.onDelete,
    required this.onEdit,
    required this.onToggleFavorite,
  });

  Color get _cardColor {
    switch (note.category) {
      case 'Office':
        return Colors.pink[100]!;
      case 'Home':
        return Colors.purple[100]!;
      default:
        return Colors.blue[100]!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final time = '${note.dateTime.day} Aug ${note.dateTime.hour.toString().padLeft(2, '0')}:${note.dateTime.minute.toString().padLeft(2, '0')} ${note.dateTime.hour >= 12 ? 'PM' : 'AM'}';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                time,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: onToggleFavorite,
                    icon: Icon(note.isFavorite ? Icons.star : Icons.star_border),
                    color: Colors.amber,
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      const PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            note.title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(note.description),
        ],
      ),
    );
  }
}