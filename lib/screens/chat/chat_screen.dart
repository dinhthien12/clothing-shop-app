import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../login/login_screen.dart';
import 'chat_detail_screen.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (!authProvider.isLoggedIn) {
      return _buildLoginPrompt(context);
    }

    final uid = authProvider.user!.uid; // đổi lại theo field thực tế trong AuthProvider

    return Scaffold(
      appBar: AppBar(
        title: const Text("Tin nhắn"),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection("chats")
            .doc(uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildErrorState();
          }

          final data = snapshot.data?.data();

          if (data == null) {
            return _buildChatTile(
              context: context,
              uid: uid,
              lastMessage: "Xin chào 👋 KTK Shop có thể hỗ trợ gì cho bạn?",
              time: null,
              unreadCount: 0,
            );
          }

          final lastMessage = data["lastMessage"] as String? ??
              "Xin chào 👋 KTK Shop có thể hỗ trợ gì cho bạn?";
          final timestamp = data["lastMessageTime"] as Timestamp?;
          // Đổi từ "unreadCount" cũ -> "unreadByCustomer" (số tin từ shop mà khách chưa đọc)
          final unreadCount = (data["unreadByCustomer"] as int?) ?? 0;

          return _buildChatTile(
            context: context,
            uid: uid,
            lastMessage: lastMessage,
            time: timestamp?.toDate(),
            unreadCount: unreadCount,
          );
        },
      ),
    );
  }

  Widget _buildChatTile({
    required BuildContext context,
    required String uid,
    required String lastMessage,
    required DateTime? time,
    required int unreadCount,
  }) {
    return ListView(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: const CircleAvatar(
            radius: 26,
            backgroundColor: Colors.blue,
            child: Icon(Icons.store, color: Colors.white),
          ),
          title: const Text(
            "KTK Shop",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            lastMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: unreadCount > 0 ? FontWeight.w600 : FontWeight.normal,
              color: unreadCount > 0 ? Colors.black87 : Colors.grey.shade600,
            ),
          ),
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _formatTime(time),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              if (unreadCount > 0) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    unreadCount > 9 ? "9+" : "$unreadCount",
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ],
            ],
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatDetailScreen(uid: uid),
              ),
            );
          },
        ),
        const Divider(height: 1),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              "Không thể tải tin nhắn.\nVui lòng kiểm tra kết nối mạng.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginPrompt(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Tin nhắn"),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.chat_bubble_outline,
                size: 90,
                color: Colors.grey,
              ),
              const SizedBox(height: 20),
              const Text(
                "Đăng nhập để trò chuyện với KTK Shop",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Bạn có thể hỏi về sản phẩm,\nđơn hàng hoặc chương trình khuyến mãi.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                  child: const Text("Đăng nhập"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime? time) {
    if (time == null) return "";

    final now = DateTime.now();
    final isToday = time.year == now.year &&
        time.month == now.month &&
        time.day == now.day;

    if (isToday) {
      final hh = time.hour.toString().padLeft(2, '0');
      final mm = time.minute.toString().padLeft(2, '0');
      return "$hh:$mm";
    }

    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = time.year == yesterday.year &&
        time.month == yesterday.month &&
        time.day == yesterday.day;

    if (isYesterday) return "Hôm qua";

    final dd = time.day.toString().padLeft(2, '0');
    final mo = time.month.toString().padLeft(2, '0');
    return "$dd/$mo/${time.year}";
  }
}