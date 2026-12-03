import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';

import '../../../app/app_theme.dart';
import '../data/recording_storage/recording_storage.dart';
import 'chat_controller.dart';
import 'widgets/chat_message_bubble.dart';
import '../domain/chat_message.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({this.embedded = false, super.key});

  /// An enclosing scaffold handles keyboard insets when used inside a tab.
  final bool embedded;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _textController = TextEditingController();
  final _inputFocus = FocusNode();
  final _scrollController = ScrollController();
  final _composerKey = GlobalKey<_MessageComposerState>();
  String _lastContent = '';
  bool _followLatest = true;

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_followLatest || !_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _inputFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _textController.text;
    if (text.trim().isEmpty) {
      return;
    }

    _followLatest = true;
    _textController.clear();
    unawaited(context.read<ChatController>().sendMessage(text));
  }

  void _replyTo(ChatController controller, ChatMessage message) {
    controller.replyTo(message);
    _inputFocus.requestFocus();
  }

  Future<void> _forgetConversation(ChatController controller) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Forget this conversation?'),
        content: const Text(
          'This deletes this conversation and its memory from the server. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Forget conversation'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await controller.forgetConversation();
  }

  void _retry(ChatController controller) {
    final composer = _composerKey.currentState;
    if (composer?.hasRecording == true) {
      unawaited(composer!.retryAudio());
    } else {
      unawaited(controller.retryLastMessage());
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ChatController>();
    final messages = controller.messages;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    final content =
        '${messages.length}:${messages.last.text}:${controller.isSending}:$keyboardVisible';
    if (content != _lastContent) {
      _lastContent = content;
      if (messages.length == 1) _followLatest = true;
      _scrollToLatest();
    }
    final waiting = controller.isWaitingForResponse;

    return Scaffold(
      resizeToAvoidBottomInset: !widget.embedded,
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 8,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppTheme.mint,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.spa_rounded,
                color: AppTheme.forest,
                size: 23,
              ),
            ),
            const SizedBox(width: 11),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'A space to talk',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Mira · Your AI companion',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (controller.isSending)
            IconButton(
              tooltip: 'Stop response',
              onPressed: controller.stopResponse,
              icon: const Icon(Icons.stop_circle_outlined),
            ),
          IconButton(
            tooltip: 'Start a new conversation',
            onPressed: controller.isSending || controller.isRestoring
                ? null
                : controller.startNewConversation,
            icon: const Icon(Icons.add_comment_outlined),
          ),
          if (controller.canForgetConversation)
            PopupMenuButton<String>(
              tooltip: 'Conversation options',
              onSelected: (_) => unawaited(_forgetConversation(controller)),
              enabled: !controller.isSending && !controller.isRestoring,
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'forget',
                  child: Text('Forget conversation'),
                ),
              ],
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = keyboardVisible || constraints.maxHeight < 420;
          return Column(
            children: [
              if (!compact) const _ChatDisclaimer(),
              if (controller.isRestoring)
                const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 850),
                        child: NotificationListener<UserScrollNotification>(
                          onNotification: (notification) {
                            if (notification.direction !=
                                    ScrollDirection.forward &&
                                notification.metrics.extentAfter < 80) {
                              if (!_followLatest) {
                                setState(() => _followLatest = true);
                              }
                            } else if (notification.direction ==
                                ScrollDirection.forward) {
                              if (_followLatest) {
                                setState(() => _followLatest = false);
                              }
                            }
                            return false;
                          },
                          child: ListView.builder(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.manual,
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
                            itemCount:
                                messages.length +
                                (waiting ? 1 : 0) +
                                (messages.length == 1 ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (messages.length == 1 && index == 0) {
                                return _ConversationStarter(
                                  onPromptSelected: (prompt) =>
                                      unawaited(controller.sendMessage(prompt)),
                                );
                              }

                              final messageIndex =
                                  index - (messages.length == 1 ? 1 : 0);
                              if (messageIndex >= messages.length) {
                                return _TypingIndicator(
                                  isTranscribing:
                                      _composerKey
                                          .currentState
                                          ?.isPreparingAudio ??
                                      false,
                                );
                              }
                              return ChatMessageBubble(
                                key: ValueKey(
                                  '${messages[messageIndex].role}-$index',
                                ),
                                message: messages[messageIndex],
                                onReply:
                                    controller.isSending ||
                                        messages[messageIndex].id == null ||
                                        messages[messageIndex].interrupted
                                    ? null
                                    : () => _replyTo(
                                        controller,
                                        messages[messageIndex],
                                      ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    if (!_followLatest)
                      Positioned(
                        right: 18,
                        bottom: 8,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: AppTheme.forest,
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(color: Colors.white, blurRadius: 5),
                              ],
                            ),
                          ),
                          onPressed: () {
                            setState(() => _followLatest = true);
                            _scrollToLatest();
                          },
                          icon: const Icon(
                            Icons.arrow_downward_rounded,
                            size: 16,
                          ),
                          label: const Text('Jump to latest'),
                        ),
                      ),
                  ],
                ),
              ),
              if (controller.memoryWarning != null)
                _ChatError(
                  message: controller.memoryWarning!,
                  onRetry: () => unawaited(controller.retrySavingMemory()),
                  retryLabel: 'Retry',
                ),
              if (controller.error != null)
                _ChatError(
                  message: controller.error!,
                  onRetry: () {
                    _followLatest = true;
                    _retry(controller);
                  },
                  retryLabel: _composerKey.currentState?.hasRecording == true
                      ? 'Send again'
                      : 'Retry',
                ),
              if (controller.replyTarget != null)
                _ReplyPreview(
                  quote: controller.replyTarget!,
                  onCancel: controller.cancelReply,
                  compact: compact,
                ),
              IgnorePointer(
                ignoring: controller.isRestoring,
                child: _MessageComposer(
                  key: _composerKey,
                  compact: compact,
                  controller: _textController,
                  focusNode: _inputFocus,
                  isSending: controller.isSending,
                  onSend: _sendMessage,
                  onStopResponse: controller.stopResponse,
                  onSendAudio: (bytes) =>
                      controller.sendAudio(bytes, fileName: 'recording.wav'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReplyPreview extends StatelessWidget {
  const _ReplyPreview({
    required this.quote,
    required this.onCancel,
    required this.compact,
  });
  final ChatQuote quote;
  final VoidCallback onCancel;
  final bool compact;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 4, 10, 0),
    child: Row(
      children: [
        const Icon(Icons.reply_rounded, size: 18, color: AppTheme.forest),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.only(left: 10),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: AppTheme.forest, width: 3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Replying to ${quote.author}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.forest,
                  ),
                ),
                Text(
                  quote.text,
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.mutedInk,
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Cancel reply',
          onPressed: onCancel,
          icon: const Icon(Icons.close_rounded, size: 18),
        ),
      ],
    ),
  );
}

