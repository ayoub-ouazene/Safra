class ParticipantDraft {
  ParticipantDraft({
    required this.fullName,
    this.phone,
    this.email,
    this.dateOfBirth,
    Map<String, dynamic> answers = const {},
    Map<String, List<String>> fileIdsByField = const {},
  }) : answers = Map.of(answers),
       fileIdsByField = {
         for (final entry in fileIdsByField.entries)
           entry.key: List.of(entry.value),
       };

  String fullName;
  String? phone;
  String? email;
  String? dateOfBirth;
  final Map<String, dynamic> answers;
  final Map<String, List<String>> fileIdsByField;
}
