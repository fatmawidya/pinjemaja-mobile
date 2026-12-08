import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_auth_helper.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_dialogs.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/profile_provider.dart';
import 'package:pinjem_aja_mobile/main.dart';
import 'package:provider/provider.dart';

class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({
    super.key,
    this.item,
    this.service,
    this.onPickImages,
  });

  final ItemDetail? item;
  final ItemService? service;
  final Future<List<ItemImageUpload>> Function()? onPickImages;

  bool get isEdit => item != null;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;
  String? _category;
  late String _condition;
  late List<ItemImageModel> _existingImages;
  final List<ItemImageUpload> _newImages = [];

  late final ItemService _service;
  bool _submitting = false;
  bool _deletingImage = false;
  bool _changed = false;
  String? _imageError;
  Map<String, List<String>> _serverErrors = {};

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    _priceController = TextEditingController(
      text: item != null ? item.price.toString() : '',
    );
    _descriptionController =
        TextEditingController(text: item?.description ?? '');
    final itemCategory = item?.category;
    _category = itemCategory != null &&
            itemCategories.any((c) => c.code == itemCategory)
        ? itemCategory
        : null;
    final itemCondition = item?.condition;
    _condition = itemCondition != null &&
            itemConditions.any((c) => c.code == itemCondition)
        ? itemCondition
        : 'baik';
    _existingImages = List<ItemImageModel>.from(item?.images ?? const []);
    _service = resolveItemService(context, widget.service);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _resolveLocationLabel() {
    final itemCity = widget.item?.city.trim() ?? '';
    if (itemCity.isNotEmpty && itemCity != 'Lokasi belum diatur') {
      return itemCity;
    }
    try {
      final profileCity =
          Provider.of<ProfileProvider>(context, listen: false)
              .profile
              ?.city
              .trim() ??
          '';
      if (profileCity.isNotEmpty) return profileCity;
    } catch (_) {}
    return 'Lokasi otomatis dari profil';
  }

  int get _remainingSlots =>
      maxItemImages - (_existingImages.length + _newImages.length);

  String? _serverError(String key) {
    final list = _serverErrors[key];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  void _clearServerError(String key) {
    if (_serverErrors.containsKey(key)) {
      _serverErrors = Map.of(_serverErrors)..remove(key);
    }
  }

  Future<void> _pickImages() async {
    if (_remainingSlots <= 0) {
      setState(() {
        _imageError = 'Maksimal $maxItemImages foto per barang.';
      });
      return;
    }

    List<ItemImageUpload> picked;
    if (widget.onPickImages != null) {
      picked = await widget.onPickImages!();
    } else {
      final picker = ImagePicker();
      final files = await picker.pickMultiImage();
      picked = [];
      for (final f in files) {
        final bytes = await f.readAsBytes();
        picked.add(
          ItemImageUpload(
            bytes: bytes,
            filename: f.name,
            mimeType: _guessMimeType(f.name, f.mimeType),
          ),
        );
      }
    }

    if (!mounted || picked.isEmpty) return;

    String? errorMsg;
    final accepted = <ItemImageUpload>[];
    for (final file in picked) {
      if (_existingImages.length + _newImages.length + accepted.length >=
          maxItemImages) {
        errorMsg = 'Maksimal $maxItemImages foto per barang.';
        break;
      }
      if (file.bytes.length > maxItemImageBytes) {
        errorMsg = 'Ukuran "${file.filename}" lebih dari 5 MB.';
        continue;
      }
      accepted.add(file);
    }

    setState(() {
      _newImages.addAll(accepted);
      _imageError = errorMsg;
      _clearServerError('images');
    });
  }

  String _guessMimeType(String filename, String? rawMime) {
    if (rawMime != null && rawMime.startsWith('image/')) return rawMime;
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  Future<void> _deleteExistingImage(ItemImageModel img) async {
    final item = widget.item;
    if (item == null || _deletingImage) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Foto?'),
        content: const Text('Yakin ingin menghapus foto ini dari barang?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deletingImage = true);
    try {
      final msg = await _service.deleteItemImage(item.id, img.id);
      if (!mounted) return;
      setState(() {
        _existingImages.removeWhere((e) => e.id == img.id);
        _changed = true;
        _imageError = null;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
    } on ItemApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await handleItemUnauthorized(context, message: e.message);
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
        );
    } finally {
      if (mounted) setState(() => _deletingImage = false);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _serverErrors = {};
      _imageError = null;
    });
    final photoMissing = _existingImages.length + _newImages.length == 0;
    final formValid = _formKey.currentState!.validate();
    if (photoMissing) {
      setState(() {
        _imageError = 'Foto barang wajib diunggah (minimal 1 foto).';
      });
    }
    if (!formValid || photoMissing) {
      if (photoMissing && _scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      return;
    }
    FocusScope.of(context).unfocus();

    setState(() => _submitting = true);
    try {
      final name = _nameController.text.trim();
      final price = _priceController.text.trim();
      final desc = _descriptionController.text.trim();

      final ItemDetail saved = widget.isEdit
          ? await _service.updateItem(
              widget.item!.id,
              name: name,
              description: desc,
              category: _category!,
              price: price,
              condition: _condition,
              newImages: _newImages,
            )
          : await _service.createItem(
              name: name,
              description: desc,
              category: _category!,
              price: price,
              condition: _condition,
              images: _newImages,
            );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              widget.isEdit
                  ? 'Barang berhasil diperbarui.'
                  : 'Barang berhasil ditambahkan.',
            ),
          ),
        );
      Navigator.of(context).pop(saved);
    } on ItemApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      if (e.statusCode == 401) {
        await handleItemUnauthorized(context, message: e.message);
        return;
      }
      if (e.code == 'payment_info_required') {
        await showPaymentRequiredDialog(context, e.message);
        return;
      }
      setState(() {
        _serverErrors = e.fieldErrors;
        _imageError = _serverError('images');
      });
      _formKey.currentState?.validate();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
        );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop(_changed ? true : null);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tambah / Edit Barang'),
        ),
        body: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildPhotoSection(),
                const SizedBox(height: 18),
                _buildFieldLabel('Nama Barang', isRequired: true),
                const SizedBox(height: 6),
                _buildTextField(
                  fieldKey: const Key('item_name_field'),
                  controller: _nameController,
                  hint: 'Contoh: Nintendo Switch OLED 64GB',
                  serverKey: 'name',
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) {
                      return 'Nama barang wajib diisi.';
                    }
                    return _serverError('name');
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFieldLabel('Kategori', isRequired: true),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            key: const Key('item_category_field'),
                            initialValue: _category,
                            isExpanded: true,
                            hint: const Text(
                              'Pilih kategori',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                            decoration: _inputDecoration(
                              _serverError('category'),
                            ),
                            validator: (v) {
                              if (v == null) return 'Kategori wajib dipilih.';
                              return _serverError('category');
                            },
                            items: itemCategories
                                .map((c) => DropdownMenuItem(
                                      value: c.code,
                                      child: Text(
                                        c.label,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() {
                                  _category = v;
                                  _clearServerError('category');
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFieldLabel('Kondisi'),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _condition,
                            isExpanded: true,
                            decoration: _inputDecoration(
                              _serverError('condition'),
                            ),
                            items: itemConditions
                                .map((opt) => DropdownMenuItem(
                                      value: opt.code,
                                      child: Text(
                                        opt.label,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() {
                                  _condition = v;
                                  _clearServerError('condition');
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFieldLabel('Harga / Hari (Rp)', isRequired: true),
                          const SizedBox(height: 6),
                          _buildTextField(
                            fieldKey: const Key('item_price_field'),
                            controller: _priceController,
                            hint: 'Contoh: 35000',
                            serverKey: 'price',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            validator: (v) {
                              final s = (v ?? '').trim();
                              if (s.isEmpty) return 'Harga wajib diisi.';
                              if (!RegExp(r'^[0-9]+$').hasMatch(s)) {
                                return 'Masukkan angka saja, tanpa titik atau koma.';
                              }
                              final parsed = int.tryParse(s);
                              if (parsed == null || parsed <= 0) {
                                return 'Harga harus lebih dari 0.';
                              }
                              if (parsed > maxItemPrice) {
                                return 'Harga terlalu besar (maksimal 99.999.999).';
                              }
                              return _serverError('price');
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFieldLabel('Status'),
                          const SizedBox(height: 6),
                          _buildReadOnlyBox(
                            widget.item?.statusLabel ?? 'Tersedia',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildFieldLabel('Lokasi (otomatis dari profil)'),
                const SizedBox(height: 6),
                _buildReadOnlyBox(_resolveLocationLabel()),
                const SizedBox(height: 14),
                _buildFieldLabel('Deskripsi Barang', isRequired: true),
                const SizedBox(height: 6),
                _buildTextField(
                  fieldKey: const Key('item_description_field'),
                  controller: _descriptionController,
                  hint: 'Jelaskan kelengkapan, spesifikasi, atau aturan sewa...',
                  serverKey: 'description',
                  maxLines: 4,
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) {
                      return 'Deskripsi wajib diisi.';
                    }
                    return _serverError('description');
                  },
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.of(context).pop(
                                  _changed ? true : null,
                                ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.text,
                          side: const BorderSide(color: AppColors.border),
                          backgroundColor: AppColors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Batal',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : const Text('Simpan Barang'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    'Pastikan info pembayaran di profil sudah lengkap.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String text, {bool isRequired = false}) {
    return Text.rich(
      TextSpan(
        text: text,
        children: [
          if (isRequired)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppColors.danger),
            ),
        ],
      ),
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      ),
    );
  }

  Widget _buildReadOnlyBox(String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 13.5,
          color: AppColors.muted,
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    final total = _existingImages.length + _newImages.length;
    return CustomPaint(
      painter: _DashedRRectPainter(
        color: _imageError != null ? AppColors.danger : AppColors.border,
        radius: 14,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            InkWell(
              onTap: _remainingSlots > 0 && !_submitting ? _pickImages : null,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                child: Column(
                  children: [
                    const Icon(
                      Icons.file_upload_outlined,
                      size: 28,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '+ Upload Foto Barang',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Wajib minimal 1 foto. Maks. $maxItemImages foto (5 MB/foto). Foto pertama jadi sampul.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_imageError != null) ...[
              const SizedBox(height: 8),
              Text(
                _imageError!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.danger),
              ),
            ],
            if (total > 0) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Foto Barang ($total/$maxItemImages)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 76,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (var i = 0; i < _existingImages.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      _buildThumb(
                        child: Image.network(
                          _existingImages[i].url,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image),
                        ),
                        isCover: i == 0,
                        onRemove: _deletingImage
                            ? null
                            : () => _deleteExistingImage(_existingImages[i]),
                      ),
                    ],
                    for (var i = 0; i < _newImages.length; i++) ...[
                      if (_existingImages.isNotEmpty || i > 0)
                        const SizedBox(width: 8),
                      _buildThumb(
                        child: Image.memory(
                          _newImages[i].bytes,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image),
                        ),
                        isCover: _existingImages.isEmpty && i == 0,
                        onRemove: () =>
                            setState(() => _newImages.removeAt(i)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildThumb({
    required Widget child,
    required bool isCover,
    required VoidCallback? onRemove,
  }) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(width: 76, height: 76, child: child),
        ),
        if (isCover)
          Positioned(
            left: 4,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Sampul',
                style: TextStyle(fontSize: 10, color: AppColors.white),
              ),
            ),
          ),
        Positioned(
          right: 2,
          top: 2,
          child: InkWell(
            onTap: onRemove,
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: AppColors.danger,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 14, color: AppColors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    Key? fieldKey,
    required TextEditingController controller,
    required String hint,
    required String serverKey,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
  }) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      decoration: _inputDecoration(_serverError(serverKey), hint: hint),
      validator: validator,
      onChanged: (_) => _clearServerError(serverKey),
    );
  }

  InputDecoration _inputDecoration(
    String? errorText, {
    String? hint,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13, color: AppColors.muted),
      errorText: errorText,
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = ui.Path()..addRRect(rrect);
    const dashWidth = 6.0;
    const dashSpace = 4.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}