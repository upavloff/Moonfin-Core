import 'package:flutter_test/flutter_test.dart';
import 'package:moonfin/data/models/aggregated_item.dart';
import 'package:moonfin/data/services/subtitle_sidecars.dart';
import 'package:moonfin/util/download_utils.dart';
import 'package:server_core/server_core.dart';

// The streams Jellyfin 12.4 reports for a film with two audio tracks, four
// embedded subtitles (one forced, one titled Commentary, one PGS) and two
// subtitle files beside it, trimmed to the fields the download reads.
const _streams = <Map<String, dynamic>>[
  {'Index': 0, 'Type': 'Subtitle', 'Codec': 'subrip', 'Language': 'deu', 'DisplayTitle': 'German - SUBRIP - External', 'IsExternal': true, 'SupportsExternalStream': true, 'IsForced': false, 'IsHearingImpaired': false},
  {'Index': 1, 'Type': 'Subtitle', 'Codec': 'subrip', 'Language': 'eng', 'DisplayTitle': 'English - Hearing Impaired - SUBRIP - External', 'IsExternal': true, 'SupportsExternalStream': true, 'IsForced': false, 'IsHearingImpaired': true},
  {'Index': 2, 'Type': 'Video', 'Codec': 'h264', 'DisplayTitle': '720p H264 SDR', 'IsExternal': false, 'SupportsExternalStream': false, 'IsForced': false, 'IsHearingImpaired': false},
  {'Index': 3, 'Type': 'Audio', 'Codec': 'aac', 'Language': 'fra', 'DisplayTitle': 'French - AAC - Stereo - Default', 'IsExternal': false, 'SupportsExternalStream': false, 'IsForced': false, 'IsHearingImpaired': false},
  {'Index': 4, 'Type': 'Audio', 'Codec': 'aac', 'Language': 'eng', 'DisplayTitle': 'English - AAC - Stereo', 'IsExternal': false, 'SupportsExternalStream': false, 'IsForced': false, 'IsHearingImpaired': false},
  {'Index': 5, 'Type': 'Subtitle', 'Codec': 'subrip', 'Language': 'eng', 'DisplayTitle': 'English - SUBRIP', 'IsExternal': false, 'SupportsExternalStream': true, 'IsForced': false, 'IsHearingImpaired': false},
  {'Index': 6, 'Type': 'Subtitle', 'Codec': 'subrip', 'Language': 'fra', 'DisplayTitle': 'French - Forced - SUBRIP', 'IsExternal': false, 'SupportsExternalStream': true, 'IsForced': true, 'IsHearingImpaired': false},
  {'Index': 7, 'Type': 'Subtitle', 'Codec': 'subrip', 'Language': 'eng', 'Title': 'Commentary', 'DisplayTitle': 'Commentary - English - SUBRIP', 'IsExternal': false, 'SupportsExternalStream': true, 'IsForced': false, 'IsHearingImpaired': false},
  {'Index': 8, 'Type': 'Subtitle', 'Codec': 'PGSSUB', 'Language': 'eng', 'DisplayTitle': 'English - PGSSUB', 'IsExternal': false, 'SupportsExternalStream': true, 'IsForced': false, 'IsHearingImpaired': false},
];

void main() {
  // A browser download saved only the film, so its subtitle tracks were lost.
  // Each one is now saved beside it under a name VLC and mpv load on their own.
  test('browser subtitle files are named for PC players to find', () {
    final subtitles = sidecarSubtitles(
      _streams,
      itemId: 'a921ef11a5c4a6e78fe7e5d7a8396da0',
      mediaSourceId: 'a921ef11a5c4a6e78fe7e5d7a8396da0',
      serverType: ServerType.jellyfin,
    );

    expect(browserSubtitleFileNames(subtitles, 'Test Film (2020)'), [
      'Test Film (2020).de.srt',
      'Test Film (2020).en.sdh.srt',
      'Test Film (2020).en.srt',
      'Test Film (2020).fr.forced.srt',
      'Test Film (2020).7.en.srt',
      'Test Film (2020).en.sup',
    ]);
  });

  // The browser's quality list warns that a transcoded copy keeps one audio
  // language and no subtitles, only for items that would lose something.
  test('a film loses tracks to transcoding only with a second audio '
      'track or a subtitle', () {
    AggregatedItem film(List<Map<String, dynamic>> streams) => AggregatedItem(
      id: 'a921ef11a5c4a6e78fe7e5d7a8396da0',
      serverId: 'server',
      rawData: {
        'Type': 'Movie',
        'MediaSources': [
          {'Id': 'a921ef11a5c4a6e78fe7e5d7a8396da0', 'MediaStreams': streams},
        ],
      },
    );

    expect(transcodingDropsTracks(film(_streams)), isTrue);
    expect(transcodingDropsTracks(film([_streams[2], _streams[3]])), isFalse);
    expect(
      transcodingDropsTracks(film([_streams[2], _streams[3], _streams[4]])),
      isTrue,
    );
    expect(
      transcodingDropsTracks(film([_streams[2], _streams[3], _streams[5]])),
      isTrue,
    );
  });
}
