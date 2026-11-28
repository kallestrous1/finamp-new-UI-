class RadioStation {
  const RadioStation({
    required this.id,
    required this.name,
    required this.url,
    this.homepage,
    this.favicon,
    this.country,
    this.countryCode,
    this.state,
    this.language,
    this.languageCodes,
    this.tags,
    this.codec,
    this.bitrate,
    this.hls = false,
    this.votes = 0,
    this.clickCount = 0,
    this.lastCheckOk,
  });

  final String id;
  final String name;
  final String url;
  final String? homepage;
  final String? favicon;
  final String? country;
  final String? countryCode;
  final String? state;
  final String? language;
  final String? languageCodes;
  final String? tags;
  final String? codec;
  final int? bitrate;
  final bool hls;
  final int votes;
  final int clickCount;
  final bool? lastCheckOk;

  static int _intValue(dynamic value) => value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
  static String? _stringValue(dynamic value) => value is String && value.trim().isNotEmpty ? value.trim() : null;

  Map<String, dynamic> toJson() => {
    'stationuuid': id,
    'name': name,
    'url_resolved': url,
    'homepage': homepage,
    'favicon': favicon,
    'country': country,
    'countrycode': countryCode,
    'state': state,
    'language': language,
    'languagecodes': languageCodes,
    'tags': tags,
    'codec': codec,
    'bitrate': bitrate,
    'hls': hls ? 1 : 0,
    'votes': votes,
    'clickcount': clickCount,
    'lastcheckok': lastCheckOk == null ? null : (lastCheckOk! ? 1 : 0),
  };

  factory RadioStation.fromJson(Map<String, dynamic> json) => RadioStation(
    id: json['stationuuid'] as String,
    name: (json['name'] as String?)?.trim().isNotEmpty == true ? json['name'] as String : 'Unknown station',
    url: (json['url_resolved'] as String?)?.trim().isNotEmpty == true
        ? json['url_resolved'] as String
        : json['url'] as String,
    homepage: _stringValue(json['homepage']),
    favicon: _stringValue(json['favicon']),
    country: _stringValue(json['country']),
    countryCode: _stringValue(json['countrycode']),
    state: _stringValue(json['state']),
    language: _stringValue(json['language']),
    languageCodes: _stringValue(json['languagecodes']),
    tags: _stringValue(json['tags']),
    codec: _stringValue(json['codec']),
    bitrate: _intValue(json['bitrate']),
    hls: _intValue(json['hls']) == 1,
    votes: _intValue(json['votes']),
    clickCount: _intValue(json['clickcount']),
    lastCheckOk: json['lastcheckok'] == null ? null : _intValue(json['lastcheckok']) == 1,
  );
}
