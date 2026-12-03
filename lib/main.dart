import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:just_audio/just_audio.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const PulseRoomApp());

class PulseRoomApp extends StatefulWidget {
  const PulseRoomApp({super.key});
  @override
  State<PulseRoomApp> createState() => _PulseRoomAppState();
}

class _PulseRoomAppState extends State<PulseRoomApp> {
  Color _accent = const Color(0xFF8B5CF6);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PulseRoom',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0F),
        colorScheme: ColorScheme.dark(primary: _accent, secondary: _accent),
      ),
      home: HomePage(
        accent: _accent,
        onTheme: (c) => setState(() => _accent = c),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final Color accent;
  final ValueChanged<Color> onTheme;
  const HomePage({super.key, required this.accent, required this.onTheme});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 1;
  final _yt = YoutubeExplode();
  final _player = AudioPlayer();
  final _ctrl = TextEditingController();
  List<Video> _results = [];
  final List<Video> _favs = [];
  Video? _current;
  bool _searching = false;
  bool _loadingAudio = false;
  bool _playing = false;
  Duration _pos = Duration.zero;
  Duration _dur = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((s) {
      if (mounted) setState(() => _playing = s.playing);
    });
    _player.positionStream.listen((p) {
      if (mounted) setState(() => _pos = p);
    });
    _player.durationStream.listen((d) {
      if (mounted && d != null) setState(() => _dur = d);
    });
  }

  @override
  void dispose() {
    _yt.close();
    _player.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) return;
    setState(() => _searching = true);
    try {
      final list = await _yt.search.search('$q audio');
      if (mounted) setState(() => _results = list.take(15).toList());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }


  Future<String?> _getStreamUrl(Video v) async {
    for (final client in [YoutubeApiClient.tvEmbedded, YoutubeApiClient.mediaConnect, YoutubeApiClient.ios]) {
      try {
        final m = await _yt.videos.streams.getManifest(v.id, ytClients: [client]);
        final mp4 = m.audioOnly.where((s) => s.container.name == 'mp4');
        final info = mp4.isNotEmpty ? mp4.withHighestBitrate() : m.audioOnly.withHighestBitrate();
        if (info.url.toString().isNotEmpty) return info.url.toString();
      } catch (_) {}
    }

    try {
      final cleanQuery = v.title.replaceAll(RegExp(r'[\(\)\[\]\|\/]'), ' ').trim();
      final uri = Uri.https('saavn.dev', '/api/search/songs', {'query': cleanQuery, 'limit': '3'});
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final results = (data['data']?['results'] as List?) ?? [];
        if (results.isNotEmpty) {
          final urls = (results.first['downloadUrl'] as List?) ?? [];
          if (urls.isNotEmpty) return urls.last['url']?.toString();
        }
      }
    } catch (_) {}

    try {
      final uri = Uri.https('discoveryprovider.audius.co', '/v1/tracks/search', {
        'query': v.title,
        'app_name': 'PulseRoom',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = (data['data'] as List?) ?? [];
        if (list.isNotEmpty) {
          final id = list.first['id'];
          return Uri.https('discoveryprovider.audius.co', '/v1/tracks/$id/stream', {
            'app_name': 'PulseRoom',
          }).toString();
        }
      }
    } catch (_) {}

    return null;
  }

  Future<void> _play(Video v) async {
    setState(() {
      _current = v;
      _loadingAudio = true;
    });
    try {
      final url = await _getStreamUrl(v);
      if (url == null || url.isEmpty) throw 'No se encontro fuente de audio';
      await _player.setUrl(url);
      await _player.play();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error audio: $e')));
      }
    } finally {
      if (mounted) setState(() => _loadingAudio = false);
    }
  }

  

  @override
  Widget build(BuildContext context) {
    final c = widget.accent;
    final colors = [
      const Color(0xFF8B5CF6),
      const Color(0xFF1DB954),
      const Color(0xFF06B6D4),
      const Color(0xFFF43F5E),
      const Color(0xFFF59E0B),
      const Color(0xFFEC4899),
    ];

    final views = [
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Color de tu interfaz', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            children: colors.map((col) => GestureDetector(
              onTap: () => widget.onTheme(col),
              child: CircleAvatar(
                radius: 20,
                backgroundColor: col,
                child: c == col ? const Icon(Icons.check, color: Colors.white) : null,
              ),
            )).toList(),
          ),
          const SizedBox(height: 24),
          const Text('Sonando ahora', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(_current == null ? 'Busca una cancion para empezar.' : '${_current!.title} - ${_current!.author}'),
        ],
      ),
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _ctrl,
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: 'Buscar cancion o artista...',
                filled: true,
                fillColor: const Color(0xFF161622),
                prefixIcon: Icon(Icons.search, color: c),
                suffixIcon: IconButton(icon: const Icon(Icons.send), onPressed: () => _search(_ctrl.text)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          if (_searching) LinearProgressIndicator(color: c),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (_, i) {
                final v = _results[i];
                final saved = _favs.any((e) => e.id == v.id);
                return ListTile(
                  onTap: () => _play(v),
                  leading: Image.network(v.thumbnails.lowResUrl, width: 50, height: 50, fit: BoxFit.cover),
                  title: Text(v.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(v.author, maxLines: 1),
                  trailing: IconButton(
                    icon: Icon(saved ? Icons.favorite : Icons.favorite_border, color: saved ? c : Colors.white54),
                    onPressed: () => setState(() => saved ? _favs.removeWhere((e) => e.id == v.id) : _favs.add(v)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      _favs.isEmpty
          ? const Center(child: Text('Guarda canciones tocando el corazon.'))
          : ListView.builder(
              itemCount: _favs.length,
              itemBuilder: (_, i) => ListTile(
                onTap: () => _play(_favs[i]),
                leading: Image.network(_favs[i].thumbnails.lowResUrl, width: 50, height: 50, fit: BoxFit.cover),
                title: Text(_favs[i].title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(_favs[i].author),
              ),
            ),
      const Center(child: Text('Amigos y tiempo en vivo (Etapa 3)')),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('PulseRoom'), backgroundColor: Colors.transparent),
      body: views[_tab],
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_current != null)
            Container(
              color: const Color(0xFF181826),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                children: [
                  Row(
                    children: [
                      Image.network(_current!.thumbnails.lowResUrl, width: 40, height: 40, fit: BoxFit.cover),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_current!.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      _loadingAudio
                          ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: c))
                          : IconButton(
                              icon: Icon(_playing ? Icons.pause_circle : Icons.play_circle, size: 34, color: c),
                              onPressed: () => _playing ? _player.pause() : _player.play(),
                            ),
                    ],
                  ),
                  Slider(
                    activeColor: c,
                    min: 0,
                    max: _dur.inSeconds > 0 ? _dur.inSeconds.toDouble() : 1,
                    value: _pos.inSeconds.toDouble().clamp(0, _dur.inSeconds > 0 ? _dur.inSeconds.toDouble() : 1),
                    onChanged: (val) => _player.seek(Duration(seconds: val.toInt())),
                  ),
                ],
              ),
            ),
          NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Inicio'),
              NavigationDestination(icon: Icon(Icons.search), label: 'Buscar'),
              NavigationDestination(icon: Icon(Icons.library_music), label: 'Biblioteca'),
              NavigationDestination(icon: Icon(Icons.people), label: 'Amigos'),
            ],
          ),
        ],
      ),
    );
  }
}
