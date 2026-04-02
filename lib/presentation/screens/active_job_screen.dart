import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client_provider.dart';
import '../providers/job_provider.dart';

class ActiveJobScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> jobData;
  const ActiveJobScreen({super.key, required this.jobData});

  @override
  ConsumerState<ActiveJobScreen> createState() => _ActiveJobScreenState();
}

class _ActiveJobScreenState extends ConsumerState<ActiveJobScreen> {
  int _currentStep = 0; // 0: En-route, 1: Arrived, 2: Start, 3: Completed
  bool _isLoading = false;
  IO.Socket? _socket;
  StreamSubscription<Position>? _positionStream;
  
  // Google Maps State
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  LatLng? _vendorLocation;
  LatLng? _customerLocation;
  String? _eta;
  String? _distance;
  List<LatLng> _routePoints = [];
  int _totalRoutePoints = 1;
  int _initialEtaMinutes = 0;

  @override
  void initState() {
    super.initState();
    _initLiveTracking();

    final status = widget.jobData['status']?.toString().toUpperCase() ?? '';
    if (status == 'VENDOR_ENROUTE') {
      _currentStep = 1;
    } else if (status == 'ARRIVED') {
      _currentStep = 2;
    } else if (status == 'IN_PROGRESS' || status == 'SERVICE_ENDED') {
      _currentStep = 3;
    } else if (status == 'COMPLETED') {
      _currentStep = 4;
    } else {
      _currentStep = 0; // VENDOR_ASSIGNED or CONFIRMED
    }
    
    _fetchRouteData();
  }

  Future<void> _fetchRouteData() async {
    final bookingId = widget.jobData['id'];
    if (bookingId == null) return;
    
    try {
      final apiClient = ref.read(apiClientProvider);
      final res = await apiClient.getRouteAndETA(bookingId);
      
      if (!mounted) return;
      
      setState(() {
        _eta = res['eta'];
        _distance = res['distance'];
        
        final origin = res['origin'];
        final destination = res['destination'];
        
        if (origin != null) _vendorLocation = LatLng(double.parse(origin['lat'].toString()), double.parse(origin['lng'].toString()));
        if (destination != null) _customerLocation = LatLng(double.parse(destination['lat'].toString()), double.parse(destination['lng'].toString()));
        
        // Decode Polyline
        final polylineStr = res['polyline'];
        if (polylineStr != null) {
          _initialEtaMinutes = int.tryParse(_eta?.replaceAll(RegExp(r'[^0-9]'), '') ?? '0') ?? 0;
          List<PointLatLng> result = PolylinePoints.decodePolyline(polylineStr.toString());
          _routePoints = result.map((p) => LatLng(p.latitude, p.longitude)).toList();
          
          if (_routePoints.isEmpty && _vendorLocation != null && _customerLocation != null) {
            _routePoints = [_vendorLocation!, _customerLocation!];
          } else if (_vendorLocation != null && _customerLocation != null) {
            // Guarantee the line physically touches the pins
            _routePoints.insert(0, _vendorLocation!);
            _routePoints.add(_customerLocation!);
          }
          
          _totalRoutePoints = _routePoints.length;
          
          _polylines = {
            Polyline(
              polylineId: const PolylineId('route_path'),
              color: Colors.blue.shade600,
              width: 5,
              points: _routePoints,
              jointType: JointType.round,
              endCap: Cap.roundCap,
              startCap: Cap.roundCap,
              geodesic: true,
            )
          };
        }
        
        _updateMarkers();
      });
      
      _fitMapBounds();
    } catch (e) {
      print('Route Fetch Error: $e');
    }
  }

