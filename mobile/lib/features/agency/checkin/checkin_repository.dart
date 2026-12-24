import '../../../core/network/api_client.dart';

class CheckinPerson {
  const CheckinPerson(
    this.id,
    this.name,
    this.isPrimary,
    this.order,
    this.checkedInAt,
  );
  final String id;
  final String name;
  final bool isPrimary;
  final int order;
  final DateTime? checkedInAt;

  factory CheckinPerson.fromJson(Map<String, dynamic> json) => CheckinPerson(
    json['participant_id'] as String,
    json['full_name'] as String,
    json['is_primary'] as bool,
    json['participant_order'] as int,
    json['checked_in_at'] == null
        ? null
        : DateTime.parse(json['checked_in_at'] as String),
  );
}

class CheckinSummary {
  const CheckinSummary(
    this.state,
    this.tripTitle,
    this.total,
    this.checkedIn,
    this.filteredTotal,
    this.items,
  );
  final String state;
  final String tripTitle;
  final int total;
  final int checkedIn;
  final int filteredTotal;
  final List<CheckinPerson> items;

  factory CheckinSummary.fromJson(Map<String, dynamic> json) => CheckinSummary(
    json['state'] as String,
    json['trip_title'] as String,
    json['total'] as int,
    json['checked_in'] as int,
    json['filtered_total'] as int,
    (json['items'] as List)
        .map((item) => CheckinPerson.fromJson(item as Map<String, dynamic>))
        .toList(),
  );
}

class CheckinResult {
  const CheckinResult(this.result, this.name);
  final String result;
  final String name;
  factory CheckinResult.fromJson(Map<String, dynamic> json) =>
      CheckinResult(json['result'] as String, json['full_name'] as String);
}

class CheckinRepository {
  const CheckinRepository(this.client);
  final ApiClient client;

  String _path(String tripId) => '/agency/trips/$tripId/check-in';

  Future<CheckinSummary> summary(
    String tripId, {
    String? query,
    String? attendance,
    int offset = 0,
  }) async {
    final response = await client.get(
      _path(tripId),
      queryParameters: {
        if (query != null && query.isNotEmpty) 'query': query,
        'attendance': ?attendance,
        'limit': 50,
        'offset': offset,
      },
    );
    return CheckinSummary.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> start(String tripId) async =>
      client.post('${_path(tripId)}/start');
  Future<void> end(String tripId) async => client.post('${_path(tripId)}/end');

  Future<CheckinResult> scan(String tripId, String code) async {
    final response = await client.post(
      '${_path(tripId)}/scan',
      data: {'code': code},
    );
    return CheckinResult.fromJson(response.data as Map<String, dynamic>);
  }

  Future<CheckinResult> mark(String tripId, String personId) async {
    final response = await client.post(
      '${_path(tripId)}/participants/$personId',
    );
    return CheckinResult.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> undo(String tripId, String personId) async {
    await client.post('${_path(tripId)}/participants/$personId/undo', data: {});
  }

  Future<Map<String, dynamic>> prepareOffline(String tripId) async {
    final response = await client.get('${_path(tripId)}/offline-roster');
    return response.data as Map<String, dynamic>;
  }

  Future<String> synchronizeOffline(
    String tripId,
    Map<String, dynamic> operation,
  ) async {
    final response = await client.post(
      '${_path(tripId)}/offline-sync',
      data: operation,
    );
    return (response.data as Map<String, dynamic>)['result'] as String;
  }
}
