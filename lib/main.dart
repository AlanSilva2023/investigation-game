import 'package:flutter/material.dart';
import 'dart:math';

void main() => runApp(const InvestigationApp());

class InvestigationApp extends StatelessWidget {
  const InvestigationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arthur Vance — Investigação',
      debugShowCheckedModeBanner: false,
      theme: _darkTheme,
      home: const InvestigationGame(),
    );
  }
}

final ThemeData _darkTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  colorScheme: const ColorScheme.dark(
    surface: Color(0xFF121212),
    primary: Color(0xFFBB86FC),
    onPrimary: Color(0xFF000000),
    onSurface: Color(0xFFFFFFFF),
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(fontSize: 18, color: Colors.white),
    bodyMedium: TextStyle(fontSize: 16, color: Colors.white70),
    titleLarge: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFFBB86FC)),
  ),
);

enum _Screen { menu, lobby, office, warehouse, dock, ending }
enum _OfficeStep { entry, password, decrypted }

class _LobbyPoint {
  final String id;
  final String label;
  final Offset relPos;
  final Color color;
  final IconData icon;
  final String hint;
  _LobbyPoint({
    required this.id,
    required this.label,
    required this.relPos,
    required this.color,
    required this.icon,
    required this.hint,
  });
}

class InvestigationGame extends StatefulWidget {
  const InvestigationGame({super.key});

  @override
  State<InvestigationGame> createState() => _InvestigationGameState();
}

class _InvestigationGameState extends State<InvestigationGame> with SingleTickerProviderStateMixin {
  _Screen _screen = _Screen.menu;
  _OfficeStep _officeStep = _OfficeStep.entry;
  final Set<String> _inventory = {};
  final List<String> _clues = [];
  String _feedback = '';
  String _passwordInput = '';
  String _selectedApproach = '';
  bool _hasKeycard = false;
  bool _hasList = false;
  bool _hasWatch = false;
  bool _listened = false;

  // --- Saguão interativo ---
  late AnimationController _moveController;
  Offset _arthurPos = Offset.zero;
  Offset _arthurTarget = Offset.zero;
  bool _moving = false;
  Size? _lobbySize;
  final Set<String> _lobbyVisited = {};

  static const double _pointRadius = 24.0;
  static const double _arthurRadius = 18.0;

  final List<_LobbyPoint> _lobbyPoints = [
    _LobbyPoint(
      id: 'balcao', label: 'Balcão', relPos: const Offset(0.78, 0.30),
      color: Colors.orange, icon: Icons.local_convenience_store,
      hint: 'Crachá do funcionário do andar 4',
    ),
    _LobbyPoint(
      id: 'lista', label: 'Lista de moradores', relPos: const Offset(0.78, 0.52),
      color: Colors.blue, icon: Icons.list,
      hint: 'Quem mora em cada sala do prédio',
    ),
    _LobbyPoint(
      id: 'seguranca', label: 'Segurança', relPos: const Offset(0.22, 0.58),
      color: Colors.red, icon: Icons.security,
      hint: 'Vigia o acesso ao elevador',
    ),
    _LobbyPoint(
      id: 'elevador', label: 'Elevador', relPos: const Offset(0.22, 0.32),
      color: Colors.green, icon: Icons.elevator,
      hint: 'Sobe para a Sala 402',
    ),
  ];

  final List<String> _lobbyOrder = ['balcao', 'lista', 'seguranca', 'elevador'];

  void _setFeedback(String m) {
    setState(() => _feedback = m);
  }

