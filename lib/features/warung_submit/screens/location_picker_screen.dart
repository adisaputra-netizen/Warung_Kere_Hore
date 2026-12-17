import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../providers/warung_submit_provider.dart';

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({
    super.key,
    this.initialLandmark,
    this.initialLatitude,
    this.initialLongitude,
  });

  final String? initialLandmark;
  final double? initialLatitude;
  final double? initialLongitude;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _landmarkController;
  bool _initializedFromRoute = false;

  @override
  void initState() {
    super.initState();
    _landmarkController = TextEditingController(
      text: widget.initialLandmark ?? '',
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedFromRoute) {
      return;
    }
    _initializedFromRoute = true;

    final arguments = ModalRoute.of(context)?.settings.arguments;
    final routeArguments = arguments is Map ? arguments : null;
    final landmark =
        widget.initialLandmark ?? routeArguments?['initialLandmark'];
    if (landmark is String) {
      _landmarkController.text = landmark;
    }

    final latitude =
        widget.initialLatitude ?? _toDouble(routeArguments?['lat']);
    final longitude =
        widget.initialLongitude ?? _toDouble(routeArguments?['lng']);
    if (routeArguments != null ||
        widget.initialLatitude != null ||
        widget.initialLongitude != null) {
      context.read<WarungSubmitProvider>().initializeLocation(
        latitude: latitude,
        longitude: longitude,
      );
    }
  }

  @override
  void dispose() {
    _landmarkController.dispose();
    super.dispose();
  }

  double? _toDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return value is String ? double.tryParse(value) : null;
  }

  Future<void> _findLocation(WarungSubmitProvider provider) async {
    await provider.fetchCurrentLocation();
  }

  void _saveLocation() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final provider = context.read<WarungSubmitProvider>();
    Navigator.of(context).pop(<String, Object?>{
      'address_landmark': _landmarkController.text.trim(),
      'latitude': provider.latitude,
      'longitude': provider.longitude,
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WarungSubmitProvider>();
    final theme = Theme.of(context);
    final hasCoordinates =
        provider.latitude != null && provider.longitude != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Patokan & Lokasi Warung')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Text(
                'Bantu teman menemukan warung',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Patokan alamat kos atau gang wajib diisi. Koordinat GPS bersifat opsional.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text('Titik GPS', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 12),
                      if (provider.isLoadingLocation)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (hasCoordinates)
                        _CoordinateSummary(
                          latitude: provider.latitude!,
                          longitude: provider.longitude!,
                        )
                      else
                        const _LocationEmptyState(),
                      if (provider.locationErrorMessage != null) ...<Widget>[
                        const SizedBox(height: 12),
                        _LocationWarning(
                          message: provider.locationErrorMessage!,
                        ),
                      ],
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: provider.isLoadingLocation
                            ? null
                            : () => _findLocation(provider),
                        icon: const Icon(Icons.my_location_rounded),
                        label: Text(
                          hasCoordinates ? 'Cari Ulang GPS' : 'Cari Titik GPS',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Patokan alamat',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _landmarkController,
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Patokan Kos / Gang',
                          hintText: 'Contoh: Gang di seberang kampus, dekat minimarket',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Patokan alamat kos atau gang wajib diisi.'
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: provider.isLoadingLocation ? null : _saveLocation,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Simpan Lokasi'),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Jika GPS mati atau izin ditolak, simpan tetap dapat dilakukan dengan patokan alamat.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoordinateSummary extends StatelessWidget {
  const _CoordinateSummary({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        const Icon(Icons.location_on_rounded, color: AppTheme.accentColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Lintang: ${latitude.toStringAsFixed(6)}\nBujur: ${longitude.toStringAsFixed(6)}',
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

class _LocationEmptyState extends StatelessWidget {
  const _LocationEmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.location_searching_rounded,
            size: 38,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 8),
          Text('Koordinat belum diambil', style: theme.textTheme.titleSmall),
          Text(
            'Kamu tetap bisa menyimpan alamat dengan patokan manual.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _LocationWarning extends StatelessWidget {
  const _LocationWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Icon(Icons.info_outline_rounded, color: AppTheme.secondaryColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$message Patokan alamat tetap dapat disimpan.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.secondaryColor,
            ),
          ),
        ),
      ],
    );
  }
}
