import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../data/warung_submit_repository.dart';

class WarungSubmitProvider extends ChangeNotifier {
  WarungSubmitProvider({WarungSubmitRepository? repository})
    : _repository = repository ?? SupabaseWarungSubmitRepository();

  final WarungSubmitRepository _repository;

  bool _isLoading = false;
  bool _hasPorkMenu = false;
  String _halalStatus = AppConstants.halalStatusHalal;
  String? _photoPath;
  String? _errorMessage;
  String? _successMessage;
  double? _latitude;
  double? _longitude;
  bool _isLoadingLocation = false;
  String? _locationErrorMessage;
  List<WarungOfflineDraft> _offlineDrafts = const <WarungOfflineDraft>[];
  List<WarungSubmissionHistory> _submissionHistory =
      const <WarungSubmissionHistory>[];
  bool _isLoadingDraftStatus = false;
  int? _syncingDraftId;
  int? _deletingDraftId;
  String? _draftsErrorMessage;
  String? _historyErrorMessage;
  String? _lastSyncError;
  String? _draftActionErrorMessage;
  String? _draftStatusMessage;

  bool get isLoading => _isLoading;
  bool get hasPorkMenu => _hasPorkMenu;
  bool get isHalalStatusLocked => _hasPorkMenu;
  String get halalStatus => _hasPorkMenu
      ? AppConstants.halalStatusNonHalal
      : _halalStatus;
  String? get photoPath => _photoPath;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  double? get latitude => _latitude;
  double? get longitude => _longitude;
  bool get isLoadingLocation => _isLoadingLocation;
  String? get locationErrorMessage => _locationErrorMessage;
  List<WarungOfflineDraft> get offlineDrafts => _offlineDrafts;
  List<WarungSubmissionHistory> get submissionHistory =>
      _submissionHistory;
  bool get isLoadingDraftStatus => _isLoadingDraftStatus;
  int? get syncingDraftId => _syncingDraftId;
  int? get deletingDraftId => _deletingDraftId;
  String? get draftsErrorMessage => _draftsErrorMessage;
  String? get historyErrorMessage => _historyErrorMessage;
  String? get lastSyncError => _lastSyncError;
  String? get draftActionErrorMessage => _draftActionErrorMessage;
  String? get draftStatusMessage => _draftStatusMessage;

  Future<void> loadDraftStatus() async {
    _isLoadingDraftStatus = true;
    _draftsErrorMessage = null;
    _historyErrorMessage = null;
    notifyListeners();
    try {
      await _reloadOfflineDrafts();
      await _reloadSubmissionHistory();
    } finally {
      _isLoadingDraftStatus = false;
      notifyListeners();
    }
  }

  Future<bool> syncOfflineDraft(int draftId) async {
    _syncingDraftId = draftId;
    _lastSyncError = null;
    _draftActionErrorMessage = null;
    _draftStatusMessage = null;
    notifyListeners();
    try {
      await _repository.syncOfflineDraft(draftId);
      await _reloadOfflineDrafts();
      await _reloadSubmissionHistory();
      _draftStatusMessage = 'Draft berhasil dikirim dan menunggu verifikasi.';
      return true;
    } on WarungSubmitException catch (error) {
      _lastSyncError = error.message;
      await _reloadOfflineDrafts();
      return false;
    } catch (_) {
      _lastSyncError =
          'Sinkronisasi gagal. Draft tetap tersimpan; periksa koneksi lalu coba lagi.';
      await _reloadOfflineDrafts();
      return false;
    } finally {
      _syncingDraftId = null;
      notifyListeners();
    }
  }

  Future<bool> deleteOfflineDraft(int draftId) async {
    _deletingDraftId = draftId;
    _lastSyncError = null;
    _draftActionErrorMessage = null;
    _draftStatusMessage = null;
    notifyListeners();
    try {
      await _repository.deleteOfflineDraft(draftId);
      await _reloadOfflineDrafts();
      _draftStatusMessage = 'Draft berhasil dihapus.';
      return true;
    } on WarungSubmitException catch (error) {
      _draftActionErrorMessage = error.message;
      return false;
    } catch (_) {
      _draftActionErrorMessage = 'Draft belum dapat dihapus. Silakan coba lagi.';
      return false;
    } finally {
      _deletingDraftId = null;
      notifyListeners();
    }
  }

  Future<void> _reloadOfflineDrafts() async {
    try {
      _offlineDrafts = await _repository.fetchOfflineDrafts();
      _draftsErrorMessage = null;
    } on WarungSubmitException catch (error) {
      _draftsErrorMessage = error.message;
    } catch (_) {
      _draftsErrorMessage =
          'Daftar draft belum dapat dimuat. Silakan coba lagi.';
    }
  }

