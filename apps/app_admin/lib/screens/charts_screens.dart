import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:common/api/api_client.dart';
import '../widgets/base_scaffold.dart';

class BarChartPage extends StatelessWidget {
  const BarChartPage({super.key});
  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Weekly Report',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: const BarChartSection(),
      ),
    );
  }
}

class LineChartPage extends StatelessWidget {
  const LineChartPage({super.key});
  @override
  Widget build(BuildContext context) {
    final meetings = [
      {
        'title': 'Session: User 1 & Counsellor Riya',
        'dt': DateTime(2025, 11, 18, 14, 0)
      },
      {
        'title': 'Session: User 3 & Dr. Arjun',
        'dt': DateTime(2025, 11, 19, 10, 30)
      },
      {
        'title': 'Session: User 2 & Counsellor Neha',
        'dt': DateTime(2025, 11, 20, 16, 0)
      },
      {
        'title': 'Session: User 4 & Dr. Meera',
        'dt': DateTime(2025, 11, 21, 9, 0)
      },
      {
        'title': 'Session: User 5 & Counsellor Lakshmi',
        'dt': DateTime(2025, 11, 22, 11, 15)
      },
    ];

    return BaseScaffold(
      title: 'Date & Time',
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 1,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            itemCount: meetings.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, idx) {
              final m = meetings[idx];
              final dt = m['dt'] as DateTime;
              final dtText =
                  '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
                  '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
              return ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(m['title'] as String),
                subtitle: Text(dtText),
              );
            },
          ),
        ),
      ),
    );
  }
}

class PieChartPage extends StatelessWidget {
  const PieChartPage({super.key});
  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Revenue Split',
      body: const Center(child: OverallReportWidget()),
    );
  }
}

class OverallReportWidget extends StatefulWidget {
  const OverallReportWidget({super.key});

  @override
  State<OverallReportWidget> createState() => _OverallReportWidgetState();
}

