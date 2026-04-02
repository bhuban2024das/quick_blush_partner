import 'package:flutter/material.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../core/utils/constants.dart';
import '../providers/job_provider.dart';

class IncomingJobScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> jobData;

  const IncomingJobScreen({super.key, required this.jobData});

  @override
  ConsumerState<IncomingJobScreen> createState() => _IncomingJobScreenState();
}

class _IncomingJobScreenState extends ConsumerState<IncomingJobScreen> {
  bool _isAccepting = false;

  @override
  void initState() {
    super.initState();
    FlutterRingtonePlayer().playRingtone();
  }

  @override
  void dispose() {
    FlutterRingtonePlayer().stop();
    super.dispose();
  }

  Future<void> _acceptJob() async {
    setState(() {
      _isAccepting = true;
    });

    try {
      final token = await AppConstants.storage.read(key: AppConstants.vendorTokenKey);
      final bookingId = widget.jobData['bookingId'];

      final dio = Dio();
      await dio.post(
        '${AppConstants.baseUrl}/api/vendors/jobs/$bookingId/accept',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          followRedirects: false,
          validateStatus: (status) => status != null && status < 400,
        ),
      );

      FlutterRingtonePlayer().stop();
      
      if (mounted) {
        ref.invalidate(vendorJobsProvider);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Job Accepted successfully! View it on your dashboard.'), backgroundColor: Colors.green),
        );
      }
    } on DioException catch (e) {
      FlutterRingtonePlayer().stop();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.response?.data['message'] ?? 'Job already claimed by another vendor.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isAccepting = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final serviceName = widget.jobData['serviceName'] ?? 'New Service';
    final address = widget.jobData['address'] ?? 'Customer Location';

    return Scaffold(
      backgroundColor: Colors.black.withOpacity(0.9),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.pink.withOpacity(0.2),
              ),
              child: const Icon(Icons.notifications_active, size: 80, color: Colors.pinkAccent),
            ),
            const SizedBox(height: 32),
            const Text(
              'NEW JOB REQUEST',
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2),
            ),
            const SizedBox(height: 16),
            Text(
              serviceName.toUpperCase(),
              style: const TextStyle(color: Colors.amber, fontSize: 32, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.white70),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      address,
                      style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (_isAccepting)
              const CircularProgressIndicator(color: Colors.pinkAccent)
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          side: const BorderSide(color: Colors.white54, width: 2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () {
                          FlutterRingtonePlayer().stop();
                          Navigator.pop(context);
                        },
                        child: const Text('DECLINE', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pinkAccent,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 8,
                        ),
                        onPressed: _acceptJob,
                        child: const Text('ACCEPT JOB', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
