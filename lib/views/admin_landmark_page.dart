import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/landmark_controller.dart';
import '../models/api_models.dart';
import '../services/api_client.dart';
import '../services/dia_danh_api_service.dart';
import '../theme/app_theme.dart';
import '../utils/search_matcher.dart';
import 'admin_tools_pages.dart';

class AdminLandmarkPage extends StatefulWidget {
  const AdminLandmarkPage({super.key});

  @override
  State<AdminLandmarkPage> createState() => _AdminLandmarkPageState();
}

class _AdminLandmarkPageState extends State<AdminLandmarkPage> {
  late DiaDanhApiService _service;
  late Future<void> _initialLoad;
  List<DiaDanhDto> _items = [];
  bool _loading = true;
  String _error = '';
  final TextEditingController _searchController = TextEditingController();
  String _selectedProvince = '';
  String _selectedCategory = '';

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthController>();
    _service = DiaDanhApiService(ApiClient(tokenProvider: () => auth.token));
    _initialLoad = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final page = await _service.getDiaDanhs(pageSize: 200);
      if (mounted) setState(() => _items = page.data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý địa danh'),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Tìm địa danh...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Xóa tìm kiếm',
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Bộ lọc',
                  onPressed: _openFilters,
                  icon: Badge(
                    isLabelVisible:
                        _selectedProvince.isNotEmpty ||
                        _selectedCategory.isNotEmpty,
                    child: const Icon(Icons.filter_list),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Thêm'),
      ),
      body: FutureBuilder<void>(
        future: _initialLoad,
        builder: (context, snapshot) => _loading
            ? const Center(child: CircularProgressIndicator())
            : _error.isNotEmpty
            ? _ErrorState(message: _error, onRetry: _load)
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                itemCount: _visibleItems.length,
                itemBuilder: (context, index) {
                  final item = _visibleItems[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: colors.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.outline),
                    ),
                    child: ListTile(
                      title: Text(
                        item.tenDiaDanh,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${item.tenTinh} • ${item.tenDanhMuc}',
                        style: TextStyle(color: colors.onSurfaceMuted),
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') _openForm(item);
                          if (value == 'images') _openImages(item);
                          if (value == 'delete') _delete(item);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Sửa')),
                          PopupMenuItem(
                            value: 'images',
                            child: Text('Quản lý hình ảnh'),
                          ),
                          PopupMenuItem(value: 'delete', child: Text('Xóa')),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  List<DiaDanhDto> get _visibleItems {
    final query = _searchController.text;
    return _items.where((item) {
      final searchable = [
        item.tenDiaDanh,
        item.tenTinh,
        item.tenDanhMuc,
        item.diaChi,
        item.moTaNgan,
      ].join(' ');
      return matchesFlexibleSearch(searchable, query) &&
          (_selectedProvince.isEmpty || item.tenTinh == _selectedProvince) &&
          (_selectedCategory.isEmpty || item.tenDanhMuc == _selectedCategory);
    }).toList();
  }

  Future<void> _openFilters() async {
    final provinces = _items.map((item) => item.tenTinh).toSet().toList()
      ..sort();
    final categories = _items.map((item) => item.tenDanhMuc).toSet().toList()
      ..sort();
    var province = _selectedProvince;
    var category = _selectedCategory;
    if (province.isNotEmpty && !provinces.contains(province)) province = '';
    if (category.isNotEmpty && !categories.contains(category)) category = '';

    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (_, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: province,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Tỉnh/thành'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Tất cả')),
                    ...provinces.map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    ),
                  ],
                  onChanged: (value) =>
                      setSheetState(() => province = value ?? ''),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Danh mục'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Tất cả')),
                    ...categories.map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    ),
                  ],
                  onChanged: (value) =>
                      setSheetState(() => category = value ?? ''),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.pop(sheetContext, [province, category]),
                  icon: const Icon(Icons.check),
                  label: const Text('Áp dụng'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (result == null || !mounted) return;
    setState(() {
      _selectedProvince = result[0];
      _selectedCategory = result[1];
    });
  }

  Future<void> _openForm([DiaDanhDto? item]) async {
    final saved = await Navigator.of(context).push<DiaDanhDto>(
      MaterialPageRoute(
        builder: (_) => AdminLandmarkFormPage(service: _service, item: item),
      ),
    );
    if (saved == null || !mounted) return;

    try {
      // Reload from server instead of modifying local state to avoid race conditions
      await _load();
      await context.read<LandmarkController>().refreshDiaDanhFromApi();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              item == null
                  ? 'Thêm địa danh thành công.'
                  : 'Cập nhật địa danh thành công.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e'), showCloseIcon: true));
      }
    }
  }

  Future<void> _openImages(DiaDanhDto item) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => AdminImagePage(landmark: item)));
    if (mounted) {
      await _load();
      await context.read<LandmarkController>().refreshDiaDanhFromApi();
    }
  }

  Future<void> _delete(DiaDanhDto item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa địa danh?'),
        content: Text('Bạn chắc chắn muốn xóa "${item.tenDiaDanh}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _service.deleteDiaDanh(item.maDiaDanh);
      if (mounted) {
        await _load();
        await context.read<LandmarkController>().refreshDiaDanhFromApi();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Xóa địa danh thành công.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), showCloseIcon: true),
        );
      }
    }
  }
}

