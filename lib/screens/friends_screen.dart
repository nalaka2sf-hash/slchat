import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'chat_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
final currentUser = FirebaseAuth.instance.currentUser!;
@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: const Text("My Friends"),
),
body: StreamBuilder<QuerySnapshot>(
stream: FirebaseFirestore.instance
.collection("friends")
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
child: Text("No friends yet"),
);
}

final friends = snapshot.data!.docs.where((doc) {
final data = doc.data() as Map<String, dynamic>;

return data["user1"] == currentUser.uid ||
data["user2"] == currentUser.uid;
}).toList();

if (friends.isEmpty) {
return const Center(
child: Text("No friends yet"),
);
}

return ListView.builder(
itemCount: friends.length,
itemBuilder: (context, index) {
final data =
friends[index].data() as Map<String, dynamic>;

final friendId =
data["user1"] == currentUser.uid
? data["user2"]
: data["user1"];
return FutureBuilder<DocumentSnapshot>(
  future: FirebaseFirestore.instance
      .collection("users")
      .doc(friendId)
      .get(),
  builder: (context, userSnapshot) {
    if (!userSnapshot.hasData) {
      return const ListTile(
        title: Text("Loading..."),
      );
    }

    final userData = userSnapshot.data!.data()
    as Map<String, dynamic>;

    final status = userData["status"] ?? "offline";

    Color nameColor;

    if (status == "online") {
      nameColor = Colors.green;
    } else if (status == "away") {
      nameColor = Colors.orange;
    } else {
      nameColor = Colors.grey;
    }

    return ListTile(
      leading: const CircleAvatar(
        child: Icon(Icons.person),
      ),
      title: Text(
        userData["name"] ?? "Unknown User",
        style: TextStyle(
          color: nameColor,
          fontWeight: FontWeight.bold,
        ),
      ),
      subtitle: Text(userData["email"] ?? ""),
      trailing: IconButton(
        icon: const Icon(Icons.chat),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatScreen(
                receiverId: friendId,
                receiverName: userData["name"] ?? "User",
              ),
            ),
          );
        },
      ),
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