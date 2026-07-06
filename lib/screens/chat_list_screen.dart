import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'chat_screen.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Chats"),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("users")
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text("No users found"),
            );
          }

          final users = snapshot.data!.docs.where((doc) {
            return doc.id != currentUser!.uid;
          }).toList();

          if (users.isEmpty) {
            return const Center(
              child: Text("No chats yet"),
            );
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final data =
              users[index].data() as Map<String, dynamic>;
              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection("messages")
                    .orderBy("timestamp", descending: true)
                    .snapshots(),
                builder: (context, msgSnapshot) {
                  String lastMessage = "No messages";
                  String lastTime = "";

                  if (msgSnapshot.hasData) {
                    for (var doc in msgSnapshot.data!.docs) {
                      final msg = doc.data() as Map<String, dynamic>;

                      final isChat =
                          (msg["senderId"] == currentUser!.uid &&
                              msg["receiverId"] == users[index].id) ||
                          (msg["senderId"] == users[index].id &&
                              msg["receiverId"] == currentUser.uid);

                      if (isChat) {
                        lastMessage = msg["message"] ?? "";

                        if (msg["timestamp"] != null) {
                          final date =
                              (msg["timestamp"] as Timestamp).toDate();
                          lastTime =
                              TimeOfDay.fromDateTime(date).format(context);
                        }

                        break;
                     }
                   }
                 }

                 return ListTile(
                   leading: const CircleAvatar(
                     child: Icon(Icons.person),
                   ),
                   title: Text(data["name"] ?? "User"),
                   subtitle: Text(
                     lastMessage,
                     maxLines: 1,
                     overflow: TextOverflow.ellipsis,
                   ),
                     trailing: StreamBuilder<QuerySnapshot>(
                     stream: FirebaseFirestore.instance
                         .collection("messages")
                         .where("senderId", isEqualTo: users[index].id)
                         .where("receiverId", isEqualTo: currentUser!.uid)
                         .where("seen", isEqualTo: false)
                         .snapshots(),
                     builder: (context, unreadSnapshot) {
                       final unreadCount = unreadSnapshot.data?.docs.length ?? 0;

                       return Column(
                         mainAxisAlignment: MainAxisAlignment.center,
                         crossAxisAlignment: CrossAxisAlignment.end,
                         children: [
                           Text(
                             lastTime,
                             style: const TextStyle(fontSize: 12),
                           ),
                           const SizedBox(height: 4),
                           if (unreadCount > 0)
                             Container(
                               padding: const EdgeInsets.all(6),
                               decoration: const BoxDecoration(
                                 color: Colors.green,
                                 shape: BoxShape.circle,
                               ),
                               child: Text(
                                 unreadCount.toString(),
                                 style: const TextStyle(
                                   color: Colors.white,
                                   fontSize: 11,
                                   fontWeight: FontWeight.bold,
                                 ),
                               ),
                             ),
                         ],
                       );
                     },
                   ),

                   onTap: () {
                     Navigator.push(
                       context,
                       MaterialPageRoute(
                         builder: (_) => ChatScreen(
                           receiverId: users[index].id,
                           receiverName: data["name"] ?? "User",
                         ),
                       ),
                     );
                   },
                 );
                },
              );
            },
          );
        },
      ),
    );
  }
}