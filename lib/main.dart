import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';
import 'data.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pronúncia Inglês',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.purple, brightness: Brightness.light),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const HomeScreen(),
    );
  }
}

// --- TELA 1: MENU PRINCIPAL ---
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Grupo> _grupos = [];
  String _status = "Carregando...";
  final FlutterTts _flutterTts = FlutterTts();
  List<Palavra> _palavrasDificeis = [];

  @override
  void initState() {
    super.initState();
    _initTts();
    _checkPermission();
    _carregarJSON();
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setVolume(1.0);
    try {
      List<dynamic> voices = await _flutterTts.getVoices;
      bool voiceSet = false;
      for (var voice in voices) {
        Map<dynamic, dynamic> voiceMap = voice;
        String locale = voiceMap['locale'].toString();
        String name = voiceMap['name'].toString().toLowerCase();
        if (locale == 'en-us' && name.contains('google')) {
          await _flutterTts.setVoice({"name": voiceMap['name'], "locale": locale});
          voiceSet = true;
          break;
        }
      }
      if (!voiceSet) {
        for (var voice in voices) {
          Map<dynamic, dynamic> voiceMap = voice;
          if (voiceMap['locale'].toString() == 'en-us') {
            await _flutterTts.setVoice({"name": voiceMap['name'], "locale": voiceMap['locale']});
            break;
          }
        }
      }
    } catch (e) {
      print("Erro ao buscar vozes: $e");
    }
  }

  Future<void> _carregarJSON() async {
    try {
      List<Grupo> grupos = await carregarDados();
      setState(() { _grupos = grupos; _status = ""; });
      _carregarDificeis(); // Carrega as palavras difíceis logo após carregar os grupos
    } catch (e) {
      setState(() { _status = "Erro: $e"; });
    }
  }

  Future<void> _carregarDificeis() async {
    List<String> nomesDificeis = await carregarPalavrasDificeis();
    List<Palavra> dificeis = [];
    for (var nome in nomesDificeis) {
      Palavra? p = _buscarPalavra(nome);
      if (p != null) dificeis.add(p);
    }
    setState(() { _palavrasDificeis = dificeis; });
  }

  Palavra? _buscarPalavra(String ingles) {
    for (var g in _grupos) {
      for (var s in g.subgrupos) {
        for (var p in s.palavras) {
          if (p.ingles == ingles) return p;
        }
      }
    }
    return null;
  }

  String? _buscarSubgrupoId(String ingles) {
    for (var g in _grupos) {
      for (var s in g.subgrupos) {
        for (var p in s.palavras) {
          if (p.ingles == ingles) return s.id;
        }
      }
    }
    return null;
  }

  Future<void> _checkPermission() async {
    await Permission.microphone.request();
  }

  Palavra? _sortearPalavraAleatoria() {
    if (_grupos.isEmpty) return null;
    List<Palavra> todasPalavras = [];
    for (var grupo in _grupos) {
      for (var subgrupo in grupo.subgrupos) {
        todasPalavras.addAll(subgrupo.palavras);
      }
    }
    if (todasPalavras.isEmpty) return null;
    final random = Random();
    return todasPalavras[random.nextInt(todasPalavras.length)];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF9C27B0), Color(0xFFE91E63), Color(0xFFFF5722)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '🎯 PRONÚNCIA\nINGLÊS',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [Shadow(color: Colors.black26, offset: Offset(2, 2), blurRadius: 4)],
                  ),
                ),
              ),
              
              // ✅ BOTÃO DE PALAVRAS DIFÍCEIS (Só aparece se tiver palavras salvas)
              if (_palavrasDificeis.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildBigButton(
                    '🔥 Revisar Difíceis (${_palavrasDificeis.length})',
                    Colors.red,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DifficultWordsScreen(palavras: _palavrasDificeis),
                        ),
                      );
                    },
                  ),
                ),
              if (_palavrasDificeis.isNotEmpty) const SizedBox(height: 20),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildBigButton(
                  '🎮 PRATICAR AGORA',
                  Colors.blue,
                  () {
                    final palavraSorteada = _sortearPalavraAleatoria();
                    if (palavraSorteada != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PracticeScreen(
                            palavra: palavraSorteada,
                            modoAleatorio: true,
                          ),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Carregando palavras...')),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: _status.isNotEmpty
                    ? Center(child: Text(_status, style: const TextStyle(color: Colors.white, fontSize: 18)))
                    : GridView.builder(
                        padding: const EdgeInsets.all(20),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.2,
                        ),
                        itemCount: _grupos.length,
                        itemBuilder: (context, index) {
                          final grupo = _grupos[index];
                          return _buildCategoryCard(grupo, context);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBigButton(String text, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), offset: const Offset(0, 6), blurRadius: 8)],
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color, color.withOpacity(0.8)]),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white, shadows: [Shadow(color: Colors.black26, offset: Offset(2, 2), blurRadius: 2)]),
        ),
      ),
    );
  }

  Widget _buildCategoryCard(Grupo grupo, BuildContext context) {
    final colors = [const Color(0xFF2196F3), const Color(0xFF4CAF50), const Color(0xFFFF9800), const Color(0xFFE91E63), const Color(0xFF9C27B0), const Color(0xFF00BCD4), const Color(0xFFFF5722), const Color(0xFF795548)];
    final color = colors[_grupos.indexOf(grupo) % colors.length];

    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => SubgroupScreen(grupo: grupo)));
      },
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), offset: const Offset(0, 4), blurRadius: 6)],
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, color.withOpacity(0.7)]),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(grupo.nome.split(' ')[0], style: const TextStyle(fontSize: 40)),
            const SizedBox(height: 8),
            Text(
              grupo.nome.split(' ').length > 1 ? grupo.nome.split(' ').sublist(1).join(' ') : grupo.nome,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text('${grupo.subgrupos.length} grupos', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.9))),
          ],
        ),
      ),
    );
  }
}

