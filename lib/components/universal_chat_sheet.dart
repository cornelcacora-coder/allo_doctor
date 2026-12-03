import '/auth/role_guard.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/flutter_flow_theme.dart';

// ═══════════════════════════════════════════════════════════════════════════
// SYSTÈME DE MESSAGERIE UNIVERSEL — Allô Docteur
//
// Utilisable entre tous les rôles :
//   Patient ↔ Médecin, Patient ↔ Pharmacie, Patient ↔ Clinique
//   Médecin ↔ Médecin, Pharmacie ↔ Livreur, etc.
//
// Firestore structure :
//   chats/{chatId}/                    — doc de conversation
//   chats/{chatId}/messages/{msgId}   — messages
//
// chatId = sorted([uid1, uid2]).join('_')
// ═══════════════════════════════════════════════════════════════════════════

/// Ouvre le chat entre l'utilisateur courant et un interlocuteur.
void openChat(
  BuildContext context, {
  required String otherUserId,
  required String otherUserName,
  String? otherUserRole,
  String? otherUserAvatar,
}) {
  showModalBottomSheet3D(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: MediaQuery.viewInsetsOf(ctx),
      child: UniversalChatSheet(
        otherUserId: otherUserId,
        otherUserName: otherUserName,
        otherUserRole: otherUserRole ?? '',
        otherUserAvatar: otherUserAvatar,
      ),
    ),
  );
}

/// Génère un chatId déterministe à partir de deux UIDs.
String buildChatId(String uid1, String uid2) {
  final ids = [uid1, uid2]..sort();
  return ids.join('_');
}

// ─────────────────────────────────────────────────────────────────────────────
// Widget principal de chat (bottom sheet)
// ─────────────────────────────────────────────────────────────────────────────
class UniversalChatSheet extends StatefulWidget {
  const UniversalChatSheet({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserRole = '',
    this.otherUserAvatar,
  });

  final String otherUserId;
  final String otherUserName;
  final String otherUserRole;
  final String? otherUserAvatar;

  @override
  State<UniversalChatSheet> createState() => _UniversalChatSheetState();
}

class _UniversalChatSheetState extends State<UniversalChatSheet> {
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _sending = false;

  late final String _chatId;
  late final CollectionReference<Map<String, dynamic>> _messagesRef;

  static const Color _primary = Color(0xFF007560);
  static const Color _sent = Color(0xFF007560);

  @override
  void initState() {
    super.initState();
    _chatId = buildChatId(currentUserUid, widget.otherUserId);
    _messagesRef = FirebaseFirestore.instance
        .collection('chats')
        .doc(_chatId)
        .collection('messages');
    _ensureChatDoc();
    _markAsRead();
  }