  @override
  void initState() {
    super.initState();
    _moveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )
      ..addListener(() => setState(() {}))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() => _moving = false);
          _checkProximity();
        }
      });
  }

  @override
  void dispose() {
    _moveController.dispose();
    super.dispose();
  }

  Offset _abs(Offset rel) {
    final w = _lobbySize?.width ?? 300;
    final h = _lobbySize?.height ?? 500;
    return Offset(rel.dx * w, rel.dy * h);
  }

  double _dist(Offset a, Offset b) => (a - b).distance;

  double _angleTo(Offset from, Offset to) {
    final dx = to.dx - from.dx;
    final dy = to.dy - from.dy;
    return atan2(dy, dx) * 180 / pi;
  }

  String _directionName(double degrees) {
    final d = (degrees + 360) % 360;
    if (d > 337.5 || d <= 22.5) return 'à sua frente';
    if (d <= 67.5) return 'à sua direita, na frente';
    if (d <= 112.5) return 'à sua direita';
    if (d <= 157.5) return 'à sua direita, atrás';
    if (d <= 202.5) return 'atrás de você';
    if (d <= 247.5) return 'à sua esquerda, atrás';
    if (d <= 292.5) return 'à sua esquerda';
    return 'à sua esquerda, na frente';
  }

  String? _nextUnvisited() {
    for (final id in _lobbyOrder) {
      if (!_lobbyVisited.contains(id)) return id;
    }
    return null;
  }

  void _initArthur(Size size) {
    if (_lobbySize == null || _lobbySize != size) {
      setState(() {
        _lobbySize = size;
        _arthurPos = Offset(size.width * 0.10, size.height * 0.50);
        _arthurTarget = _arthurPos;
      });
    }
  }

  void _moveTo(Offset target, Size size) {
    _initArthur(size);
    setState(() {
      _arthurTarget = target;
      _moving = true;
    });
    _moveController.forward(from: 0);
  }

  void _checkProximity() {
    if (_lobbySize == null) return;
    for (final p in _lobbyPoints) {
      final abs = _abs(p.relPos);
      if (_dist(_arthurPos, abs) < 70 && !_lobbyVisited.contains(p.id)) {
        _interactWith(p.id);
        break;
      }
    }
  }

  void _interactWith(String id) {
    switch (id) {
      case 'balcao':
        setState(() {
          _lobbyVisited.add('balcao');
          _hasKeycard = true;
          _inventory.add('Crachá');
          _clues.add('Crachá do andar 4');
        });
        _setFeedback('Você chegou ao balcão e pegou o crachá do andar 4.');
        break;
      case 'lista':
        setState(() {
          _lobbyVisited.add('lista');
          _hasList = true;
          _clues.add('Sala 402 — Vantage Logistics');
        });
        _setFeedback('Você chegou à lista de moradores. A Sala 402 é da empresa Vantage Logistics.');
        break;
      case 'seguranca':
        if (!_hasKeycard || !_hasList) {
          _setFeedback('Reúna as pistas do saguão antes de avançar.');
        } else {
          _setFeedback('O segurança reconhece o crachá e deixa passar.');
        }
        break;
      case 'elevador':
        if (!_hasKeycard || !_hasList) {
          _setFeedback('Reúna as pistas do saguão antes de chamar o elevador.');
        } else {
          setState(() => _screen = _Screen.office);
        }
        break;
    }
  }

  void _onLobbyTap(TapDownDetails details, Size size) {
    _initArthur(size);
    _moveTo(details.localPosition, size);
  }

  void _goToPoint(String id) {
    if (_lobbySize == null) return;
    final point = _lobbyPoints.firstWhere((p) => p.id == id);
    _moveTo(_abs(point.relPos), _lobbySize!);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) _interactWith(id);
    });
  }

  void _orientar() {
    final next = _nextUnvisited();
    if (next == null) {
      _setFeedback('Você já visitou todos os pontos do saguão. Dirija-se ao elevador.');
      return;
    }
    final point = _lobbyPoints.firstWhere((p) => p.id == next);
    final target = _abs(point.relPos);
    final angle = _angleTo(_arthurPos, target);
    final dist = _dist(_arthurPos, target);
    _setFeedback(
      '${point.label} está ${_directionName(angle)}, cerca de ${dist.toInt()} passos de distância. Toque no botão "${point.label}" para ir até lá.',
    );
  }

  Widget _buildScreen({
    required String title,
    required String body,
    required List<Widget> actions,
  }) {
    return Semantics(
      label: title,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        label: body,
                        child: Text(
                          body,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (_feedback.isNotEmpty)
                        Semantics(
                          label: 'Feedback: $_feedback',
                          liveRegion: true,
                          child: Text(
                            _feedback,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      ...actions,
                      const SizedBox(height: 20),
                      if (_inventory.isNotEmpty)
                        Semantics(
                          label: 'Inventário: ${_inventory.join(', ')}',
                          child: Text(
                            'Inventário: ${_inventory.join(', ')}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton(String label, String hint, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Semantics(
        label: label,
        hint: hint,
        button: true,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.arrow_right_alt),
          label: Text(label),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 18),
            textStyle: const TextStyle(fontSize: 18),
          ),
        ),
      ),
    );
  }

  Widget _menu() {
    return _buildScreen(
      title: 'Arthur Vance — Caso do Desfalque',
      body:
          'Bem-vindo, detetive Arthur Vance. Um esquema de desvio de verbas foi descoberto em um edifício da cidade. Sua missão: encontrar provas, infiltrar-se, resgatar o refém e encerrar o caso.',
      actions: [
        _actionButton(
          'Iniciar investigação',
          'Começa pela Fase 1 no saguão do prédio.',
          () => setState(() => _screen = _Screen.lobby),
        ),
        _actionButton(
          'Sair',
          'Fecha o jogo.',
          () => _setFeedback('Jogo encerrado.'),
        ),
      ],
    );
  }

  Widget _lobbyMap() {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (_lobbySize == null || _lobbySize != constraints.biggest) {
          _initArthur(constraints.biggest);
        }

        final animated = _moving
            ? Offset.lerp(_arthurPos, _arthurTarget, _moveController.value) ?? _arthurPos
            : _arthurPos;

        return GestureDetector(
          onTapDown: (details) => _onLobbyTap(details, constraints.biggest),
          child: Stack(
            children: [
              Container(
                color: const Color(0xFF1E1E1E),
                child: CustomPaint(
                  size: constraints.biggest,
                  painter: _LobbyPainter(points: _lobbyPoints, size: constraints.biggest),
                ),
              ),
              ..._lobbyPoints.map((p) {
                final abs = _abs(p.relPos);
                final visited = _lobbyVisited.contains(p.id);
                return Positioned(
                  left: abs.dx - _pointRadius,
                  top: abs.dy - _pointRadius,
                  child: GestureDetector(
                    onTap: () {
                      _moveTo(abs, constraints.biggest);
                      _interactWith(p.id);
                    },
                    child: Semantics(
                      label: p.label,
                      hint: p.hint,
                      button: true,
                      child: Container(
                        width: _pointRadius * 2,
                        height: _pointRadius * 2,
                        decoration: BoxDecoration(
                          color: p.color.withOpacity(visited ? 0.35 : 1.0),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: visited
                              ? null
                              : [BoxShadow(color: p.color, blurRadius: 10, spreadRadius: 2)],
                        ),
                        child: Icon(p.icon, color: Colors.white, size: _pointRadius * 0.9),
                      ),
                    ),
                  ),
                );
              }),
              Positioned(
                left: animated.dx - _arthurRadius,
                top: animated.dy - _arthurRadius,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  width: _arthurRadius * 2,
                  height: _arthurRadius * 2,
                  decoration: const BoxDecoration(
                    color: Color(0xFFBB86FC),
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Color(0xFFBB86FC), blurRadius: 14, spreadRadius: 1)],
                  ),
                  child: const Icon(Icons.person, color: Colors.black, size: 22),
                ),
              ),
              Positioned(
                top: 10,
                left: 10,
                right: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Saguão — toque na tela para andar com Arthur',
                      style: TextStyle(fontSize: 15, color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    if (_feedback.isNotEmpty)
                      Text(
                        _feedback,
                        style: TextStyle(
                          fontSize: 16,
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    if (_inventory.isNotEmpty)
                      Text(
                        'Inventário: ${_inventory.join(', ')}',
                        style: const TextStyle(fontSize: 14, color: Colors.white70),
                      ),
                  ],
                ),
              ),
              Positioned(
                bottom: 90,
                right: 14,
                child: FloatingActionButton.extended(
                  onPressed: _orientar,
                  icon: const Icon(Icons.location_on),
                  label: const Text('Orientar-me'),
                  backgroundColor: const Color(0xFFBB86FC),
                ),
              ),
              Positioned(
                bottom: 16,
                left: 14,
                child: ElevatedButton.icon(
                  onPressed: () => setState(() => _screen = _Screen.menu),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Menu'),
                ),
              ),
              Positioned(
                bottom: 160,
                left: 10,
                right: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Navegação do saguão (leitor de tela):',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFBB86FC)),
                    ),
                    const SizedBox(height: 8),
                    ..._lobbyOrder.map((id) {
                      final p = _lobbyPoints.firstWhere((pt) => pt.id == id);
                      final visited = _lobbyVisited.contains(id);
                      return _actionButton(
                        visited ? 'Já visitou: ${p.label}' : 'Ir até ${p.label}',
                        p.hint,
                        () => _goToPoint(id),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _office() {
    if (_officeStep == _OfficeStep.decrypted) {
      return _buildScreen(
        title: 'Sala 402 — Arquivos descriptografados',
        body:
            'Os arquivos revelam o desvio de verbas e a ligação com um refém desaparecido. Nos registros você encontra um e-mail com o endereço de um galpão abandonado.',
        actions: [
          _actionButton(
            'Sair do prédio pelo elevador',
            'Retorna ao saguão e segue de carro ao galpão.',
            () {
              setState(() {
                _screen = _Screen.warehouse;
                _officeStep = _OfficeStep.entry;
              });
            },
          ),
        ],
      );
    }

    if (_officeStep == _OfficeStep.password) {
      return _buildScreen(
        title: 'Sala 402 — Descriptografia',
        body:
            'Insira a senha de 4 dígitos do pendrive para descriptografar os arquivos confidenciais.',
        actions: [
          Semantics(
            label: 'Campo de senha do pendrive',
            hint: 'Digite 4 dígitos numéricos',
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Senha de 4 dígitos',
                border: OutlineInputBorder(),
              ),
              maxLength: 4,
              keyboardType: TextInputType.number,
              onChanged: (v) => setState(() => _passwordInput = v),
            ),
          ),
          const SizedBox(height: 12),
          _actionButton(
            'Confirmar senha',
            'Tenta descriptografar os arquivos.',
            () {
              if (_passwordInput == '4021') {
                setState(() {
                  _officeStep = _OfficeStep.decrypted;
                  _inventory.add('Pendrive');
                });
                _setFeedback('Arquivos descriptografados. Desvio de verbas confirmado.');
              } else {
                _setFeedback('Senha incorreta. Tente novamente.');
              }
            },
          ),
          _actionButton(
            'Voltar',
            'Retorna ao escritório sem descriptografar.',
            () => setState(() => _officeStep = _OfficeStep.entry),
          ),
        ],
      );
    }

    return _buildScreen(
      title: 'Sala 402 — Escritório',
      body:
          'Escritório da Sala 402. Há arquivos confidenciais no computador e um pendrive sobre a mesa.',
      actions: [
        _actionButton(
          'Pegar o pendrive',
          'Adiciona o pendrive ao inventário.',
          () {
            setState(() => _inventory.add('Pendrive'));
            _setFeedback('Pendrive adicionado ao inventário.');
          },
        ),
        _actionButton(
          'Usar o pendrive para descriptografar os arquivos',
          'Inicia o minigame de descriptografia.',
          () {
            if (!_inventory.contains('Pendrive')) {
              _setFeedback('Você precisa pegar o pendrive primeiro.');
              return;
            }
            setState(() => _officeStep = _OfficeStep.password);
          },
        ),
      ],
    );
  }

  Widget _warehouse() {
    return _buildScreen(
      title: 'Fase 2 — Galpão Abandonado',
      body: _listened
          ? 'Você ouviu a gravação do relógio: o refém foi levado para o porto da cidade.'
          : 'Galpão abandonado. Van suspeita na entrada principal. Você entrou silenciosamente pelos fundos, forçando uma janela enferrujada.',
      actions: [
        _actionButton(
          'Inspecionar as caixas antigas',
          'Apenas poeira e objetos sem valor.',
          () => _setFeedback('Não há pistas nas caixas.'),
        ),
        _actionButton(
          'Ouvir vozes da sala anexa',
          'Revela que o refém foi transferido.',
          () => _setFeedback('O refém foi transferido para outro local.'),
        ),
        _actionButton(
          'Inspecionar o relógio de pulso sobre a mesa',
          'O relógio do refém foi deixado para trás.',
          () {
            setState(() {
              _inventory.add('Relógio');
              _hasWatch = true;
            });
            _setFeedback('Relógio do refém adicionado ao inventário.');
          },
        ),
        if (_hasWatch)
          _actionButton(
            'Ouvir a gravação do relógio',
            'Revela o próximo destino: o porto da cidade.',
            () {
              setState(() => _listened = true);
              _setFeedback('Gravação: o refém está no porto da cidade.');
            },
          ),
        if (_listened)
          _actionButton(
            'Seguir para o porto da cidade',
            'Inicia a Fase 3.',
            () => setState(() => _screen = _Screen.dock),
          ),
      ],
    );
  }

  Widget _dock() {
    return _buildScreen(
      title: 'Fase 3 — Porto da Cidade',
      body: _selectedApproach.isEmpty
          ? 'Noite no porto. Entre os contêineres, você avista capangas transferindo o refém para um barco. Escolha sua abordagem.'
          : 'Abordagem escolhida: $_selectedApproach.',
      actions: [
        _actionButton(
          '1. Usar dissimulação',
          'Você se disfarça de trabalhador do porto e se aproxima sem levantar suspeitas.',
          () {
            setState(() => _selectedApproach =
                'Dissimulação — aproximação disfarçada de trabalhador do porto.');
          },
        ),
        _actionButton(
          '2. Confronto direto',
          'Você se revela e ordena que os capangas parem.',
          () {
            setState(() => _selectedApproach =
                'Confronto direto — revelação e ordem para parar.');
          },
        ),
        _actionButton(
          '3. Distrair os criminosos',
          'Você joga um objeto para distrair e libertar o refém sem ser visto.',
          () {
            setState(() => _selectedApproach =
                'Distração — objeto jogado para desviar a atenção dos criminosos.');
          },
        ),
        if (_selectedApproach.isNotEmpty) ...[
          const SizedBox(height: 16),
          _actionButton(
            'Desfecho: Render os capangas',
            'Desarma o líder e rende os capangas, resgatando o refém.',
            () => setState(() => _screen = _Screen.ending),
          ),
        ],
      ],
    );
  }

  Widget _ending() {
    return _buildScreen(
      title: 'Caso Encerrado',
      body:
          'Com um movimento preciso, Arthur desarma o líder, rende os capangas e resgata o refém com sucesso. O caso de desvio de verbas está encerrado.',
      actions: [
        _actionButton(
          'Jogar novamente',
          'Reinicia a investigação do início.',
          () {
            setState(() {
              _screen = _Screen.menu;
              _inventory.clear();
              _clues.clear();
              _feedback = '';
              _officeStep = _OfficeStep.entry;
              _hasWatch = false;
              _listened = false;
              _selectedApproach = '';
              _passwordInput = '';
              _lobbyVisited.clear();
              _hasKeycard = false;
              _hasList = false;
            });
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (_screen) {
      case _Screen.menu:
        return _menu();
      case _Screen.lobby:
        return _lobbyMap();
      case _Screen.office:
        return _office();
      case _Screen.warehouse:
        return _warehouse();
      case _Screen.dock:
        return _dock();
      case _Screen.ending:
        return _ending();
    }
  }
}

class _LobbyPainter extends CustomPainter {
  final List<_LobbyPoint> points;
  final Size size;
  _LobbyPainter({required this.points, required this.size});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2A2A2A)
      ..style = PaintingStyle.fill;

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);

    final wall = Paint()
      ..color = const Color(0xFF3A3A3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawRect(Rect.fromLTWH(20, 20, size.width - 40, size.height - 40), wall);

    final textPainter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    for (final p in points) {
      final abs = Offset(p.relPos.dx * size.width, p.relPos.dy * size.height);
      textPainter.text = TextSpan(
        text: p.label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          shadows: [Shadow(blurRadius: 4, color: Colors.black)],
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(abs.dx - textPainter.width / 2, abs.dy - _pointRadius - 22),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LobbyPainter old) => true;
}

const double _pointRadius = 24.0;
