import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/eshara_theme.dart';
import '../models/vision_models.dart';
import '../services/storage_service.dart';

class HistoryScreen extends StatefulWidget {
  final AppStrings strings;
  final StorageService storageService;

  const HistoryScreen({
    super.key,
    required this.strings,
    required this.storageService,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<SavedDiscovery> _items = [];
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await widget.storageService.loadHistory();
    if (!mounted) return;
    setState(() {
      _items = data;
      _loading = false;
    });
  }

  Future<void> _confirmClearAll() async {
    final s = widget.strings;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.clearAll),
        content: Text(s.confirmClearAll),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.storageService.clearHistory();
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final filtered = _items.where((e) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return e.title.toLowerCase().contains(q) ||
          e.summary.toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.historyTitle,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                ),
                if (_items.isNotEmpty)
                  TextButton.icon(
                    onPressed: _confirmClearAll,
                    icon: const Icon(Icons.delete_sweep_outlined,
                        color: EsharaColors.dangerRed),
                    label: Text(s.clearAll,
                        style: const TextStyle(color: EsharaColors.dangerRed)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: s.searchHistoryHint,
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: EsharaColors.cardNavy,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: EsharaColors.borderGlow),
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Text(
                            s.noHistory,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: EsharaColors.mutedSlate, height: 1.5),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final formatted = DateFormat.yMMMd().add_Hm().format(
                                item.createdAt,
                              );
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: item.imagePath != null &&
                                      File(item.imagePath!).existsSync()
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.file(
                                        File(item.imagePath!),
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : const CircleAvatar(
                                      backgroundColor: EsharaColors.surfaceNavy,
                                      child: Icon(Icons.visibility,
                                          color: EsharaColors.skyBlue),
                                    ),
                              title: Text(item.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(item.summary,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Text(formatted,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: EsharaColors.mutedSlate)),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: EsharaColors.mutedSlate),
                                onPressed: () async {
                                  await widget.storageService
                                      .deleteDiscovery(item.id);
                                  await _load();
                                },
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