class AdminLandmarkFormPage extends StatefulWidget {
  const AdminLandmarkFormPage({super.key, required this.service, this.item});

  final DiaDanhApiService service;
  final DiaDanhDto? item;

  @override
  State<AdminLandmarkFormPage> createState() => _AdminLandmarkFormPageState();
}

class _AdminLandmarkFormPageState extends State<AdminLandmarkFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.tenDiaDanh ?? '');
  late final _address = TextEditingController(text: widget.item?.diaChi ?? '');
  late final _short = TextEditingController(text: widget.item?.moTaNgan ?? '');
  late final _detail = TextEditingController(
    text: widget.item?.moTaChiTiet ?? '',
  );
  late final _price = TextEditingController(
    text: widget.item?.giaVe?.toStringAsFixed(0) ?? '',
  );
  late final _hours = TextEditingController(text: widget.item?.gioMoCua ?? '');
  late final _season = TextEditingController(
    text: widget.item?.thoiDiemPhuHop ?? '',
  );
  late final _lat = TextEditingController(
    text: widget.item?.viDo?.toString() ?? '',
  );
  late final _lng = TextEditingController(
    text: widget.item?.kinhDo?.toString() ?? '',
  );

  List<ProvinceDto> _provinces = [];
  List<CategoryDto> _categories = [];
  int? _selectedProvinceId;
  int? _selectedCategoryId;
  bool _loadingLookups = true;
  bool _saving = false;
  String _lookupError = '';

  @override
  void initState() {
    super.initState();
    _selectedProvinceId = widget.item?.maTinh;
    _selectedCategoryId = widget.item?.maDanhMuc;
    _loadLookups();
  }

  Future<void> _loadLookups() async {
    setState(() {
      _loadingLookups = true;
      _lookupError = '';
    });
    try {
      final results = await Future.wait([
        widget.service.getProvinces(),
        widget.service.getCategories(),
      ]);
      if (!mounted) return;

      final provinces = results[0] as List<ProvinceDto>;
      final categories = results[1] as List<CategoryDto>;
      setState(() {
        _provinces = provinces;
        _categories = categories;
        if (!_provinces.any((x) => x.maTinh == _selectedProvinceId)) {
          _selectedProvinceId = null;
        }
        if (!_categories.any((x) => x.maDanhMuc == _selectedCategoryId)) {
          _selectedCategoryId = null;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _lookupError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingLookups = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _address,
      _short,
      _detail,
      _price,
      _hours,
      _season,
      _lat,
      _lng,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    final editing = widget.item != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Sửa địa danh' : 'Thêm địa danh')),
      body: _loadingLookups
          ? const Center(child: CircularProgressIndicator())
          : _lookupError.isNotEmpty
          ? _ErrorState(message: _lookupError, onRetry: _loadLookups)
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.outline),
                    ),
                    child: Column(
                      children: [
                        _field(
                          _name,
                          'Tên địa danh',
                          Icons.place_outlined,
                          maxLength: 200,
                        ),
                        _provinceDropdown(),
                        _categoryDropdown(),
                        _field(
                          _address,
                          'Địa chỉ',
                          Icons.location_on_outlined,
                          required: false,
                          maxLength: 300,
                        ),
                        _field(
                          _short,
                          'Mô tả ngắn',
                          Icons.notes_outlined,
                          maxLines: 2,
                          required: false,
                          maxLength: 500,
                        ),
                        _field(
                          _detail,
                          'Mô tả chi tiết',
                          Icons.article_outlined,
                          maxLines: 5,
                          required: false,
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _field(
                                _price,
                                'Giá vé',
                                Icons.payments_outlined,
                                numeric: true,
                                required: false,
                                nonNegative: true,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _field(
                                _hours,
                                'Giờ mở cửa',
                                Icons.schedule,
                                required: false,
                                maxLength: 100,
                              ),
                            ),
                          ],
                        ),
                        _field(
                          _season,
                          'Thời điểm phù hợp',
                          Icons.event_available,
                          required: false,
                          maxLength: 200,
                        ),
                        _coordinatePicker(),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: const Text('Lưu'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _provinceDropdown() {
    final selectedValue = _provinces.any((x) => x.maTinh == _selectedProvinceId)
        ? _selectedProvinceId
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        initialValue: selectedValue,
        isExpanded: true,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.map_outlined),
          labelText: 'Tỉnh/thành',
        ),
        hint: const Text('Chọn tỉnh/thành'),
        items: _provinces
            .map(
              (province) => DropdownMenuItem(
                value: province.maTinh,
                child: Text(
                  province.mien.isEmpty
                      ? province.tenTinh
                      : '${province.tenTinh} - ${province.mien}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: _saving
            ? null
            : (value) => setState(() => _selectedProvinceId = value),
        validator: (value) => value == null ? 'Hãy chọn tỉnh/thành' : null,
      ),
    );
  }

  Widget _categoryDropdown() {
    final selectedValue =
        _categories.any((x) => x.maDanhMuc == _selectedCategoryId)
        ? _selectedCategoryId
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        initialValue: selectedValue,
        isExpanded: true,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.category_outlined),
          labelText: 'Danh mục',
        ),
        hint: const Text('Chọn danh mục'),
        items: _categories
            .map(
              (category) => DropdownMenuItem(
                value: category.maDanhMuc,
                child: Text(
                  category.tenDanhMuc,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: _saving
            ? null
            : (value) => setState(() => _selectedCategoryId = value),
        validator: (value) => value == null ? 'Hãy chọn danh mục' : null,
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
    bool numeric = false,
    bool required = true,
    bool nonNegative = false,
    int? maxLength,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true, signed: true)
            : null,
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return 'Không được để trống';
          }
          if (maxLength != null &&
              value != null &&
              value.trim().length > maxLength) {
            return 'Không được vượt quá $maxLength ký tự';
          }
          if (numeric &&
              value != null &&
              value.trim().isNotEmpty &&
              double.tryParse(value.trim()) == null) {
            return 'Giá trị không hợp lệ';
          }
          if (nonNegative &&
              value != null &&
              value.trim().isNotEmpty &&
              (double.tryParse(value.trim()) ?? -1) < 0) {
            return 'Giá trị không được nhỏ hơn 0';
          }
          return null;
        },
        maxLength: maxLength,
        decoration: InputDecoration(
          prefixIcon: Icon(icon),
          labelText: label,
          counterText: '',
        ),
      ),
    );
  }

  Widget _coordinatePicker() {
    final hasCoordinate =
        _lat.text.trim().isNotEmpty && _lng.text.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: _saving ? null : _pickCoordinate,
            icon: const Icon(Icons.location_on_outlined),
            label: Text(
              hasCoordinate
                  ? 'Đổi vị trí trên bản đồ'
                  : 'Chọn vị trí trên bản đồ',
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          if (hasCoordinate) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Vĩ độ ${_lat.text} • Kinh độ ${_lng.text}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Xóa vị trí',
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                          _lat.clear();
                          _lng.clear();
                        }),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ] else
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: Text(
                'Có thể để trống nếu chưa xác định được vị trí chính xác.',
                style: TextStyle(fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _pickCoordinate() async {
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    final initial = lat != null && lng != null
        ? LatLng(lat, lng)
        : const LatLng(16.0, 106.0);
    final selected = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => _CoordinatePickerPage(
          initial: initial,
          hasInitialSelection: lat != null && lng != null,
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _lat.text = selected.latitude.toStringAsFixed(7);
      _lng.text = selected.longitude.toStringAsFixed(7);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final latText = _lat.text.trim();
    final lngText = _lng.text.trim();
    if ((latText.isEmpty) != (lngText.isEmpty)) {
      _showValidationMessage('Vĩ độ và kinh độ phải được chọn cùng nhau.');
      return;
    }

    final lat = double.tryParse(latText);
    final lng = double.tryParse(lngText);
    if (lat != null && (lat < -90 || lat > 90)) {
      _showValidationMessage('Vĩ độ phải nằm trong khoảng -90 đến 90.');
      return;
    }
    if (lng != null && (lng < -180 || lng > 180)) {
      _showValidationMessage('Kinh độ phải nằm trong khoảng -180 đến 180.');
      return;
    }

    setState(() => _saving = true);

    final province = _provinces.firstWhere(
      (x) => x.maTinh == _selectedProvinceId,
    );
    final category = _categories.firstWhere(
      (x) => x.maDanhMuc == _selectedCategoryId,
    );
    final dto = DiaDanhDto(
      maDiaDanh: widget.item?.maDiaDanh ?? 0,
      tenDiaDanh: _name.text.trim(),
      maTinh: province.maTinh,
      maDanhMuc: category.maDanhMuc,
      tenTinh: province.tenTinh,
      tenDanhMuc: category.tenDanhMuc,
      diaChi: _address.text.trim(),
      moTaNgan: _short.text.trim(),
      moTaChiTiet: _detail.text.trim(),
      giaVe: double.tryParse(_price.text.trim()),
      gioMoCua: _hours.text.trim(),
      thoiDiemPhuHop: _season.text.trim(),
      kinhDo: lng,
      viDo: lat,
      diemTrungBinh: widget.item?.diemTrungBinh ?? 0,
      soLuotDanhGia: widget.item?.soLuotDanhGia ?? 0,
      soLuotYeuThich: widget.item?.soLuotYeuThich ?? 0,
      anhDaiDien: widget.item?.anhDaiDien ?? '',
      trangThai: widget.item?.trangThai ?? true,
    );

    try {
      DiaDanhDto savedDto;
      if (widget.item == null) {
        final id = await widget.service.createDiaDanh(dto);
        savedDto = dto.copyWith(maDiaDanh: id);
      } else {
        await widget.service.updateDiaDanh(dto);
        savedDto = dto;
      }
      debugPrint(
        'AdminLandmarkFormPage: save successful for id=${savedDto.maDiaDanh}',
      );
      if (mounted) {
        debugPrint('AdminLandmarkFormPage: popping with savedDto');
        Navigator.pop(context, savedDto);
      } else {
        debugPrint(
          'AdminLandmarkFormPage: not mounted after save, skipping pop',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), showCloseIcon: true),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showValidationMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), showCloseIcon: true));
  }
}

