import fs from 'fs';

const sheetPath = 'c:/Users/PC/Documents/allo_doctor (1)/lib/components/universal_chat_sheet.dart';
let sheetContent = fs.readFileSync(sheetPath, 'utf8');

// 1. Add import
if (!sheetContent.includes('/auth/role_guard.dart')) {
  sheetContent = "import '/auth/role_guard.dart';\n" + sheetContent;
}

// 2. Add expectedRole parameter and initState in UniversalChatInbox
const targetDecl = `class UniversalChatInbox extends StatefulWidget {
  const UniversalChatInbox({super.key, this.title = 'Boîte de Réception'});
  final String title;

  @override
  State<UniversalChatInbox> createState() => _UniversalChatInboxState();
}

class _UniversalChatInboxState extends State<UniversalChatInbox> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _activeTab = 'all'; // 'all', 'unread', 'read', 'sent'

  @override
  void dispose() {`;

// Let's do a regex replacement in case of accent/encoding differences
const regexTarget = /class UniversalChatInbox extends StatefulWidget \{\s+const UniversalChatInbox\(\{super\.key,\s+this\.title\s*=\s*'[^']+'\}\);\s+final String title;\s+@override\s+State<UniversalChatInbox> createState\(\) => _UniversalChatInboxState\(\);\s+\}\s+class _UniversalChatInboxState extends State<UniversalChatInbox> \{\s+final TextEditingController _searchCtrl = TextEditingController\(\);\s+String _activeTab = 'all';[^\n]*\r?\n\s+@override\s+void dispose\(\) \{/;

const replacement = `class UniversalChatInbox extends StatefulWidget {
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
  void dispose() {`;

if (regexTarget.test(sheetContent)) {
  sheetContent = sheetContent.replace(regexTarget, replacement);
  fs.writeFileSync(sheetPath, sheetContent, 'utf8');
  console.log('✅ universal_chat_sheet.dart updated successfully');
} else {
  console.error('❌ Could not match regex in universal_chat_sheet.dart');
}

// 3. Update the 4 inbox page wrappers
const inboxPages = [
  { file: 'c:/Users/PC/Documents/allo_doctor (1)/lib/pharmacy/chat/pharmacy_chat_inbox_page_widget.dart', role: 'pharmacie' },
  { file: 'c:/Users/PC/Documents/allo_doctor (1)/lib/doctor/chat/doctor_chat_inbox_widget.dart', role: 'medecin' },
  { file: 'c:/Users/PC/Documents/allo_doctor (1)/lib/clinique/chat/clinique_chat_inbox_widget.dart', role: 'clinique' },
  { file: 'c:/Users/PC/Documents/allo_doctor (1)/lib/livreur/chat/livreur_chat_inbox_widget.dart', role: 'livreur' }
];

for (const p of inboxPages) {
  let c = fs.readFileSync(p.file, 'utf8');
  c = c.replace(/UniversalChatInbox\(title: 'Messagerie'\)/, `UniversalChatInbox(title: 'Messagerie', expectedRole: '${p.role}')`);
  fs.writeFileSync(p.file, c, 'utf8');
  console.log(`✅ ${p.file} updated with expectedRole: ${p.role}`);
}