class _ChatDisclaimer extends StatelessWidget {
  const _ChatDisclaimer();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppTheme.lavender,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite_border_rounded,
            color: Color(0xFF655D8B),
            size: 17,
          ),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'A supportive space to reflect, not a substitute for professional care.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.ink, fontSize: 12, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConversationStarter extends StatelessWidget {
  const _ConversationStarter({required this.onPromptSelected});

  final ValueChanged<String> onPromptSelected;

  static const _prompts = [
    'I feel stressed',
    'Help me slow down',
    'I want to talk',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your thoughts can land here.',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'A question, a difficult day, or something you can’t quite name. Start with what feels right.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _prompts
                .map(
                  (prompt) => ActionChip(
                    onPressed: () => onPromptSelected(prompt),
                    avatar: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 16,
                      color: AppTheme.forest,
                    ),
                    label: Text(prompt),
                    labelStyle: const TextStyle(
                      color: AppTheme.deepForest,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppTheme.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator({required this.isTranscribing});

  final bool isTranscribing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 44, bottom: 14),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text(
              isTranscribing ? 'Transcribing your voice…' : 'Mira is thinking…',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatError extends StatelessWidget {
  const _ChatError({
    required this.message,
    required this.onRetry,
    required this.retryLabel,
  });

  final String message;
  final VoidCallback onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.peach,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFF81521E)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF62451F)),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
    );
  }
}

