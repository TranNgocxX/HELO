import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import 'package:ngoctran/core/routing/app_routes.dart';
import 'package:ngoctran/features/bookings/domain/usecases/create_booking_usecase.dart';
import 'package:ngoctran/features/bookings/data/repositories/booking_repository_impl.dart';
import 'package:ngoctran/features/bookings/data/datasources/booking_remote_datasource.dart';
import 'package:ngoctran/features/bookings/data/models/booking_model.dart';
import 'package:ngoctran/features/rooms/data/models/room_model.dart';

class BookingPage extends StatefulWidget {
  final RoomModel room;
  const BookingPage({super.key, required this.room});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime? _checkInDate;
  DateTime? _checkOutDate;

  String? _payment;
  bool _loading = false;

  late final CreateBooking _createBooking;

  @override
  void initState() {
    super.initState();
    _createBooking = CreateBooking(
      BookingRepositoryImpl(BookingRemoteDataSource()),
    );
  }

  double _calculateTotalPrice() {
    if (_checkInDate == null || _checkOutDate == null) return 0;
    final days = _checkOutDate!.difference(_checkInDate!).inDays;
    return (days > 0 ? days : 1) * widget.room.giaPhong;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // ================= DATE PICKER =================
  Future<void> _pickCheckIn() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() {
        _checkInDate = picked;
        _checkOutDate = null;
      });
    }
  }

  Future<void> _pickCheckOut() async {
    if (_checkInDate == null) return;

    final picked = await showDatePicker(
      context: context,
      initialDate: _checkInDate!.add(const Duration(days: 1)),
      firstDate: _checkInDate!.add(const Duration(days: 1)),
      lastDate: _checkInDate!.add(const Duration(days: 7)),
    );

    if (picked != null) {
      setState(() => _checkOutDate = picked);
    }
  }

  // ================= VALIDATION =================

  String? validateCheckIn() {
    if (_checkInDate == null) {
      return 'Vui lòng chọn ngày nhận phòng';
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
if (_checkInDate!.isBefore(today)) {
      return 'Ngày nhận phòng phải từ hôm nay trở đi';
    }
    if (_checkInDate!.isAfter(today.add(const Duration(days: 30)))) {
      return 'Ngày nhận phòng không được vượt quá 30 ngày';
    }
    return null;
  }

  String? validateCheckOut() {
    if (_checkOutDate == null) {
      return 'Vui lòng chọn ngày trả phòng';
    }
    if (!_checkOutDate!.isAfter(_checkInDate!)) {
      return 'Ngày trả phòng phải sau ngày nhận phòng';
    }
    if (_checkOutDate!.difference(_checkInDate!).inDays > 7) {
      return 'Số ngày đặt phòng tối đa là 7 ngày';
    }
    return null;
  }

  String? validateName(String? v) {
    if (v == null || v.trim().isEmpty) {
      return 'Vui lòng nhập họ và tên';
    }
    if (v.trim().length < 2) {
      return 'Tối thiểu 2 ký tự';
    }
    if (!RegExp(r'^[a-zA-ZÀ-ỹ\s]+$').hasMatch(v)) {
      return 'Không chứa số hoặc ký tự đặc biệt';
    }
    return null;
  }

  String? validateEmail(String? v) {
    if (v == null || v.isEmpty) {
      return 'Vui lòng nhập email';
    }
    if (!RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$').hasMatch(v)) {
      return 'Email không hợp lệ';
    }
    return null;
  }

  String? validatePhone(String? v) {
    if (v == null || v.isEmpty) {
      return 'Vui lòng nhập số điện thoại';
    }
    if (!RegExp(r'^0\d{9}$').hasMatch(v)) {
      return 'SĐT gồm 10 số, bắt đầu bằng 0';
    }
    return null;
  }

  String? validateNote(String? v) {
    if (v != null && v.length > 300) {
      return 'Tối đa 300 ký tự';
    }
    return null;
  }

  String? validatePayment(String? v) {
    const allow = ['Ví điện tử', 'Thẻ'];
    if (v == null || !allow.contains(v)) {
      return 'Vui lòng chọn phương thức thanh toán';
    }
    return null;
  }

  // ================= SUBMIT =================
  Future<void> _submit() async {
    final checkInError = validateCheckIn();
    final checkOutError = validateCheckOut();

    if (checkInError != null || checkOutError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(checkInError ?? checkOutError!)));
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _loading = true);

    final booking = BookingModel(
      id: '',
      userId: user.uid,
      roomId: widget.room.id,
      roomType: widget.room.loaiPhong,
      roomNumber: widget.room.tenPhong,
      price: widget.room.giaPhong,
      name: _nameController.text,
      phone: _phoneController.text,
      payment: _payment!,
      createdAt: DateTime.now(),
    );

    await _createBooking.call(booking);

    if (!mounted) return;
    setState(() => _loading = false);
    context.go(AppRoutes.home);
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Xác nhận đặt phòng')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    _dateField('Check-in', _checkInDate, _pickCheckIn),
                    _dateField('Check-out', _checkOutDate, _pickCheckOut),

                    if (_checkInDate != null && _checkOutDate != null)
                      _paymentInfo(),

                    _field('Họ và tên', _nameController, validateName),
                    _field('Email', _emailController, validateEmail),
                    _field('Số điện thoại', _phoneController, validatePhone),

                    TextFormField(
                      controller: _noteController,
                      maxLines: 3,
                      decoration: _dec('Ghi chú'),
                      validator: validateNote,
                    ),

                    DropdownButtonFormField<String>(
                      decoration: _dec('Thanh toán'),
                      items: ['Ví điện tử', 'Thẻ', 'Cổng thanh toán']
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                      validator: validatePayment,
                      onChanged: (v) => _payment = v,
                    ),

                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _submit,
                      child: const Text('XÁC NHẬN'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _paymentInfo() {
    final nights = _checkOutDate!.difference(_checkInDate!).inDays;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thông tin thanh toán',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _row('Số đêm', '$nights đêm'),
          _row('Giá / đêm', '${widget.room.giaPhong} VNĐ'),
          const Divider(),
          _row(
            'TỔNG TIỀN',
            '${_calculateTotalPrice()} VNĐ',
            bold: true,
            color: Colors.red,
          ),
        ],
      ),
    );
  }

  Widget _row(String l, String r, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l),
          Text(
            r,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ================= HELPER =================
  Widget _field(
    String label,
    TextEditingController c,
    String? Function(String?) validator,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        decoration: _dec(label),
        validator: validator,
      ),
    );
  }

  Widget _dateField(String label, DateTime? date, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: InputDecorator(
          decoration: _dec(label),
          child: Text(
            date == null
                ? 'Chưa chọn'
                : '${date.day}/${date.month}/${date.year}',
          ),
        ),
      ),
    );
  }

  InputDecoration _dec(String label) => InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}