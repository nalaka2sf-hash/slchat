import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class FriendRequestsScreen extends StatefulWidget {
  const FriendRequestsScreen({super.key});

  @override
  State<FriendRequestsScreen> createState() =>
      _FriendRequestsScreenState();
}

class _FriendRequestsScreenState
    extends State<FriendRequestsScreen> {

final currentUser = FirebaseAuth.instance.currentUser!;
Future<void> acceptRequest(
String requestId,
String senderId,
) async {
await FirebaseFirestore.instance
.collection("friend_requests")
.doc(requestId)
.update({
"status": "accepted",
});

await FirebaseFirestore.instance.collection("friends").add({
"user1": currentUser.uid,
"user2": senderId,
"timestamp": FieldValue.serverTimestamp(),
});
}

Future<void> rejectRequest(String requestId) async {
await FirebaseFirestore.instance
.collection("friend_requests")
.doc(requestId)
.update({
"status": "rejected",
});
}

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: const Text("Friend Requests"),
),
body: StreamBuilder<QuerySnapshot>(
stream: FirebaseFirestore.instance
.collection("friend_requests")
.where("receiverId", isEqualTo: currentUser.uid)
.where("status", isEqualTo: "pending")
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
child: Text("No friend requests"),
);
}

final requests = snapshot.data!.docs;

return ListView.builder(
itemCount: requests.length,
itemBuilder: (context, index) {
final data = requests[index].data()
as Map<String, dynamic>;
final requestId = requests[index].id;
final senderId = data["senderId"];

return FutureBuilder<DocumentSnapshot>(
  future: FirebaseFirestore.instance
      .collection("users")
      .doc(senderId)
      .get(),
  builder: (context, userSnapshot) {
    if (!userSnapshot.hasData) {
      return const ListTile(
        title: Text("Loading..."),
      );
    }

    final userData = userSnapshot.data!.data()
    as Map<String, dynamic>;

    return ListTile(
      leading: const CircleAvatar(
        child: Icon(Icons.person),
      ),
      title: Text(userData["name"] ?? "Unknown User"),
      subtitle: Text(userData["email"] ?? ""),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(
              Icons.check,
              color: Colors.green,
            ),
            onPressed: () {
              acceptRequest(
                requestId,
                senderId,
              );
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.close,
              color: Colors.red,
            ),
            onPressed: () {
              rejectRequest(requestId);
            },
          ),
        ],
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