class _MessageComposer extends StatefulWidget {
  const _MessageComposer({
    required this.compact,
    required this.focusNode,
    required this.controller,
    required this.isSending,
    required this.onSend,
    required this.onStopResponse,
    required this.onSendAudio,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool compact;
  final bool isSending;
  final VoidCallback onSend;
  final VoidCallback onStopResponse;
  final Future<bool> Function(Uint8List audio) onSendAudio;

  @override
  State<_MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<_MessageComposer> {
  static const _maximumRecordingDuration = Duration(minutes: 2);

  final _recorder = AudioRecorder();
  Timer? _timer;
  String? _recordingPath;
  String? _audioError;
  int _recordingSeconds = 0;
  bool _isRecording = false;
  bool _isStartingRecording = false;
  bool _isStoppingRecording = false;
  bool _isPreparingAudio = false;
  bool _hasAcknowledgedVoicePrivacy = false;

  bool get hasRecording => _isRecording || _recordingPath != null;
  bool get isPreparingAudio => _isPreparingAudio;

  @override
  void dispose() {
    _timer?.cancel();
    final recordingPath = _recordingPath;
    if (_isRecording) {
      unawaited(_recorder.cancel());
    } else if (recordingPath != null) {
      unawaited(discardRecording(recordingPath));
    }
    unawaited(_recorder.dispose());
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (_isStartingRecording ||
        _isRecording ||
        _recordingPath != null ||
        widget.isSending) {
      return;
    }

    setState(() {
      _isStartingRecording = true;
      _audioError = null;
    });
    try {
      if (!_hasAcknowledgedVoicePrivacy) {
        final agreed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            icon: const Icon(Icons.mic_none_rounded, color: AppTheme.forest),
            title: const Text('A note about voice messages'),
            content: const Text(
              'Your recording is sent to Groq to create a text transcript. '
              'MindCare does not keep the audio after processing. Send only '
              'when you are ready; you can discard it first.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Not now'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Continue'),
              ),
            ],
          ),
        );
        if (agreed != true || !mounted) {
          return;
        }
        setState(() => _hasAcknowledgedVoicePrivacy = true);
      }

      if (!await _recorder.hasPermission()) {
        if (mounted) {
          setState(
            () => _audioError =
                'Microphone access is off. Allow it in your device settings to record.',
          );
        }
        return;
      }

      final path = await createRecordingPath();
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );
      if (!mounted) {
        await _recorder.cancel();
        await discardRecording(path);
        return;
      }
      setState(() {
        _isStartingRecording = false;
        _isRecording = true;
        _recordingSeconds = 0;
        _recordingPath = path;
        _audioError = null;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) {
          return;
        }
        setState(() => _recordingSeconds += 1);
        if (_recordingSeconds >= _maximumRecordingDuration.inSeconds) {
          unawaited(_stopRecording());
        }
      });
    } on PlatformException {
      if (mounted) {
        setState(() {
          _isStartingRecording = false;
          _audioError =
              'The microphone could not start. Check its permission and try again.';
        });
      }
    } on RecordingStorageException {
      if (mounted) {
        setState(() {
          _isStartingRecording = false;
          _audioError =
              'A temporary recording could not be created. Please try again.';
        });
      }
    } finally {
      if (mounted && _isStartingRecording) {
        setState(() => _isStartingRecording = false);
      }
    }
  }

  Future<void> _stopRecording() async {
    if (!_isRecording || _isStoppingRecording) {
      return;
    }
    setState(() => _isStoppingRecording = true);
    _timer?.cancel();
    try {
      final path = await _recorder.stop();
      if (!mounted) {
        if (path != null) {
          await discardRecording(path);
        }
        return;
      }
      setState(() {
        _isRecording = false;
        _isStoppingRecording = false;
        _recordingPath = path;
        _audioError = path == null
            ? 'The recording could not be saved. Please try again.'
            : null;
      });
    } on PlatformException {
      if (mounted) {
        setState(() {
          _isRecording = false;
          _isStoppingRecording = false;
          _audioError = 'The recording could not be stopped. Please try again.';
        });
      }
    } on RecordingStorageException {
      if (mounted) {
        setState(() {
          _isRecording = false;
          _isStoppingRecording = false;
          _audioError = 'The temporary recording could not be removed.';
        });
      }
    }
  }

  Future<void> _discardRecording() async {
    if (_isStoppingRecording || _isPreparingAudio) {
      return;
    }
    _timer?.cancel();
    try {
      final wasRecording = _isRecording;
      if (wasRecording) {
        await _recorder.cancel();
      }
      final path = _recordingPath;
      if (!wasRecording && path != null) {
        await discardRecording(path);
      }
      if (mounted) {
        setState(() {
          _isRecording = false;
          _recordingPath = null;
          _recordingSeconds = 0;
          _isPreparingAudio = false;
          _audioError = null;
        });
      }
    } on PlatformException {
      if (mounted) {
        setState(
          () =>
              _audioError = 'The recording could not be discarded. Try again.',
        );
      }
    } on RecordingStorageException {
      if (mounted) {
        setState(
          () => _audioError = 'The temporary recording could not be removed.',
        );
      }
    }
  }

  Future<bool> retryAudio() => _sendRecording();

  Future<bool> _sendRecording() async {
    final path = _recordingPath;
    if (path == null || widget.isSending || _isPreparingAudio) {
      return false;
    }
    setState(() {
      _isPreparingAudio = true;
      _audioError = null;
    });

    try {
      final audio = await readRecording(path);
      final sent = await widget.onSendAudio(audio);
      if (!mounted) {
        if (sent) {
          await discardRecording(path);
        }
        return sent;
      }
      if (!sent) {
        setState(() => _isPreparingAudio = false);
        return false;
      }
      setState(() {
        _recordingPath = null;
        _recordingSeconds = 0;
        _isPreparingAudio = false;
      });
      try {
        await discardRecording(path);
      } on RecordingStorageException {
        if (mounted) {
          setState(
            () => _audioError =
                'Your message was sent, but the temporary audio could not be removed.',
          );
        }
      }
      return true;
    } on RecordingStorageException {
      if (mounted) {
        setState(() {
          _isPreparingAudio = false;
          _audioError =
              'The temporary recording could not be read. Discard it and try again.';
        });
      }
      return false;
    }
  }

  String get _durationLabel {
    final minutes = (_recordingSeconds ~/ 60).toString();
    final seconds = (_recordingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final hasRecording = _isRecording || _recordingPath != null;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasRecording)
                  _RecordingPanel(
                    isRecording: _isRecording,
                    isStopping: _isStoppingRecording,
                    isSending: _isPreparingAudio || widget.isSending,
                    duration: _durationLabel,
                    onDiscard: _discardRecording,
                    onStop: _stopRecording,
                    onSend: _sendRecording,
                  )
                else
                  _TextComposer(
                    compact: widget.compact,
                    focusNode: widget.focusNode,
                    controller: widget.controller,
                    isSending: widget.isSending,
                    isStarting: _isStartingRecording,
                    onSend: widget.onSend,
                    onStopResponse: widget.onStopResponse,
                    onRecord: _startRecording,
                  ),
                if (_audioError != null) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _audioError!,
                      style: const TextStyle(
                        color: Color(0xFF8A503E),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                if (!widget.compact) ...[
                  const SizedBox(height: 7),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 13,
                        color: AppTheme.mutedInk,
                      ),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Voice is sent to Groq for transcription; MindCare does not retain the recording.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.mutedInk,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TextComposer extends StatelessWidget {
  const _TextComposer({
    required this.compact,
    required this.focusNode,
    required this.controller,
    required this.isSending,
    required this.isStarting,
    required this.onSend,
    required this.onStopResponse,
    required this.onRecord,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool compact;
  final bool isSending;
  final bool isStarting;
  final VoidCallback onSend;
  final VoidCallback onStopResponse;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    final isBusy = isSending || isStarting;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppTheme.line),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepForest.withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: !isStarting,
              onEditingComplete: () {},
              minLines: 1,
              maxLines: compact ? 3 : 5,
              maxLength: 4000,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              onSubmitted: isBusy ? null : (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Message Mira…',
                isDense: true,
                counterText: '',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 3,
                  vertical: 9,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: IconButton(
              tooltip: 'Record a voice message',
              onPressed: isBusy ? null : onRecord,
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.mint,
                foregroundColor: AppTheme.forest,
                minimumSize: const Size(48, 48),
              ),
              icon: isStarting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.mic_none_rounded),
            ),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: IconButton.filled(
              tooltip: isSending ? 'Stop generating' : 'Send message',
              onPressed: isStarting
                  ? null
                  : (isSending ? onStopResponse : onSend),
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.forest,
                foregroundColor: Colors.white,
                minimumSize: const Size(48, 48),
              ),
              icon: Icon(
                isSending ? Icons.stop_rounded : Icons.arrow_upward_rounded,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordingPanel extends StatelessWidget {
  const _RecordingPanel({
    required this.isRecording,
    required this.isStopping,
    required this.isSending,
    required this.duration,
    required this.onDiscard,
    required this.onStop,
    required this.onSend,
  });

  final bool isRecording;
  final bool isStopping;
  final bool isSending;
  final String duration;
  final VoidCallback onDiscard;
  final VoidCallback onStop;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 11, 9, 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isRecording ? AppTheme.peach : AppTheme.mint,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              isRecording ? Icons.graphic_eq_rounded : Icons.mic_rounded,
              color: isRecording ? const Color(0xFF9A4F3A) : AppTheme.forest,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSending
                      ? 'Transcribing your voice…'
                      : isStopping
                      ? 'Preparing your recording…'
                      : isRecording
                      ? 'Recording · $duration'
                      : 'Voice message ready · $duration',
                  style: const TextStyle(
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isRecording && !isStopping
                      ? 'Stop when you are ready to send.'
                      : 'It will be sent only when you choose.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppTheme.mutedInk),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Discard recording',
            onPressed: isSending || isStopping ? null : onDiscard,
            icon: const Icon(Icons.delete_outline_rounded),
            color: AppTheme.mutedInk,
          ),
          if (isRecording)
            IconButton.filled(
              tooltip: 'Stop recording',
              onPressed: isStopping ? null : onStop,
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.forest,
                foregroundColor: Colors.white,
              ),
              icon: isStopping
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.stop_rounded),
            )
          else
            IconButton.filled(
              tooltip: 'Send voice message',
              onPressed: isSending ? null : onSend,
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.forest,
                foregroundColor: Colors.white,
              ),
              icon: isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.arrow_upward_rounded),
            ),
        ],
      ),
    );
  }
}
