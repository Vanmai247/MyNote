import 'package:flutter/material.dart';
import 'dart:async';  // Cho Timer reminder
import 'package:shared_preferences/shared_preferences.dart';  // Giữ cho dark mode
import 'package:share_plus/share_plus.dart';  // Cho export
import 'package:cloud_firestore/cloud_firestore.dart';  // Cho Firestore
import 'package:firebase_auth/firebase_auth.dart';  // Cho UID user và signOut
import '../models/note.dart';
import '../widgets/note_card.dart';
import 'add_edit_note_dialog.dart';

class MyNotesScreen extends StatefulWidget {
  const MyNotesScreen({super.key});

  @override
  State<MyNotesScreen> createState() => _MyNotesScreenState();
}

class _MyNotesScreenState extends State<MyNotesScreen> {
  String _selectedTab = 'All notes';
  String _sortBy = 'Date';  // Sort mặc định
  bool _isDarkMode = false;  // Dark mode
  final TextEditingController _searchController = TextEditingController();

  static const String _darkModeKey = 'is_dark_mode';  // Chỉ dùng cho theme

  @override
  void initState() {
    super.initState();
    _loadTheme();  // Load theme từ prefs
    _checkReminders();  // Check reminder từ Firestore
  }

  // Load theme từ SharedPreferences
  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = prefs.getBool(_darkModeKey) ?? false;
    });
  }

  // Save theme
  Future<void> _saveTheme(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, value);
  }

  // Check reminder (lấy notes từ subcollection user)
  void _checkReminders() {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('notes')
        .get()
        .then((snapshot) {
      final now = DateTime.now();
      for (final doc in snapshot.docs) {
        final note = Note.fromJson(doc.data());
        if (note.dateTime.isAfter(now.subtract(const Duration(minutes: 1))) &&
            note.dateTime.isBefore(now.add(const Duration(minutes: 1)))) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Nhắc nhở: ${note.title} lúc ${note.dateTime.hour}:${note.dateTime.minute}'),
                action: SnackBarAction(label: 'OK', onPressed: () {}),
              ),
            );
          }
        }
      }
    });
    // Check lại sau 1 phút
    Timer(const Duration(minutes: 1), _checkReminders);
  }

  // Stream load notes từ subcollection user (real-time) - Riêng cho từng tài khoản
  Stream<List<Note>> get _notesStream {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    var collection = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('notes');  // Subcollection theo UID

    return collection.snapshots().map((snapshot) {
      var notes = snapshot.docs.map((doc) {
        final data = doc.data();
        return Note.fromJson({...data, 'id': doc.id});
      }).toList();
      // Lọc tab
      if (_selectedTab == 'Office') {
        notes = notes.where((note) => note.category == 'Office').toList();
      } else if (_selectedTab == 'Home') {
        notes = notes.where((note) => note.category == 'Home').toList();
      }
      // Lọc search
      final query = _searchController.text.toLowerCase();
      if (query.isNotEmpty) {
        notes = notes
            .where((note) =>
        note.title.toLowerCase().contains(query) ||
            note.description.toLowerCase().contains(query))
            .toList();
      }
      // Sort
      switch (_sortBy) {
        case 'Alphabet':
          notes.sort((a, b) => a.title.compareTo(b.title));
          break;
        case 'Favorite':
          notes.sort((a, b) => (b.isFavorite ? 1 : 0).compareTo(a.isFavorite ? 1 : 0));
          break;
        default:  // Date
          notes.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      }
      return notes;
    });
  }

  // Thêm note vào subcollection user
  Future<void> _addNote(Note note) async {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('notes')
        .add(note.toJson());
  }

  // Cập nhật note trong subcollection user
  Future<void> _updateNote(String id, Note updatedNote) async {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('notes')
        .doc(id)
        .update(updatedNote.toJson());
  }

  // Xóa note trong subcollection user
  Future<void> _deleteNote(String id) async {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('notes')
        .doc(id)
        .delete();
  }

  // Toggle favorite trong subcollection user
  void _toggleFavorite(String id) {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('notes')
        .doc(id)
        .get()
        .then((doc) {
      if (doc.exists) {
        final data = doc.data()!;
        final note = Note.fromJson({...data, 'id': doc.id});
        final updated = note.copyWith(isFavorite: !note.isFavorite);
        _updateNote(id, updated);
      }
    });
  }

  // Toggle dark mode
  void _toggleDarkMode(bool value) {
    setState(() { _isDarkMode = value; });
    _saveTheme(value);
  }

  // Export notes từ subcollection user
  void _exportNotes() {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('notes')
        .get()
        .then((snapshot) {
      final exportText = snapshot.docs.map((doc) {
        final data = doc.data();
        final note = Note.fromJson({...data, 'id': doc.id});
        return '${note.title}: ${note.description} (${note.dateTime})';
      }).join('\n');
      Share.share('Danh sách notes:\n$exportText');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(  // Bỏ MaterialApp wrap để tránh nested
      appBar: AppBar(
        title: const Text('My Notes',
          style: TextStyle(
            fontSize: 26,  // Tăng size để nổi bật
            fontWeight: FontWeight.bold,  // Đậm hơn
            color: Colors.orange,  // Màu nổi bật (khớp theme)
          ),
        ),
        actions: [
          // Dropdown sort
          PopupMenuButton<String>(
            onSelected: (value) { setState(() { _sortBy = value; }); },
            itemBuilder: (context) => ['Date', 'Alphabet', 'Favorite'].map((s) => PopupMenuItem(value: s, child: Text(s))).toList(),
            initialValue: _sortBy,
          ),
          // Switch dark mode
          Switch(value: _isDarkMode, onChanged: _toggleDarkMode),
          // Nút export
          IconButton(onPressed: _exportNotes, icon: const Icon(Icons.share)),
          // Nút logout
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();  // Đăng xuất Firebase
              print('Đăng xuất thành công');  // Debug log (xem terminal)
            },
          ),
          const Icon(Icons.notifications),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
              ),
              onChanged: (value) => setState(() {}),
            ),
          ),
          // Tabs
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['All notes', 'Office', 'Home'].asMap().entries.map((entry) {
                final tab = entry.value;
                final isSelected = _selectedTab == tab;
                final isOffice = tab == 'Office';
                final isHome = tab == 'Home';
                LinearGradient gradient = isSelected
                    ? (isOffice ? LinearGradient(colors: [Colors.pink[300]!, Colors.pink[500]!]) : isHome ? LinearGradient(colors: [Colors.purple[300]!, Colors.purple[500]!]) : LinearGradient(colors: [Colors.grey[300]!, Colors.grey[500]!]))
                    : (isOffice ? LinearGradient(colors: [Colors.pink[100]!, Colors.pink[200]!]) : isHome ? LinearGradient(colors: [Colors.purple[100]!, Colors.purple[200]!]) : LinearGradient(colors: [Colors.grey[100]!, Colors.grey[200]!]));
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: GestureDetector(
                    onTap: () { setState(() { _selectedTab = tab; }); },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: isSelected ? 90 : 70,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: gradient,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: isSelected ? [BoxShadow(color: (isOffice ? Colors.pink : isHome ? Colors.purple : Colors.grey).withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))] : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Expanded(child: Text(tab, textAlign: TextAlign.center, style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 12))),
                          if (isSelected) Container(width: 3, height: 16, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(2))),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            // Sử dụng StreamBuilder để load từ Firestore
            child: StreamBuilder<List<Note>>(
              stream: _notesStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Lỗi: ${snapshot.error}'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final notes = snapshot.data ?? [];
                if (notes.isEmpty) {
                  return const Center(child: Text('No notes yet. Tap + to add one!', style: TextStyle(fontSize: 16, color: Colors.grey)));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    return NoteCard(
                      note: note,
                      onDelete: () => _deleteNote(note.id),
                      onEdit: () => _showEditDialog(note),
                      onToggleFavorite: () => _toggleFavorite(note.id),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (context) => AddEditNoteDialog(onSave: _addNote),
    );
  }

  void _showEditDialog(Note note) {
    showDialog(
      context: context,
      builder: (context) => AddEditNoteDialog(
        note: note,
        onSave: (updatedNote) => _updateNote(note.id, updatedNote),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}