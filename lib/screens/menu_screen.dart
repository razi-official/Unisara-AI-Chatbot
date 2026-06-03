import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CustomDrawer extends StatefulWidget {
  final String? currentChatId;
  final VoidCallback onNewChat;
  final ValueChanged<String> onOpenChat;
  final Future<void> Function(String chatId, String title) onRenameChat;
  final Future<void> Function(String chatId) onDeleteChat;

  const CustomDrawer({
    Key? key,
    required this.currentChatId,
    required this.onNewChat,
    required this.onOpenChat,
    required this.onRenameChat,
    required this.onDeleteChat,
  }) : super(key: key);

  @override
  State<CustomDrawer> createState() => _CustomDrawerState();
}

class _CustomDrawerState extends State<CustomDrawer> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  User? get _user => FirebaseAuth.instance.currentUser;

  CollectionReference<Map<String, dynamic>>? get _chatCollection {
    final user = _user;
    if (user == null) {
      return null;
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('chats');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final chats = _chatCollection;

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _searchController,
                enabled: chats != null,
                onChanged: (value) {
                  setState(() {
                    _query = value.trim().toLowerCase();
                  });
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  hintText: 'Search chats',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _query = '';
                            });
                          },
                          icon: const Icon(Icons.close),
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.add_comment),
              title: const Text('New chat'),
              onTap: () {
                Navigator.pop(context);
                widget.onNewChat();
              },
            ),
            const Divider(height: 1),
            Expanded(
              child: chats == null
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Sign in to save and search chat history.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: chats
                          .orderBy('updatedAt', descending: true)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(
                            child: Text('Could not load chat history.'),
                          );
                        }

                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final docs = snapshot.data!.docs.where((doc) {
                          if (_query.isEmpty) {
                            return true;
                          }

                          final data = doc.data();
                          final title =
                              data['title']?.toString().toLowerCase() ?? '';
                          final lastMessage =
                              data['lastMessage']?.toString().toLowerCase() ??
                                  '';

                          return title.contains(_query) ||
                              lastMessage.contains(_query);
                        }).toList();

                        if (docs.isEmpty) {
                          return Center(
                            child: Text(
                              _query.isEmpty
                                  ? 'No saved chats yet.'
                                  : 'No chats match your search.',
                            ),
                          );
                        }

                        return ListView.builder(
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            final doc = docs[index];
                            final data = doc.data();
                            final title =
                                data['title']?.toString() ?? 'Saved chat';
                            final lastMessage =
                                data['lastMessage']?.toString() ?? '';

                            return ListTile(
                              selected: widget.currentChatId == doc.id,
                              leading: const Icon(Icons.chat_bubble_outline),
                              title: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: lastMessage.isEmpty
                                  ? null
                                  : Text(
                                      lastMessage,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'rename') {
                                    _showRenameDialog(doc.id, title);
                                  } else if (value == 'delete') {
                                    _showDeleteDialog(doc.id, title);
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'rename',
                                    child: Text('Rename'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete'),
                                  ),
                                ],
                              ),
                              onTap: () {
                                Navigator.pop(context);
                                widget.onOpenChat(doc.id);
                              },
                            );
                          },
                        );
                      },
                    ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: CircleAvatar(
                child: Text(_initialFor(user)),
              ),
              title: Text(user?.displayName?.trim().isNotEmpty == true
                  ? user!.displayName!
                  : user?.email ?? 'Guest user'),
              subtitle: Text(user == null ? 'Not signed in' : 'View profile'),
              trailing: const Icon(Icons.settings),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SettingsPage()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _initialFor(User? user) {
    final source = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!
        : user?.email;

    if (source == null || source.isEmpty) {
      return 'G';
    }

    return source.substring(0, 1).toUpperCase();
  }

  Future<void> _showRenameDialog(String chatId, String currentTitle) async {
    final controller = TextEditingController(text: currentTitle);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Rename chat'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Chat title',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (newTitle != null) {
      await widget.onRenameChat(chatId, newTitle);
    }
  }

  Future<void> _showDeleteDialog(String chatId, String title) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete chat?'),
          content: Text('This will permanently delete "$title".'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      await widget.onDeleteChat(chatId);
    }
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({Key? key}) : super(key: key);

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _nameController = TextEditingController();
  bool _isSaving = false;

  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _nameController.text = _user?.displayName ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final user = _user;
    if (user == null) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await user.updateDisplayName(_nameController.text.trim());
      await user.reload();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _signUserOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _sendVerificationEmail() async {
    final user = _user;
    if (user == null || user.emailVerified) {
      return;
    }

    await user.sendEmailVerification();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Verification email sent.')),
    );
  }

  Future<void> _deleteAccount() async {
    final user = _user;
    if (user == null) {
      return;
    }

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete account?'),
          content: const Text(
            'This permanently deletes your account and saved chats. You may need to sign in again first if Firebase requires recent login.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete account'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await _deleteUserChats(user.uid);
      await user.delete();
      if (mounted) {
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.code == 'requires-recent-login'
                ? 'Sign out, sign in again, then delete your account.'
                : e.message ?? 'Could not delete account.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _deleteUserChats(String uid) async {
    final chats = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('chats')
        .get();

    for (final chat in chats.docs) {
      final messages = await chat.reference.collection('messages').get();
      final batch = FirebaseFirestore.instance.batch();
      for (final message in messages.docs) {
        batch.delete(message.reference);
      }
      batch.delete(chat.reference);
      await batch.commit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            user?.email ?? 'Guest user',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameController,
            enabled: user != null && !_isSaving,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Display name',
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: user == null || _isSaving ? null : _saveProfile,
            icon: _isSaving
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            label: const Text('Save profile'),
          ),
          const SizedBox(height: 24),
          if (user != null && !user.emailVerified) ...[
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _sendVerificationEmail,
              icon: const Icon(Icons.mark_email_unread),
              label: const Text('Resend verification email'),
            ),
            const SizedBox(height: 12),
          ],
          ElevatedButton.icon(
            onPressed: user == null ? null : _signUserOut,
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: user == null || _isSaving ? null : _deleteAccount,
            icon: const Icon(Icons.delete_forever),
            label: const Text('Delete account'),
          ),
        ],
      ),
    );
  }
}