  Future<void> _ensureChatDoc() async {
    final myName = currentUserDisplayName.isNotEmpty
        ? currentUserDisplayName
        : 'Utilisateur';
    // Lecture du rôle depuis Firestore
    String myRole = '';
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserUid)
          .get();
      myRole = (userDoc.data()?['role'] as String?) ??
          (userDoc.data()?['userCategory'] as String?) ??
          '';
    } catch (_) {}

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(_chatId)
        .set({
      'participants': [currentUserUid, widget.otherUserId],
      'participantNames': {
        currentUserUid: myName,
        widget.otherUserId: widget.otherUserName,
      },
      'participantRoles': {
        currentUserUid: myRole,
        widget.otherUserId: widget.otherUserRole,
      },
      'updatedAt': FieldValue.serverTimestamp(),
      'unread_${widget.otherUserId}':
          FieldValue.increment(0), // ensure field exists
      'unread_$currentUserUid': 0, // current user has read
    }, SetOptions(merge: true));
  }

  Future<void> _markAsRead() async {
    try {
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(_chatId)
          .update({'unread_$currentUserUid': 0});
    } catch (_) {}
  }

  Future<void> _sendMessage() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    _ctrl.clear();
    try {
      final myName = currentUserDisplayName.isNotEmpty
          ? currentUserDisplayName
          : 'Utilisateur';
      // Lecture du rôle depuis Firestore (cache local via _ensureChatDoc déjà fait)
      String myRole = '';
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserUid)
            .get();
        myRole = (userDoc.data()?['role'] as String?) ??
            (userDoc.data()?['userCategory'] as String?) ??
            '';
      } catch (_) {}

      await _messagesRef.add({
        'text': text,
        'senderId': currentUserUid,
        'senderName': myName,
        'senderRole': myRole,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(_chatId)
          .update({
        'lastMessage': text,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastSenderId': currentUserUid,
        'updatedAt': FieldValue.serverTimestamp(),
        'unread_$currentUserUid': 0,
        'unread_${widget.otherUserId}': FieldValue.increment(1),
        'participantNames.$currentUserUid': myName,
        'participantNames.${widget.otherUserId}': widget.otherUserName,
        'participantRoles.${widget.otherUserId}': widget.otherUserRole,
      });
      // Envoie notification push au destinataire
      await _sendPushNotification(
        recipientUid: widget.otherUserId,
        senderName: myName,
        message: text,
      );
      _scrollToBottom();
    } catch (_) {}
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _sendPushNotification({
    required String recipientUid,
    required String senderName,
    required String message,
  }) async {
    try {
      // Crée un doc dans 'notifications' — traité par Cloud Function ou FCM direct
      await FirebaseFirestore.instance.collection('notifications').add({
      'sender_uid': currentUserUid, // contrôlé par les règles
        'to_uid': recipientUid,
        'recipient_uid': recipientUid,
        'from_uid': currentUserUid,
        'from_name': senderName,
        'type': 'chat',
        'title': senderName,
        'body': message.length > 80 ? '${message.substring(0, 80)}...' : message,
        'chat_id': _chatId,
        'created_at': FieldValue.serverTimestamp(),
        'sent': false,
      });
    } catch (e) {
      debugPrint('Push notification error: $e');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'medecin':
      case 'doctor':
        return 'Médecin';
      case 'pharmacie':
      case 'pharmacist':
        return 'Pharmacien';
      case 'clinique':
        return 'Clinique';
      case 'livreur':
        return 'Livreur';
      case 'patient':
        return 'Patient';
      default:
        return role;
    }
  }

  Color _roleColor(String role) {
    switch (role.toLowerCase()) {
      case 'medecin':
      case 'doctor':
        return const Color(0xFF005A3A);
      case 'pharmacie':
      case 'pharmacist':
        return const Color(0xFF007560);
      case 'clinique':
        return const Color(0xFF0F8A7E);
      case 'livreur':
        return const Color(0xFFE67E22);
      case 'patient':
        return const Color(0xFF007560);
      default:
        return const Color(0xFF6B7691);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final roleColor = _roleColor(widget.otherUserRole);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // ── Poignée
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: theme.alternate,
                  borderRadius: BorderRadius.circular(99)),
            ),
          ),

          // ── En-tête conversation
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: roleColor.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: widget.otherUserAvatar != null &&
                          widget.otherUserAvatar!.startsWith('http')
                      ? ClipOval(
                          child: Image.network(
                            widget.otherUserAvatar!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _avatarInitial(
                                widget.otherUserName, roleColor),
                          ),
                        )
                      : _avatarInitial(widget.otherUserName, roleColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.otherUserName,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: theme.primaryText,
                        ),
                      ),
                      if (widget.otherUserRole.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: roleColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            _roleLabel(widget.otherUserRole),
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: roleColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton3D(
                  icon: Icon(Icons.close_rounded,
                      color: theme.secondaryText),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: theme.alternate),

          // ── Zone de messages
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _messagesRef
                  .orderBy('createdAt', descending: false)
                  .snapshots(),
              builder: (context, snap) {
                final docs = snap.data?.docs ?? [];
                if (snap.connectionState == ConnectionState.waiting &&
                    docs.isEmpty) {
                  return Center(
                    child: CircularProgressIndicator(
                        color: _primary, strokeWidth: 2),
                  );
                }
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded,
                            size: 48, color: theme.alternate),
                        const SizedBox(height: 10),
                        Text(
                          'Commencez la conversation',
                          style: GoogleFonts.outfit(
                            color: theme.secondaryText,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                _scrollToBottom();
                return ListView3D.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final data = docs[i].data();
                    final isMe = data['senderId'] == currentUserUid;
                    final text = (data['text'] as String?) ?? '';
                    final ts = data['createdAt'] as Timestamp?;
                    final time = ts != null
                        ? '${ts.toDate().hour.toString().padLeft(2, '0')}:${ts.toDate().minute.toString().padLeft(2, '0')}'
                        : '';
                    final senderName =
                        (data['senderName'] as String?) ?? '';

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: isMe
                            ? MainAxisAlignment.end
                            : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (!isMe) ...[
                            Container(
                              width: 26,
                              height: 26,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: roleColor.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  senderName.isNotEmpty
                                      ? senderName[0].toUpperCase()
                                      : '?',
                                  style: GoogleFonts.outfit(
                                    color: roleColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? _sent
                                    : theme.secondaryBackground,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft:
                                      Radius.circular(isMe ? 16 : 4),
                                  bottomRight:
                                      Radius.circular(isMe ? 4 : 16),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    text,
                                    style: GoogleFonts.outfit(
                                      color: isMe
                                          ? Colors.white
                                          : theme.primaryText,
                                      fontSize: 13.5,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        time,
                                        style: GoogleFonts.outfit(
                                          color: isMe
                                              ? Colors.white
                                                  .withOpacity(0.65)
                                              : theme.secondaryText,
                                          fontSize: 10,
                                        ),
                                      ),
                                      if (isMe) ...[
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.done_all_rounded,
                                          size: 13,
                                          color: Colors.white
                                              .withOpacity(0.65),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // ── Saisie de message
          Container(
            decoration: BoxDecoration(
              color: theme.secondaryBackground,
              border:
                  Border(top: BorderSide(color: theme.alternate, width: 1)),
            ),
            padding: EdgeInsets.fromLTRB(
                12, 8, 12, MediaQuery.of(context).viewInsets.bottom + 12),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.primaryBackground,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: theme.alternate),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        Expanded(
                          child: Field3D(child: TextField(
                            controller: _ctrl,
                            maxLines: null,
                            textCapitalization:
                                TextCapitalization.sentences,
                            decoration: InputDecoration(
                              hintText: 'Écrire un message...',
                              hintStyle: GoogleFonts.outfit(
                                  color: theme.secondaryText,
                                  fontSize: 14),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 10),
                            ),
                            style: GoogleFonts.outfit(
                                color: theme.primaryText, fontSize: 14),
                            onSubmitted: (_) => _sendMessage(),
                          )),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _sending ? null : _sendMessage,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF007560), Color(0xFF00C896)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF007560).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: _sending
                        ? const Center(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            ),
                          )
                        : const Icon(Icons.send_rounded,
                            color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarInitial(String name, Color color) {
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: GoogleFonts.outfit(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// INBOX UNIVERSEL — Filtres complets : Tous, Non lus, Lus, Envoyés + Recherche
// ─────────────────────────────────────────────────────────────────────────────
class UniversalChatInbox extends StatefulWidget {
  const UniversalChatInbox({super.key, this.title = 'Boîte de Réception', this.expectedRole});
  final String title;
  final String? expectedRole;

  @override
  State<UniversalChatInbox> createState() => _UniversalChatInboxState();
}

class _UniversalChatInboxState extends State<UniversalChatInbox> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _activeTab = 'all'; // 'all', 'unread', 'read', 'sent'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (widget.expectedRole != null) {
        await guardRole(context, widget.expectedRole!);
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showNewChatDialog(BuildContext context) {
    showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _NewChatContactPicker(),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays == 1) {
      return 'Hier';
    } else if (diff.inDays < 7) {
      const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
      return days[dt.weekday - 1];
    } else {
      return '${dt.day}/${dt.month}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? theme.primaryBackground : const Color(0xFFF2FAFA),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'inbox_new_msg',
        onPressed: () => _showNewChatDialog(context),
        backgroundColor: const Color(0xFF0F8A7E),
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.edit_square, color: Colors.white, size: 19),
        label: Text(
          'Nouveau message',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .where('participants', arrayContains: currentUserUid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF007560)),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Erreur de chargement: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(color: Colors.red),
                ),
              ),
            );
          }
          final allDocs = (snapshot.data?.docs ?? []).toList();
          allDocs.sort((a, b) {
            final ta = a.data()['updatedAt'] as Timestamp?;
            final tb = b.data()['updatedAt'] as Timestamp?;
            if (ta == null && tb == null) return 0;
            if (ta == null) return 1;
            if (tb == null) return -1;
            return tb.compareTo(ta);
          });

          // Calcul des compteurs
          final totalAll = allDocs.length;
          final totalUnread = allDocs.where((d) {
            final unread = (d.data()['unread_$currentUserUid'] as int?) ?? 0;
            return unread > 0;
          }).length;
          final totalSent = allDocs.where((d) {
            final sender = (d.data()['lastSenderId'] as String?) ?? '';
            return sender == currentUserUid;
          }).length;
          final totalRead = allDocs.where((d) {
            final unread = (d.data()['unread_$currentUserUid'] as int?) ?? 0;
            return unread == 0;
          }).length;

          // Filtrage par onglet
          final query = _searchCtrl.text.toLowerCase().trim();
          final filteredDocs = allDocs.where((d) {
            final data = d.data();
            final unread = (data['unread_$currentUserUid'] as int?) ?? 0;
            final lastSenderId = (data['lastSenderId'] as String?) ?? '';
            final isSentByMe = lastSenderId == currentUserUid;

            if (_activeTab == 'unread' && unread == 0) return false;
            if (_activeTab == 'read' && unread > 0) return false;
            if (_activeTab == 'sent' && !isSentByMe) return false;

            if (query.isNotEmpty) {
              final names = (data['participantNames'] as Map<String, dynamic>?) ?? {};
              final lastMsg = ((data['lastMessage'] as String?) ?? '').toLowerCase();
              final participants = List<String>.from(data['participants'] ?? []);
              final otherId = participants.firstWhere((id) => id != currentUserUid, orElse: () => '');
              final otherName = ((names[otherId] as String?) ?? '').toLowerCase();

              if (!otherName.contains(query) && !lastMsg.contains(query)) {
                return false;
              }
            }
            return true;
          }).toList();

          return Column(
            children: [
              // ── BARRE DE RECHERCHE & STATS D'EN-TÊTE ──
              ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
                child: Stack(
                  children: [
                    const Positioned.fill(child: HeaderWavesBackground()),
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 16, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (Navigator.of(context).canPop())
                                  IconButton3D(
                                    onPressed: () => Navigator.of(context).maybePop(),
                                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                                  )
                                else
                                  const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text3D(child: Text(widget.title,
                                          style: GoogleFonts.outfit(
                                              color: Colors.white, fontWeight: FontWeight.w800, fontSize: 24))),
                                      Text(
                                          totalUnread > 0
                                              ? '$totalUnread conversation${totalUnread > 1 ? 's' : ''} non lue${totalUnread > 1 ? 's' : ''}'
                                              : 'Vous êtes à jour',
                                          style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12.5)),
                                    ],
                                  ),
                                ),
                                Material(
                                  color: Colors.white,
                                  shape: const CircleBorder(),
                                  child: IconButton3D(
                                    tooltip: 'Nouveau message',
                                    onPressed: () => _showNewChatDialog(context),
                                    icon: const Icon(Icons.edit_rounded, color: Color(0xFF0F8A7E), size: 20),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Container(
                              height: 46,
                              margin: const EdgeInsets.only(left: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(23),
                                boxShadow: const [
                                  BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 4)),
                                ],
                              ),
                  child: Field3D(child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Rechercher un message ou un contact...',
                      hintStyle: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 13),
                      prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF007560), size: 20),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton3D(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () => setState(() => _searchCtrl.clear()),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    style: GoogleFonts.outfit(fontSize: 13.5, color: Colors.black87),
                  )),
                ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── ONGLET DE FILTRAGE : TOUS / NON LUS / LUS / ENVOYÉS ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildTabChip(
                        key: 'all',
                        label: 'Tous',
                        count: totalAll,
                        icon: Icons.all_inbox_rounded,
                      ),
                      const SizedBox(width: 8),
                      _buildTabChip(
                        key: 'unread',
                        label: 'Non lus',
                        count: totalUnread,
                        icon: Icons.mark_email_unread_rounded,
                        isAlert: totalUnread > 0,
                      ),
                      const SizedBox(width: 8),
                      _buildTabChip(
                        key: 'read',
                        label: 'Lus',
                        count: totalRead,
                        icon: Icons.drafts_rounded,
                      ),
                      const SizedBox(width: 8),
                      _buildTabChip(
                        key: 'sent',
                        label: 'Envoyés',
                        count: totalSent,
                        icon: Icons.send_rounded,
                      ),
                    ],
                  ),
                ),
              ),

              // ── LISTE DES CONVERSATIONS ──
              Expanded(
                child: filteredDocs.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _activeTab == 'unread'
                                    ? Icons.done_all_rounded
                                    : (_activeTab == 'sent'
                                        ? Icons.outbox_rounded
                                        : Icons.forum_outlined),
                                size: 56,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                _activeTab == 'unread'
                                    ? 'Tous vos messages sont lus !'
                                    : (_activeTab == 'sent'
                                        ? 'Aucun message envoyé pour l\'instant.'
                                        : (_searchCtrl.text.isNotEmpty
                                            ? 'Aucune conversation trouvée pour cette recherche.'
                                            : 'Aucune conversation dans votre boîte.')),
                                textAlign: TextAlign.center,
                                style: GoogleFonts.outfit(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Cliquez sur « Nouveau message » pour démarrer un échange.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView3D.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: filteredDocs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final data = filteredDocs[i].data();
                          final chatId = filteredDocs[i].id;
                          final names = (data['participantNames'] as Map<String, dynamic>?) ?? {};
                          final roles = (data['participantRoles'] as Map<String, dynamic>?) ?? {};

                          // Trouver l'autre participant
                          final participants = List<String>.from(data['participants'] ?? []);
                          final otherId = participants.firstWhere(
                            (id) => id != currentUserUid,
                            orElse: () => '',
                          );
                          final otherName = (names[otherId] as String?) ?? 'Utilisateur';
                          final otherRole = (roles[otherId] as String?) ?? '';
                          final lastMessage = (data['lastMessage'] as String?) ?? '...';
                          final unread = (data['unread_$currentUserUid'] as int?) ?? 0;
                          final lastSenderId = (data['lastSenderId'] as String?) ?? '';
                          final isSentByMe = lastSenderId == currentUserUid;
                          final ts = data['updatedAt'] as Timestamp?;
                          final timeStr = ts != null ? _formatTime(ts.toDate()) : '';

                          return _ConversationTile(
                            chatId: chatId,
                            otherUserId: otherId,
                            otherUserName: otherName,
                            otherUserRole: otherRole,
                            lastMessage: lastMessage,
                            unreadCount: unread,
                            isSentByMe: isSentByMe,
                            timeStr: timeStr,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTabChip({
    required String key,
    required String label,
    required int count,
    required IconData icon,
    bool isAlert = false,
  }) {
    final isSel = _activeTab == key;
    isAlert = isAlert && !isSel;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => setState(() => _activeTab = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSel
              ? const LinearGradient(colors: [Color(0xFF0F8A7E), Color(0xFF139687)])
              : null,
          color: isSel ? null : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: isSel ? Colors.transparent : const Color(0xFFD8EFE8)),
          boxShadow: isSel
              ? const [BoxShadow(color: Color(0x330F8A7E), blurRadius: 10, offset: Offset(0, 4))]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSel
                  ? Colors.white
                  : (isAlert ? Colors.red.shade700 : Colors.grey.shade700),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: isSel ? FontWeight.bold : FontWeight.w600,
                color: isSel
                    ? Colors.white
                    : (isAlert ? Colors.red.shade700 : Colors.grey.shade800),
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSel
                    ? Colors.white.withOpacity(0.25)
                    : (isAlert ? Colors.red : Colors.grey.shade300),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSel
                      ? Colors.white
                      : (isAlert ? Colors.white : Colors.grey.shade800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewChatContactPicker extends StatefulWidget {
  const _NewChatContactPicker();

  @override
  State<_NewChatContactPicker> createState() => _NewChatContactPickerState();
}

class _NewChatContactPickerState extends State<_NewChatContactPicker> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _filterRole = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2A44) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Poignée supérieure
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // En-tête
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nouveau message',
                      style: GoogleFonts.outfit(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF1E2A44),
                      ),
                    ),
                    Text(
                      'Sélectionnez un contact pour démarrer la discussion',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                IconButton3D(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Barre de recherche
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF131A2A) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.alternate),
              ),
              child: Field3D(child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Rechercher un praticien, une officine, un livreur...',
                  hintStyle: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade500),
                  prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF007560), size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton3D(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => setState(() => _searchCtrl.clear()),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
                style: GoogleFonts.outfit(fontSize: 13),
              )),
            ),
          ),
          const SizedBox(height: 10),

          // Filtres par rôles
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildRoleFilter('all', 'Tous'),
                const SizedBox(width: 8),
                _buildRoleFilter('medecin', 'Médecins'),
                const SizedBox(width: 8),
                _buildRoleFilter('pharmacie', 'Pharmacies'),
                const SizedBox(width: 8),
                _buildRoleFilter('clinique', 'Cliniques'),
                const SizedBox(width: 8),
                _buildRoleFilter('livreur', 'Livreurs'),
                const SizedBox(width: 8),
                _buildRoleFilter('patient', 'Patients'),
              ],
            ),
          ),
          const Divider(height: 20),

          // Liste des utilisateurs
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .limit(60)
                  .snapshots(),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFF007560)),
                  );
                }
                final docs = snap.data?.docs ?? [];
                final query = _searchCtrl.text.toLowerCase().trim();

                final contacts = docs.where((d) {
                  final uid = d.id;
                  if (uid == currentUserUid) return false;
                  final data = d.data();
                  final name = (data['displayName'] as String?) ??
                      (data['display_name'] as String?) ??
                      (data['name'] as String?) ??
                      '';
                  final email = (data['email'] as String?) ?? '';
                  final role = ((data['role'] as String?) ??
                          (data['userCategory'] as String?) ??
                          '')
                      .toLowerCase();

                  if (_filterRole != 'all') {
                    if (!role.contains(_filterRole)) return false;
                  }

                  if (query.isNotEmpty) {
                    final matchName = name.toLowerCase().contains(query);
                    final matchEmail = email.toLowerCase().contains(query);
                    final matchRole = role.toLowerCase().contains(query);
                    if (!matchName && !matchEmail && !matchRole) return false;
                  }
                  return true;
                }).toList();

                if (contacts.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.person_search_rounded, size: 48, color: Colors.grey),
                        const SizedBox(height: 10),
                        Text(
                          'Aucun contact trouvé',
                          style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }

                return ListView3D.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  itemCount: contacts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (ctx, idx) {
                    final d = contacts[idx];
                    final uid = d.id;
                    final data = d.data();
                    final name = (data['displayName'] as String?) ??
                        (data['display_name'] as String?) ??
                        (data['name'] as String?) ??
                        'Utilisateur';
                    final role = (data['role'] as String?) ??
                        (data['userCategory'] as String?) ??
                        'patient';
                    final photo = (data['photoUrl'] as String?) ??
                        (data['photo_url'] as String?) ??
                        '';

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: theme.alternate),
                      ),
                      tileColor: isDark ? const Color(0xFF131A2A) : const Color(0xFFF8FAFC),
                      leading: CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFF007560).withOpacity(0.15),
                        backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                        child: photo.isEmpty
                            ? Text(
                                name.isNotEmpty ? name[0].toUpperCase() : '?',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF007560),
                                ),
                              )
                            : null,
                      ),
                      title: Text(
                        name,
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Text(
                        role.toUpperCase(),
                        style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                      ),
                      trailing: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF007560), size: 20),
                      onTap: () {
                        Navigator.pop(context);
                        openChat(
                          context,
                          otherUserId: uid,
                          otherUserName: name,
                          otherUserRole: role,
                        );
                      },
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

  Widget _buildRoleFilter(String roleKey, String label) {
    final isSel = _filterRole == roleKey;
    return ChoiceChip(
      label: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 12,
          fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
          color: isSel ? Colors.white : Colors.black87,
        ),
      ),
      selected: isSel,
      selectedColor: const Color(0xFF007560),
      backgroundColor: Colors.grey.shade200,
      onSelected: (_) => setState(() => _filterRole = roleKey),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.chatId,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserRole,
    required this.lastMessage,
    required this.unreadCount,
    required this.isSentByMe,
    required this.timeStr,
  });

  final String chatId;
  final String otherUserId;
  final String otherUserName;
  final String otherUserRole;
  final String lastMessage;
  final int unreadCount;
  final bool isSentByMe;
  final String timeStr;

  Color _roleColor(String role) {
    switch (role.toLowerCase()) {
      case 'medecin':
      case 'doctor':
        return const Color(0xFF005A3A);
      case 'pharmacie':
      case 'pharmacist':
        return const Color(0xFF007560);
      case 'clinique':
        return const Color(0xFF0F8A7E);
      case 'livreur':
        return const Color(0xFFE67E22);
      case 'patient':
        return const Color(0xFF007560);
      default:
        return const Color(0xFF6B7691);
    }
  }

  String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'medecin':
      case 'doctor':
        return 'Médecin';
      case 'pharmacie':
      case 'pharmacist':
        return 'Pharmacien';
      case 'clinique':
        return 'Clinique';
      case 'livreur':
        return 'Livreur';
      case 'patient':
        return 'Patient';
      default:
        return role;
    }
  }

  @override
  Widget build(BuildContext context) => Card3D(child: Builder(builder: _buildCard3D));

  Widget _buildCard3D(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final roleColor = _roleColor(otherUserRole);
    final hasUnread = unreadCount > 0;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        openChat(
          context,
          otherUserId: otherUserId,
          otherUserName: otherUserName,
          otherUserRole: otherUserRole,
        );
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: hasUnread ? const Color(0xFF10E891).withValues(alpha: 0.6) : const Color(0xFFE3EFEA),
          ),
          boxShadow: const [BoxShadow(color: Color(0x0D0D2B1F), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Row(
          children: [
            // Avatar
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [roleColor, roleColor.withValues(alpha: 0.7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      otherUserName.isNotEmpty ? otherUserName[0].toUpperCase() : '?',
                      style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 19),
                    ),
                  ),
                ),
                if (hasUnread)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        color: const Color(0xFF10E891),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                otherUserName,
                                style: GoogleFonts.outfit(
                                  fontWeight: hasUnread
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  fontSize: 14,
                                  color: theme.primaryText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (otherUserRole.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: roleColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  _roleLabel(otherUserRole),
                                  style: GoogleFonts.outfit(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: roleColor,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Text(
                        timeStr,
                        style: GoogleFonts.outfit(
                          color: hasUnread
                              ? const Color(0xFF007560)
                              : theme.secondaryText,
                          fontSize: 11,
                          fontWeight: hasUnread
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (isSentByMe) ...[
                              const Icon(Icons.done_all_rounded, size: 14, color: Color(0xFF007560)),
                              const SizedBox(width: 4),
                              Text(
                                'Vous : ',
                                style: GoogleFonts.outfit(
                                  color: const Color(0xFF007560),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            Expanded(
                              child: Text(
                                lastMessage,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  color: hasUnread
                                      ? theme.primaryText
                                      : theme.secondaryText,
                                  fontSize: 12.5,
                                  fontWeight: hasUnread
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasUnread)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF007560),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '$unreadCount',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, color: theme.secondaryText),
          ],
        ),
      ),
    );
  }
}