class _CoordinatePickerPage extends StatefulWidget {
  const _CoordinatePickerPage({
    required this.initial,
    required this.hasInitialSelection,
  });

  final LatLng initial;
  final bool hasInitialSelection;

  @override
  State<_CoordinatePickerPage> createState() => _CoordinatePickerPageState();
}

class _CoordinatePickerPageState extends State<_CoordinatePickerPage> {
  late LatLng? _selected = widget.hasInitialSelection ? widget.initial : null;

  @override
  Widget build(BuildContext context) {
    final isVietnamOverview =
        widget.initial.latitude == 16.0 && widget.initial.longitude == 106.0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chọn vị trí'),
        actions: [
          TextButton(
            onPressed: _selected == null
                ? null
                : () => Navigator.pop(context, _selected),
            child: const Text('Xong'),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: widget.initial,
              initialZoom: isVietnamOverview ? 5.3 : 15,
              onTap: (_, point) => setState(() => _selected = point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.dia_danh_vietnam',
                maxZoom: 19,
              ),
              MarkerLayer(
                markers: _selected == null
                    ? const []
                    : [
                        Marker(
                          point: _selected!,
                          width: 48,
                          height: 48,
                          child: const Icon(
                            Icons.location_pin,
                            color: Colors.redAccent,
                            size: 44,
                          ),
                        ),
                      ],
              ),
            ],
          ),
          Positioned(
            left: 12,
            right: 12,
            top: 12,
            child: Material(
              color: Theme.of(context).colorScheme.surface.withOpacity(0.94),
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Di chuyển bản đồ và chạm đúng vị trí để đặt ghim.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(12),
        child: FilledButton.icon(
          onPressed: _selected == null
              ? null
              : () => Navigator.pop(context, _selected),
          icon: const Icon(Icons.check),
          label: const Text('Dùng vị trí này'),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 36, color: Colors.redAccent),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            FilledButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        ),
      ),
    );
  }
}
