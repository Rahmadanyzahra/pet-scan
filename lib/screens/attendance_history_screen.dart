import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../pages/profile_page.dart';
import '../pages/dashboard.dart';
import '../widgets/app_layout.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({Key? key}) : super(key: key);

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  String selectedPeriod = 'Hari';
  DateTime selectedDate = DateTime.now();
  TextEditingController searchController = TextEditingController();
  List<Map<String, dynamic>> filteredRecords = [];
  bool isSearching = false;
  String currentUserName = 'Jennie';
  String currentUserEmail = 'jennie@example.com';

  @override
  void initState() {
    super.initState();
    isSearching = false;
    filteredRecords = [];
  }

  void _showSearchDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cari Kehadiran',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textColor,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: 'Masukkan tanggal atau status...',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppTheme.accentColor,
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () {
                        _filterRecords(searchController.text);
                        Navigator.pop(
                          context,
                        ); // Tutup dialog setelah pencarian
                      },
                    ),
                    filled: true,
                    fillColor: AppTheme.primaryColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (value) {
                    _filterRecords(value);
                    Navigator.pop(context); // Tutup dialog setelah pencarian
                  },
                  onChanged: (value) {
                    _filterRecords(value);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDateFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Filter Tanggal',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textColor,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: CalendarDatePicker(
                    initialDate: selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                    onDateChanged: (DateTime date) {
                      setState(() {
                        selectedDate = date;
                      });
                      _applyPeriodAndDateFilter();
                      Navigator.of(context).pop();
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _filterRecords(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredRecords = List.from(attendanceRecords);
        isSearching = false;
      } else {
        isSearching = true;
        filteredRecords = attendanceRecords.where((record) {
          final dateMatch = record['date'].toString().toLowerCase().contains(
            query.toLowerCase(),
          );
          final statusMatch = record['status']
              .toString()
              .toLowerCase()
              .contains(query.toLowerCase());
          return dateMatch || statusMatch;
        }).toList();

        // Debug logging (dapat dinonaktifkan untuk production)
        debugPrint('Searching for: $query');
        debugPrint('Found ${filteredRecords.length} matches');
      }
    });
  }

  DateTime? _parseRecordDate(String dateStr) {
    // format: 'Senin, 20 Sept 2023' atau serupa
    final regex = RegExp(r"(\d{1,2})\s+([A-Za-z]+)\s+(\d{4})");
    final match = regex.firstMatch(dateStr);
    if (match == null) return null;
    final day = int.tryParse(match.group(1)!);
    final monthWord = match.group(2)!.toLowerCase();
    final year = int.tryParse(match.group(3)!);
    if (day == null || year == null) return null;
    final monthMap = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'mei': 5,
      'jun': 6,
      'jul': 7,
      'agu': 8,
      'aug': 8,
      'sep': 9,
      'sept': 9,
      'okt': 10,
      'oct': 10,
      'nov': 11,
      'des': 12,
      'dec': 12,
    };
    int? month;
    // coba mencocokkan awal kata
    for (final key in monthMap.keys) {
      if (monthWord.startsWith(key)) {
        month = monthMap[key];
        break;
      }
    }
    if (month == null) return null;
    return DateTime(year, month, day);
  }

  void _applyPeriodAndDateFilter() {
    setState(() {
      filteredRecords = attendanceRecords.where((record) {
        final dStr = record['date'].toString();
        final parsed = _parseRecordDate(dStr);
        if (parsed == null) return false;

        // Filter akhir pekan (Sabtu dan Minggu)
        if (parsed.weekday == DateTime.saturday ||
            parsed.weekday == DateTime.sunday) {
          return false;
        }

        if (selectedPeriod == 'Hari') {
          // Hanya tampilkan record untuk tanggal yang dipilih
          return parsed.year == selectedDate.year &&
              parsed.month == selectedDate.month &&
              parsed.day == selectedDate.day;
        } else if (selectedPeriod == 'Minggu') {
          // Tampilkan record untuk minggu kerja (Senin-Jumat)
          final startOfWeek = selectedDate.subtract(
            Duration(days: selectedDate.weekday - DateTime.monday),
          );
          final endOfWeek = startOfWeek.add(const Duration(days: 4)); // Jumat
          return !parsed.isBefore(startOfWeek) && !parsed.isAfter(endOfWeek);
        } else if (selectedPeriod == 'Bulan') {
          return parsed.year == selectedDate.year &&
              parsed.month == selectedDate.month;
        }
        return false;
      }).toList();
      isSearching = true;
    });
  }

  List<Map<String, dynamic>> attendanceRecords = [
    {
      'date': 'Senin, 20 Sept 2023',
      'time': '08:00-17:00',
      'email': 'jennie@email.com',
      'status': 'hadir',
    },
    {
      'date': 'Selasa, 21 Sept 2023',
      'time': '08:30-17:00',
      'email': 'jennie@email.com',
      'status': 'terlambat',
    },
    {
      'date': 'Rabu, 22 Sept 2023',
      'time': '08:00-17:00',
      'email': 'jennie@email.com',
      'status': 'izin',
    },
    {
      'date': 'Kamis, 23 Sept 2023',
      'time': '-',
      'email': 'jennie@email.com',
      'status': 'tidakHadir',
    },
    {
      'date': 'Jumat, 24 Sept 2023',
      'time': '08:00-17:00',
      'email': 'jennie@email.com',
      'status': 'hadir',
    },
  ];

  Map<String, double> attendanceStats = {
    'hadir': 40,
    'terlambat': 20,
    'izin': 25,
    'tidakHadir': 15,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 35,
              height: 35,
              margin: const EdgeInsets.only(right: 8),
              // Menghapus border/background pink sesuai permintaan
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: ClipOval(
                child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
              ),
            ),
            const Flexible(
              child: Text(
                'Riwayat Kehadiran',
                style: TextStyle(
                  color: AppTheme.textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: AppTheme.accentColor),
            onPressed: () {
              _showSearchDialog(context);
            },
          ),
          IconButton(
            icon: const Icon(Icons.calendar_today, color: AppTheme.accentColor),
            onPressed: () {
              _showDateFilterDialog(context);
            },
          ),
        ],
      ),
      body: SafeArea(
        child: AppLayout(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 100), // Extra padding untuk bottom nav bar + safe area
            child: Column(
              children: [
                _buildPeriodSelector(),
                _buildAttendanceStats(),
                // List riwayat: render langsung dengan map agar bisa ikut scroll
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: _buildAttendanceListCards(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        backgroundColor: const Color(0xFFFFE9EC),
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.black54,
        onTap: (index) {
          if (index == 0) {
            // Navigasi ke Dashboard
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const Dashboard()),
            );
          } else if (index == 1) {
            // Navigasi ke Halaman Profil
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'HOME',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'PROFIL',
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: AppTheme.shadowColor,
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppTheme.secondaryColor,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.person, color: AppTheme.accentColor),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selamat datang,',
                      style: TextStyle(
                        color: AppTheme.textColor,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      currentUserName,
                      style: const TextStyle(
                        color: AppTheme.textColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  color: AppTheme.accentColor,
                  size: 20,
                ),
                const SizedBox(width: 12),
                const Text(
                  'Periode:',
                  style: TextStyle(
                    color: AppTheme.textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButton<String>(
                      value: selectedPeriod,
                      isExpanded: true,
                      underline: Container(),
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppTheme.accentColor,
                      ),
                      style: const TextStyle(
                        color: AppTheme.textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          setState(() {
                            selectedPeriod = newValue;
                          });
                          // terapkan ulang filter untuk periode yang baru dipilih
                          _applyPeriodAndDateFilter();
                        }
                      },
                      items: <String>['Hari', 'Minggu', 'Bulan']
                          .map<DropdownMenuItem<String>>((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            );
                          })
                          .toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceStats() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: AppTheme.shadowColor,
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.assessment_rounded,
                  color: AppTheme.accentColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                const Text(
                  'Ringkasan Kehadiran',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    selectedPeriod,
                    style: const TextStyle(
                      color: AppTheme.accentColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  height: 24,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: AppTheme.shadowColor,
                        offset: Offset(0, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      children: [
                        Expanded(
                          flex: (attendanceStats['hadir']! * 100).round(),
                          child: Container(color: AppTheme.successColor),
                        ),
                        Expanded(
                          flex: (attendanceStats['terlambat']! * 100).round(),
                          child: Container(color: AppTheme.warningColor),
                        ),
                        Expanded(
                          flex: (attendanceStats['izin']! * 100).round(),
                          child: Container(color: Colors.blue),
                        ),
                        Expanded(
                          flex: (attendanceStats['tidakHadir']! * 100).round(),
                          child: Container(color: AppTheme.errorColor),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceAround,
                  children: [
                    _buildLegendItem('Hadir (40%)', AppTheme.successColor),
                    _buildLegendItem('Terlambat (20%)', AppTheme.warningColor),
                    _buildLegendItem('Izin (25%)', Colors.blue),
                    _buildLegendItem('Tidak Hadir (15%)', AppTheme.errorColor),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // Versi card list untuk digunakan dalam SingleChildScrollView (menggantikan ListView + Expanded)
  List<Widget> _buildAttendanceListCards() {
    final List<Map<String, dynamic>> source = isSearching
        ? filteredRecords
        : attendanceRecords;

    if (source.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(
            child: Text(
              'Tidak ada riwayat kehadiran yang ditemukan',
              style: TextStyle(color: AppTheme.textColor, fontSize: 16),
            ),
          ),
        )
      ];
    }

    return source.map((record) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () {},
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      record['date'],
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textColor,
                      ),
                    ),
                    _buildStatusChip(record['status']),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      size: 16,
                      color: AppTheme.accentColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${record['time']}',
                      style: const TextStyle(
                        color: AppTheme.textColor,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.email_outlined,
                      size: 16,
                      color: AppTheme.accentColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      record['email'],
                      style: const TextStyle(
                        color: AppTheme.textColor,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildStatusChip(String status) {
    Color backgroundColor;
    IconData iconData;
    String label = status;

    switch (status.toLowerCase()) {
      case 'hadir':
        backgroundColor = AppTheme.successColor;
        iconData = Icons.check_circle_outline;
        break;
      case 'terlambat':
        backgroundColor = AppTheme.warningColor;
        iconData = Icons.warning_amber_outlined;
        break;
      case 'izin':
        backgroundColor = Colors.blue;
        iconData = Icons.event_note;
        break;
      case 'tidakhadir':
        backgroundColor = AppTheme.errorColor;
        iconData = Icons.cancel_outlined;
        break;
      default:
        backgroundColor = Colors.grey;
        iconData = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: backgroundColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconData, size: 16, color: backgroundColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: backgroundColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
