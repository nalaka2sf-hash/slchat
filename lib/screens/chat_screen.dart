import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';

class ChatScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;

  const ChatScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController messageController =
      TextEditingController();

  final currentUser = FirebaseAuth.instance.currentUser!;

  @override
  void initState() {
    super.initState();
    markMessagesAsSeen();
  }

  Future<void> markMessagesAsSeen() async {
    final snapshot = await FirebaseFirestore.instance
        .collection("messages")
        .where("senderId", isEqualTo: widget.receiverId)
        .where("receiverId", isEqualTo: currentUser.uid)
        .where("seen", isEqualTo: false)
        .get();
    for (final doc in snapshot.docs) {
      await doc.reference.update({
        "seen": true,
        "seenAt": FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> sendMessage() async {
    final text = messageController.text.trim();

    if (text.isEmpty) return;

    await FirebaseFirestore.instance
        .collection("messages")
        .add({
      "senderId": currentUser.uid,
      "receiverId": widget.receiverId,
      "message": text,
      "timestamp": FieldValue.serverTimestamp(),
      "seen": false,
      "seenAt": null,
    });

    messageController.clear();
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection("users")
              .doc(widget.receiverId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return Text(widget.receiverName);
            }

            final data = snapshot.data!.data() as Map<String, dynamic>?;
            final isOnline = data?["isOnline"] ?? false;
            final isTyping = data?["isTyping"] ?? false;
            final lastSeen = data?["lastSeen"] as Timestamp?;

            String status = "Offline";

            if (isOnline) {
              status = "🟢 Online";
            } else if (lastSeen != null) {
              status =
              "Last seen ${TimeOfDay.fromDateTime(lastSeen.toDate()).format(context)}";
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.receiverName,
                  style: const TextStyle(fontSize: 18),
                ),

                if (isTyping)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Lottie.asset(
                        'assets/animations/writing_hand.json',
                        width: 24,
                        height: 24,
                        repeat: true,
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        "Writing...",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  )
                else
                Text(
                  status,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
              ],
            );
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("messages")
                  .orderBy("timestamp", descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: Text("No messages"),
                  );
                }

                final messages = snapshot.data!.docs.where((doc) {
                  final data =
                      doc.data() as Map<String, dynamic>;

                  return (data["senderId"] ==
                              currentUser.uid &&
                          data["receiverId"] ==
                              widget.receiverId) ||

                      (data["senderId"] ==
                              widget.receiverId &&
                        data["receiverId"] ==
                            currentUser.uid);
                }).toList();

                if (messages.isEmpty) {
                  return const Center(
                    child: Text("No messages yet"),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(10),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data()
                        as Map<String, dynamic>;

                    final isMe =
                        data["senderId"] == currentUser.uid;

                    final timestamp =
                        data["timestamp"] as Timestamp?;

                    final time = timestamp != null
                        ? DateFormat("hh:mm a")
                            .format(timestamp.toDate())
                        : "";
                return Align(
                  alignment: isMe
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(
                      maxWidth: 280,
                    ),
                    margin: const EdgeInsets.symmetric(
                      vertical: 5,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe
                          ? Colors.blue
                          : Colors.grey.shade300,
                      borderRadius:
                          BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.end,
                      children: [
                        Text(
                          data["message"] ?? "",
                          style: TextStyle(
                            fontSize: 16,
                            color: isMe
                                ? Colors.white
                                : Colors.black,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              time,
                              style: TextStyle(
                                fontSize: 11,
                                color: isMe
                                    ? Colors.white70
                                    : Colors.black54,
                              ),
                            ),
                            if (isMe) ...[
                              const SizedBox(width: 5),
                              Icon(
                                data["seen"] == true
                                    ? Icons.done_all
                                    : Icons.done,
                                size: 16,
                                color: data["seen"] == true
                                    ? Colors.lightBlueAccent
                                    : Colors.white70,
                              ),
                            ],
                           ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
          Container(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,

                    onChanged: (value) async {
                      await FirebaseFirestore.instance
                          .collection("users")
                          .doc(currentUser.uid)
                          .update({
                        "isTyping": value.trim().isNotEmpty,
                      });
                    },

                    decoration: InputDecoration(
                      hintText: "Type a message...",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),

                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => sendMessage(),
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.blue,
                  child: IconButton(
                    onPressed: sendMessage,
                    icon: const Icon(
                      Icons.send,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}