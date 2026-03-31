// lib/models/parking_model.dart

class ParkingModel {
  final String  id;
  final String  driverName;         // driver_name
  final String  guestPhone;         // guest_phone
  final String  vehicleNumber;      // vehicle_number
  final String  parkingArea;        // parking_area
  final String  parkingDetail;      // parking_detail
  final String  status;             // status
  final String? otp;

  // Timestamps
  final String? entryTime;              // Entry_time       — when Next button tapped
  final String? parkedTime;             // parked_time      — when car parked
  final String? retrieveRequestTime;    // Retrieve_request_time — when guest taps Retrieve
  final String? handoverTime;           // handover_time    — when Deliver button tapped
  final String? exitedTime;             // exited_time      — same as handover (final delivery)
  final String? retrieveTime;           // Retrieve_time    — duration: retrieveRequest → handover

  // Readable versions for display
  final String? entryTimeReadable;
  final String? parkedTimeReadable;
  final String? retrieveRequestTimeReadable;
  final String? handoverTimeReadable;

  ParkingModel({
    required this.id,
    required this.driverName,
    required this.guestPhone,
    required this.vehicleNumber,
    required this.parkingArea,
    required this.parkingDetail,
    required this.status,
    this.otp,
    this.entryTime,
    this.parkedTime,
    this.retrieveRequestTime,
    this.handoverTime,
    this.exitedTime,
    this.retrieveTime,
    this.entryTimeReadable,
    this.parkedTimeReadable,
    this.retrieveRequestTimeReadable,
    this.handoverTimeReadable,
  });

  factory ParkingModel.fromJson(Map<String, dynamic> json) {
    return ParkingModel(
      id:            json['id']             ?? '',
      driverName:    json['driver_name']    ?? '',
      guestPhone:    json['guest_phone']    ?? '',
      vehicleNumber: json['vehicle_number'] ?? '',
      parkingArea:   json['parking_area']   ?? '',
      parkingDetail: json['parking_detail'] ?? '',
      status:        json['status']         ?? '',
      otp:           json['otp']?.toString(),

      // Timestamps — backend returns {iso, readable} maps
      entryTime:           _iso(json['Entry_time']),
      parkedTime:          _iso(json['parked_time']),
      retrieveRequestTime: _iso(json['Retrieve_request_time']),
      handoverTime:        _iso(json['handover_time']),
      exitedTime:          _iso(json['exited_time']),
      retrieveTime:        json['Retrieve_time']?.toString(),

      entryTimeReadable:           _readable(json['Entry_time']),
      parkedTimeReadable:          _readable(json['parked_time']),
      retrieveRequestTimeReadable: _readable(json['Retrieve_request_time']),
      handoverTimeReadable:        _readable(json['handover_time']),
    );
  }

  static String? _iso(dynamic ts) =>
      ts is Map ? ts['iso'] as String? : null;

  static String? _readable(dynamic ts) =>
      ts is Map ? ts['readable'] as String? : null;

  Map<String, dynamic> toJson() => {
    'driver_name':    driverName,
    'guest_phone':    guestPhone,
    'vehicle_number': vehicleNumber,
    'parking_area':   parkingArea,
    'parking_detail': parkingDetail,
    'status':         status,
  };
}