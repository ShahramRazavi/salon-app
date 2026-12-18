import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

const String baseUrl = 'http://localhost:59284';

String formatPrice(dynamic p) {
  final num v = p is num ? p : 0;
  final str = v.toStringAsFixed(0);
  final buf = StringBuffer();
  for (int i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) buf.write(',');
    buf.write(str[i]);
  }
  return buf.toString();
}

String toPersianNum(dynamic n) {
  const p = ['۰','۱','۲','۳','۴','۵','۶','۷','۸','۹'];
  final s = n.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final c = s[i];
    if (c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57) {
      buf.write(p[int.parse(c)]);
    } else {
      buf.write(c);
    }
  }
  return buf.toString();
}

String formatRating(double rating) {
  String s;
  if (rating == rating.roundToDouble()) {
    s = rating.toStringAsFixed(0);
  } else {
    s = rating.toStringAsFixed(1);
  }
  return toPersianNum(s.replaceAll('.', '٫'));
}

List<int> gregorianToJalali(int gy, int gm, int gd) {
  const g_d_m = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
  int jy;
  if (gy > 1600) {
    jy = 979;
    gy -= 1600;
  } else {
    jy = 0;
    gy -= 621;
  }
  int gy2 = (gm > 2) ? (gy + 1) : gy;
  int days = (365 * gy) + ((gy2 + 3) ~/ 4) - ((gy2 + 99) ~/ 100) + ((gy2 + 399) ~/ 400) - 80 + gd + g_d_m[gm - 1];
  jy += 33 * (days ~/ 12053);
  days %= 12053;
  jy += 4 * (days ~/ 1461);
  days %= 1461;
  if (days > 365) {
    jy += (days - 1) ~/ 365;
    days = (days - 1) % 365;
  }
  int jm, jd;
  if (days < 186) {
    jm = 1 + (days ~/ 31);
    jd = 1 + (days % 31);
  } else {
    jm = 7 + ((days - 186) ~/ 30);
    jd = 1 + ((days - 186) % 30);
  }
  return [jy, jm, jd];
}

String persianDayName(int weekday) {
  const names = {1:'دوشنبه',2:'سه‌شنبه',3:'چهارشنبه',4:'پنجشنبه',5:'جمعه',6:'شنبه',7:'یکشنبه'};
  return names[weekday] ?? '';
}

String persianDateShort(DateTime d) {
  final j = gregorianToJalali(d.year, d.month, d.day);
  const monthNames = [
    'فروردین','اردیبهشت','خرداد','تیر','مرداد','شهریور',
    'مهر','آبان','آذر','دی','بهمن','اسفند'
  ];
  return '${toPersianNum(j[2])} ${monthNames[j[1] - 1]}';
}

String persianDateFull(DateTime d) {
  final j = gregorianToJalali(d.year, d.month, d.day);
  const monthNames = [
    'فروردین','اردیبهشت','خرداد','تیر','مرداد','شهریور',
    'مهر','آبان','آذر','دی','بهمن','اسفند'
  ];
  return '${persianDayName(d.weekday)} ${toPersianNum(j[2])} ${monthNames[j[1] - 1]} ${toPersianNum(j[0])}';
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'نوبت‌یار',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8E44AD)),
      ),
      builder: (context, child) {
        return Directionality(textDirection: TextDirection.rtl, child: child!);
      },
      home: const LoginScreen(),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone': _phoneController.text.trim(),
          'password': _passwordController.text,
        }),
      );
