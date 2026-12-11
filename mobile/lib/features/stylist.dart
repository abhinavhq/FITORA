import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/controller.dart';
import '../core/intelligence.dart';
import '../design/components.dart';
import 'fashion_dna.dart';

Future<void> openStylist(
  BuildContext context,
  AppController app,
  VoidCallback openStudio,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => StylistPage(app: app, openStudio: openStudio),
  ),
);

class StylistPage extends StatefulWidget {
  final AppController app;
  final VoidCallback openStudio;
  const StylistPage({super.key, required this.app, required this.openStudio});
  @override
  State<StylistPage> createState() => _StylistPageState();
}

class _StylistPageState extends State<StylistPage> {
  final input = TextEditingController();
  bool available = false,
      checking = false,
      consent = false,
      shareWardrobe = false,
      sending = false;
  String occasion = 'casual', draft = '';
  String? error;
  String? conversationId;
  List<ChatTurn> turns = [];
  List<List<String>> cards = [];
  CancelToken? cancellation;
  late final String routeWorkspace;
  AppController get app => widget.app;
  @override
  void initState() {
    super.initState();
    routeWorkspace = app.workspace;
    check();
  }

  @override
  void dispose() {
    cancellation?.cancel();
    input.dispose();
    super.dispose();
  }

  Future<void> check() async {
    if (app.guest) return;
    setState(() {
      checking = true;
      error = null;
    });
    try {
      final result = await app.api.get('/stylist/status');
      if (mounted) setState(() => available = result['available'] == true);
    } catch (e) {
      if (mounted) setState(() => error = FitoraApi.error(e));
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  Future<void> persist(String scope) async {
    if (scope != app.workspace)
      throw StateError('Workspace changed. This response was stopped.');
    final state = app.intelligence;
    final title = turns.first.content.length > 60
        ? '${turns.first.content.substring(0, 57)}…'
        : turns.first.content;
    final conversation = StyleConversation(
      conversationId!,
      title,
      DateTime.now().toUtc().toIso8601String(),
      List.of(turns),
    );
    await app.saveIntelligence(
      state.copy(
        conversations: [
          conversation,
          ...state.conversations.where((c) => c.id != conversationId),
        ],
      ),
    );
  }

  Future<void> send() async {
    final message = input.text.trim();
    if (app.workspace != routeWorkspace ||
        sending ||
        !available ||
        !consent ||
        message.isEmpty)
      return;
    if (message.length > 1000 || turns.length > 38) {
      setState(
        () => error =
            'Start a new conversation after 40 messages. Each prompt may contain up to 1,000 characters.',
      );
      return;
    }
    if (conversationId == null && app.intelligence.conversations.length >= 10) {
      setState(
        () => error =
            'Export or remove an old conversation before starting another (10 maximum).',
      );
      return;
    }
    final scope = app.workspace, old = List<ChatTurn>.of(turns);
    cancellation = CancelToken();
    conversationId ??= 'chat-${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      sending = true;
      error = null;
      draft = '';
      cards = [];
      turns.add(ChatTurn('user', message));
    });
    input.clear();
    var complete = false;
    try {
      await persist(scope);
      final state = app.intelligence;
      final history = old.where((t) => t.complete).toList();
      final context = history.length > 10
          ? history.sublist(history.length - 10)
          : history;
      while (context.fold<int>(0, (sum, t) => sum + t.content.length) > 20000) {
        context.removeAt(0);
      }
      await for (final event in app.api.stylistEvents({
        'message': message,
        'history': [
          for (final t in context) {'role': t.role, 'content': t.content},
        ],
        'consent': consent,
        'share_wardrobe': shareWardrobe,
        'memory': state.memoryEnabled ? state.memory : '',
        'persona': state.persona,
        'language': state.language,
        'occasion': occasion,
      }, cancellation!)) {
        if (!mounted || app.workspace != scope) {
          cancellation!.cancel();
          break;
        }
        if (event['type'] == 'delta') {
          setState(() => draft += event['text'] as String);
        }
        if (event['type'] == 'context' && shareWardrobe) {
          final active = app.wardrobe
              .where((g) => !g.archived)
              .map((g) => g.id)
              .toSet();
          setState(
            () => cards = [
              for (final card in event['cards'] as List)
                if ((card['item_ids'] as List).isNotEmpty &&
                    (card['item_ids'] as List).every(
                      (id) => active.contains(id),
                    ))
                  List<String>.from(card['item_ids']),
            ],
          );
        }
        if (event['type'] == 'error') throw StateError(event['message']);
        if (event['type'] == 'done') complete = true;
      }
      if (!complete)
        throw StateError('Stopped. Partial text is not a completed answer.');
    } catch (e) {
      if (mounted)
        setState(
          () => error = cancellation!.isCancelled
              ? 'Stopped. Partial text is not a completed answer.'
              : FitoraApi.error(e),
        );
    } finally {
      if (app.workspace == scope) {
        if (draft.isNotEmpty)
          turns.add(ChatTurn('assistant', draft, complete: complete));
        try {
          await persist(scope);
        } catch (e) {
          if (mounted)
            setState(
              () => error = 'History could not be saved. ${FitoraApi.error(e)}',
            );
        }
      }
      if (mounted)
        setState(() {
          sending = false;
          draft = '';
          if (!complete) cards = [];
        });
    }
  }

