import 'package:flutter/material.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:just_audio/just_audio.dart';

void main() => runApp(const PulseRoomApp());

class PulseRoomApp extends StatefulWidget {
  const PulseRoomApp({super.key});

  @override
  State<PulseRoomApp> createState() => _PulseRoomAppState();
}

class _PulseRoomAppState extends State<PulseRoomApp> {
  Color _accentColor = const Color(0xFF8B5CF6);

  void _changeColor(Color color) {
    setState(() => _accentColor = color);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PulseRoom',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0F),
        colorScheme: ColorScheme.dark(
          primary: _accentColor,
          secondary: _accentColor,
        ),
      ),
      home: MainScreen(
        accentColor: _accentColor,
        onColorChanged: _changeColor,
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  final Color accentColor;
  final ValueChanged<Color> onColorChanged;

  const MainScreen({
    super.key,
    required this.accentColor,
    required this.onColorChanged,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 1; // Inicia en Buscar para probar ya
  final YoutubeExplode _yt = YoutubeExplode();
  final AudioPlayer _player = AudioPlayer();
  final TextEditingController _searchCtrl = TextEditingController();

  List<Video> _results = [];
  final List<Video> _playlist = [];
  Video? _currentSong;
  bool _isLoadingSearch = false;
  bool _isLoadingAudio = false;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((state) {
      if (mounted) setState(() => _isPlaying = state.playing);
    });
    _player.positionStream.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
    _player.durationStream.listen((dur) {
      if (mounted && dur != null) setState(() => _duration = dur);
    });
  }

  @override
  void dispose() {
    _yt.close();
    _player.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchSongs(String query) async {
    if (query.trim().isEmpty) return;
    setState(() => _isLoadingSearch = true);
    try {
      final searchList = await _yt.search.search('$query audio');
      setState(() {
        _results = searchList.take(15).toList();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al buscar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingSearch = false);
    }
  }

  Future<void> _playVideo(Video video) async {
    setState(() {
      _currentSong = video;
      _isLoadingAudio = true;
    });
    try {
      final manifest = await _yt.videos.streamsClient.getManifest(video.id);
      final audioInfo = manifest.audioOnly.withHighestBitrate();
      await _player.setUrl(audioInfo.url.toString());
      await _player.play();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo reproducir: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingAudio = false);
    }
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;

    final pages = [
      // 0: Inicio + Selector de Tema
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Personaliza tu PulseRoom', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Elige el color principal de tu interfaz:', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            children: [
              const Color(0xFF8B5CF6), // Morado Neón
              const Color(0xFF1DB954), // Verde Spotify
              const Color(0xFF06B6D4), // Azul Cian
              const Color(0xFFF43F5E), // Rojo Carmesí
              const Color(0xFFF59E0B), // Dorado
              const Color(0xFFEC4899), // Rosa
            ].map((c) {
              return GestureDetector(
                onTap: () => widget.onColorChanged(c),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: c,
                  child: accent == c ? const Icon(Icons.check, color: Colors.white) : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          const Text('Escuchado recientemente', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          if (_currentSong == null)
            const Text('Aún no reproduces canciones. Ve a Buscar para poner música.', style: TextStyle(color: Colors.white54))
          else
            ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(_currentSong!.thumbnails.mediumResUrl, width: 52, height: 52, fit: BoxFit.cover),
              ),
              title: Text(_currentSong!.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(_currentSong!.author, style: const TextStyle(color: Colors.white60)),
            ),
        ],
      ),

      // 1: Buscar en YouTube Music
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: _searchSongs,
              decoration: InputDecoration(
                hintText: 'Busca canciones, artistas o álbumes...',
                filled: true,
                fillColor: const Color(0xFF161622),
                prefixIcon: Icon(Icons.search, color: accent),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded),
                  onPressed: () => _searchSongs(_searchCtrl.text),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          if (_isLoadingSearch) LinearProgressIndicator(color: accent),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final v = _results[i];
                final isAdded = _playlist.any((item) => item.id == v.id);
                return ListTile(
                  onTap: () => _playVideo(v),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(v.thumbnails.lowResUrl, width: 54, height: 54, fit: BoxFit.cover),
                  ),
                  title: Text(v.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${v.author} • ${_formatDuration(v.duration ?? Duration.zero)}',
                      style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  trailing: IconButton(
                    icon: Icon(isAdded ? Icons.favorite : Icons.favorite_border, color: isAdded ? accent : Colors.white54),
                    onPressed: () {
                      setState(() {
                        if (isAdded) {
                          _playlist.removeWhere((item) => item.id == v.id);
                        } else {
                          _playlist.add(v);
                        }
                      });
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),

      // 2: Tu Biblioteca (Playlist)
      _playlist.isEmpty
          ? const Center(child: Text('Toca el corazón en cualquier canción para guardarla aquí.', style: TextStyle(color: Colors.white60)))
          : ListView.builder(
              itemCount: _playlist.length,
              itemBuilder: (context, i) {
                final v = _playlist[i];
                return ListTile(
                  onTap: () => _playVideo(v),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(v.thumbnails.lowResUrl, width: 50, height: 50, fit: BoxFit.cover),
                  ),
                  title: Text(v.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(v.author, style: const TextStyle(color: Colors.white60)),
                  trailing: Icon(Icons.play_arrow_rounded, color: accent),
                );
              },
            ),

      // 3: Amigos (Preparado para Etapa 3 con Supabase)
      Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.people_alt_rounded, size: 64, color: accent),
              const SizedBox(height: 16),
              const Text('Actividad de Amigos (Etapa 3)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Aquí verás qué escuchan tus amigos en vivo, su tiempo total de reproducción y las playlists que te compartan.',
