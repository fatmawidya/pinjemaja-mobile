import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_dialogs.dart';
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
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;
  late String _category;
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
    _category = item?.category ?? itemCategories.first.code;
    _condition = item?.condition ?? 'baik';
    _existingImages = List<ItemImageModel>.from(item?.images ?? const []);
    _service = widget.service ?? ItemService(_tryReadCookieRequest());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  CookieRequest? _tryReadCookieRequest() {
    try {
      return Provider.of<CookieRequest>(context, listen: false);
    } catch (_) {
      return null;
    }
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
    if (!_formKey.currentState!.validate()) return;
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
              category: _category,
              price: price,
              condition: _condition,
              newImages: _newImages,
            )
          : await _service.createItem(
              name: name,
              description: desc,
              category: _category,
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
          title: Text(widget.isEdit ? 'Edit Barang' : 'Tambah Barang'),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildPhotoSection(),
                const SizedBox(height: 20),
                _buildTextField(
                  controller: _nameController,
                  label: 'Nama Barang',
                  hint: 'Contoh: Kamera Fujifilm X-T30',
                  serverKey: 'name',
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) {
                      return 'Nama barang wajib diisi.';
                    }
                    return _serverError('name');
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: _inputDecoration('Kategori', _serverError('category')),
                  items: itemCategories
                      .map((c) => DropdownMenuItem(
                            value: c.code,
                            child: Text(c.label),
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
                const SizedBox(height: 14),
                _buildTextField(
                  controller: _priceController,
                  label: 'Harga Sewa per Hari (Rp)',
                  hint: 'Masukkan angka saja (contoh: 50000)',
                  serverKey: 'price',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
                const SizedBox(height: 14),
                const Text(
                  'Kondisi Barang',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: itemConditions.map((opt) {
                    final selected = _condition == opt.code;
                    return ChoiceChip(
                      label: Text(opt.label),
                      selected: selected,
                      selectedColor: AppColors.accent.withValues(alpha: 0.3),
                      onSelected: (_) {
                        setState(() {
                          _condition = opt.code;
                          _clearServerError('condition');
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                _buildTextField(
                  controller: _descriptionController,
                  label: 'Deskripsi',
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
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : Text(widget.isEdit ? 'Simpan Perubahan' : 'Tambah Barang'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    final total = _existingImages.length + _newImages.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Foto Barang ($total/$maxItemImages)',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              TextButton.icon(
                onPressed: _remainingSlots > 0 && !_submitting ? _pickImages : null,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: const Text('Pilih Foto'),
              ),
            ],
          ),
          const Text(
            'Maksimal 5 foto, 5 MB per foto. Foto pertama menjadi sampul.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          if (_imageError != null) ...[
            const SizedBox(height: 8),
            Text(
              _imageError!,
              style: const TextStyle(fontSize: 12, color: AppColors.danger),
            ),
          ],
          if (_existingImages.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Foto tersimpan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _existingImages.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final img = _existingImages[index];
                  return _buildThumb(
                    child: Image.network(
                      img.url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                    ),
                    isCover: index == 0,
                    onRemove: _deletingImage ? null : () => _deleteExistingImage(img),
                  );
                },
              ),
            ),
          ],
          if (_newImages.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Foto baru yang akan diunggah',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _newImages.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final img = _newImages[index];
                  return _buildThumb(
                    child: Image.memory(
                      img.bytes,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                    ),
                    isCover: _existingImages.isEmpty && index == 0,
                    onRemove: () => setState(() => _newImages.removeAt(index)),
                  );
                },
              ),
            ),
          ],
        ],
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
          child: SizedBox(width: 88, height: 88, child: child),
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
    required TextEditingController controller,
    required String label,
    required String hint,
    required String serverKey,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      decoration: _inputDecoration(label, _serverError(serverKey), hint: hint),
      validator: validator,
      onChanged: (_) => _clearServerError(serverKey),
    );
  }

  InputDecoration _inputDecoration(
    String label,
    String? errorText, {
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
      filled: true,
      fillColor: AppColors.white,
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
