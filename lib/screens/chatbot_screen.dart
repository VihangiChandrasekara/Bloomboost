// ============================================================
//  BloomBoost AI Chatbot Screen
//  lib/screens/chatbot_screen.dart
//
//  Features:
//   • Premium glassmorphism chat UI with green gradient header
//   • Animated typing indicator while AI thinks
//   • Live sensor context badge showing what data AI sees
//   • Quick suggestion chips (near the input area, not footer)
//   • Markdown-style bold rendering in AI messages
//   • Full conversation history per user session
//   • Clear chat button + context info panel
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../utils/app_theme.dart';
import '../services/app_state.dart';
import '../services/chatbot_service.dart';
import '../widgets/shared_widgets.dart';

class ChatbotScreen extends StatefulWidget {
  /// If non-null, the chatbot pre-fills context for this plant.
  final String? initialPlant;

  /// If non-null, passes ML scan result as context.
  final Map<String, dynamic>? mlPrediction;

  const ChatbotScreen({super.key, this.initialPlant, this.mlPrediction});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen>
    with TickerProviderStateMixin {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  String? _activePlant;
  bool _showContextPanel = false;

  // Typing animation
  late AnimationController _typingController;
  late Animation<double> _dot1, _dot2, _dot3;

  // Quick suggestion chips (shown near input, not footer)
  static const List<(String, IconData)> _suggestions = [
    ('Should I water now?',        Icons.water_drop_outlined),
    ('Why are leaves yellow?',     Icons.eco_outlined),
    ('Is humidity too high?',      Icons.thermostat_outlined),
    ('Disease treatment advice',   Icons.healing_outlined),
    ('Best time to fertilize',     Icons.grass_outlined),
    ('Seasonal planting tips',     Icons.calendar_month_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _activePlant = widget.initialPlant;

    _typingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _dot1 = Tween<double>(begin: 0, end: -8).animate(
      CurvedAnimation(
        parent: _typingController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeInOut),
      ),
    );
    _dot2 = Tween<double>(begin: 0, end: -8).animate(
      CurvedAnimation(
        parent: _typingController,
        curve: const Interval(0.2, 0.6, curve: Curves.easeInOut),
      ),
    );
    _dot3 = Tween<double>(begin: 0, end: -8).animate(
      CurvedAnimation(
        parent: _typingController,
        curve: const Interval(0.4, 0.8, curve: Curves.easeInOut),
      ),
    );

    // Load conversation history from DB or show welcome message
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final state = context.read<AppState>();
      final plant = _activePlant ??
          (state.myGarden.isNotEmpty
              ? state.myGarden.first.plant.name
              : null);

      try {
        final history =
            await ChatbotService.getHistory(state.userId ?? 1);
        if (history.isNotEmpty && mounted) {
          setState(() {
            _messages.addAll(history);
          });
          _scrollToBottom();
        } else if (mounted) {
          _addWelcome(plant);
        }
      } catch (_) {
        if (mounted) _addWelcome(plant);
      }

      // If opened from leaf scan with ML result, send auto context
      if (widget.mlPrediction != null) {
        final cond = widget.mlPrediction!['condition'] ?? 'Unknown';
        final pName = widget.mlPrediction!['plant_name'] ?? 'your plant';
        _sendMessage(
            "My leaf scan just detected $cond on $pName. What should I do?");
      }
    });
  }

  @override
  void dispose() {
    _typingController.dispose();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _addWelcome(String? plant) {
    final name = context.read<AppState>().userName;
    setState(() {
      _messages.add(ChatMessage(
        role: 'assistant',
        content: '🌱 **Hello${name.isNotEmpty ? ', $name' : ''}!** '
            "I'm your BloomBoost garden assistant.\n\n"
            "${plant != null ? 'I can see you\'re growing **$plant**. ' : ''}"
            "I have access to your **live sensor readings** and garden context, "
            "so I can give you precise, personalised advice.\n\n"
            "Ask me anything — watering, diseases, pests, or care tips! 🪴",
        timestamp: DateTime.now(),
      ));
    });
  }

  Future<void> _sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isLoading) return;

    final state = context.read<AppState>();
    _textController.clear();

    setState(() {
      _messages.add(ChatMessage(
        role: 'user',
        content: trimmed,
        timestamp: DateTime.now(),
      ));
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      // Extract district from userLocation (e.g. "Colombo, Sri Lanka" → "Colombo")
      final location = state.userLocation;
      final district = location.contains(',')
          ? location.split(',').first.trim()
          : (location.isNotEmpty ? location : null);

      final response = await ChatbotService.sendMessage(
        userId: state.userId ?? 0,
        message: trimmed,
        district: district,
        activePlant: _activePlant,
        mlPrediction: widget.mlPrediction,
      );

      setState(() {
        _messages.add(ChatMessage(
          role: 'assistant',
          content: response,
          timestamp: DateTime.now(),
        ));
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          role: 'assistant',
          content:
              '⚠️ Sorry, I couldn\'t reach the server right now.\n\n'
              'Please check that:\n'
              '• The Flask backend is running (`python app.py`)\n'
              '• Your `.env` has `OPENAI_API_KEY` set\n\n'
              'Error: ${e.toString().replaceAll("Exception: ", "")}',
          timestamp: DateTime.now(),
          isError: true,
        ));
        _isLoading = false;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _clearChat() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Clear Chat', style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to clear the conversation?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              final state = context.read<AppState>();
              ChatbotService.clearHistory(state.userId ?? 0);
              setState(() {
                _messages.clear();
                _addWelcome(_activePlant);
              });
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(
        children: [
          _buildHeader(),
          if (_showContextPanel) _buildContextPanel(),
          Expanded(child: _buildMessageList()),
          _buildInputArea(),
        ],
      ),
    );
  }

  // ── HEADER ────────────────────────────────────────────────
  Widget _buildHeader() {
    return Consumer<AppState>(
      builder: (_, state, __) {
        final r = state.currentReading;
        return GradientHeader(
          bgAsset: 'assets/images/hands_header.png',
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top bar
                  Row(
                    children: [
                      // Back button
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new,
                              color: Colors.white, size: 16),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('🌱 BloomBoost AI',
                                style: GoogleFonts.nunito(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                )),
                            Text(
                              _activePlant != null
                                  ? 'Advising on: $_activePlant'
                                  : 'Smart garden assistant',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Context panel toggle
                      GestureDetector(
                        onTap: () =>
                            setState(() => _showContextPanel = !_showContextPanel),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _showContextPanel
                                ? Colors.white.withValues(alpha: 0.3)
                                : Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3)),
                          ),
                          child: Row(children: [
                            const Icon(Icons.sensors, color: Colors.white, size: 14),
                            const SizedBox(width: 4),
                            Text('Context',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                )),
                          ]),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Clear button
                      GestureDetector(
                        onTap: _clearChat,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.delete_outline,
                              color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Sensor quick stats row
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _SensorChip(
                          icon: Icons.water_drop_outlined,
                          label: '${r.moisture.toStringAsFixed(0)}%',
                          hint: 'Moisture',
                          warn: r.moisture < 40),
                      const SizedBox(width: 8),
                      _SensorChip(
                          icon: Icons.thermostat_outlined,
                          label: '${r.temperature.toStringAsFixed(1)}°C',
                          hint: 'Temp',
                          warn: r.temperature > 35),
                      const SizedBox(width: 8),
                      _SensorChip(
                          icon: Icons.opacity_outlined,
                          label: '${r.humidity.toStringAsFixed(0)}%',
                          hint: 'Humidity',
                          warn: r.humidity > 90),
                      const SizedBox(width: 8),
                      _SensorChip(
                          icon: Icons.wb_sunny_outlined,
                          label: '${(r.light / 1000).toStringAsFixed(1)}k lux',
                          hint: 'Light',
                          warn: r.light < 5000),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── CONTEXT PANEL ─────────────────────────────────────────
  Widget _buildContextPanel() {
    return Consumer<AppState>(builder: (_, state, __) {
      final zone = state.userZone;
      final plants = state.myGarden.take(3).map((g) => g.plant.name).join(', ');
      return AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        color: const Color(0xFFf0fdf4),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('🧠 AI CONTEXT (what I know)',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.g700,
                  letterSpacing: 0.5,
                )),
            const SizedBox(height: 8),
            _ContextRow(icon: Icons.location_on_outlined,
                label: 'Location', value: state.userLocation.isNotEmpty ? state.userLocation : 'Not set'),
            _ContextRow(icon: Icons.eco_outlined,
                label: 'Climate Zone', value: zone.toUpperCase()),
            _ContextRow(icon: Icons.local_florist_outlined,
                label: 'Your Plants', value: plants.isNotEmpty ? plants : 'None added'),
            if (widget.mlPrediction != null)
              _ContextRow(icon: Icons.biotech_outlined,
                  label: 'ML Scan Result',
                  value: '${widget.mlPrediction!['plant_name']} — ${widget.mlPrediction!['condition']}'),
            const SizedBox(height: 4),
            Text('Sensor readings are fetched live from your IoT system.',
                style: GoogleFonts.inter(
                    fontSize: 10, color: AppTheme.muted, fontStyle: FontStyle.italic)),
          ],
        ),
      );
    });
  }

  // ── MESSAGE LIST ──────────────────────────────────────────
  Widget _buildMessageList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      itemCount: _messages.length + (_isLoading ? 1 : 0),
      itemBuilder: (ctx, i) {
        if (_isLoading && i == _messages.length) {
          return _buildTypingIndicator();
        }
        return _ChatBubble(message: _messages[i]);
      },
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 8, bottom: 8, right: 60),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(18),
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.g900.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: AnimatedBuilder(
          animation: _typingController,
          builder: (_, __) {
            return Row(mainAxisSize: MainAxisSize.min, children: [
              Text('🌱 Thinking', style: GoogleFonts.inter(
                  fontSize: 12, color: AppTheme.g600, fontWeight: FontWeight.w600)),
              const SizedBox(width: 6),
              _TypingDot(offset: _dot1),
              _TypingDot(offset: _dot2),
              _TypingDot(offset: _dot3),
            ]);
          },
        ),
      ),
    );
  }

  // ── INPUT AREA ─────────────────────────────────────────────
  Widget _buildInputArea() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppTheme.g900.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Quick suggestion chips (near input, not footer) ──
            if (_messages.length <= 2 || _textController.text.isEmpty)
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  itemCount: _suggestions.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final (label, icon) = _suggestions[i];
                    return GestureDetector(
                      onTap: () => _sendMessage(label),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.g50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: AppTheme.g700.withValues(alpha: 0.2)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(icon, size: 13, color: AppTheme.g600),
                          const SizedBox(width: 5),
                          Text(label,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.g700,
                              )),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            // ── Text field + send button ──────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.cream,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: AppTheme.g700.withValues(alpha: 0.15)),
                      ),
                      child: TextField(
                        controller: _textController,
                        maxLines: 3,
                        minLines: 1,
                        textCapitalization: TextCapitalization.sentences,
                        style: GoogleFonts.inter(fontSize: 14, color: AppTheme.ink),
                        decoration: InputDecoration(
                          hintText: 'Ask about your garden…',
                          hintStyle: GoogleFonts.inter(
                              fontSize: 14, color: AppTheme.muted),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          border: InputBorder.none,
                        ),
                        onSubmitted: _sendMessage,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Send button
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    child: GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () => _sendMessage(_textController.text),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _isLoading
                                ? [AppTheme.muted, AppTheme.muted]
                                : [AppTheme.g500, AppTheme.g700],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(23),
                          boxShadow: _isLoading
                              ? []
                              : [
                                  BoxShadow(
                                    color: AppTheme.g600.withValues(alpha: 0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  )
                                ],
                        ),
                        child: _isLoading
                            ? const Center(
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.send_rounded,
                                color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// ── Sensor chip (header) ──────────────────────────────────────
class _SensorChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final bool warn;

  const _SensorChip({
    required this.icon,
    required this.label,
    required this.hint,
    required this.warn,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: warn
            ? Colors.orange.withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: warn
                ? Colors.orange.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.3)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon,
            size: 12,
            color: warn ? Colors.orange.shade100 : Colors.white70),
        const SizedBox(width: 4),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              )),
          Text(hint,
              style: GoogleFonts.inter(
                  fontSize: 9, color: Colors.white.withValues(alpha: 0.6))),
        ]),
        if (warn) ...[
          const SizedBox(width: 4),
          const Icon(Icons.warning_amber_rounded,
              size: 11, color: Colors.orange),
        ],
      ]),
    );
  }
}


