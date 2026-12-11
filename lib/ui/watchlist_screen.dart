import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/catalog.dart';
import 'order_ticket_screen.dart';
import 'widgets/live_quote.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).watchlists;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final sel = store.selected;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlists'),
            actions: [
              if (sel != null)
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'rename') {
                      final n = await _promptName(context, 'Rename watchlist', sel.name);
                      if (n != null) store.rename(sel.id, n);
                    } else {
                      final ok = await _confirm(context, 'Delete "${sel.name}"?');
                      if (ok) store.delete(sel.id);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
          body: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    for (final l in store.lists)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(l.name),
                          selected: l.id == sel?.id,
                          onSelected: (_) => store.select(l.id),
                        ),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('New'),
                      onPressed: () async {
                        final n = await _promptName(context, 'New watchlist', '');
                        if (n != null) store.create(n);
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: sel == null
                    ? const _Empty(icon: Icons.bookmark_add_outlined, text: 'Create your first watchlist')
                    : sel.symbols.isEmpty
                        ? _Empty(
                            icon: Icons.inbox_outlined,
                            text: 'This watchlist is empty',
                            action: FilledButton.icon(
                              onPressed: () => _openPicker(context),
                              icon: const Icon(Icons.add),
                              label: const Text('Add stocks'),
                            ),
                          )
                        : ReorderableListView.builder(
                            buildDefaultDragHandles: false,
                            itemCount: sel.symbols.length,
                            onReorder: (o, n) => store.reorder(sel.id, o, n),
                            itemBuilder: (context, i) {
                              final symbol = sel.symbols[i];
                              return Dismissible(
                                // Key by symbol (not index) => the live price
                                // binding follows the row when reordered.
                                key: ValueKey('${sel.id}-$symbol'),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  color: Colors.red.shade700,
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 24),
                                  child: const Icon(Icons.delete),
                                ),
                                onDismissed: (_) => store.removeSymbol(sel.id, symbol),
                                child: QuoteTile(
                                  symbol: symbol,
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                      builder: (_) => OrderTicketScreen(symbol: symbol))),
                                  trailing: ReorderableDragStartListener(
                                    index: i,
                                    child: const Icon(Icons.drag_handle),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
          floatingActionButton: sel == null
              ? null
              : FloatingActionButton(
                  onPressed: () => _openPicker(context),
                  child: const Icon(Icons.add),
                ),
        );
      },
    );
  }

  void _openPicker(BuildContext context) {
    final store = AppScope.of(context).watchlists;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final sel = store.selected;
          if (sel == null) return const SizedBox.shrink();
          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Add to "${sel.name}"', style: Theme.of(context).textTheme.titleMedium),
                ),
                for (final s in kStocks)
                  CheckboxListTile(
                    value: sel.symbols.contains(s.symbol),
                    title: Text(s.symbol),
                    subtitle: Text(s.name),
                    onChanged: (v) => v == true
                        ? store.addSymbol(sel.id, s.symbol)
                        : store.removeSymbol(sel.id, s.symbol),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.text, this.action});
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            Text(text),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      );
}

Future<String?> _promptName(BuildContext context, String title, String initial) async {
  final c = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        maxLength: 24,
        decoration: const InputDecoration(hintText: 'Watchlist name'),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim().isEmpty ? null : v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, c.text.trim().isEmpty ? null : c.text.trim()),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  c.dispose();
  return result;
}

Future<bool> _confirm(BuildContext context, String title) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ),
  );
  return r ?? false;
}
