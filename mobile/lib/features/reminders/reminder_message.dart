class ReminderMessage {
  const ReminderMessage({
    required this.campaignId,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.actionPath,
    this.id,
    this.contextLabel,
    this.isTest = false,
  });
  factory ReminderMessage.fromJson(Map<String, dynamic> json) =>
      ReminderMessage(
        id: json['id'] as String?,
        campaignId: (json['campaign_id'] ?? json['id']) as String,
        title: json['title'] as String,
        body: json['body'] as String,
        actionLabel: json['action_label'] as String,
        actionPath: json['action_path'] as String? ?? '/register',
        contextLabel: json['context_label'] as String?,
        isTest: json['is_test'] as bool? ?? false,
      );
  final String? id;
  final String campaignId, title, body, actionLabel, actionPath;
  final String? contextLabel;
  final bool isTest;
}
