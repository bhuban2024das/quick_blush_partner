import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import '../providers/profile_provider.dart';
import '../providers/job_provider.dart';
import 'main_layout.dart';
import 'incoming_job_screen.dart';
import 'active_job_screen.dart';
import 'job_details_screen.dart';

final jobTabProvider = StateProvider<int>(
  (ref) => 0,
); // 0: Today, 1: Tomorrow, 2: All

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _requestLocationPermission();
    _scrollController.addListener(() {
      if (_scrollController.position.userScrollDirection ==
          ScrollDirection.reverse) {
        if (ref.read(bottomNavVisibleProvider)) {
          ref.read(bottomNavVisibleProvider.notifier).state = false;
        }
      } else if (_scrollController.position.userScrollDirection ==
          ScrollDirection.forward) {
        if (!ref.read(bottomNavVisibleProvider)) {
          ref.read(bottomNavVisibleProvider.notifier).state = true;
        }
      }
    });

    // Listen for incoming jobs from the background service isolate
    if (!kIsWeb) {
      FlutterBackgroundService().on('show_incoming_job').listen((event) {
        if (mounted && event != null) {
          final jobData = Map<String, dynamic>.from(event);
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => IncomingJobScreen(jobData: jobData),
              fullscreenDialog: true,
            ),
          );
        }
      });
    }
  }

  Future<void> _requestLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    // Only start the background service once we actually have location permissions
    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      if (!kIsWeb) {
        final service = FlutterBackgroundService();
        bool isRunning = await service.isRunning();
        if (!isRunning) {
          service.startService();
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const deepPink = Color(0xFFB81D4C);
    final isNavVisible = ref.watch(bottomNavVisibleProvider);

    final profileAsync = ref.watch(vendorProfileProvider);

    final vendorName = profileAsync.when(
      data: (profile) {
        final data = profile['vendor'] ?? profile['data'] ?? profile;
        final name = data['name']?.toString() ?? 'VENDOR';
        return name.toUpperCase();
      },
      loading: () => '...',
      error: (_, __) => 'VENDOR',
    );

    final isApproved = profileAsync.maybeWhen(
      data: (profile) {
        final data = profile['vendor'] ?? profile['data'] ?? profile;
        final status = data['status']?.toString().toUpperCase();
        final isApprovedFlag = data['isApproved'];

        if (status == 'PENDING' || status == 'REJECTED') return false;
        if (isApprovedFlag == false) return false;

        return true;
      },
      orElse: () => true,
    );

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Stack(
        children: [
          Column(
            children: [
              // Top Header Section (Deep Pink) - FIXED
              Container(
                color: deepPink,
                padding: const EdgeInsets.only(
                  top: 40,
                  left: 16,
                  right: 16,
                  bottom: 0,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Colors.greenAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Hi $vendorName!',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.account_balance_wallet,
                                size: 14,
                                color: Colors.brown,
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                '₹840',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 1,
                                height: 10,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                '₹0',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Today's Summary
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Today's Summary",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                "${ref.watch(vendorJobsProvider).maybeWhen(data: (jobs) => jobs.where((j) => j['status'] != 'COMPLETED').length, orElse: () => 0)} Jobs",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 1,
                                height: 10,
                                color: Colors.white54,
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                "₹0 Business",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Tabs - These meet the scrollable content
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () =>
                                ref.read(jobTabProvider.notifier).state = 0,
                            child: Container(
                              margin: EdgeInsets.only(
                                bottom: ref.watch(jobTabProvider) == 0 ? 0 : 6,
                              ),
                              padding: EdgeInsets.symmetric(
                                vertical: ref.watch(jobTabProvider) == 0
                                    ? 14
                                    : 10,
                              ),
                              decoration: BoxDecoration(
                                color: ref.watch(jobTabProvider) == 0
                                    ? Colors.grey.shade50
                                    : Colors.white,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(12),
                                  topRight: Radius.circular(12),
                                  bottomLeft: Radius.circular(
                                    ref.watch(jobTabProvider) == 0 ? 0 : 12,
                                  ),
                                  bottomRight: Radius.circular(
                                    ref.watch(jobTabProvider) == 0 ? 0 : 12,
                                  ),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Today',
                                style: TextStyle(
                                  color: ref.watch(jobTabProvider) == 0
                                      ? deepPink
                                      : Colors.grey,
                                  fontWeight: FontWeight.bold,
                                  fontSize: ref.watch(jobTabProvider) == 0
                                      ? 14
                                      : 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: InkWell(
                            onTap: () =>
                                ref.read(jobTabProvider.notifier).state = 1,
                            child: Container(
                              margin: EdgeInsets.only(
                                bottom: ref.watch(jobTabProvider) == 1 ? 0 : 6,
                              ),
                              padding: EdgeInsets.symmetric(
                                vertical: ref.watch(jobTabProvider) == 1
                                    ? 14
                                    : 10,
                              ),
                              decoration: BoxDecoration(
                                color: ref.watch(jobTabProvider) == 1
                                    ? Colors.grey.shade50
                                    : Colors.white,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(12),
                                  topRight: Radius.circular(12),
                                  bottomLeft: Radius.circular(
                                    ref.watch(jobTabProvider) == 1 ? 0 : 12,
                                  ),
                                  bottomRight: Radius.circular(
                                    ref.watch(jobTabProvider) == 1 ? 0 : 12,
                                  ),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Tomorrow',
                                style: TextStyle(
                                  color: ref.watch(jobTabProvider) == 1
                                      ? deepPink
                                      : Colors.grey,
                                  fontWeight: FontWeight.bold,
                                  fontSize: ref.watch(jobTabProvider) == 1
                                      ? 14
                                      : 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: InkWell(
                            onTap: () =>
                                ref.read(jobTabProvider.notifier).state = 2,
                            child: Container(
                              margin: EdgeInsets.only(
                                bottom: ref.watch(jobTabProvider) == 2 ? 0 : 6,
                              ),
                              padding: EdgeInsets.symmetric(
                                vertical: ref.watch(jobTabProvider) == 2
                                    ? 14
                                    : 10,
                              ),
                              decoration: BoxDecoration(
                                color: ref.watch(jobTabProvider) == 2
                                    ? Colors.grey.shade50
                                    : Colors.white,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(12),
                                  topRight: Radius.circular(12),
                                  bottomLeft: Radius.circular(
                                    ref.watch(jobTabProvider) == 2 ? 0 : 12,
                                  ),
                                  bottomRight: Radius.circular(
                                    ref.watch(jobTabProvider) == 2 ? 0 : 12,
                                  ),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'All Jobs',
                                style: TextStyle(
                                  color: ref.watch(jobTabProvider) == 2
                                      ? deepPink
                                      : Colors.grey,
                                  fontWeight: FontWeight.bold,
                                  fontSize: ref.watch(jobTabProvider) == 2
                                      ? 14
                                      : 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Scrollable Body content
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(vendorProfileProvider);
                    ref.invalidate(vendorJobsProvider);
                    try {
                      await ref.read(vendorProfileProvider.future);
                      await ref.read(vendorJobsProvider.future);
                    } catch (e) {}
                  },
                  child: isApproved
                      ? SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          controller: _scrollController,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              left: 16,
                              right: 16,
                              top: 4,
                              bottom: 16,
                            ),
                            child: Column(
                              children: [
                                // Banner
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    width: double.infinity,
                                    height: 120, // slightly smaller
                                    color: const Color(
                                      0xFF0F172A,
                                    ), // Dark blue background for banner
                                    child: Stack(
                                      children: [
                                        Positioned(
                                          right: 10,
                                          top: 16,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'EARN ₹1,00,000',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              const Text(
                                                'REFERRAL BONUS',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4,
                                                    ),
                                                color: Colors.amber,
                                                child: const Text(
                                                  'REFER YOUR FRIENDS',
                                                  style: TextStyle(
                                                    color: Colors.black,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 10,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              const Text(
                                                'TODAY',
                                                style: TextStyle(
                                                  color: Colors.amber,
                                                  fontSize: 26,
                                                  fontWeight: FontWeight.w900,
                                                  height: 1,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Positioned(
                                          left: 0,
                                          bottom: 0,
                                          child: Image.network(
                                            'https://i.pravatar.cc/150?img=47',
                                            width: 100,
                                            height: 120,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Job Cards
                                ref
                                    .watch(vendorJobsProvider)
                                    .when(
                                      data: (jobs) {
                                        if (jobs.isEmpty) {
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              top: 40,
                                            ),
                                            child: Text(
                                              'No jobs assigned to you right now.',
                                              style: TextStyle(
                                                color: Colors.grey.shade600,
                                                fontSize: 15,
                                              ),
                                            ),
                                          );
                                        }

                                        // Filter logic based on tab
                                        final selectedTabIndex = ref.watch(
                                          jobTabProvider,
                                        );
                                        final filteredList = jobs.where((j) {
                                          if (selectedTabIndex == 2)
                                            return true; // All Jobs

                                          final dString =
                                              j['bookingDate'] ??
                                              j['date'] ??
                                              j['createdAt'];
                                          if (dString == null)
                                            return selectedTabIndex ==
                                                0; // Default today

                                          try {
                                            final jobDate = DateTime.parse(
                                              dString.toString(),
                                            ).toLocal();
                                            final now = DateTime.now();
                                            if (selectedTabIndex == 0) {
                                              return jobDate.day == now.day &&
                                                  jobDate.month == now.month &&
                                                  jobDate.year == now.year;
                                            } else if (selectedTabIndex == 1) {
                                              final tomorrow = now.add(
                                                const Duration(days: 1),
                                              );
                                              return jobDate.day ==
                                                      tomorrow.day &&
                                                  jobDate.month ==
                                                      tomorrow.month &&
                                                  jobDate.year == tomorrow.year;
                                            }
                                          } catch (_) {}
                                          return false;
                                        }).toList();

                                        if (filteredList.isEmpty) {
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              top: 40,
                                            ),
                                            child: Text(
                                              'No active jobs for this filter.',
                                              style: TextStyle(
                                                color: Colors.grey.shade600,
                                                fontSize: 15,
                                              ),
                                            ),
                                          );
                                        }

                                        return ListView.separated(
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          itemCount: filteredList.length,
                                          separatorBuilder: (ctx, idx) =>
                                              const SizedBox(height: 16),
                                          itemBuilder: (ctx, idx) =>
                                              _buildJobCard(
                                                deepPink,
                                                job:
                                                    filteredList[idx]
                                                        as Map<String, dynamic>,
                                              ),
                                        );
                                      },
                                      loading: () => const Center(
                                        child: Padding(
                                          padding: EdgeInsets.all(32),
                                          child: CircularProgressIndicator(),
                                        ),
                                      ),
                                      error: (e, st) => Text(
                                        'Error loading jobs: $e',
                                        style: const TextStyle(
                                          color: Colors.red,
                                        ),
                                      ),
                                    ),

                                const SizedBox(
                                  height: 100,
                                ), // Padding for animated floating buttons
                              ],
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: SizedBox(
                            height: MediaQuery.of(context).size.height * 0.6,
                            child: const Center(
                              child: Padding(
                                padding: EdgeInsets.all(32.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.hourglass_empty,
                                      size: 64,
                                      color: Color(0xFFB81D4C),
                                    ),
                                    SizedBox(height: 24),
                                    Text(
                                      'Verification under process\nneed to be wait to get works',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: Colors.black87,
                                        fontWeight: FontWeight.bold,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),

          // Floating Animated Elements
          if (isApproved)
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 300),
                offset: isNavVisible
                    ? Offset.zero
                    : const Offset(0, 2), // slide offscreen
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // View Cart Pill - Smaller Center aligned
                    Expanded(
                      child: Align(
                        alignment: Alignment.center,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade700,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min, // Keep pill tight
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'View Cart',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '1 Item | ₹225',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(width: 8),
                              Icon(
                                Icons.chevron_right,
                                color: Colors.white,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Help Button
                    Container(
                      margin: const EdgeInsets.only(
                        left: 8,
                      ), // Just a bit of gap
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade600,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.support_agent,
                            color: Colors.white,
                            size: 24,
                          ),
                          Text(
                            'HELP',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildJobCard(Color deepPink, {required Map<String, dynamic> job}) {
    final status = job['status']?.toString().toUpperCase() ?? 'VENDOR_ASSIGNED';
    final serviceData = job['service'] ?? {};
    final categoryData = serviceData['category'] ?? {};
    final categoryName = categoryData['name'] ?? 'Beauty Service';
    final isNew = status == 'VENDOR_ASSIGNED' || status == 'CONFIRMED';
    final isFaded = status == 'COMPLETED' || status == 'CANCELLED';

    String displayStatus = status;
    if (status == 'VENDOR_ASSIGNED') displayStatus = 'NEW ASSIGNED';
    if (status == 'VENDOR_ENROUTE') displayStatus = 'EN ROUTE';
    if (status == 'IN_PROGRESS') displayStatus = 'IN PROGRESS';
    if (status == 'SERVICE_ENDED') displayStatus = 'ENDED';

    final orderId = job['id']?.toString().substring(0, 8) ?? 'Unknown';
    final dateStr = job['bookingDate'] ?? job['date'] ?? 'Upcoming';

    // Time or Instant Booking logic
    String timeStr = job['bookingTime'] ?? job['time'] ?? '';
    if (timeStr.isEmpty || timeStr.toLowerCase().contains('instant')) {
      timeStr = 'Instant Booking';
    }

    // Payment Status logic
    final paymentStatus =
        (job['paymentStatus'] ?? job['payment']?['status'] ?? 'PENDING')
            .toString()
            .toUpperCase();

    // Parse Date for UI display
    String displayDate = 'Upcoming';
    try {
      if (dateStr != 'Upcoming') {
        final d = DateTime.parse(dateStr.toString()).toLocal();
        final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        displayDate = '${d.day} ${d.month} (${days[d.weekday - 1]})';
      }
    } catch (_) {}

    return Opacity(
      opacity: isFaded ? 0.4 : 1.0,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  categoryName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isNew)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.blue.shade200),
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.blue.shade50,
                    ),
                    child: const Text(
                      'NEW',
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isFaded
                          ? Colors.grey.shade200
                          : Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isFaded
                            ? Colors.grey.shade300
                            : Colors.green.shade200,
                      ),
                    ),
                    child: Text(
                      displayStatus,
                      style: TextStyle(
                        color: isFaded
                            ? Colors.grey.shade600
                            : Colors.green.shade700,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order Id: $orderId',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                Text(
                  paymentStatus,
                  style: TextStyle(
                    color: paymentStatus == 'PAID'
                        ? Colors.green
                        : Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Job Date',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayDate,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Job Time',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      timeStr,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  isFaded
                      ? Icons.done_all
                      : Icons.notifications_active_outlined,
                  color: Colors.grey,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(
                  isFaded ? 'Job Completed' : 'Waiting for vendor execution',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Icon Action Buttons
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    Icons.electric_car_outlined,
                    'Transport\ncharges',
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildActionButton(
                    Icons.assignment_outlined,
                    'Consent\nform',
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _buildActionButton(
                    Icons.thumb_up_outlined,
                    'Rate\nCustomer',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Bottom Action Buttons
            Row(
              children: [
                if (!isFaded)
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: deepPink),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ActiveJobScreen(jobData: job),
                          ),
                        ).then((_) {
                          ref.invalidate(vendorJobsProvider);
                        });
                      },
                      child: Text(
                        'Let\'s Work',
                        style: TextStyle(
                          color: deepPink,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                if (!isFaded) const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: deepPink,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => JobDetailsScreen(job: job),
                        ),
                      );
                    },
                    child: const Text(
                      'View Details',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.grey.shade700, size: 20),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade800,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
