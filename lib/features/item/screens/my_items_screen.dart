import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_card.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_dialogs.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/auth_screen.dart';
import 'package:pinjem_aja_mobile/main.dart';
import 'package:provider/provider.dart';

class MyItemsScreen extends StatefulWidget {
  const MyItemsScreen({super.key, this.service});

  final ItemService? service;

  @override
  State<MyItemsScreen> createState() => _MyItemsScreenState();
}

class _MyItemsScreenState extends State<MyItemsScreen> {
  late final ItemService _service;

  List<ItemSummary> _items = const [];
  bool _loading = true;
  bool _needsLogin = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ItemService(_tryReadCookieRequest());
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  CookieRequest? _tryReadCookieRequest() {
    try {
      return Provider.of<CookieRequest>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _needsLogin = false;
      _error = null;
    });
    try {
      final items = await _service.fetchMyItems();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on ItemApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _needsLogin = e.statusCode == 401;
        _error = e.message;
      });
    }
  }


  Future<void> _openEdit(ItemSummary summary) async {
    try {
      final detail = await _service.fetchItemDetail(summary.id);
      if (!mounted) return;
    } on ItemApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
        );
    }
  }

  Future<void> _deleteItem(ItemSummary item) async {
    final deleted = await confirmAndDeleteItem(
      context: context,
      service: _service,
      itemId: item.id,
      itemName: item.name,
    );
    if (deleted && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Etalase Barang Saya')),
    );
  }
}