  void _updateMarkers() {
    _markers.clear();
    if (_vendorLocation != null) {
      _markers.add(Marker(
        markerId: const MarkerId('vendor'),
        position: _vendorLocation!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed), // Car/Vendor indicator to match the customer app styling
        infoWindow: const InfoWindow(title: 'You (Vendor)'),
      ));
    }
    if (_customerLocation != null) {
      _markers.add(Marker(
        markerId: const MarkerId('customer'),
        position: _customerLocation!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue), // Customer Destination
        infoWindow: const InfoWindow(title: 'Customer Location'),
      ));
    }
  }

  void _fitMapBounds() {
    if (_mapController == null || _vendorLocation == null || _customerLocation == null) return;

    double minLat = _vendorLocation!.latitude < _customerLocation!.latitude ? _vendorLocation!.latitude : _customerLocation!.latitude;
    double maxLat = _vendorLocation!.latitude > _customerLocation!.latitude ? _vendorLocation!.latitude : _customerLocation!.latitude;
    double minLng = _vendorLocation!.longitude < _customerLocation!.longitude ? _vendorLocation!.longitude : _customerLocation!.longitude;
    double maxLng = _vendorLocation!.longitude > _customerLocation!.longitude ? _vendorLocation!.longitude : _customerLocation!.longitude;

    LatLngBounds bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
  }

  Future<void> _initLiveTracking() async {
    final token = await AppConstants.storage.read(key: AppConstants.vendorTokenKey);
    // Profile data can be read from SharedPreferences, but we just need generic UI tracking
    
    _socket = IO.io(AppConstants.baseUrl, <String, dynamic>{
      'transports': ['websocket'],
      'path': '/api/socket.io',
      'autoConnect': true,
      if (token != null) 'extraHeaders': {'Authorization': 'Bearer $token'},
    });

    _socket?.onConnect((_) {
      print('Active Job Socket connected');
      _startEmittingLocation();
    });

    final currentBookingId = widget.jobData['id'];
    if (currentBookingId != null) {
      _socket?.on('booking:update_$currentBookingId', (data) {
        if (!mounted || data == null) return;
        print('Real-time Booking Update received: $data');
        
        final newStatus = data['status']?.toString().toUpperCase() ?? '';
        setState(() {
          if (newStatus == 'VENDOR_ENROUTE') _currentStep = 1;
          else if (newStatus == 'ARRIVED') _currentStep = 2;
          else if (newStatus == 'IN_PROGRESS' || newStatus == 'SERVICE_ENDED') _currentStep = 3;
          else if (newStatus == 'COMPLETED') _currentStep = 4;
        });
      });
    }
  }

  void _startEmittingLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final dataStr = prefs.getString('VENDOR_DATA');
    String myVendorId = 'vendor-id';
    
    if (widget.jobData['vendor'] != null && widget.jobData['vendor']['id'] != null) {
      myVendorId = widget.jobData['vendor']['id'].toString();
    } else if (dataStr != null) {
      final data = jsonDecode(dataStr);
      myVendorId = data['_id'] ?? data['id'] ?? 'vendor-id';
    }

    try {
      bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      
      _positionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.bestForNavigation, distanceFilter: 5)
      ).listen((Position position) {
        // ONLY broadcast location when the vendor is actively EN_ROUTE (_currentStep == 1)
        if (_currentStep == 1) {
          _socket?.emit('vendor:location_update', {
              "vendorId": myVendorId,
              "lat": position.latitude.toString(),
              "lng": position.longitude.toString()
          });
          
          if (mounted) {
            setState(() {
              _vendorLocation = LatLng(position.latitude, position.longitude);
              
              // Shrink polyline array visually on Vendor side
              if (_routePoints.isNotEmpty) {
                 double dist0 = _calculateDistance(_vendorLocation!, _routePoints[0]);
                 if (dist0 < 50) {
                   _routePoints.removeAt(0);
                 } else if (_routePoints.length > 1) {
                   double dist1 = _calculateDistance(_vendorLocation!, _routePoints[1]);
                   if (dist1 < 50) {
                     _routePoints.removeRange(0, 2);
                   }
                 }
                 
                 _polylines = {
                   Polyline(
                      polylineId: const PolylineId('route'),
                      points: _routePoints,
                      color: Colors.blue.shade600, 
                      width: 5,
                      jointType: JointType.round,
                      startCap: Cap.roundCap,
                      endCap: Cap.roundCap,
                   )
                 };

                 if (_totalRoutePoints > 0 && _initialEtaMinutes > 0) {
                   double percent = _routePoints.length / _totalRoutePoints;
                   int updatedMins = (_initialEtaMinutes * percent).ceil();
                   if (updatedMins < 1) updatedMins = 1;
                   _eta = "$updatedMins mins";
                 }
              }

              _updateMarkers();
              // Dynamically re-frame map to show both vendor and destination
              _fitMapBounds(); 
            });
          }
        } else if (_currentStep > 1) {
          // If they Arrived or Finished, stop tracking GPS to save battery!
          _positionStream?.cancel();
        }
      });
    } catch (e) {
      print("Geolocator stream fail: $e");
    }
  }

  double _calculateDistance(LatLng latLng1, LatLng latLng2) {
    var p = 0.017453292519943295; // Math.PI / 180
    var c = math.cos;
    var a = 0.5 -
        c((latLng2.latitude - latLng1.latitude) * p) / 2 +
        c(latLng1.latitude * p) * c(latLng2.latitude * p) * (1 - c((latLng2.longitude - latLng1.longitude) * p)) / 2;
    return 12742 * math.asin(math.sqrt(a)) * 1000; // 2 * R; R = 6371 km
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _socket?.disconnect();
    super.dispose();
  }

  Future<void> _advanceStep() async {
    setState(() => _isLoading = true);
    try {
      final apiClient = ref.read(apiClientProvider);
      final bookingId = widget.jobData['id'];
      
      if (_currentStep == 0) {
        await apiClient.updateJobStatus(bookingId, {'status': 'VENDOR_ENROUTE'});
        _socket?.emit('job:status_update', {'bookingId': bookingId, 'status': 'VENDOR_ENROUTE'});
        setState(() => _currentStep++);
      } else if (_currentStep == 1) {
        await apiClient.updateJobStatus(bookingId, {'status': 'ARRIVED'});
        _socket?.emit('job:status_update', {'bookingId': bookingId, 'status': 'ARRIVED'});
        setState(() => _currentStep++);
      } else if (_currentStep == 2) {
        await apiClient.updateJobStatus(bookingId, {'status': 'IN_PROGRESS'});
        _socket?.emit('job:status_update', {'bookingId': bookingId, 'status': 'IN_PROGRESS'});
        setState(() => _currentStep++);
      } else if (_currentStep == 3) {
        final paymentMethod = widget.jobData['paymentMethod']?.toString().toUpperCase() ?? 'PAY_AFTER_SERVICE';
        final paymentStatus = widget.jobData['paymentStatus']?.toString().toUpperCase() ?? 'PENDING';
        
        if (paymentMethod == 'PAY_AFTER_SERVICE' && paymentStatus != 'PAID') {
          setState(() => _isLoading = false);
          _showPaymentCollectionSheet(bookingId);
          return;
        }
        
        await apiClient.updateJobStatus(bookingId, {'status': 'COMPLETED'});
        _socket?.emit('job:status_update', {'bookingId': bookingId, 'status': 'COMPLETED'});
        setState(() { _currentStep++; _isLoading = false; });
        
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted) {
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Job Completed Successfully!'), backgroundColor: Colors.green));
             context.go('/dashboard');
          }
        });
      }
    } on DioException catch (e) {
      if (mounted) {
        final backendMessage = e.response?.data?['message'] ?? 'Failed to update job status.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(backendMessage), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unknown error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _processPayment(String bookingId, String method) async {
    Navigator.of(context).pop(); // close sheet
    setState(() => _isLoading = true);
    try {
      final apiClient = ref.read(apiClientProvider);
      
      // Step 1: Tell Backend payment collected
      await apiClient.confirmVendorPayment(bookingId, {'method': method});
      
      // Step 2: Now that it's paid, formally end the service
      try {
        await apiClient.updateJobStatus(bookingId, {'status': 'SERVICE_ENDED'});
      } catch (_) {} // Ignore already ended errors

      _socket?.emit('job:status_update', {'bookingId': bookingId, 'status': 'COMPLETED'});
      
      if (mounted) {
        ref.invalidate(vendorJobsProvider);
        Navigator.of(context).pop(); // Back to dashboard
      }
    } on DioException catch (e) {
      if (mounted) {
        final backendMessage = e.response?.data?['message'] ?? 'Failed to process payment.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(backendMessage), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unknown error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showPaymentCollectionSheet(String bookingId) {
    bool showQR = false;
    final amount = double.tryParse(widget.jobData['totalAmount']?.toString() ?? '0') ?? 0.0;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 24),
                  const Text('Payment Collection', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Collect payment from customer securely before finishing.', style: TextStyle(color: Colors.grey.shade600, fontSize: 13), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.green.shade200)),
                    child: Column(
                      children: [
                        const Text('Amount Due', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text('₹${amount.toStringAsFixed(2)}', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.green.shade800)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  if (showQR) ...[
                    // Dummy QR Image
                    Container(
                      height: 180, width: 180,
                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.qr_code_2, size: 80, color: Colors.black87),
                            SizedBox(height: 12),
                            Text("Scan via Any UPI App", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        )
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, padding: const EdgeInsets.symmetric(vertical: 16)),
                        onPressed: () => _processPayment(bookingId, 'QR'),
                        child: const Text('Confirm QR Payment Received', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), side: const BorderSide(color: Colors.grey)),
                            icon: const Icon(Icons.qr_code, color: Colors.black87),
                            label: const Text('Show QR', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
                            onPressed: () => setSheetState(() => showQR = true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, padding: const EdgeInsets.symmetric(vertical: 16)),
                            icon: const Icon(Icons.money, color: Colors.white),
                            label: const Text('Cash Collected', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            onPressed: () => _processPayment(bookingId, 'CASH'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            );
          }
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Active Job', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Dynamic Google Map Frame
          Expanded(
            flex: 2,
            child: _currentStep < 2 ? Stack(
              children: [
                _vendorLocation != null || _customerLocation != null ? GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _vendorLocation ?? _customerLocation ?? const LatLng(20.5937, 78.9629),
                    zoom: 14,
                  ),
                  mapType: MapType.normal,
                  myLocationEnabled: true, // We draw our own marker but we can overlay Android's GPS dot
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  compassEnabled: false,
                  markers: _markers,
                  polylines: _polylines,
                  onMapCreated: (controller) {
                    _mapController = controller;
                    _fitMapBounds();
                  },
                ) : Container(
                  color: Colors.grey.shade200,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                
                // Top Right: ETA and Distance Chip
                if (_eta != null && _distance != null && _currentStep < 2) 
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4))],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.directions_car, color: AppTheme.primaryColor, size: 20),
                          const SizedBox(width: 8),
                          Text('$_eta ($_distance)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                  
                // Bottom Center: Focus/Recenter Button
                Positioned(
                  bottom: 24,
                  right: 16,
                  child: FloatingActionButton.small(
                    backgroundColor: Colors.white,
                    child: const Icon(Icons.my_location, color: Colors.black87),
                    onPressed: () => _fitMapBounds(),
                  ),
                ),
              ],
            ) : Container(
              color: const Color(0xFFFAFAFA),
              width: double.infinity,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _currentStep == 2 ? Icons.cleaning_services :
                        _currentStep == 3 ? Icons.content_cut :
                        Icons.stars,
                        size: 80,
                        color: AppTheme.primaryColor,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _currentStep == 2 ? 'Please do the job as instructed,\nwith clean and professionally.' :
                        _currentStep == 3 ? 'Service is currently active.\nProvide excellent service!' :
                        'Great job!\nNow to get your next job, be alert!',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black87, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          
          // Job Status Area
          Expanded(
            flex: 3,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(topLeft: Radius.circular(32), topRight: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, -5))
                ]
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Customer Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black87)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const CircleAvatar(radius: 24, backgroundColor: Colors.amber, child: Icon(Icons.person, color: Colors.white)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.jobData['user']?['name']?.toString() ?? 'Customer', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text(widget.jobData['service']?['name']?.toString() ?? 'Service Name', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                          ],
                        ),
                      ),
                      IconButton(
                        style: IconButton.styleFrom(backgroundColor: Colors.green.shade50),
                        icon: const Icon(Icons.call, color: Colors.green),
                        onPressed: () {},
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  const Text('Progress Status', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black87)),
                  const SizedBox(height: 20),
                  
                  // Status Stepper
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildStepIndicator('En Route', 0, Icons.directions_car_filled_outlined),
                      _buildLine(0),
                      _buildStepIndicator('Arrived', 1, Icons.location_on_outlined),
                      _buildLine(1),
                      _buildStepIndicator('Started', 2, Icons.content_cut_outlined),
                    ],
                  ),
                  
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        backgroundColor: AppTheme.primaryColor,
                      ),
                      onPressed: _isLoading ? null : _advanceStep,
                      child: _isLoading 
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                        : Text(
                            _currentStep == 0 ? 'Mark En Route' :
                            _currentStep == 1 ? 'Mark as Arrived' :
                            _currentStep == 2 ? 'Start Service' : 'Complete Job',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStepIndicator(String label, int stepIndex, IconData icon) {
    bool isCompleted = _currentStep > stepIndex;
    bool isActive = _currentStep == stepIndex;
    
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isCompleted ? Colors.green : (isActive ? AppTheme.primaryColor : Colors.grey.shade200),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: (isCompleted || isActive) ? Colors.white : Colors.grey.shade500, size: 24),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(
          color: (isCompleted || isActive) ? Colors.black87 : Colors.grey,
          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        )),
      ],
    );
  }
  
  Widget _buildLine(int stepIndex) {
    bool isCompleted = _currentStep > stepIndex;
    return Expanded(
      child: Container(
        height: 2,
        color: isCompleted ? Colors.green : Colors.grey.shade300,
      ),
    );
  }
}