// ── Context panel row ──────────────────────────────────────────
class _ContextRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ContextRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Icon(icon, size: 13, color: AppTheme.g600),
        const SizedBox(width: 6),
        Text('$label: ',
            style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.ink)),
        Flexible(
          child: Text(value,
              style: GoogleFonts.inter(fontSize: 11, color: AppTheme.mid),
              overflow: TextOverflow.ellipsis),
        ),
      ]),
    );
  }
}


// ── Chat bubble ───────────────────────────────────────────────
class _ChatBubble extends StatelessWidget {
  final ChatMessage message;

  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            // Bot avatar
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.g400, AppTheme.g700],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
              child: const Center(
                child: Text('🌱', style: TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(width: 8),
          ],
          // Bubble
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: isUser ? AppTheme.g600 : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isUser ? AppTheme.g700 : AppTheme.g900)
                        .withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
                border: message.isError
                    ? Border.all(color: Colors.red.shade200)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildRichText(message.content, isUser),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message.timestamp),
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      color: isUser
                          ? Colors.white.withValues(alpha: 0.55)
                          : AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }

  /// Simple **bold** markdown parser for AI responses
  Widget _buildRichText(String text, bool isUser) {
    final baseStyle = GoogleFonts.inter(
      fontSize: 13.5,
      height: 1.55,
      color: isUser ? Colors.white : AppTheme.ink,
    );

    if (!text.contains('**')) {
      return Text(text, style: baseStyle);
    }

    final spans = <TextSpan>[];
    final regex = RegExp(r'\*\*(.+?)\*\*');
    int last = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > last) {
        spans.add(TextSpan(text: text.substring(last, match.start), style: baseStyle));
      }
      spans.add(TextSpan(
        text: match.group(1),
        style: baseStyle.copyWith(fontWeight: FontWeight.w800),
      ));
      last = match.end;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last), style: baseStyle));
    }

    return RichText(text: TextSpan(children: spans));
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}


// ── Typing dot animation ──────────────────────────────────────
class _TypingDot extends StatelessWidget {
  final Animation<double> offset;

  const _TypingDot({required this.offset});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: offset,
      builder: (_, __) {
        return Transform.translate(
          offset: Offset(0, offset.value),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppTheme.g500,
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}
