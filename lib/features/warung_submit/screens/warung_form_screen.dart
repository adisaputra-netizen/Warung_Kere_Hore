import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../data/warung_submit_repository.dart';
import '../providers/warung_submit_provider.dart';

class WarungFormScreen extends StatefulWidget {
  const WarungFormScreen({super.key});

  @override
  State<WarungFormScreen> createState() => _WarungFormScreenState();
}

class _WarungFormScreenState extends State<WarungFormScreen> {
  static const String locationRouteName = '/location-picker';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _landmarkController = TextEditingController();
  final List<_MenuEntry> _menus = <_MenuEntry>[];
  final _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );
  double? _latitude;
  double? _longitude;
  String? _menuListError;

  @override
  void dispose() {
    _nameController.dispose();
    _landmarkController.dispose();
    for (final menu in _menus) {
      menu.dispose();
    }
    super.dispose();
  }

  void _addMenu() {
    setState(() {
      _menus.add(_MenuEntry());
      _menuListError = null;
    });
    _syncFoodTypes();
  }

  void _removeMenu(int index) {
    setState(() {
      _menus.removeAt(index).dispose();
      _menuListError = null;
    });
    _syncFoodTypes();
  }

  void _syncFoodTypes() {
    context.read<WarungSubmitProvider>().updateMenuFoodTypes(
      _menus.map((menu) => menu.foodType),
    );
  }

  List<WarungMenuDraft> _readMenus() {
    return _menus
        .map(
          (menu) => WarungMenuDraft(
            menuName: menu.nameController.text,
            price: int.tryParse(menu.priceController.text.trim()) ?? 0,
            category: menu.category ?? '',
            foodType: menu.foodType ?? '',
          ),
        )
        .toList(growable: false);
  }

  WarungSubmission _buildSubmission(WarungSubmitProvider provider) =>
      WarungSubmission(
        name: _nameController.text,
        halalStatus: provider.halalStatus,
        menus: _readMenus(),
        addressLandmark: _landmarkController.text,
        latitude: _latitude,
        longitude: _longitude,
        localPhotoPath: provider.photoPath,
      );

  Future<void> _pickPhoto(WarungSubmitProvider provider) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Ambil foto dengan kamera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null && mounted) {
      await provider.pickPhoto(source: source);
      _showProviderMessage(provider);
    }
  }

  Future<void> _openLocationPicker() async {
    try {
      final result = await Navigator.of(context).pushNamed<dynamic>(
        locationRouteName,
        arguments: <String, dynamic>{
          'initialLandmark': _landmarkController.text,
          'lat': _latitude,
          'lng': _longitude,
        },
      );
      if (!mounted || result is! Map) {
        return;
      }
      setState(() {
        final landmark = result['address_landmark'] ?? result['landmark'];
        if (landmark is String) {
          _landmarkController.text = landmark;
        }
        _latitude = _toDouble(result['latitude'] ?? result['lat']);
        _longitude = _toDouble(result['longitude'] ?? result['lng']);
      });
    } on FlutterError {
      if (mounted) {
        _showMessage(
          'Pemilih lokasi belum tersedia. Isi patokan alamat secara manual.',
        );
      }
    }
  }

  double? _toDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return value is String ? double.tryParse(value) : null;
  }

  Future<void> _save(
    WarungSubmitProvider provider, {
    required bool online,
  }) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_menus.isEmpty) {
      setState(() => _menuListError = 'Tambahkan minimal satu menu.');
      return;
    }
    setState(() => _menuListError = null);

    final submission = _buildSubmission(provider);
    if (provider.validateSubmission(submission) != null) {
      _showMessage(provider.validateSubmission(submission)!);
      return;
    }
    final succeeded = online
        ? await provider.submitOnline(submission)
        : await provider.saveDraftOffline(submission);
    if (mounted) {
      _showProviderMessage(provider);
      if (succeeded) {
        _formKey.currentState?.validate();
      }
    }
  }

  void _showProviderMessage(WarungSubmitProvider provider) {
    final message = provider.errorMessage ?? provider.successMessage;
    if (message != null) {
      _showMessage(message);
      provider.clearMessages();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WarungSubmitProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Warung')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Text(
                'Bagikan warung favoritmu',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Lengkapi informasi warung dan menu untuk diajukan ke kurator.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              _buildPhotoCard(provider, theme),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Informasi warung',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama warung',
                          hintText: 'Contoh: Warung Nasi Bu Sari',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Nama warung wajib diisi.'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Status kehalalan',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      SegmentedButton<String>(
                        segments: <ButtonSegment<String>>[
                          ButtonSegment<String>(
                            value: AppConstants.halalStatusHalal,
                            label: Text(
                              'Halal',
                              style: TextStyle(color: AppTheme.accentColor),
                            ),
                            icon: const Icon(
                              Icons.check_circle_outline_rounded,
                            ),
                          ),
                          ButtonSegment<String>(
                            value: AppConstants.halalStatusNonHalal,
                            label: Text(
                              'Non-Halal',
                              style: TextStyle(color: AppTheme.secondaryColor),
                            ),
                            icon: const Icon(Icons.warning_amber_rounded),
                          ),
                        ],
                        selected: <String>{provider.halalStatus},
                        onSelectionChanged: provider.isLoading
                            ? null
                            : (selection) =>
                                  provider.updateHalalStatus(selection.first),
                      ),
                      if (provider.isHalalStatusLocked) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          'Menu berbahan Babi mengunci status menjadi NON_HALAL.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.secondaryColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildMenusCard(provider, theme),
              const SizedBox(height: 16),
              _buildLocationCard(theme),
              const SizedBox(height: 20),
              if (provider.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                )
              else ...<Widget>[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _save(provider, online: true),
                    icon: const Icon(Icons.cloud_upload_rounded),
                    label: const Text('Kirim Online'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _save(provider, online: false),
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Simpan Draft Offline'),
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoCard(WarungSubmitProvider provider, ThemeData theme) {
    final photoPath = provider.photoPath;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (photoPath == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.add_a_photo_rounded,
                    size: 42,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada foto warung',
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    'Foto bersifat opsional dan dapat diambil dari kamera atau galeri.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else
            Image.file(
              File(photoPath),
              height: 190,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Pratinjau foto tidak tersedia. Pilih foto kembali.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: OutlinedButton.icon(
              onPressed: provider.isLoading ? null : () => _pickPhoto(provider),
              icon: const Icon(Icons.photo_camera_rounded),
              label: Text(photoPath == null ? 'Tambah Foto' : 'Ganti Foto'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenusCard(WarungSubmitProvider provider, ThemeData theme) {
    final menuPrices = _menus
        .map((menu) => int.tryParse(menu.priceController.text.trim()))
        .whereType<int>()
        .where((price) => price > 0)
        .toList(growable: false);
    final priceMin = menuPrices.isEmpty
        ? null
        : menuPrices.reduce((a, b) => a < b ? a : b);
    final priceMax = menuPrices.isEmpty
        ? null
        : menuPrices.reduce((a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text('Menu awal', style: theme.textTheme.titleMedium),
                ),
                IconButton(
                  tooltip: 'Tambah menu',
                  onPressed: provider.isLoading ? null : _addMenu,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ],
            ),
            if (_menus.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Column(
                    children: <Widget>[
                      Icon(
                        Icons.restaurant_menu_rounded,
                        size: 36,
                        color: AppTheme.textPrimaryColor.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Belum ada menu. Tekan + untuk menambahkan menu pertama.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              )
            else
              ...List<Widget>.generate(
                _menus.length,
                (index) => _buildMenuEntry(index, provider, theme),
              ),
            if (_menuListError != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                _menuListError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppTheme.secondaryColor,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              priceMin == null || priceMax == null
                  ? 'Kisaran harga akan dihitung otomatis dari menu valid.'
                  : 'Kisaran harga: ${_rupiahFormat.format(priceMin)} – ${_rupiahFormat.format(priceMax)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuEntry(
    int index,
    WarungSubmitProvider provider,
    ThemeData theme,
  ) {
    final menu = _menus[index];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Menu ${index + 1}',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              IconButton(
                tooltip: 'Hapus menu',
                onPressed: provider.isLoading ? null : () => _removeMenu(index),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          TextFormField(
            controller: menu.nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama menu',
              hintText: 'Contoh: Nasi ayam geprek',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Nama menu wajib diisi.'
                : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: menu.priceController,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: const InputDecoration(
              labelText: 'Harga (Rp)',
              hintText: 'Contoh: 12000',
            ),
            validator: (value) {
              final price = int.tryParse(value?.trim() ?? '');
              return price == null || price <= 0
                  ? 'Masukkan harga lebih dari Rp0.'
                  : null;
            },
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: menu.category,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: AppConstants.foodCategories
                .map(
                  (category) => DropdownMenuItem<String>(
                    value: category,
                    child: Text(category),
                  ),
                )
                .toList(growable: false),
            validator: (value) => value == null ? 'Pilih kategori menu.' : null,
            onChanged: provider.isLoading
                ? null
                : (value) => setState(() => menu.category = value),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: menu.foodType,
            decoration: const InputDecoration(labelText: 'Jenis bahan'),
            items: AppConstants.foodTypes
                .map(
                  (foodType) => DropdownMenuItem<String>(
                    value: foodType,
                    child: Text(foodType),
                  ),
                )
                .toList(growable: false),
            validator: (value) => value == null ? 'Pilih jenis bahan.' : null,
            onChanged: provider.isLoading
                ? null
                : (value) {
                    setState(() => menu.foodType = value);
                    _syncFoodTypes();
                  },
          ),
          if (index < _menus.length - 1) const Divider(height: 24),
        ],
      ),
    );
  }

  Widget _buildLocationCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Patokan & lokasi', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            TextFormField(
              controller: _landmarkController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Patokan alamat kos atau gang',
                hintText: 'Wajib diisi, contoh: Gang depan kampus',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Patokan alamat kos atau gang wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _openLocationPicker,
              icon: const Icon(Icons.location_on_outlined),
              label: const Text('Pilih titik GPS (Screen 11)'),
            ),
            Text(
              _latitude == null || _longitude == null
                  ? 'Koordinat belum dipilih. Patokan alamat tetap wajib diisi.'
                  : 'Koordinat tersimpan: ${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuEntry {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  String? category;
  String? foodType;

  void dispose() {
    nameController.dispose();
    priceController.dispose();
  }
}
