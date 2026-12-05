import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/backend.dart';
import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';

class AddEditCarScreen extends StatefulWidget {
  final Map<String, dynamic>? car;
  const AddEditCarScreen({super.key, this.car});

  @override
  State<AddEditCarScreen> createState() => _AddEditCarScreenState();
}

class _AddEditCarScreenState extends State<AddEditCarScreen> {
  final _formKey = GlobalKey<FormState>();
  final _brandController = TextEditingController();
  final _yearController = TextEditingController();
  final _plateController = TextEditingController();
  final _kmController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  String? _imageData;

  bool get isEdit => widget.car != null;

  @override
  void initState() {
    super.initState();
    if (widget.car != null) {
      _brandController.text = '${widget.car!['brand']}';
      _yearController.text = '${widget.car!['year']}';
      _plateController.text = '${widget.car!['plate']}';
      _kmController.text = '${widget.car!['km']}';
      _imageData = widget.car!['imageData']?.toString();
    }
  }

  @override
  void dispose() {
    _brandController.dispose();
    _yearController.dispose();
    _plateController.dispose();
    _kmController.dispose();
    super.dispose();
  }

  // shortcut: الصورة بتتخزن base64 جوه صف العربية، كافي للعدد الصغير الحالي؛
  // لو الصور كترت ننقلها Storage.
  Future<void> _pickImage() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 45,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (bytes.length > 300 * 1024) {
        if (!mounted) return;
        _showMessage('الصورة كبيرة، اختار صورة أصغر');
        return;
      }

      if (!mounted) return;
      setState(() {
        _imageData = base64Encode(bytes);
      });
    } catch (_) {
      if (!mounted) return;
      _showMessage('تعذر فتح الصور، حاول تاني');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final brand = _brandController.text.trim();
    // استخدمنا ! بعد المتغير لأننا واثقين إن الـ validator اتأكد إنها أرقام صحيحة
    final year = int.parse(_yearController.text.trim());
    final plate = _plateController.text.trim();
    final km = int.parse(_kmController.text.trim());

    if (!isEdit) {
      final Map<String, dynamic> newCar = <String, dynamic>{
        // الوقت بالمللي ثانية بيمنع تكرار المعرّف بين جهازين
        'id': DateTime.now().millisecondsSinceEpoch,
        'ownerPhone': MockData.currentUser?['phone'],
        'brand': brand,
        'year': year,
        'plate': plate,
        'km': km,
        'imageData': _imageData,
      };

      try {
        await Backend.saveCar(newCar);
      } catch (error) {
        if (!mounted) return;
        _showMessage(backendErrorMessage(error));
        return;
      }

      MockData.mockCars.add(newCar);
    } else {
      final Map<String, dynamic> updated = <String, dynamic>{
        ...widget.car!,
        'brand': brand,
        'year': year,
        'plate': plate,
        'km': km,
        'imageData': _imageData,
      };

      try {
        await Backend.saveCar(updated);
      } catch (error) {
        if (!mounted) return;
        _showMessage(backendErrorMessage(error));
        return;
      }

      widget.car!.addAll(updated);
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(isEdit ? 'تعديل عربية' : 'إضافة عربية', style: AppText.screenTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppMetrics.gutter),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    height: 170,
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryAction),
                    ),
                    child: _imageData == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_a_photo_outlined, color: AppColors.primaryAction, size: 36),
                              const SizedBox(height: 8),
                              Text('أضف صورة العربية', style: AppText.body),
                            ],
                          )
                        : Image.memory(base64Decode(_imageData!), fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _imageData == null ? 'اضغط لاختيار صورة من المعرض' : 'اضغط على الصورة لتغييرها',
                  style: AppText.body.copyWith(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                Text('الماركة', style: AppText.body.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _brandController,
                  decoration: InputDecoration(
                    hintText: 'مثال: تويوتا كورولا',
                    filled: true,
                    fillColor: AppColors.cardBackground,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'مطلوب' : null,
                ),
                
                const SizedBox(height: 16),
                
                Text('سنة الصنع', style: AppText.body.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _yearController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: 'مثال: 2022',
                    filled: true,
                    fillColor: AppColors.cardBackground,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                  validator: (val) {
                    final year = int.tryParse(val?.trim() ?? '');
                    if (year == null) return 'اكتب السنة بالأرقام';
                    if (year < 1950 || year > DateTime.now().year + 1) return 'سنة غير منطقية';
                    return null;
                  },
                ),

                const SizedBox(height: 16),
                
                Text('رقم اللوحة', style: AppText.body.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _plateController,
                  decoration: InputDecoration(
                    hintText: 'مثال: أ ب ج 1234',
                    filled: true,
                    fillColor: AppColors.cardBackground,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'مطلوب' : null,
                ),

                const SizedBox(height: 16),
                
                Text('الكيلومترات', style: AppText.body.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _kmController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: 'مثال: 45000',
                    filled: true,
                    fillColor: AppColors.cardBackground,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                  validator: (val) {
                    final km = int.tryParse(val?.trim() ?? '');
                    if (km == null) return 'اكتب الكيلومترات بالأرقام';
                    if (km < 0) return 'لا يمكن إدخال رقم سالب';
                    return null;
                  },
                ),

                const SizedBox(height: 40),

                SizedBox(
                  width: double.infinity,
                  height: AppMetrics.buttonHeight,
                  child: ElevatedButton(
                    onPressed: _save,
                    child: const Text('حفظ'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}