  Future<void> history() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text('Your conversations'),
              subtitle: Text(
                'Stored in this workspace. Remove a conversation using its delete button.',
              ),
            ),
            for (final conversation in app.intelligence.conversations)
              ListTile(
                title: Text(conversation.title),
                subtitle: Text('${conversation.messages.length} messages'),
                onTap: () => Navigator.pop(c, conversation.id),
                trailing: IconButton(
                  tooltip: 'Remove conversation',
                  onPressed: () =>
                      Navigator.pop(c, 'delete:${conversation.id}'),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    if (selected.startsWith('delete:')) {
      final id = selected.substring(7);
      final confirm = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Remove this conversation?'),
          content: const Text(
            'Workspace history will be deleted. This does not erase the AI provider’s records; those follow the provider’s retention policy.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
      if (confirm == true) {
        try {
          await app.saveIntelligence(
            app.intelligence.copy(
              conversations: app.intelligence.conversations
                  .where((c) => c.id != id)
                  .toList(),
            ),
          );
          if (conversationId == id && mounted)
            setState(() {
              conversationId = null;
              turns = [];
              cards = [];
            });
        } catch (e) {
          if (mounted) setState(() => error = FitoraApi.error(e));
        }
      }
    } else {
      final conversation = app.intelligence.conversations
          .where((c) => c.id == selected)
          .firstOrNull;
      if (conversation != null)
        setState(() {
          conversationId = conversation.id;
          turns = List.of(conversation.messages);
          cards = [];
          error = null;
        });
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      if (app.workspace != routeWorkspace) {
        cancellation?.cancel();
        return Scaffold(
          appBar: AppBar(title: const Text('Workspace changed')),
          body: const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'This conversation belongs to another workspace. Return and reopen the stylist.',
            ),
          ),
        );
      }
      return buildPage(context);
    },
  );
  Widget buildPage(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('FITORA Stylist'),
      actions: [
        IconButton(
          tooltip: 'Conversation history',
          onPressed: sending ? null : history,
          icon: const Icon(Icons.history),
        ),
        IconButton(
          tooltip: 'New conversation',
          onPressed: sending
              ? null
              : () => setState(() {
                  conversationId = null;
                  turns = [];
                  cards = [];
                  error = null;
                }),
          icon: const Icon(Icons.add_comment_outlined),
        ),
        IconButton(
          tooltip: 'Stylist preferences and memory',
          onPressed: sending
              ? null
              : () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => StylistPreferencesPage(app: app),
                    ),
                  );
                  if (mounted) setState(() {});
                },
          icon: const Icon(Icons.tune),
        ),
      ],
    ),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Eyebrow('A CONVERSATION WITH YOUR CLOSET'),
            const SizedBox(height: 12),
            Text(
              'What feels like\nyou today?',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 12),
            Text(
              app.guest
                  ? 'AI conversations require a connected account and provider. No sample AI replies are generated.'
                  : available
                  ? 'AI suggestions can be mistaken. Review them before acting; fit, prices and weather are not verified.'
                  : 'AI Stylist is not connected or is unavailable. Your other creative tools remain available.',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  label: Text(
                    '${app.intelligence.persona} · ${app.intelligence.language}',
                  ),
                ),
                Chip(
                  label: Text(
                    app.intelligence.memoryEnabled
                        ? 'Explicit memory on'
                        : 'Memory off',
                  ),
                ),
                TextButton(
                  onPressed: () => openFashionDna(context, app),
                  child: const Text('Explore Fashion DNA'),
                ),
                if (!app.guest)
                  TextButton(
                    onPressed: checking ? null : check,
                    child: const Text('Check service'),
                  ),
              ],
            ),
            if (checking) const LinearProgressIndicator(),
            const SizedBox(height: 16),
            if (turns.isEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final prompt in [
                    'What can I rewear for college?',
                    'How can I style an oversized jacket?',
                    'Help me plan a capsule wardrobe.',
                  ])
                    ActionChip(
                      label: Text(prompt),
                      onPressed: sending
                          ? null
                          : () => setState(() => input.text = prompt),
                    ),
                ],
              ),
            for (final turn in turns)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: turn.role == 'user'
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outlineVariant,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          turn.role == 'user'
                              ? 'YOU'
                              : turn.complete
                              ? 'FITORA / AI'
                              : 'FITORA / INCOMPLETE',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        const SizedBox(height: 8),
                        SelectableText(turn.content),
                      ],
                    ),
                  ),
                ),
              ),
            if (sending)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('FITORA / RESPONDING'),
                    const SizedBox(height: 10),
                    Text(
                      draft.isEmpty
                          ? 'Waiting for the configured provider…'
                          : draft,
                    ),
                    TextButton.icon(
                      onPressed: () => cancellation?.cancel(),
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: const Text('Stop response'),
                    ),
                  ],
                ),
              ),
            if (!sending && cards.isNotEmpty) ...[
              const SectionTitle('Inventory combinations'),
              const Text(
                'Rule-based cards from your loaded wardrobe, separate from the AI answer. They are not guaranteed to meet every request.',
              ),
              for (final ids in cards)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 180,
                        child: LookComposition(
                          app.wardrobe
                              .where((g) => ids.contains(g.id))
                              .toList(),
                          background: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerLow,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          final active = app.wardrobe
                              .where((g) => !g.archived)
                              .map((g) => g.id)
                              .toSet();
                          if (!ids.every(active.contains)) {
                            setState(
                              () => error =
                                  'Some pieces are no longer available. Request a new combination.',
                            );
                            return;
                          }
                          app.arrange(ids);
                          Navigator.of(context).popUntil((r) => r.isFirst);
                          widget.openStudio();
                        },
                        child: const Text('Open combination in Studio'),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 18),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Send this conversation to the configured AI provider',
              ),
              subtitle: const Text(
                'Includes your prompt, up to 10 prior complete messages, and enabled explicit memory. Your app history may be stored in your private workspace. Provider retention is separate; avoid sensitive details.',
              ),
              value: consent,
              onChanged: sending
                  ? null
                  : (v) => setState(() => consent = v ?? false),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include wardrobe names and attributes'),
              subtitle: const Text(
                'Optional. No photographs are sent. The server includes up to 100 active garment records.',
              ),
              value: shareWardrobe,
              onChanged: sending
                  ? null
                  : (v) => setState(() => shareWardrobe = v ?? false),
            ),
            DropdownButtonFormField<String>(
              initialValue: occasion,
              decoration: const InputDecoration(
                labelText: 'Occasion for inventory combinations',
              ),
              items: [
                for (final value in [
                  'casual',
                  'work',
                  'formal',
                  'interview',
                  'college',
                  'date',
                  'travel',
                ])
                  DropdownMenuItem(value: value, child: Text(value)),
              ],
              onChanged: sending ? null : (v) => setState(() => occasion = v!),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: input,
              enabled: !sending,
              minLines: 2,
              maxLines: 5,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Ask your stylist',
                hintText:
                    'Tell me about the occasion and what feels comfortable.',
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            FilledButton.icon(
              onPressed: available && consent && !sending ? send : null,
              icon: const Icon(Icons.arrow_upward),
              label: const Text('Send to stylist'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    ),
  );
}

