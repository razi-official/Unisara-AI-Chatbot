import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/model/message.dart';
import '../utils/constants.dart';
import 'menu_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({Key? key}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _userMessage = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Message> _messages = [];

  bool _isLoading = false;
  bool _isFetchingHistory = true;
  String? _currentChatId;
  String _currentChatTitle = 'New chat';

  User? get _user => FirebaseAuth.instance.currentUser;

  bool get _isGuest => _user == null;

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
  void initState() {
    super.initState();
    _loadMostRecentChat();
  }

  Future<void> _loadMostRecentChat() async {
    final chats = _chatCollection;
    if (chats == null) {
      setState(() {
        _isFetchingHistory = false;
      });
      return;
    }

    try {
      final snapshot =
          await chats.orderBy('updatedAt', descending: true).limit(1).get();
      if (!mounted) {
        return;
      }

      if (snapshot.docs.isEmpty) {
        setState(() {
          _isFetchingHistory = false;
        });
        return;
      }

      await _openChat(snapshot.docs.first.id);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isFetchingHistory = false;
      });
      _showSnackBar('Could not load chat history.');
    }
  }

  Future<void> _openChat(String chatId) async {
    final chats = _chatCollection;
    if (chats == null) {
      return;
    }

    setState(() {
      _isFetchingHistory = true;
    });

    try {
      final chatDoc = await chats.doc(chatId).get();
      final messagesSnapshot =
          await chats.doc(chatId).collection('messages').orderBy('date').get();

      if (!mounted) {
        return;
      }

      setState(() {
        _currentChatId = chatId;
        _currentChatTitle =
            chatDoc.data()?['title']?.toString() ?? 'Saved chat';
        _messages
          ..clear()
          ..addAll(
            messagesSnapshot.docs.map(
              (doc) => Message.fromMap(doc.data()),
            ),
          );
        _isFetchingHistory = false;
      });

      _scrollToBottom();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isFetchingHistory = false;
      });
      _showSnackBar('Could not open this chat.');
    }
  }

  void _startNewChat() {
    setState(() {
      _currentChatId = null;
      _currentChatTitle = 'New chat';
      _messages.clear();
      _userMessage.clear();
      _isLoading = false;
      _isFetchingHistory = false;
    });
  }

  Future<String?> _ensureChatExists(String firstMessage) async {
    final chats = _chatCollection;
    final user = _user;
    if (chats == null || user == null) {
      return null;
    }

    if (_currentChatId != null) {
      return _currentChatId;
    }

    final title = _createTitle(firstMessage);
    final doc = await chats.add({
      'title': title,
      'userId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    setState(() {
      _currentChatId = doc.id;
      _currentChatTitle = title;
    });

    return doc.id;
  }

  Future<void> _saveMessage(String chatId, Message message) async {
    final chats = _chatCollection;
    if (chats == null) {
      return;
    }

    await chats.doc(chatId).collection('messages').add(message.toMap());
    await chats.doc(chatId).update({
      'lastMessage': message.message,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> sendMessage() async {
    final messageText = _userMessage.text.trim();
    if (messageText.isEmpty) {
      _showSnackBar('Type a message first.');
      return;
    }

    _userMessage.clear();
    final userMessage = Message(
      isUser: true,
      message: messageText,
      date: DateTime.now(),
    );
    final loadingMessage = Message(
      isUser: false,
      message: 'UniSara is typing...',
      date: DateTime.now(),
    );

    setState(() {
      _messages.add(userMessage);
      _messages.add(loadingMessage);
      _isLoading = true;
    });
    _scrollToBottom();

    String? chatId;
    try {
      chatId = await _ensureChatExists(messageText);
      if (chatId != null) {
        await _saveMessage(chatId, userMessage);
      }

      final assistantResponse = await _requestAssistantResponse();
      final assistantMessage = Message(
        isUser: false,
        message: assistantResponse,
        date: DateTime.now(),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _messages.removeLast();
        _messages.add(assistantMessage);
        _isLoading = false;
      });

      if (chatId != null) {
        await _saveMessage(chatId, assistantMessage);
      }
      _scrollToBottom();
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        if (_messages.isNotEmpty &&
            _messages.last.message == loadingMessage.message) {
          _messages.removeLast();
        }
        _isLoading = false;
      });
      _showSnackBar('Could not get a response. Please try again.');
    }
  }

  Future<String> _requestAssistantResponse() async {
    final recentMessages = _messages
        .where((message) => message.message != 'UniSara is typing...')
        .toList()
        .reversed
        .take(12)
        .toList()
        .reversed
        .map(
          (message) => {
            'role': message.isUser ? 'user' : 'assistant',
            'content': message.message,
          },
        )
        .toList();

    final idToken = await _user?.getIdToken();
    final response = await http.post(
      Uri.parse('${Constants.apiBaseUrl}/chat'),
      headers: <String, String>{
        'Content-Type': 'application/json',
        if (idToken != null) 'Authorization': 'Bearer $idToken',
      },
      body: jsonEncode({
        'messages': recentMessages,
      }),
    );

    if (response.statusCode != 200) {
      final errorData = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(errorData['error'] ?? 'Chat request failed');
    }

    final responseData = jsonDecode(response.body) as Map<String, dynamic>;
    return responseData['reply'].toString().trim();
  }

  String _createTitle(String text) {
    final normalized = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= 40) {
      return normalized;
    }

    return '${normalized.substring(0, 40)}...';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _showSnackBar(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _userMessage.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentChatTitle),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'New chat',
            onPressed: _startNewChat,
            icon: Image.asset('assets/newChat.png'),
          ),
        ],
      ),
      drawer: CustomDrawer(
        currentChatId: _currentChatId,
        onNewChat: _startNewChat,
        onOpenChat: _openChat,
        onRenameChat: _renameChat,
        onDeleteChat: _deleteChat,
      ),
      body: Column(
        children: [
          if (_isGuest)
            Material(
              color: Colors.amber.shade100,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Guest chats are not saved. Sign in to keep your history.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          Expanded(
            child: _isFetchingHistory
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? const Center(
                        child: Text('Start a conversation with UniSara.'),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _messages[index];
                          return Messages(
                            key: ValueKey(
                                '${message.date.microsecondsSinceEpoch}-$index'),
                            isUser: message.isUser,
                            message: message.message,
                            date: message.date,
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 160),
                      child: TextField(
                        controller: _userMessage,
                        enabled: !_isLoading,
                        maxLines: null,
                        textInputAction: TextInputAction.newline,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          labelText: 'Message',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 50,
                    width: 50,
                    child: IconButton(
                      tooltip: 'Send',
                      onPressed: _isLoading ? null : sendMessage,
                      icon: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _renameChat(String chatId, String title) async {
    final chats = _chatCollection;
    if (chats == null) {
      return;
    }

    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      _showSnackBar('Chat title cannot be empty.');
      return;
    }

    await chats.doc(chatId).update({
      'title': cleanTitle,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (_currentChatId == chatId) {
      setState(() {
        _currentChatTitle = cleanTitle;
      });
    }
  }

  Future<void> _deleteChat(String chatId) async {
    final chats = _chatCollection;
    if (chats == null) {
      return;
    }

    final messages = await chats.doc(chatId).collection('messages').get();
    final batch = FirebaseFirestore.instance.batch();
    for (final message in messages.docs) {
      batch.delete(message.reference);
    }
    batch.delete(chats.doc(chatId));
    await batch.commit();

    if (_currentChatId == chatId) {
      _startNewChat();
    }
  }
}

class Messages extends StatelessWidget {
  final bool isUser;
  final String message;
  final DateTime date;

  const Messages({
    Key? key,
    required this.isUser,
    required this.message,
    required this.date,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final senderName = isUser ? 'You' : 'UniSara';
    final userInitial = isUser ? 'Y' : senderName[0];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                isUser
                    ? CircleAvatar(
                        backgroundColor: const Color.fromARGB(255, 0, 37, 67),
                        radius: 11,
                        child: Text(
                          userInitial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                          ),
                        ),
                      )
                    : Image.asset(
                        'assets/ic_launcher.png',
                        width: 22,
                        height: 22,
                      ),
                const SizedBox(width: 8),
                Text(
                  senderName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 44, right: 30),
            child: Text(
              message,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
