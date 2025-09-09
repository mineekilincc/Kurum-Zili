import 'package:flutter/material.dart';
import '../controllers/veliekle_controller.dart';
import '../model/school_model.dart';

class VelieklePage extends StatefulWidget {
  final List<Schools> allowedSchools;

  const VelieklePage({
    super.key,
    required this.allowedSchools,
  });

  @override
  State<VelieklePage> createState() => _VelieklePageState();
}

class _VelieklePageState extends State<VelieklePage> {
  late final VeliEkleController _controller;
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = VeliEkleController();
    _controller.selectedRole = 'Veli';
    _controller.passwordController.text = "123456";

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _controller.setAllowedSchools(widget.allowedSchools);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final errorMessage = await _controller.addUser();

    if (!mounted) return;

    if (errorMessage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kullanıcı ve öğrenci başarıyla eklendi!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
      );
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Veli Ekle", style: TextStyle(color: Colors.white)),
        backgroundColor: const Color.fromARGB(255, 13, 22, 74),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildVeliFields(),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 13, 22, 74),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3,
                        ),
                      )
                    : const Text("Veli Ekle", style: TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVeliFields() {
    return Column(
      children: [
        _schoolDropdown(),
        const SizedBox(height: 12),
        _textField(_controller.nameController, 'Veli Adı Soyadı'),
        const SizedBox(height: 12),
        _phoneField(_controller.phoneController, 'Veli Telefon Numarası'),
        const SizedBox(height: 12),
        _textField(
          _controller.passwordController,
          'Veli Şifre',
          allowNumbers: true,
        ),
        const SizedBox(height: 12),
        _textField(
          _controller.studentNameController,
          'Öğrenci Adı Soyadı',
          isRequired: true,
        ),
        const SizedBox(height: 12),
        _studentClassDropdown(),
      ],
    );
  }

  Widget _studentClassDropdown() {
    final classOptions = _controller.classNames;
    final selectedValue =
        classOptions.contains(_controller.studentClassController.text)
            ? _controller.studentClassController.text
            : null;

    return DropdownButtonFormField<String>(
      decoration: const InputDecoration(
        labelText: 'Öğrenci Sınıfı *',
        suffixText: ' *',
      ),
      value: selectedValue,
      items: _controller.classNames.map((className) {
        return DropdownMenuItem<String>(
          value: className,
          child: Text(className),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _controller.studentClassController.text = value;
          });
        }
      },
      validator: (value) =>
          value == null || value.isEmpty ? 'Lütfen bir sınıf seçin' : null,
    );
  }

  Widget _schoolDropdown() {
    return DropdownButtonFormField<Schools>(
      decoration: const InputDecoration(labelText: 'Okul Seçimi'),
      value: _controller.selectedSchool,
      items: _controller.allowedSchools.map((school) {
        return DropdownMenuItem(value: school, child: Text(school.schoolName));
      }).toList(),
      onChanged: (value) async {
        await _controller.onSchoolSelected(value);
        setState(() {});
      },
      validator: (value) => value == null ? 'Lütfen bir okul seçin' : null,
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    bool allowNumbers = false,
    bool isRequired = false,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        suffixText: isRequired ? ' *' : '',
      ),
      textCapitalization: TextCapitalization.words,
      validator: (value) {
        if (isRequired && (value == null || value.isEmpty)) {
          return "$label boş olamaz";
        }
        if (allowNumbers) {
          if (value == null || value.isEmpty) return "$label boş olamaz";
          return null;
        } else {
          return _controller.textValidator(value, label);
        }
      },
    );
  }

  Widget _phoneField(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.number,
      maxLength: 10,
      validator: (value) {
        if (value == null || value.isEmpty) return "$label boş olamaz.";
        final regex = RegExp(r'^[0-9]{10}$');
        if (!regex.hasMatch(value)) {
          return "Geçerli bir telefon numarası girin (10 haneli).";
        }
        return null;
      },
    );
  }
}
