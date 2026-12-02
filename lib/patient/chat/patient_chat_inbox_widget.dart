import 'package:flutter/material.dart';
import '/components/universal_chat_sheet.dart';
import '/flutter_flow/app_i18n.dart';

class PatientChatInboxWidget extends StatelessWidget {
  const PatientChatInboxWidget({super.key});

  static const String routeName = 'PatientChatInbox';
  static const String routePath = '/patientChatInbox';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) => UniversalChatInbox(
        title: AppI18n.instance.t('my_messages'),
      ),
    );
  }
}
