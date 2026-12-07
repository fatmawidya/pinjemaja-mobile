import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/transaction/models/transaction.dart';
import 'package:pinjem_aja_mobile/features/transaction/services/api_client.dart';
import 'package:pinjem_aja_mobile/features/transaction/widgets/transaction_card.dart';
import 'package:pinjem_aja_mobile/features/transaction/screens/transaction_detail_screen.dart';
import 'package:pinjem_aja_mobile/main.dart';   // AppColors

class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({
    super.key,
    required this.isPeminjamView,
  });

  final bool isPeminjamView;

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  late Future<List<Transaction>> _future;
  String _statusFilter = 'semua';

  static const _filters = [
    ('semua', 'Semua'),
    ('berlangsung', 'Berlangsung'),
    ('selesai', 'Selesai'),
    ('dibatalkan', 'Dibatalkan'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final api = context.read<ApiClient>();
    _future = widget.isPeminjamView
        ? api.getBorrowed(status: _statusFilter)
        : api.getIncoming(status: _statusFilter);
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  void _changeFilter(String status) {
    setState(() {
      _statusFilter = status;
      _load();
    });
  }

  void _openDetail(Transaction t) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionDetailScreen(
          transaksiId: t.id,
          isPeminjamView: widget.isPeminjamView,
        ),
      ),
    );
    if (changed == true) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isPeminjamView ? 'Riwayat Peminjaman' : 'Permintaan Masuk';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          _buildFilterTabs(),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: FutureBuilder<List<Transaction>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _buildError(snapshot.error);
                }

                final list = snapshot.data ?? [];
                if (list.isEmpty) {
                  return _buildEmpty();
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: list.length,
                    itemBuilder: (_, i) => TransactionCard(
                      transaction: list[i],
                      isPeminjamView: widget.isPeminjamView,
                      onTap: () => _openDetail(list[i]),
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

  // ─── FILTER TAB (Pill) ───
  Widget _buildFilterTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: _filters.map((f) {
          final (value, label) = f;
          final active = _statusFilter == value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => _changeFilter(value),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: active ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: active ? Colors.white : AppColors.text,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── EMPTY ───
  Widget _buildEmpty() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.inbox_outlined, size: 64, color: AppColors.muted),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada transaksi',
                    style: TextStyle(color: AppColors.muted, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── ERROR ───
  Widget _buildError(Object? error) {
    final msg = error is ApiException
        ? error.message
        : 'Gagal memuat data. Coba lagi.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 64, color: AppColors.danger),
            const SizedBox(height: 12),
            Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.text)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}