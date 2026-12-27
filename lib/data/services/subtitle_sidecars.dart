import 'package:server_core/server_core.dart' show ServerType, kIso6391To6392;

import '../../playback/subtitle_formats.dart';
import '../../util/language_matching.dart';
import '../../util/subtitle_track_logic.dart';

/// A subtitle track the server can hand over as a file of its own.
class SidecarSubtitle {
  const SidecarSubtitle({
    required this.stream,
    required this.index,
    required this.codec,
    required this.url,
  });

  final Map<String, dynamic> stream;
  final int index;

  /// [canonicalSubtitleCodec]'s token, which the offline player keys on.
  final String codec;

  /// The server's DeliveryUrl when it gave one, else the subtitle stream
  /// route. Either may be relative to the server's base URL.
  final String url;
}

/// The subtitle tracks of a download that are saved as files beside it.
///
/// External files download as-is. Embedded text and PGS subs the server can
/// extract also get saved as sidecars, which is the only subtitle path a
/// transcoded download has since the transcoded file carries none.
List<SidecarSubtitle> sidecarSubtitles(
  List<Map<String, dynamic>> streams, {
  required String itemId,
  required String? mediaSourceId,
  required ServerType serverType,
}) {
  final sidecars = <SidecarSubtitle>[];
  for (final stream in streams) {
    if (stream['Type'] != 'Subtitle') continue;
    final isExternal = stream['IsExternal'] == true;
    final supportsExternal = stream['SupportsExternalStream'] == true;
    final codec = canonicalSubtitleCodec(stream['Codec'] as String?);
    final isPgs = codec == 'pgssub';
    // Emby flags embedded PGS as not extractable but serves it as .sup, and
    // answers .pgssub with an empty file. Jellyfin only takes .pgssub.
    if (!isExternal && !supportsExternal && !isPgs) continue;
    final index = stream['Index'] as int? ?? 0;
    final format = isPgs && serverType == ServerType.emby ? 'sup' : codec;
    // DeliveryUrl is computed by the server during PlaybackInfo and is often
    // absent from the plain item metadata. Fall back to the stable subtitle
    // stream endpoint so offline downloads match the streaming path.
    var url = stream['DeliveryUrl'] as String?;
    if (url == null || url.isEmpty) {
      url = '/Videos/$itemId/$mediaSourceId/Subtitles/$index/0/Stream.$format';
    }
    sidecars.add(
      SidecarSubtitle(stream: stream, index: index, codec: codec, url: url),
    );
  }
  return sidecars;
}

/// Names for [subtitles] saved beside a film whose file name without its
/// extension is [fileNameBase], in the `Film.en.forced.sdh.srt` form VLC and
/// mpv load on their own. A second track with the same name gets its stream
/// index before the language, so mpv still reads the language from it.
List<String> browserSubtitleFileNames(
  List<SidecarSubtitle> subtitles,
  String fileNameBase,
) {
  final taken = <String>{};
  return [
    for (final subtitle in subtitles)
      () {
        final stream = subtitle.stream;
        final tail = [
          _twoLetterLanguage(stream['Language'] as String?),
          if (isForcedSubtitleStream(stream)) 'forced',
          if (isSdhSubtitleStream(stream)) 'sdh',
          // PGS is the codec Jellyfin names pgssub. Players only know the
          // file as .sup.
          subtitle.codec == 'pgssub' ? 'sup' : subtitle.codec,
        ].join('.');
        final name = '$fileNameBase.$tail';
        return taken.add(name)
            ? name
            : '$fileNameBase.${subtitle.index}.$tail';
      }(),
  ];
}

final Map<String, String> _iso6391ByIso6392 = {
  for (final entry in kIso6391To6392.entries) entry.value: entry.key,
};

/// The ISO 639-1 code of a stream's language. A language without one keeps
/// its three letter code, and an untagged stream is `und`.
String _twoLetterLanguage(String? language) {
  final normalized = normalizeLanguage(language);
  if (!RegExp(r'^[a-z]{2,3}$').hasMatch(normalized)) return 'und';
  final iso3 = toIso3Language(normalized);
  if (iso3 == 'und') return 'und';
  return _iso6391ByIso6392[iso3] ?? normalized;
}
