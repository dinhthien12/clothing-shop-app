import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/message.dart';
import '../../providers/auth_provider.dart';
import 'widgets/message_bubble.dart';

const String kShopSenderId = "shop";

class ChatDetailScreen extends StatefulWidget {
  final String uid; // id của đoạn chat = uid của khách hàng
  final bool isShopView; // true nếu đang mở màn hình dưới vai trò shop

  const ChatDetailScreen({
    super.key,
    required this.uid,
    this.isShopView = false,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isSending = false;

  CollectionReference<Map<String, dynamic>> get _messagesRef => _firestore
      .collection("chats")
      .doc(widget.uid)
      .collection("messages");

  DocumentReference<Map<String, dynamic>> get _chatDocRef =>
      _firestore.collection("chats").doc(widget.uid);

  // Ai đang xem màn hình này thì đó là "mình"
  String get _currentSenderId => widget.isShopView ? kShopSenderId : widget.uid;

  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  Future<void> _markAsRead() async {
    // Bên nào đang mở đoạn chat thì đánh dấu đã đọc hết phía bên đó
    final field = widget.isShopView ? "unreadByShop" : "unreadByCustomer";
    await _chatDocRef.set(
      {field: 0},
      SetOptions(merge: true),
    );
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _controller.clear();

    try {
      await _messagesRef.add({
        "text": text,
        "senderId": _currentSenderId,
        "createdAt": FieldValue.serverTimestamp(),
      });

      final chatUpdate = <String, dynamic>{
        "lastMessage": text,
        "lastMessageTime": FieldValue.serverTimestamp(),
        "lastSenderId": _currentSenderId,
      };

      if (widget.isShopView) {
        // Shop vừa gửi -> khách có thêm 1 tin chưa đọc, shop đã đọc hết (0)
        chatUpdate["unreadByCustomer"] = FieldValue.increment(1);
        chatUpdate["unreadByShop"] = 0;
      } else {
        // Khách vừa gửi -> shop có thêm 1 tin chưa đọc, khách đã đọc hết (0)
        final auth = context.read<AuthProvider>();
        chatUpdate["customerName"] = auth.userName ?? '';
        chatUpdate["customerEmail"] = auth.userEmail ?? '';
        chatUpdate["unreadByShop"] = FieldValue.increment(1);
        chatUpdate["unreadByCustomer"] = 0;
      }

      await _chatDocRef.set(chatUpdate, SetOptions(merge: true));

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gửi tin nhắn thất bại. Thử lại sau.")),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isShopView ? "Khách: ${widget.uid}" : "KTK Shop"),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _messagesRef.orderBy("createdAt", descending: false).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      "Không tải được tin nhắn.\nVui lòng kiểm tra kết nối mạng.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      "Xin chào 👋\nKTK Shop có thể hỗ trợ gì cho bạn?",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToBottom();
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.only(top: 10),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final message = Message.fromFirestore(
                      docs[index].data(),
                      _currentSenderId, // "mình" là ai thì so theo người đó
                    );
                    return MessageBubble(message: message);
                  },
                );
              },
            ),
          ),

          const Divider(height: 1),

          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: widget.isShopView
                            ? "Trả lời khách..."
                            : "Nhập tin nhắn...",
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: widget.isShopView ? Colors.black : Colors.blue,
                    child: IconButton(
                      onPressed: _isSending ? null : _sendMessage,
                      icon: _isSending
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.send, color: Colors.white),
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
}