// --- TELA 2: SUBGRUPOS ---
class SubgroupScreen extends StatelessWidget {
  final Grupo grupo;
  const SubgroupScreen({super.key, required this.grupo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        title: Text(grupo.nome),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF9C27B0), Color(0xFFF3E5F5)])),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: grupo.subgrupos.length,
          itemBuilder: (context, index) {
            final subgrupo = grupo.subgrupos[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                title: Text(subgrupo.nome, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                subtitle: Text('${subgrupo.palavras.length} palavras', style: const TextStyle(fontSize: 14)),
                trailing: const Icon(Icons.play_arrow, color: Colors.deepPurple, size: 28),
                onTap: () async {
                  if (subgrupo.palavras.isNotEmpty) {
                    int indiceSalvo = await carregarProgresso(subgrupo.id);
                    if (indiceSalvo >= subgrupo.palavras.length) { indiceSalvo = 0; }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PracticeScreen(
                          palavra: subgrupo.palavras[indiceSalvo],
                          palavras: subgrupo.palavras,
                          indiceAtual: indiceSalvo,
                          subgrupoId: subgrupo.id,
                          modoAleatorio: false,
                        ),
                      ),
                    );
                  }
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

// --- TELA 3: LISTA DE PALAVRAS ---
class WordListScreen extends StatelessWidget {
  final Subgrupo subgrupo;
  final List<Palavra> palavras;
  const WordListScreen({super.key, required this.subgrupo, required this.palavras});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        title: Text('Lista: ${subgrupo.nome}'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF9C27B0), Color(0xFFF3E5F5)])),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: palavras.length,
          itemBuilder: (context, index) {
            final palavra = palavras[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: const Icon(Icons.record_voice_over, color: Colors.deepPurple),
                title: Text(palavra.ingles, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                subtitle: Text('${palavra.fonetica} - ${palavra.traducao}', style: const TextStyle(fontSize: 14)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.deepPurple),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushReplacement(
                    context, 
                    MaterialPageRoute(
                      builder: (context) => PracticeScreen(
                        palavra: palavra,
                        palavras: palavras,
                        indiceAtual: index,
                        subgrupoId: subgrupo.id,
                        modoAleatorio: false,
                      )
                    )
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

// --- TELA 3.1: LISTA DE PALAVRAS DIFÍCEIS (NOVA!) ---
class DifficultWordsScreen extends StatelessWidget {
  final List<Palavra> palavras;
  const DifficultWordsScreen({super.key, required this.palavras});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        title: const Text(' Palavras Difíceis'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE91E63), Color(0xFFFCE4EC)])),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: palavras.length,
          itemBuilder: (context, index) {
            final palavra = palavras[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: const Icon(Icons.warning_amber, color: Colors.red, size: 30),
                title: Text(palavra.ingles, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                subtitle: Text('${palavra.fonetica} - ${palavra.traducao}', style: const TextStyle(fontSize: 14)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.red),
                onTap: () {                  
                  Navigator.push(
                    context, 
                    MaterialPageRoute(
                      builder: (context) => PracticeScreen(
                        palavra: palavra,
                        palavras: palavras,
                        indiceAtual: index,
                        subgrupoId: 'dificeis', // ID especial para não salvar progresso normal
                        modoAleatorio: false,
                      )
                    )
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

// --- TELA 4: PRÁTICA ---
class PracticeScreen extends StatefulWidget {
  final Palavra palavra;
  final List<Palavra>? palavras;
  final int indiceAtual;
  final String? subgrupoId;
  final bool modoAleatorio;
  final List<int> historicoNavegacao; // ✅ NOVO

  const PracticeScreen({
    super.key, 
    required this.palavra,
    this.palavras,
    this.indiceAtual = 0,
    this.subgrupoId,
    this.modoAleatorio = false,
    this.historicoNavegacao = const [], // ✅ NOVO (padrão vazio)
  });


  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> with SingleTickerProviderStateMixin {
  static const platform = MethodChannel('com.example.pronuncia_app/speech');

  bool _isListening = false;
  String _score = "waiting";
  int? _confidencePercent;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final FlutterTts _flutterTts = FlutterTts();

  int _tentativaAtual = 1;
  int _ciclosFalhos = 0;
  List<int> _notasTentativas = [];
  bool _palavraAprovada = false;
  bool _cicloFinalizado = false;
  
  int _indiceMaximoAlcancado = 0;
  List<int> _historicoNavegacao = [];
  String _ultimoTextoOuvido = ''; // ✅ NOVA VARIÁVEL

  @override
  void initState() {
    super.initState();
    _initTts();
    _checkPermission();
    _pulseController = AnimationController(duration: const Duration(milliseconds: 1500), vsync: this)..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));
    
    _indiceMaximoAlcancado = widget.indiceAtual;
    _historicoNavegacao = List.from(widget.historicoNavegacao);
    _historicoNavegacao.add(widget.indiceAtual);
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setSpeechRate(0.4);
    try {
      List<dynamic> voices = await _flutterTts.getVoices;
      bool voiceSet = false;
      for (var voice in voices) {
        Map<dynamic, dynamic> voiceMap = voice;
        String locale = voiceMap['locale'].toString();
        String name = voiceMap['name'].toString().toLowerCase();
        if (locale == 'en-us' && name.contains('google')) {
          await _flutterTts.setVoice({"name": voiceMap['name'], "locale": locale});
          voiceSet = true;
          break;
        }
      }
      if (!voiceSet) {
        for (var voice in voices) {
          Map<dynamic, dynamic> voiceMap = voice;
          if (voiceMap['locale'].toString() == 'en-us') {
            await _flutterTts.setVoice({"name": voiceMap['name'], "locale": voiceMap['locale']});
            break;
          }
        }
      }
    } catch (e) {
      print("Erro ao buscar vozes: $e");
    }
  }

  Future<void> _speakEnglish(String text) async {
    await _flutterTts.stop();
    await _flutterTts.setLanguage("en-US");
    if (text.length <= 4) {
      await _flutterTts.setSpeechRate(0.15);
    } else {
      await _flutterTts.setSpeechRate(0.2);
    }
    await _flutterTts.speak(text);
  }

  Future<void> _checkPermission() async {
    await Permission.microphone.request();
  }

    Future<void> _startListening() async {
      // ✅ PARAR O TTS ANTES DE OUVIR (evita conflito)
      await _flutterTts.stop();
      await Future.delayed(const Duration(milliseconds: 300)); // Pequeno delay
      
      setState(() { _isListening = true; _score = "listening"; });
      try {
        final Map<dynamic, dynamic>? result = await platform.invokeMethod('startListening');
        if (result != null && mounted) {
          final String heardText = result['text'] ?? "";
          final double confidence = (result['confidence'] ?? 0.0).toDouble();
          _checkPronunciation(heardText, confidence);
        } else {
          setState(() { _isListening = false; _score = "empty"; _confidencePercent = 0; });
        }
      }
      on PlatformException catch (e) {
        print(' Erro do SpeechRecognizer: ${e.code} - ${e.message}');
        if (mounted) { 
          setState(() { 
            _isListening = false; 
            _score = "error"; 
            _confidencePercent = 0;
            _ultimoTextoOuvido = 'Erro: ${e.message}';
          }); 
        }
      }
    }

  void _checkPronunciation(String heardWords, double confidence) {
    print('🎤 Google ouviu: "$heardWords"');
    print('🎯 Esperado: "${widget.palavra.ingles}"');
    print('🔄 Atualizando _ultimoTextoOuvido para: "$heardWords"'); // ← ADICIONE
    setState(() {
      _isListening = false;
      _ultimoTextoOuvido = heardWords.trim().isEmpty ? '(nada ouvido)' : heardWords; // ✅ SALVA O QUE OUVIU
      print('✅ _ultimoTextoOuvido agora é: "$_ultimoTextoOuvido"'); // ← ADICIONE
      int nota = (confidence * 100).toInt();
      _notasTentativas.add(nota);

      if (_tentativaAtual < 3) {
        _tentativaAtual++;
        _score = "average";
        _confidencePercent = nota;
        _cicloFinalizado = false;
      } else {
        _cicloFinalizado = true;
        int media = _notasTentativas.reduce((a, b) => a + b) ~/ _notasTentativas.length;
        _confidencePercent = media;

        String heardClean = _normalizarTexto(heardWords);
        String targetClean = _normalizarTexto(widget.palavra.ingles);

        if (media >= 75 && heardClean == targetClean) {
          _score = "excellent";
          _palavraAprovada = true;
          removerPalavraDificil(widget.palavra.ingles);
        } else {
          _score = "wrong";
          _ciclosFalhos++;
          _palavraAprovada = false;
          adicionarPalavraDificil(widget.palavra.ingles);
        }
      }
    });
  }

  void _reiniciarTentativas() {
    setState(() {
      _tentativaAtual = 1;
      _notasTentativas = [];
      _score = "waiting";
      _cicloFinalizado = false;
      _ultimoTextoOuvido = ''; // ✅ LIMPA O TEXTO OUVIDO
    });
  }

  void _proximaPalavra() {
    if (widget.modoAleatorio) {
      Navigator.pop(context);
    } else if (widget.palavras != null && widget.indiceAtual < widget.palavras!.length - 1) {
      if (widget.subgrupoId != null && widget.subgrupoId != 'dificeis') {
        salvarProgresso(widget.subgrupoId!, widget.indiceAtual + 1);
      }
      
      int novoIndice = widget.indiceAtual + 1;
      if (novoIndice > _indiceMaximoAlcancado) {
        _indiceMaximoAlcancado = novoIndice;
      }
            
      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PracticeScreen(
            palavra: widget.palavras![novoIndice],
            palavras: widget.palavras,
            indiceAtual: novoIndice,
            subgrupoId: widget.subgrupoId,
            modoAleatorio: false,
            historicoNavegacao: _historicoNavegacao,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🎉 Parabéns! Você completou este subgrupo!')),
      );
      Navigator.pop(context);
    }
  }

  void _palavraAnterior() {
    if (!widget.modoAleatorio && widget.palavras != null) {
      if (_historicoNavegacao.length > 1) {
        _historicoNavegacao.removeLast();
        int indiceAnterior = _historicoNavegacao.last;
        
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PracticeScreen(
              palavra: widget.palavras![indiceAnterior],
              palavras: widget.palavras,
              indiceAtual: indiceAnterior,
              subgrupoId: widget.subgrupoId,
              modoAleatorio: false,
              historicoNavegacao: _historicoNavegacao,
            ),
          ),
        );
      } else if (widget.indiceAtual > 0) {
        int novoIndice = widget.indiceAtual - 1;
        
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PracticeScreen(
              palavra: widget.palavras![novoIndice],
              palavras: widget.palavras,
              indiceAtual: novoIndice,
              subgrupoId: widget.subgrupoId,
              modoAleatorio: false,
              historicoNavegacao: _historicoNavegacao,
            ),
          ),
        );
      }
    }
  }

  String _getFeedbackMessage() {
    String note = _confidencePercent != null ? "${_confidencePercent}%" : "";
    if (_cicloFinalizado) {
      if (_palavraAprovada) return "🌟 Excelente! Média: $note";
      if (_ciclosFalhos >= 3) return "️ Muitas tentativas. Que tal pular?";
      return "⚠️ pronúncia errada. Tente de novo!";
    }
    if (_score == "listening") return " Ouvindo...";
    if (_score == "empty") return "🔇 Não ouvi nada!";
    if (_score == "error") return "⚠️ Erro no microfone";
    return "👆 Toque no microfone (Tentativa $_tentativaAtual de 3)";
  }

  Color _getFeedbackColor() {
    if (_cicloFinalizado) {
      if (_palavraAprovada) return Colors.green.shade600;
      if (_ciclosFalhos >= 3) return Colors.orange.shade600;
      return Colors.red.shade600;
    }
    if (_score == "listening") return Colors.blue.shade400;
    if (_score == "waiting") return Colors.grey.shade600;
    return Colors.blue.shade600;
  }

  String _normalizarTexto(String texto) {
    return texto
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  @override
  Widget build(BuildContext context) {
    double porcentagemProgresso = widget.palavras != null 
        ? (widget.indiceAtual + 1) / widget.palavras!.length 
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        title: const Text('Praticar'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          if (!widget.modoAleatorio && widget.palavras != null && widget.subgrupoId != 'dificeis')
            IconButton(
              icon: const Icon(Icons.list, color: Colors.white),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => WordListScreen(
                      subgrupo: Subgrupo(id: widget.subgrupoId ?? 'lista_temporaria', nome: 'Lista', palavras: widget.palavras!),
                      palavras: widget.palavras!,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF9C27B0), Color(0xFFBA68C8), Color(0xFFF3E5F5)], stops: [0.0, 0.4, 1.0])),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                if (!widget.modoAleatorio && widget.palavras != null && widget.subgrupoId != 'dificeis')
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.95), borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 2))]),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Palavra ${widget.indiceAtual + 1} de ${widget.palavras!.length}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                            Text('${(porcentagemProgresso * 100).toStringAsFixed(0)}%', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: porcentagemProgresso,
                            minHeight: 12,
                            backgroundColor: Colors.grey.shade300,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.deepPurple),
                          ),
                        ),
                      ],
                    ),
                  ),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 5))]),
                  child: Column(
                    children: [
                      Text(widget.palavra.ingles, style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800, color: Color(0xFF6A1B9A), letterSpacing: 1)),
                      const SizedBox(height: 6),
                      Text(widget.palavra.fonetica, style: const TextStyle(fontSize: 18, color: Colors.blue, fontStyle: FontStyle.italic)),
                      const SizedBox(height: 4),
                      Text(widget.palavra.portuguesFonetico, style: TextStyle(fontSize: 15, color: Colors.grey.shade600, fontStyle: FontStyle.italic)),
                      const SizedBox(height: 8),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(8)), child: Text(widget.palavra.traducao, style: TextStyle(fontSize: 18, color: Colors.purple.shade700, fontWeight: FontWeight.w600))),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(onPressed: () => _speakEnglish(widget.palavra.ingles), icon: const Icon(Icons.volume_up, size: 20), label: const Text('Ouvir Pronúncia', style: TextStyle(fontSize: 16)), style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.deepPurple, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 2)),
                ),
                const SizedBox(height: 16),
                
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(scale: _isListening ? _pulseAnimation.value : 1.0, child: GestureDetector(onTap: _startListening, behavior: HitTestBehavior.opaque, child: Container(width: 80, height: 80, decoration: BoxDecoration(gradient: _isListening ? const LinearGradient(colors: [Colors.red, Colors.redAccent]) : const LinearGradient(colors: [Colors.green, Colors.lightGreen]), shape: BoxShape.circle, boxShadow: [BoxShadow(color: (_isListening ? Colors.red : Colors.green).withOpacity(0.4), blurRadius: 15, spreadRadius: 3)]), child: Icon(_isListening ? Icons.mic : Icons.mic_none, size: 36, color: Colors.white))));
                  },
                ),
                const SizedBox(height: 8),
                Text(_isListening ? 'Ouvindo...' : 'Toque para falar', style: TextStyle(fontSize: 14, color: _isListening ? Colors.red.shade300 : Colors.white, fontWeight: FontWeight.w500)),
                const SizedBox(height: 12),

                if (_ultimoTextoOuvido.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade200, width: 1.5),
                      boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('🎤 Voce disse:', style: TextStyle(fontSize: 13, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(
                          _ultimoTextoOuvido,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
                        ),
                      ],
                    ),
                  ),
                
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: _getFeedbackColor().withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 3))],
                    border: Border.all(color: _getFeedbackColor().withOpacity(0.5), width: 2),
                  ),
                  child: Text(
                    _getFeedbackMessage(),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _getFeedbackColor(), height: 1.3),
                  ),
                ),

                const SizedBox(height: 16),

                                // ✅ BOTÃO ANTERIOR (aparece sempre, exceto na primeira palavra)
                if (widget.indiceAtual > 0 && !widget.modoAleatorio)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _palavraAnterior,
                      icon: const Icon(Icons.arrow_back, size: 18),
                      label: const Text('Anterior', style: TextStyle(fontSize: 14)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.9),
                        foregroundColor: Colors.deepPurple,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                      ),
                    ),
                  ),

                if (widget.indiceAtual > 0 && !widget.modoAleatorio) const SizedBox(height: 12),

                // ✅ APÓS 3 TENTATIVAS: mostra Próxima OU Tentar Novamente
                if (_cicloFinalizado)
                  if (_palavraAprovada)
                    // ACERTOU: mostra botão Próxima
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _proximaPalavra,
                        label: const Text('Próxima', style: TextStyle(fontSize: 16)),
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 2,
                        ),
                      ),
                    )
                  else
                    // ERROU: mostra dois botões (Tentar Novamente + Pular)
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _reiniciarTentativas,
                            label: const Text('🔄 Tentar', style: TextStyle(fontSize: 14)),
                            icon: const Icon(Icons.refresh, size: 18),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _proximaPalavra,
                            label: const Text('Pular', style: TextStyle(fontSize: 14)),
                            icon: const Icon(Icons.skip_next, size: 18),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 2,
                            ),
                          ),
                        ),
                      ],
                    ),

                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _flutterTts.stop();
    _pulseController.dispose();
    super.dispose();
  }
}

// --- FUNÇÕES DE PROGRESSO E PALAVRAS DIFÍCEIS ---

Future<void> salvarProgresso(String subgrupoId, int indice) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt('progresso_$subgrupoId', indice);
}

Future<int> carregarProgresso(String subgrupoId) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getInt('progresso_$subgrupoId') ?? 0;
}

// ✅ NOVAS FUNÇÕES PARA A LISTA DE DIFÍCEIS
Future<void> adicionarPalavraDificil(String palavra) async {
  final prefs = await SharedPreferences.getInstance();
  List<String> dificeis = prefs.getStringList('palavras_dificeis') ?? [];
  if (!dificeis.contains(palavra)) {
    dificeis.add(palavra);
    await prefs.setStringList('palavras_dificeis', dificeis);
  }
}

Future<void> removerPalavraDificil(String palavra) async {
  final prefs = await SharedPreferences.getInstance();
  List<String> dificeis = prefs.getStringList('palavras_dificeis') ?? [];
  dificeis.remove(palavra);
  await prefs.setStringList('palavras_dificeis', dificeis);
}

Future<List<String>> carregarPalavrasDificeis() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getStringList('palavras_dificeis') ?? [];
}