class _OverallReportWidgetState extends State<OverallReportWidget> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  double counsellorTotal = 0;
  double doctorTotal = 0;

  @override
  void initState() {
    super.initState();
    _loadRevenueData();
  }

  Future<void> _loadRevenueData() async {
    setState(() {
      _loading = true;
    });

    try {
      final financeData = await _api.getAdminFinanceReports();
      setState(() {
        counsellorTotal = (financeData['counsellor_revenue'] ?? 0).toDouble();
        doctorTotal = (financeData['doctor_revenue'] ?? 0).toDouble();
        _loading = false;
      });
    } catch (e) {
      // If finance endpoint doesn't exist, calculate from sessions
      try {
        final sessions = await _api.getAllSessions();
        double counsellorRev = 0;
        double doctorRev = 0;

        for (final session in sessions) {
          final costValue = session['cost'] ?? session['price'] ?? 0.0;
          final cost = costValue is num ? costValue.toDouble() : (costValue is String ? double.tryParse(costValue) ?? 0.0 : 0.0);
          
          if (session['counsellor'] != null) {
            counsellorRev += cost * 0.3; // 30% to counsellor
          } else if (session['doctor'] != null) {
            doctorRev += cost * 0.6; // 60% to doctor
          }
        }

        setState(() {
          counsellorTotal = counsellorRev;
          doctorTotal = doctorRev;
          _loading = false;
        });
      } catch (_) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = counsellorTotal + doctorTotal;

    final isMobile = MediaQuery.of(context).size.width < 600;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Top summary card (full width)
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 18.0, horizontal: 12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.psychology, size: 28, color: Colors.blue),
                          const SizedBox(height: 8),
                          const Text('Counsellors',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Text('₹ ${counsellorTotal.toString()}',
                              style: TextStyle(color: Colors.grey[700])),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.local_hospital, size: 28, color: Colors.green),
                          const SizedBox(height: 8),
                          const Text('Doctors', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Text('₹ ${doctorTotal.toString()}',
                              style: TextStyle(color: Colors.grey[700])),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: isMobile ? 28 : 36),

            // Donut chart centered
            SizedBox(
              height: isMobile ? 200 : 260,
              child: Center(
                child: PieChart(
                  PieChartData(
                    sections: [
                      PieChartSectionData(
                        value: counsellorTotal.toDouble(),
                        color: Colors.blue,
                        title: 'Counsellors',
                        radius: isMobile ? 50 : 64,
                        titleStyle: TextStyle(
                            fontSize: isMobile ? 12 : 14, color: Colors.white),
                      ),
                      PieChartSectionData(
                        value: doctorTotal.toDouble(),
                        color: Colors.green,
                        title: 'Doctors',
                        radius: isMobile ? 50 : 64,
                        titleStyle: TextStyle(
                            fontSize: isMobile ? 12 : 14, color: Colors.white),
                      ),
                    ],
                    centerSpaceRadius: isMobile ? 36 : 48,
                    sectionsSpace: 2,
                    startDegreeOffset: -90,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),
            Text('Total Revenue: ₹ $total',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            // small caption
            Text('Combined revenue split between counsellors and doctors',
                style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class BarChartSection extends StatefulWidget {
  const BarChartSection({super.key});

  @override
  State<BarChartSection> createState() => _BarChartSectionState();
}

class _BarChartSectionState extends State<BarChartSection> {
  final List<String> days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  final List<Map<String, dynamic>> counsellorData = [
    {
      'name': 'counsellor1',
      'sales': [80, 55, 40, 60, 70, 50, 65],
      'profit': [75, 40, 35, 60, 55, 45, 60]
    },
    {
      'name': 'counsellor2',
      'sales': [60, 45, 30, 50, 60, 40, 55],
      'profit': [55, 30, 25, 50, 45, 35, 50]
    },
  ];

  final List<Map<String, dynamic>> doctorData = [
    {
      'name': 'doctor1',
      'sales': [70, 60, 50, 65, 60, 55, 70],
      'profit': [65, 55, 45, 60, 55, 50, 65]
    },
    {
      'name': 'doctor2',
      'sales': [50, 40, 35, 45, 40, 35, 50],
      'profit': [45, 35, 30, 40, 35, 30, 45]
    },
  ];

  String counsellorSearch = '';
  String doctorSearch = '';

  @override
  Widget build(BuildContext context) {
    List<int> sales;
    List<int> profit;
    String activeType;

    if (doctorSearch.isNotEmpty) {
      final doctor = doctorData.firstWhere(
        (d) =>
            (d['name'] as String)
                .toLowerCase()
                .contains(doctorSearch.toLowerCase()),
        orElse: () => doctorData[0],
      );
      sales = List<int>.from(doctor['sales']);
      profit = List<int>.from(doctor['profit']);
      activeType = 'Doctor';
    } else {
      final counsellor = counsellorData.firstWhere(
        (c) =>
            (c['name'] as String)
                .toLowerCase()
                .contains(counsellorSearch.toLowerCase()),
        orElse: () => counsellorData[0],
      );
      sales = List<int>.from(counsellor['sales']);
      profit = List<int>.from(counsellor['profit']);
      activeType = 'Counsellor';
    }

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 16, height: 16, color: Colors.blue.shade400),
              const SizedBox(width: 8),
              const Text('Sessions (count)'),
              const SizedBox(width: 24),
              Container(width: 32, height: 2, color: Colors.black87),
              const SizedBox(width: 8),
              const Text('Revenue (₹ in 1000s)'),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 260,
            child: Stack(
              children: [
                BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: 90,
                    minY: 0,
                    gridData: FlGridData(
                      show: true,
                      drawHorizontalLine: true,
                      horizontalInterval: 20,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: Colors.grey.shade300,
                        strokeWidth: 1,
                      ),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 20,
                          getTitlesWidget: (value, meta) => Text(
                            value.toInt().toString(),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            int idx = value.toInt();
                            if (idx >= 0 && idx < days.length) {
                              return Text(days[idx]);
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ),
                      topTitles:
                          AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles:
                          AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    barGroups: List.generate(
                      days.length,
                      (i) => BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: sales[i].toDouble(),
                            color: Colors.blue.shade400,
                            width: 24,
                          )
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _LineChartPainter(profit, Colors.black87,
                        maxY: 90),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text('Selected profile: $activeType',
              style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          const Text(
            'Visualising weekly sessions (bars) versus revenue (line).',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Counsellor',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    TextField(
                      decoration: const InputDecoration(
                          hintText: 'Search counsellor profile'),
                      onChanged: (val) => setState(() {
                        counsellorSearch = val;
                        if (val.isNotEmpty) doctorSearch = '';
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 32),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Doctor',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    TextField(
                      decoration: const InputDecoration(
                          hintText: 'Search doctor profile'),
                      onChanged: (val) => setState(() {
                        doctorSearch = val;
                        if (val.isNotEmpty) counsellorSearch = '';
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List profit;
  final Color color;
  final double maxY;
  _LineChartPainter(this.profit, this.color, {this.maxY = 100});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final points = <Offset>[];
    for (int i = 0; i < profit.length; i++) {
      double x = i * size.width / (profit.length - 1);
      double y = size.height - (profit[i] / maxY * size.height);
      points.add(Offset(x, y));
    }
    if (points.length > 1) {
      final path = Path()..moveTo(points[0].dx, points[0].dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class ProfileBarChartPage extends StatelessWidget {
  const ProfileBarChartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile Sessions & Revenue')),
      body: const Center(child: BarChartSection()),
    );
  }
}