class StylistPreferencesPage extends StatefulWidget {
  final AppController app;
  const StylistPreferencesPage({super.key, required this.app});
  @override
  State<StylistPreferencesPage> createState() => _StylistPreferencesPageState();
}

class _StylistPreferencesPageState extends State<StylistPreferencesPage> {
  late final String routeWorkspace;
  @override
  void initState() {
    super.initState();
    routeWorkspace = widget.app.workspace;
  }

  late final memory = TextEditingController(
    text: widget.app.intelligence.memory,
  );
  late String persona = widget.app.intelligence.persona,
      language = widget.app.intelligence.language;
  late bool enabled = widget.app.intelligence.memoryEnabled;
  bool saving = false;
  String? error;
  @override
  void dispose() {
    memory.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.app,
    builder: (context, _) => widget.app.workspace != routeWorkspace
        ? Scaffold(
            appBar: AppBar(title: const Text('Workspace changed')),
            body: const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Return and reopen stylist preferences in the current workspace.',
              ),
            ),
          )
        : buildPage(context),
  );
  Widget buildPage(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your stylist, your rules')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Eyebrow('EXPLICIT MEMORY. NO HIDDEN PROFILE.'),
        const SizedBox(height: 16),
        const Text(
          'Memory contains only what you enter here. It is never extracted from chat automatically. Turning it off stops future inclusion; clear it to remove the stored note. Previously sent provider requests are governed by provider retention.',
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          initialValue: persona,
          decoration: const InputDecoration(labelText: 'Conversation tone'),
          items: [
            for (final p in ['warm', 'editorial', 'practical'])
              DropdownMenuItem(value: p, child: Text(p)),
          ],
          onChanged: saving ? null : (v) => setState(() => persona = v!),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: language,
          decoration: const InputDecoration(labelText: 'Reply language'),
          items: [
            for (final e in {
              'auto': 'Match my message',
              'en': 'English',
              'hi': 'Hindi',
              'ja': 'Japanese',
              'ko': 'Korean',
            }.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: saving ? null : (v) => setState(() => language = v!),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: memory,
          maxLength: 800,
          minLines: 3,
          maxLines: 6,
          enabled: !saving,
          decoration: const InputDecoration(
            labelText: 'What should FITORA remember?',
            hintText:
                'For example: I prefer loose layers and reusing what I own.',
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Include this memory in future requests'),
          value: enabled,
          onChanged: saving ? null : (v) => setState(() => enabled = v),
        ),
        TextButton(
          onPressed: saving
              ? null
              : () => setState(() {
                  memory.clear();
                  enabled = false;
                }),
          child: const Text('Clear memory note (save to apply)'),
        ),
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        FilledButton(
          onPressed: saving
              ? null
              : () async {
                  setState(() {
                    saving = true;
                    error = null;
                  });
                  try {
                    if (widget.app.workspace != routeWorkspace)
                      throw StateError(
                        'Workspace changed. Reopen preferences.',
                      );
                    await widget.app.saveIntelligence(
                      widget.app.intelligence.copy(
                        memory: memory.text.trim(),
                        memoryEnabled: enabled,
                        persona: persona,
                        language: language,
                      ),
                    );
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (mounted) setState(() => error = FitoraApi.error(e));
                  } finally {
                    if (mounted) setState(() => saving = false);
                  }
                },
          child: const Text('Save preferences'),
        ),
      ],
    ),
  );
}
