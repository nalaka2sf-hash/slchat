import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'chat_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  String searchText = "";

  Future<void> sendFriendRequest(String receiverId) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) return;

    if (currentUser.uid == receiverId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You can't send a request to yourself"),
        ),
      );
      return;
    }

    final existing = await FirebaseFirestore.instance
        .collection("friend_requests")
        .where("senderId", isEqualTo: currentUser.uid)
        .where("receiverId", isEqualTo: receiverId)
        .where("status", isEqualTo: "pending")
        .get();

    if (existing.docs.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Friend request already sent"),
        ),
      );
      return;
    }

    await FirebaseFirestore.instance.collection("friend_requests").add({
      "senderId": currentUser.uid,
      "receiverId": receiverId,
      "status": "pending",
      "timestamp": FieldValue.serverTimestamp(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Friend request sent"),
      ),
    );
  }

  Future<bool> isFriend(String otherUserId) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) return false;

    final result = await FirebaseFirestore.instance
        .collection("friends")
        .where(
      Filter.or(
        Filter.and(
          Filter("user1", isEqualTo: currentUser.uid),
          Filter("user2", isEqualTo: otherUserId),
        ),
        Filter.and(
          Filter("user1", isEqualTo: otherUserId),
          Filter("user2", isEqualTo: currentUser.uid),
        ),
      ),
    )
        .get();

    return result.docs.isNotEmpty;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Search Users"),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: "Search users...",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  searchText = value.toLowerCase();
                });
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("users")
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (!snapshot.hasData ||
                    snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text("No users found"),
                  );
                }

                final users = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data["name"] ?? "")
                      .toString()
                      .toLowerCase();

                  return name.contains(searchText);
                }).toList();

                if (users.isEmpty) {
                  return const Center(
                    child: Text("No users found"),
                  );
                }

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final data =
                    users[index].data() as Map<String, dynamic>;

                    final status = data["status"] ?? "offline";

                    return ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person),
                      ),
                      title: Text(
                        data["name"] ?? "No Name",
                        style: TextStyle(
                          color: status == "online"
                              ? Colors.green
                              : Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(data["email"] ?? ""),
                      trailing: FutureBuilder<bool>(
                        future: isFriend(users[index].id),
                        builder: (context, friendSnapshot) {
                          final isAlreadyFriend =
                              friendSnapshot.data ?? false;

                          if (isAlreadyFriend) {
                            return IconButton(
                              icon: const Icon(
                                Icons.chat,
                                color: Colors.green,
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ChatScreen(
                                      receiverId: users[index].id,
                                      receiverName:
                                      data["name"] ?? "User",
                                    ),
                                  ),
                                );
                              },
                            );
                          }

                          return IconButton(
                            icon: const Icon(
                              Icons.person_add,
                              color: Colors.blue,
                            ),
                            onPressed: () async {
                              await sendFriendRequest(
                                  users[index].id);
                            },
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}