  Future<void> _reloadSubmissionHistory() async {
    try {
      _submissionHistory = await _repository.fetchSubmissionHistory();
      _historyErrorMessage = null;
    } on WarungSubmitException catch (error) {
      _historyErrorMessage = error.message;
    } catch (_) {
      _historyErrorMessage =
          'Riwayat pengajuan belum dapat dimuat. Silakan coba lagi.';
    }
  }

  void initializeLocation({double? latitude, double? longitude}) {
    if (latitude == null || longitude == null) {
      _latitude = null;
      _longitude = null;
    } else {
      _latitude = latitude;
      _longitude = longitude;
    }
    _locationErrorMessage = null;
    notifyListeners();
  }

  Future<bool> fetchCurrentLocation() async {
    _isLoadingLocation = true;
    _latitude = null;
    _longitude = null;
    _locationErrorMessage = null;
    notifyListeners();

    try {
      final location = await _repository.getCurrentLocation();
      _latitude = location.latitude;
      _longitude = location.longitude;
      return true;
    } on WarungLocationException catch (error) {
      _locationErrorMessage = error.message;
      return false;
    } catch (_) {
      _locationErrorMessage =
          'Lokasi tidak dapat ditemukan. Coba lagi atau isi patokan alamat secara manual.';
      return false;
    } finally {
      _isLoadingLocation = false;
      notifyListeners();
    }
  }

  void updateMenuFoodTypes(Iterable<String?> foodTypes) {
    final hasPork = foodTypes.any((foodType) => foodType == 'Babi');
    _hasPorkMenu = hasPork;
    if (hasPork) {
      _halalStatus = AppConstants.halalStatusNonHalal;
    }
    notifyListeners();
  }

  void updateHalalStatus(String status) {
    if (_hasPorkMenu || !AppConstants.halalStatuses.contains(status)) {
      return;
    }
    _halalStatus = status;
    notifyListeners();
  }

  Future<void> pickPhoto({required ImageSource source}) async {
    _beginOperation();
    try {
      final path = await _repository.pickPhoto(source: source);
      if (path != null) {
        _photoPath = path;
      }
    } on WarungSubmitException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage =
          'Foto tidak dapat diproses. Periksa izin kamera atau galeri lalu coba lagi.';
    } finally {
      _finishOperation();
    }
  }

  Future<bool> submitOnline(WarungSubmission submission) =>
      _save(submission, online: true);

  Future<bool> saveDraftOffline(WarungSubmission submission) =>
      _save(submission, online: false);

  Future<bool> _save(WarungSubmission submission, {required bool online}) async {
    final validationError = validateSubmission(submission);
    if (validationError != null) {
      _errorMessage = validationError;
      _successMessage = null;
      notifyListeners();
      return false;
    }

    _beginOperation();
    try {
      if (online) {
        await _repository.submitOnline(submission);
        _successMessage = 'Pengajuan terkirim dan menunggu verifikasi kurator.';
      } else {
        await _repository.saveDraftOffline(submission);
        _successMessage = 'Draft warung berhasil disimpan di perangkat.';
      }
      return true;
    } on WarungSubmitException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = online
          ? 'Pengajuan belum berhasil dikirim. Silakan coba lagi atau simpan sebagai draft offline.'
          : 'Draft belum berhasil disimpan. Periksa ruang penyimpanan lalu coba lagi.';
      return false;
    } finally {
      _finishOperation();
    }
  }

  String? validateSubmission(WarungSubmission submission) {
    if (submission.name.trim().isEmpty) {
      return 'Nama warung wajib diisi.';
    }
    if (submission.addressLandmark.trim().isEmpty) {
      return 'Patokan alamat kos atau gang wajib diisi.';
    }
    if (submission.menus.isEmpty) {
      return 'Tambahkan minimal satu menu yang valid.';
    }
    for (final menu in submission.menus) {
      if (menu.menuName.trim().isEmpty) {
        return 'Nama setiap menu wajib diisi.';
      }
      if (menu.price <= 0) {
        return 'Harga setiap menu harus lebih dari Rp0.';
      }
      if (!AppConstants.foodCategories.contains(menu.category)) {
        return 'Pilih kategori yang tersedia untuk setiap menu.';
      }
      if (!AppConstants.foodTypes.contains(menu.foodType)) {
        return 'Pilih jenis bahan yang tersedia untuk setiap menu.';
      }
    }
    if (!AppConstants.halalStatuses.contains(submission.resolvedHalalStatus)) {
      return 'Pilih status kehalalan warung yang valid.';
    }
    return null;
  }

  void clearMessages() {
    if (_errorMessage == null && _successMessage == null) {
      return;
    }
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void _beginOperation() {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void _finishOperation() {
    _isLoading = false;
    notifyListeners();
  }
}