if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SalonsScreen(
              token: data['token'] as String,
              userName: data['user']['name'] as String,
            ),
          ),
        );
        return;
      } else {
        setState(() => _error = 'شماره موبایل یا رمز عبور اشتباه است');
      }
    } catch (e) {
      setState(() => _error = 'خطا در ارتباط با سرور. مطمئن شوید سرور روشن است.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🌸 نوبت‌یار',
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF8E44AD))),
                  const SizedBox(height: 8),
                  const Text('ورود به حساب کاربری', style: TextStyle(fontSize: 15, color: Colors.grey)),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'شماره موبایل',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.phone),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'رمز عبور',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(_error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8E44AD),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _loading
                          ? const SizedBox(height: 24, width: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('ورود', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}

class SalonsScreen extends StatefulWidget {
  final String token;
  final String userName;

  const SalonsScreen({super.key, required this.token, required this.userName});

  @override
  State<SalonsScreen> createState() => _SalonsScreenState();
}

class _SalonsScreenState extends State<SalonsScreen> {
  List<dynamic> _salons = [];
  bool _loading = true;
  String? _error;
@override
  void initState() {
    super.initState();
    _loadSalons();
  }

  Future<void> _loadSalons() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await http.get(Uri.parse('$baseUrl/api/mobile/salons'));
      if (response.statusCode == 200) {
        setState(() => _salons = jsonDecode(response.body));
      } else {
        setState(() => _error = 'خطا در دریافت لیست');
      }
    } catch (e) {
      setState(() => _error = 'خطا در ارتباط با سرور');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _logout() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF8E44AD),
        foregroundColor: Colors.white,
        title: const Text('آرایشگاه‌ها'),
        actions: [
          IconButton(
            icon: const Icon(Icons.event_note),
            tooltip: 'نوبت‌های من',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MyAppointmentsScreen(token: widget.token),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'خروج',
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('خروج'),
                  content: const Text('آیا می‌خواهید از حساب کاربری خارج شوید؟'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('خیر')),
                    TextButton(onPressed: () {
                      Navigator.pop(context);
                      _logout();
                    }, child: const Text('بله')),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: const Color(0xFF8E44AD).withOpacity(0.05),
            child: Row(
              children: [
                const Icon(Icons.person, color: Color(0xFF8E44AD), size: 20),
                const SizedBox(width: 8),
                Text('سلام، ${widget.userName} 👋',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, style: const TextStyle(color: Colors.red)),
                            const SizedBox(height: 12),
                            ElevatedButton(onPressed: _loadSalons, child: const Text('تلاش مجدد')),
                          ],
                        ),
                      )
                    : _salons.isEmpty
                        ? const Center(child: Text('هیچ آرایشگاهی یافت نشد'))
                        : RefreshIndicator(
                            onRefresh: _loadSalons,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _salons.length,
                              itemBuilder: (context, index) {
                                final salon = _salons[index];
final rating = (salon['rating'] ?? 0).toDouble();
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.all(16),
                                    title: Text((salon['name'] ?? '').toString(),
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        if (salon['city'] != null && salon['city'].toString().isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text('📍 ${salon['city']}'),
                                        ],
                                        const SizedBox(height: 4),
                                        Text(
                                          rating > 0 ? '⭐️ ${formatRating(rating)} از ۵' : 'بدون امتیاز',
                                          style: TextStyle(
                                            color: rating > 0 ? Colors.amber[800] : Colors.grey,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: const Icon(Icons.arrow_forward_ios,
                                        color: Color(0xFF8E44AD), size: 18),
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => SalonServicesScreen(
                                            salon: salon,
                                            token: widget.token,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class MyAppointmentsScreen extends StatefulWidget {
  final String token;
  const MyAppointmentsScreen({super.key, required this.token});

  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
  List<dynamic> _appointments = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  Future<void> _loadAppointments() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/mobile/customer/appointments'),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );
      if (response.statusCode == 200) {
        setState(() => _appointments = jsonDecode(response.body));
      } else if (response.statusCode == 401) {
        setState(() => _error = 'لطفاً دوباره وارد شوید');
      } else {
        setState(() => _error = 'خطا در دریافت نوبت‌ها');
      }
    } catch (e) {
      setState(() => _error = 'خطا در ارتباط با سرور');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
Future<void> _cancelAppointment(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('لغو نوبت'),
        content: const Text('آیا از لغو این نوبت مطمئن هستید؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('خیر')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('بله')),
        ],
      ),
    );
    if (ok != true) return;

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/mobile/customer/appointments/$id/cancel'),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );
      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('نوبت لغو شد')),
        );
        _loadAppointments();
      } else {
        if (!mounted) return;
        String msg = response.body.isNotEmpty ? response.body : 'خطا در لغو';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('خطا در ارتباط با سرور')),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'لغو‌شده':
        return Colors.red;
      case 'انجام شده':
        return Colors.green;
      case 'عدم حضور':
        return Colors.orange;
      default:
        return const Color(0xFF8E44AD);
    }
  }

  String _statusLabel(String status) {
    if (status == 'ثبت‌شده') return 'فعال / در انتظار';
    return status;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF8E44AD),
        foregroundColor: Colors.white,
        title: const Text('نوبت‌های من'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadAppointments, child: const Text('تلاش مجدد')),
                    ],
                  ),
                )
              : _appointments.isEmpty
                  ? const Center(child: Text('شما هنوز هیچ نوبتی ثبت نکرده‌اید'))
                  : RefreshIndicator(
                      onRefresh: _loadAppointments,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _appointments.length,
                        itemBuilder: (context, index) {
                          final a = _appointments[index];
                          final dt = DateTime.tryParse(a['startTime'] ?? '') ?? DateTime.now();
                          final status = (a['status'] ?? '').toString();
                          final canCancel = a['canCancel'] == true;
                          final salonName = (a['salonName'] ?? '').toString();
                          final serviceTitle = (a['serviceTitle'] ?? '').toString();
                          final stylistName = (a['stylistName'] ?? '').toString();

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(salonName,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _statusColor(status).withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          _statusLabel(status),
                                          style: TextStyle(
                                            color: _statusColor(status),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text('✂️ خدمت: $serviceTitle'),
                                  const SizedBox(height: 4),
                                  Text('💇‍♀️ آرایشگر: $stylistName'),
                                  const SizedBox(height: 4),
                                  Text('📅 ${persianDateFull(dt)} - ساعت ${toPersianNum(dt.hour.toString().padLeft(2, '0'))}:${toPersianNum(dt.minute.toString().padLeft(2, '0'))}'),
                                  if (canCancel) ...[
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed: () => _cancelAppointment(a['id']),
                                        icon: const Icon(Icons.cancel, color: Colors.red),
                                        label: const Text('لغو نوبت', style: TextStyle(color: Colors.red)),
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(color: Colors.red),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        ),
                                      ),
                                    ),
                                  ] else if (status == 'ثبت‌شده' && dt.isAfter(DateTime.now())) ...[
                                    const SizedBox(height: 8),
                                    const Text(
                                      'مهلت لغو آنلاین به پایان رسیده است.',
                                      style: TextStyle(color: Colors.red, fontSize: 12),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class SalonServicesScreen extends StatefulWidget {
  final dynamic salon;
  final String token;

  const SalonServicesScreen({super.key, required this.salon, required this.token});

  @override
  State<SalonServicesScreen> createState() => _SalonServicesScreenState();
}
class _SalonServicesScreenState extends State<SalonServicesScreen> {
  List<dynamic> _services = [];
  double _avgRating = 0;
  int _reviewCount = 0;
  List<dynamic> _reviews = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final respServices =
          await http.get(Uri.parse('$baseUrl/api/mobile/salons/${widget.salon['id']}/services'));
      final respDetails =
          await http.get(Uri.parse('$baseUrl/api/mobile/salons/${widget.salon['id']}/details'));

      if (respServices.statusCode == 200 && respDetails.statusCode == 200) {
        final data = jsonDecode(respServices.body);
        final details = jsonDecode(respDetails.body);
        setState(() {
          _services = data['services'] ?? [];
          _avgRating = (details['averageRating'] ?? 0).toDouble();
          _reviewCount = (details['reviewCount'] ?? 0) as int;
          _reviews = details['reviews'] ?? [];
        });
      } else {
        setState(() => _error = 'خطا در دریافت اطلاعات');
      }
    } catch (e) {
      setState(() => _error = 'خطا در ارتباط با سرور');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _buildStars(int rating, {double size = 16}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return Icon(
          i < rating ? Icons.star : Icons.star_border,
          color: Colors.amber,
          size: size,
        );
      }),
    );
  }

  Future<void> _showReviewDialog() async {
    int selectedRating = 5;
    final commentController = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (sbContext, setStateDialog) {
            return AlertDialog(
              title: const Text('ثبت نظر'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('امتیاز خود را انتخاب کنید:'),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (i) {
                        return IconButton(
                          icon: Icon(
                            i < selectedRating ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                            size: 36,
                          ),
                          onPressed: submitting ? null : () {
                            setStateDialog(() {
                              selectedRating = i + 1;
                            });
                          },
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: commentController,
                      maxLines: 3,
                      enabled: !submitting,
                      decoration: const InputDecoration(
                        labelText: 'نظر شما (اختیاری)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: submitting ? null : () => Navigator.pop(dialogContext),
                  child: const Text('انصراف'),
                ),
                ElevatedButton(
                  onPressed: submitting ? null : () async {
setStateDialog(() => submitting = true);
                    try {
                      final response = await http.post(
                        Uri.parse('$baseUrl/api/mobile/salons/${widget.salon['id']}/review'),
                        headers: {
                          'Content-Type': 'application/json',
                          'Authorization': 'Bearer ${widget.token}',
                        },
                        body: jsonEncode({
                          'rating': selectedRating,
                          'comment': commentController.text.trim(),
                        }),
                      );

                      if (response.statusCode == 200) {
                        Navigator.pop(dialogContext);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('نظر شما با موفقیت ثبت شد')),
                          );
                          _loadAll();
                        }
                      } else {
                        String msg = 'خطا در ثبت نظر';
                        try {
                          final decoded = jsonDecode(response.body);
                          if (decoded is String) {
                            msg = decoded;
                          } else if (decoded is Map && decoded['message'] != null) {
                            msg = decoded['message'].toString();
                          } else if (decoded is Map && decoded['title'] != null) {
                            msg = decoded['title'].toString();
                          }
                        } catch (_) {
                          if (response.body.isNotEmpty) msg = response.body;
                        }
                        if (mounted) {
                          setStateDialog(() => submitting = false);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                        }
                      }
                    } catch (e) {
                      if (mounted) {
                        setStateDialog(() => submitting = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('خطا در ارتباط با سرور')),
                        );
                      }
                    }
                  },
                  child: submitting
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('ثبت'),
                ),
              ],
            );
          },
        );
      },
    );

    commentController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF8E44AD),
        foregroundColor: Colors.white,
        title: Text((widget.salon['name'] ?? '').toString()),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadAll, child: const Text('تلاش مجدد')),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_reviewCount > 0)
                      Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.star, color: Colors.amber, size: 32),
                              const SizedBox(width: 8),
                              Text(
                                '${formatRating(_avgRating)} از ۵',
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFFD97706)),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '(${toPersianNum(_reviewCount)} نظر)',
                                style: const TextStyle(fontSize: 14, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ),

                    const SizedBox(height: 16),
                    const Text('💇 خدمات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),

                    if (_services.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: Text('هنوز خدمتی ثبت نشده است')),
                      )
                    else
                      ..._services.map((service) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(12),
                            title: Text((service['title'] ?? '').toString(),
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('⏱️ ${toPersianNum(service['durationMinutes'] ?? 0)} دقیقه'),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${formatPrice(service['price'])} تومان',
                                  style: const TextStyle(
                                    color: Color(0xFF8E44AD),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Icon(Icons.arrow_forward_ios, color: Color(0xFF8E44AD), size: 14),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => StylistsScreen(
                                    salon: widget.salon,
                                    service: service,
                                    token: widget.token,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      }).toList(),

                    const SizedBox(height: 20),
                    const Text('⭐️ نظرات مشتریان', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
if (_reviews.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: Text('هنوز نظری ثبت نشده است')),
                      )
                    else
                      ..._reviews.map((r) {
                        final dt = DateTime.tryParse(r['createdAt'] ?? '') ?? DateTime.now();
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      (r['customerName'] ?? '').toString(),
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      persianDateShort(dt),
                                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                _buildStars((r['rating'] ?? 0) as int),
                                if ((r['comment'] ?? '').toString().isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text((r['comment'] ?? '').toString()),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(),

                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _showReviewDialog,
                        icon: const Icon(Icons.rate_review, color: Color(0xFF8E44AD)),
                        label: const Text('ثبت نظر', style: TextStyle(color: Color(0xFF8E44AD), fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.all(14),
                          side: const BorderSide(color: Color(0xFF8E44AD)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'فقط مشتریانی که قبلاً از این آرایشگاه نوبت گرفته‌اند می‌توانند نظر ثبت کنند.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
    );
  }
}

class StylistsScreen extends StatefulWidget {
  final dynamic salon;
  final dynamic service;
  final String token;

  const StylistsScreen({super.key, required this.salon, required this.service, required this.token});

  @override
  State<StylistsScreen> createState() => _StylistsScreenState();
}

class _StylistsScreenState extends State<StylistsScreen> {
  List<dynamic> _stylists = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStylists();
  }
Future<void> _loadStylists() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await http.get(Uri.parse(
          '$baseUrl/api/mobile/salons/${widget.salon['id']}/services/${widget.service['id']}/stylists'));
      if (response.statusCode == 200) {
        setState(() => _stylists = jsonDecode(response.body));
      } else {
        setState(() => _error = 'خطا در دریافت آرایشگران');
      }
    } catch (e) {
      setState(() => _error = 'خطا در ارتباط با سرور');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF8E44AD),
        foregroundColor: Colors.white,
        title: Text((widget.service['title'] ?? '').toString()),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadStylists, child: const Text('تلاش مجدد')),
                    ],
                  ),
                )
              : _stylists.isEmpty
                  ? const Center(child: Text('برای این خدمت آرایشگری یافت نشد'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _stylists.length,
                      itemBuilder: (context, index) {
                        final stylist = _stylists[index];
                        final name = (stylist['fullName'] ?? '').toString();
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFF8E44AD),
                              child: Text(
                                name.isNotEmpty ? name[0] : '?',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ),
                            title: Text(name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            subtitle: Text('🕒 ${toPersianNum(stylist['workStartTime'])} تا ${toPersianNum(stylist['workEndTime'])}'),
                            trailing: const Icon(Icons.arrow_forward_ios,
                                color: Color(0xFF8E44AD), size: 18),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BookingScreen(
                                    salon: widget.salon,
                                    service: widget.service,
                                    stylist: stylist,
                                    token: widget.token,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
    );
  }
}

class BookingScreen extends StatefulWidget {
  final dynamic salon;
  final dynamic service;
  final dynamic stylist;
  final String token;

  const BookingScreen({
    super.key,
    required this.salon,
    required this.service,
    required this.stylist,
    required this.token,
  });
@override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  List<dynamic> _slots = [];
  bool _loading = false;
  String? _error;
  String? _selectedDate;
  String? _selectedTime;
  String? _selectedTimeLabel;
  String? _persianDate;
  bool _booking = false;
  bool _showSlots = false;

  List<DateTime> _getNextDays() {
    int days = 14;
    final adv = widget.salon['advanceBookingDays'];
    if (adv is int && adv > 0) days = adv;
    else if (adv is num && adv > 0) days = adv.toInt();

    final today = DateTime.now();
    final list = <DateTime>[];
    for (int i = 1; i <= days; i++) {
      list.add(DateTime(today.year, today.month, today.day + i));
    }
    return list;
  }

  String _formatDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadSlots(DateTime date) async {
    final ds = _formatDate(date);
    setState(() {
      _selectedDate = ds;
      _selectedTime = null;
      _selectedTimeLabel = null;
      _loading = true;
      _error = null;
      _showSlots = true;
    });

    try {
      final url = '$baseUrl/api/mobile/salons/${widget.salon['id']}/slots?stylistId=${widget.stylist['id']}&serviceId=${widget.service['id']}&date=$ds';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _slots = data['slots'] ?? [];
          _persianDate = data['persianDate'];
        });
      } else {
        setState(() => _error = 'خطا در دریافت ساعت‌های خالی');
      }
    } catch (e) {
      setState(() => _error = 'خطا در ارتباط با سرور');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _book() async {
    if (_selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لطفاً یک ساعت انتخاب کنید')),
      );
      return;
    }
    setState(() => _booking = true);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/mobile/salons/${widget.salon['id']}/book'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'stylistId': widget.stylist['id'],
          'serviceId': widget.service['id'],
          'startTime': _selectedTime,
        }),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('✅ نوبت ثبت شد'),
            content: Text(
              'نوبت شما برای ${widget.service['title']} با ${widget.stylist['fullName']} در ${widget.salon['name']} با موفقیت ثبت شد.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
                child: const Text('باشه'),
              ),
            ],
          ),
        );
      } else {
        String msg = 'خطا در ثبت نوبت';
        if (response.body.isNotEmpty) msg = response.body;
        setState(() => _error = msg);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('خطا در ارتباط با سرور')),
      );
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
final days = _getNextDays();
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF8E44AD),
        foregroundColor: Colors.white,
        title: const Text('نوبت‌گیری'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('آرایشگاه: ${widget.salon['name']}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('خدمت: ${widget.service['title']}'),
                    const SizedBox(height: 4),
                    Text('آرایشگر: ${widget.stylist['fullName']}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('روز را انتخاب کنید (تا ${toPersianNum(days.length)} روز آینده):',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: days.map((d) {
                final ds = _formatDate(d);
                final isSelected = _selectedDate == ds;
                return InkWell(
                  onTap: () => _loadSlots(d),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF8E44AD) : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF8E44AD)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          persianDayName(d.weekday),
                          style: TextStyle(
                            color: isSelected ? Colors.white : const Color(0xFF8E44AD),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          persianDateShort(d),
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.grey[700],
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            if (_showSlots) ...[
              Text(
                'ساعت‌های خالی${_persianDate != null ? " ($_persianDate)" : ""}:',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error != null)
                Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
              else if (_slots.isEmpty)
const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('برای این روز ساعت خالی وجود ندارد'),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _slots.map((s) {
                    final timeLabel = s['timeLabel'] as String;
                    final startTime = s['startTime'] as String;
                    final isSelected = _selectedTime == startTime;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedTime = startTime;
                          _selectedTimeLabel = timeLabel;
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF8E44AD) : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF8E44AD)),
                        ),
                        child: Text(
                          toPersianNum(timeLabel),
                          style: TextStyle(
                            color: isSelected ? Colors.white : const Color(0xFF8E44AD),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 20),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: (_booking || _selectedTime == null) ? null : _book,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF28A745),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _booking
                      ? const SizedBox(
                          height: 24, width: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(
                          _selectedTimeLabel != null
                              ? '✅ ثبت نوبت ساعت ${toPersianNum(_selectedTimeLabel)}'
                              : 'ابتدا یک ساعت انتخاب کنید',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}