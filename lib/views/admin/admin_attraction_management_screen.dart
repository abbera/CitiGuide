import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../services/firebase_service.dart';
import '../../services/cloudinary_service.dart';
import '../../config/constants.dart';
import '../../widgets/admin_bottom_app_bar.dart';

class AdminAttractionManagementScreen extends StatefulWidget {
  const AdminAttractionManagementScreen({super.key});

  @override
  State<AdminAttractionManagementScreen> createState() =>
      _AdminAttractionManagementScreenState();
}

class _AdminAttractionManagementScreenState
    extends State<AdminAttractionManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _contactController = TextEditingController();
  final _websiteController = TextEditingController();
  final _openingHoursController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();

  bool _isLoading = false;
  bool _isUploadingImage = false;
  List<Map<String, dynamic>> _attractions = [];
  List<Map<String, dynamic>> _cities = [];
  bool _isAdding = false;
  bool _isEditing = false;
  String? _editingAttractionId;
  String? _imageUrl;
  Uint8List? _imageBytes;
  String _selectedCategory = 'Restaurant';
  String? _selectedCityId;
  String _status = 'active';
  final ImagePicker _picker = ImagePicker();

  // Google Maps
  GoogleMapController? _mapController;
  LatLng _selectedLocation = const LatLng(
    24.8607,
    67.0011,
  ); // Default: Karachi, Pakistan
  final Set<Marker> _markers = {};
  bool _isMapLoading = true;
  bool _mapLoadError = false;
  String? _mapErrorMessage;

  // Responsive helper methods
  bool _isMobile(double width) => width < 600;
  bool _isTablet(double width) => width >= 600 && width < 1024;

  @override
  void initState() {
    super.initState();
    _loadAttractions();
    _loadCities();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _contactController.dispose();
    _websiteController.dispose();
    _openingHoursController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadCities() async {
    try {
      final snapshot = await FirebaseService.firestore
          .collection(AppConstants.citiesCollection)
          .where('status', isEqualTo: 'active')
          .get();

      setState(() {
        _cities = snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();
      });
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _loadAttractions() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final snapshot = await FirebaseService.firestore
          .collection(AppConstants.attractionsCollection)
          .orderBy('createdAt', descending: true)
          .get();

      setState(() {
        _attractions = snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _isUploadingImage = true;
        });

        final bytes = await image.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _isUploadingImage = false;
        });
      }
    } catch (e) {
      setState(() {
        _isUploadingImage = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: ${e.toString()}')),
        );
      }
    }
  }

  Future<String?> _uploadImage() async {
    if (_imageBytes == null) return _imageUrl;

    setState(() {
      _isUploadingImage = true;
    });

    try {
      // Upload to Cloudinary
      final url = await CloudinaryService().uploadImage(
        imageBytes: _imageBytes!,
        folder: 'attraction_images',
        fileName: 'attraction_${DateTime.now().millisecondsSinceEpoch}',
      );

      setState(() {
        _isUploadingImage = false;
      });

      return url;
    } catch (e) {
      setState(() {
        _isUploadingImage = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    e.toString().contains('Cloudinary')
                        ? e.toString()
                        : 'Image upload error: ${e.toString()}',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }
      return null;
    }
  }

  Future<void> _saveAttraction() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        String? imageUrl = await _uploadImage();
        if (imageUrl == null && _imageBytes != null) {
          throw Exception('Failed to upload image');
        }

        final attractionData = {
          'name': _nameController.text.trim(),
          'description': _descriptionController.text.trim(),
          'category': _selectedCategory,
          'cityId': _selectedCityId ?? '',
          'contactNumber': _contactController.text.trim(),
          'websiteUrl': _websiteController.text.trim(),
          'openingHours': _openingHoursController.text.trim(),
          // Validate coordinates - allow saving even if map fails
          'latitude': () {
            final lat = double.tryParse(_latitudeController.text.trim());
            return (lat != null && lat >= -90 && lat <= 90) ? lat : 0.0;
          }(),
          'longitude': () {
            final lng = double.tryParse(_longitudeController.text.trim());
            return (lng != null && lng >= -180 && lng <= 180) ? lng : 0.0;
          }(),
          'imageUrl': imageUrl ?? _imageUrl ?? '',
          'status': _status,
          'rating': _isEditing ? null : 0.0,
          'reviewCount': _isEditing ? null : 0,
          'updatedAt': DateTime.now().toIso8601String(),
        };

        if (_isEditing && _editingAttractionId != null) {
          await FirebaseService.firestore
              .collection(AppConstants.attractionsCollection)
              .doc(_editingAttractionId)
              .update(attractionData);
        } else {
          attractionData['createdAt'] = DateTime.now().toIso8601String();
          await FirebaseService.firestore
              .collection(AppConstants.attractionsCollection)
              .add(attractionData);
        }

        _resetForm();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _isEditing
                    ? 'Attraction updated successfully!'
                    : 'Attraction added successfully!',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }

        _loadAttractions();
      } catch (e) {
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Error: ${e.toString()}')),
                ],
              ),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      }
    }
  }

  void _resetForm() {
    setState(() {
      _isAdding = false;
      _isEditing = false;
      _editingAttractionId = null;
      _nameController.clear();
      _descriptionController.clear();
      _contactController.clear();
      _websiteController.clear();
      _openingHoursController.clear();
      _latitudeController.clear();
      _longitudeController.clear();
      _imageUrl = null;
      _imageBytes = null;
      _selectedCategory = 'Restaurant';
      _selectedCityId = null;
      _status = 'active';
      _isLoading = false;
      _isUploadingImage = false;
      _selectedLocation = const LatLng(
        24.8607,
        67.0011,
      ); // Reset to default (Karachi)
      _markers.clear();
      _mapLoadError = false;
      _isMapLoading = true;
      _mapErrorMessage = null;
      if (!_mapLoadError) {
        _updateMarker(_selectedLocation);
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(_selectedLocation, 15.0),
        );
      }
    });
  }

  void _editAttraction(Map<String, dynamic> attraction) {
    final lat = attraction['latitude'] ?? 0.0;
    final lng = attraction['longitude'] ?? 0.0;

    setState(() {
      _isEditing = true;
      _isAdding = true;
      _editingAttractionId = attraction['id'];
      _nameController.text = attraction['name'] ?? '';
      _descriptionController.text = attraction['description'] ?? '';
      _contactController.text = attraction['contactNumber'] ?? '';
      _websiteController.text = attraction['websiteUrl'] ?? '';
      _openingHoursController.text = attraction['openingHours'] ?? '';
      _latitudeController.text = lat.toString();
      _longitudeController.text = lng.toString();
      _imageUrl = attraction['imageUrl'];
      _selectedCategory = attraction['category'] ?? 'Restaurant';
      _selectedCityId = attraction['cityId'];
      _status = attraction['status'] ?? 'active';

      // Update map location if coordinates exist
      if (lat != 0.0 && lng != 0.0) {
        _selectedLocation = LatLng(lat.toDouble(), lng.toDouble());
        _updateMarker(_selectedLocation);
        // Move camera to location
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(_selectedLocation, 15.0),
        );
      }
    });
  }

  void _updateMarker(LatLng position) {
    setState(() {
      _selectedLocation = position;
      _markers.clear();
      _markers.add(
        Marker(
          markerId: const MarkerId('selected_location'),
          position: position,
          draggable: true,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          onDragEnd: (newPosition) {
            _updateLocationFromMap(newPosition);
          },
        ),
      );
      _latitudeController.text = position.latitude.toStringAsFixed(6);
      _longitudeController.text = position.longitude.toStringAsFixed(6);
    });
  }

  void _updateLocationFromMap(LatLng position) {
    setState(() {
      _selectedLocation = position;
      _latitudeController.text = position.latitude.toStringAsFixed(6);
      _longitudeController.text = position.longitude.toStringAsFixed(6);
    });
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    setState(() {
      _isMapLoading = false;
      _mapLoadError = false;
    });
    _updateMarker(_selectedLocation);
  }

  void _onMapTap(LatLng position) {
    _updateLocationFromMap(position);
    _updateMarker(position);
  }

  void _handleMapError() {
    setState(() {
      _mapLoadError = true;
      _isMapLoading = false;
      _mapErrorMessage =
          'Google Maps could not be loaded. Please enter coordinates manually.';
    });
  }

  Widget _buildGoogleMap() {
    try {
      return Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _selectedLocation,
              zoom: 15.0,
            ),
            markers: _markers,
            onMapCreated: _onMapCreated,
            onTap: _onMapTap,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: true,
            mapType: MapType.normal,
            onCameraIdle: () {
              // Handle any camera idle events if needed
            },
          ),
          if (_isMapLoading)
            Container(
              color: Colors.white.withValues(alpha: 0.8),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      );
    } catch (e) {
      // If GoogleMap widget fails to initialize, show fallback
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleMapError();
      });
      return _buildMapFallback();
    }
  }

  Widget _buildMapFallback() {
    return Container(
      color: Colors.grey[100],
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.map_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Map Not Available',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _mapErrorMessage ?? 'Please enter latitude and longitude manually',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.info_outline, color: AppTheme.primaryBlue, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'You can still add attractions by entering coordinates below',
                    style: TextStyle(fontSize: 12, color: AppTheme.primaryBlue),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAttraction(String attractionId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.delete, color: Colors.red, size: 28),
            const SizedBox(width: 12),
            const Text('Delete Attraction'),
          ],
        ),
        content: const Text('Are you sure you want to delete this attraction?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete == true && mounted) {
      try {
        await FirebaseService.firestore
            .collection(AppConstants.attractionsCollection)
            .doc(attractionId)
            .delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Attraction deleted successfully!'),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }

        _loadAttractions();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Error: ${e.toString()}')),
                ],
              ),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    return Scaffold(
      backgroundColor: AppTheme.veryLightBlue,
      appBar: AppBar(
        title: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 600;
            final iconSize = isMobile ? 20.0 : 24.0;
            final iconPadding = isMobile ? 6.0 : 8.0;
            final spacing = isMobile ? 8.0 : 12.0;
            final titleText = isMobile
                ? 'Attractions'
                : 'Attraction Management';

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                      padding: EdgeInsets.all(iconPadding),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.place, size: iconSize),
                    )
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      end: const Offset(1, 1),
                      duration: 700.ms,
                    ),
                SizedBox(width: spacing),
                Flexible(
                  child:
                      Text(
                            titleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: isMobile ? 16 : 18),
                          )
                          .animate()
                          .fadeIn(duration: 600.ms, delay: 100.ms)
                          .slideX(
                            begin: -0.2,
                            end: 0,
                            duration: 700.ms,
                            delay: 100.ms,
                          ),
                ),
              ],
            );
          },
        ),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading && !_isAdding
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Add/Edit Attraction Form
                if (_isAdding)
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(30),
                          bottomRight: Radius.circular(30),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(isTablet ? 32.0 : 20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Header
                              Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          AppTheme.accentYellow,
                                          AppTheme.accentYellow.withValues(
                                            alpha: 0.8,
                                          ),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(
                                                  alpha: 0.2,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Icon(
                                                _isEditing
                                                    ? Icons.edit_rounded
                                                    : Icons
                                                          .add_business_rounded,
                                                color: Colors.white,
                                                size: 28,
                                              ),
                                            )
                                            .animate()
                                            .fadeIn(duration: 600.ms)
                                            .scale(
                                              begin: const Offset(0.8, 0.8),
                                              end: const Offset(1, 1),
                                              duration: 700.ms,
                                            ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                    _isEditing
                                                        ? 'Edit Attraction'
                                                        : 'Add New Attraction',
                                                    style: const TextStyle(
                                                      fontSize: 24,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.white,
                                                    ),
                                                  )
                                                  .animate()
                                                  .fadeIn(
                                                    duration: 600.ms,
                                                    delay: 100.ms,
                                                  )
                                                  .slideX(
                                                    begin: -0.2,
                                                    end: 0,
                                                    duration: 700.ms,
                                                    delay: 100.ms,
                                                  ),
                                              const SizedBox(height: 4),
                                              Text(
                                                    _isEditing
                                                        ? 'Update attraction information'
                                                        : 'Create a new attraction entry',
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.9,
                                                          ),
                                                    ),
                                                  )
                                                  .animate()
                                                  .fadeIn(
                                                    duration: 600.ms,
                                                    delay: 200.ms,
                                                  )
                                                  .slideX(
                                                    begin: -0.2,
                                                    end: 0,
                                                    duration: 700.ms,
                                                    delay: 200.ms,
                                                  ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms)
                                  .slideY(
                                    begin: -0.3,
                                    end: 0,
                                    duration: 700.ms,
                                  ),
                              const SizedBox(height: 24),
                              TextFormField(
                                    controller: _nameController,
                                    decoration: InputDecoration(
                                      labelText: 'Attraction Name *',
                                      hintText: 'Enter attraction name',
                                      prefixIcon: const Icon(Icons.place),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Please enter attraction name';
                                      }
                                      return null;
                                    },
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 300.ms)
                                  .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    duration: 600.ms,
                                    delay: 300.ms,
                                  ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                    value: _selectedCategory,
                                    decoration: InputDecoration(
                                      labelText: 'Category *',
                                      prefixIcon: const Icon(Icons.category),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                    ),
                                    items:
                                        [
                                              'Restaurant',
                                              'Hotel',
                                              'Event',
                                              'Place',
                                            ]
                                            .map(
                                              (category) => DropdownMenuItem(
                                                value: category,
                                                child: Text(category),
                                              ),
                                            )
                                            .toList(),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedCategory = value!;
                                      });
                                    },
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 400.ms)
                                  .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    duration: 600.ms,
                                    delay: 400.ms,
                                  ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                    value: _selectedCityId,
                                    decoration: InputDecoration(
                                      labelText: 'City *',
                                      prefixIcon: const Icon(
                                        Icons.location_city,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                    ),
                                    items: _cities
                                        .map<DropdownMenuItem<String>>(
                                          (city) => DropdownMenuItem<String>(
                                            value: city['id'] as String?,
                                            child: Text(
                                              city['name'] ?? 'Unknown',
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedCityId = value;
                                      });
                                    },
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Please select a city';
                                      }
                                      return null;
                                    },
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 500.ms)
                                  .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    duration: 600.ms,
                                    delay: 500.ms,
                                  ),
                              const SizedBox(height: 16),
                              TextFormField(
                                    controller: _descriptionController,
                                    maxLines: 4,
                                    decoration: InputDecoration(
                                      labelText: 'Description *',
                                      hintText: 'Enter attraction description',
                                      prefixIcon: const Icon(Icons.description),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Please enter description';
                                      }
                                      return null;
                                    },
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 600.ms)
                                  .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    duration: 600.ms,
                                    delay: 600.ms,
                                  ),
                              const SizedBox(height: 20),
                              // Image Picker with Loading
                              Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Attraction Image',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      GestureDetector(
                                        onTap: _isUploadingImage
                                            ? null
                                            : _pickImage,
                                        child: Container(
                                          height: 200,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[100],
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: AppTheme.primaryBlue
                                                  .withValues(alpha: 0.3),
                                              width: 2,
                                              style: BorderStyle.solid,
                                            ),
                                          ),
                                          child: Stack(
                                            children: [
                                              if (_isUploadingImage)
                                                Center(
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      const CircularProgressIndicator(),
                                                      const SizedBox(
                                                        height: 16,
                                                      ),
                                                      Text(
                                                        'Loading image...',
                                                        style: TextStyle(
                                                          color:
                                                              Colors.grey[600],
                                                          fontSize: 14,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                )
                                              else if (_imageBytes != null)
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(18),
                                                  child: Image.memory(
                                                    _imageBytes!,
                                                    fit: BoxFit.cover,
                                                    width: double.infinity,
                                                  ),
                                                )
                                              else if (_imageUrl != null &&
                                                  _imageUrl!.isNotEmpty)
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(18),
                                                  child: Image.network(
                                                    _imageUrl!,
                                                    fit: BoxFit.cover,
                                                    width: double.infinity,
                                                  ),
                                                )
                                              else
                                                Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.all(
                                                            20,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: AppTheme
                                                            .accentYellow
                                                            .withValues(
                                                              alpha: 0.1,
                                                            ),
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: Icon(
                                                        Icons
                                                            .add_photo_alternate_rounded,
                                                        size: 50,
                                                        color: AppTheme
                                                            .accentYellow,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 16),
                                                    Text(
                                                      'Tap to add image',
                                                      style: TextStyle(
                                                        color: Colors.grey[600],
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      'Recommended: 1200x800px',
                                                      style: TextStyle(
                                                        color: Colors.grey[500],
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              if (_imageBytes != null ||
                                                  (_imageUrl != null &&
                                                      _imageUrl!.isNotEmpty))
                                                Positioned(
                                                  top: 8,
                                                  right: 8,
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      color: Colors.white,
                                                      shape: BoxShape.circle,
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors.black
                                                              .withValues(
                                                                alpha: 0.2,
                                                              ),
                                                          blurRadius: 8,
                                                        ),
                                                      ],
                                                    ),
                                                    child: IconButton(
                                                      icon: const Icon(
                                                        Icons.close,
                                                        size: 20,
                                                      ),
                                                      color: Colors.red,
                                                      onPressed: () {
                                                        setState(() {
                                                          _imageBytes = null;
                                                          _imageUrl = null;
                                                        });
                                                      },
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 700.ms)
                                  .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    duration: 600.ms,
                                    delay: 700.ms,
                                  ),
                              const SizedBox(height: 20),
                              TextFormField(
                                    controller: _contactController,
                                    decoration: InputDecoration(
                                      labelText: 'Contact Number',
                                      hintText: 'Enter contact number',
                                      prefixIcon: const Icon(Icons.phone),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                    ),
                                    keyboardType: TextInputType.phone,
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 800.ms)
                                  .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    duration: 600.ms,
                                    delay: 800.ms,
                                  ),
                              const SizedBox(height: 20),
                              TextFormField(
                                    controller: _websiteController,
                                    decoration: InputDecoration(
                                      labelText: 'Website URL',
                                      hintText: 'Enter website URL',
                                      prefixIcon: const Icon(Icons.language),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      filled: true,
                                      fillColor: Colors.grey[50],
                                    ),
                                    keyboardType: TextInputType.url,
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 900.ms)
                                  .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    duration: 600.ms,
                                    delay: 900.ms,
                                  ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: _openingHoursController,
                                decoration: InputDecoration(
                                  labelText: 'Opening Hours',
                                  hintText: 'e.g., Mon-Fri: 9 AM - 6 PM',
                                  prefixIcon: const Icon(Icons.access_time),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Google Maps Section
                              Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[50],
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.grey[300]!,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.map,
                                              color: AppTheme.primaryBlue,
                                            ),
                                            const SizedBox(width: 8),
                                            const Text(
                                              'Select Location on Map',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          _mapLoadError
                                              ? 'Enter latitude and longitude manually below'
                                              : 'Click on the map or drag the marker to set the location',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Container(
                                          height: 300,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: Colors.grey[300]!,
                                            ),
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            child: _mapLoadError
                                                ? _buildMapFallback()
                                                : _buildGoogleMap(),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: TextFormField(
                                                controller: _latitudeController,
                                                decoration: InputDecoration(
                                                  labelText: 'Latitude',
                                                  hintText: '0.0',
                                                  prefixIcon: const Icon(
                                                    Icons.location_on,
                                                  ),
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                  ),
                                                  filled: true,
                                                  fillColor: Colors.white,
                                                ),
                                                keyboardType:
                                                    const TextInputType.numberWithOptions(
                                                      decimal: true,
                                                    ),
                                                onChanged: (value) {
                                                  final lat = double.tryParse(
                                                    value,
                                                  );
                                                  if (lat != null &&
                                                      lat >= -90 &&
                                                      lat <= 90) {
                                                    setState(() {
                                                      _selectedLocation =
                                                          LatLng(
                                                            lat,
                                                            _selectedLocation
                                                                .longitude,
                                                          );
                                                      if (!_mapLoadError &&
                                                          _mapController !=
                                                              null) {
                                                        _updateMarker(
                                                          _selectedLocation,
                                                        );
                                                      }
                                                    });
                                                  }
                                                },
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: TextFormField(
                                                controller:
                                                    _longitudeController,
                                                decoration: InputDecoration(
                                                  labelText: 'Longitude',
                                                  hintText: '0.0',
                                                  prefixIcon: const Icon(
                                                    Icons.location_on,
                                                  ),
                                                  border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                  ),
                                                  filled: true,
                                                  fillColor: Colors.white,
                                                ),
                                                keyboardType:
                                                    const TextInputType.numberWithOptions(
                                                      decimal: true,
                                                    ),
                                                onChanged: (value) {
                                                  final lng = double.tryParse(
                                                    value,
                                                  );
                                                  if (lng != null &&
                                                      lng >= -180 &&
                                                      lng <= 180) {
                                                    setState(() {
                                                      _selectedLocation =
                                                          LatLng(
                                                            _selectedLocation
                                                                .latitude,
                                                            lng,
                                                          );
                                                      if (!_mapLoadError &&
                                                          _mapController !=
                                                              null) {
                                                        _updateMarker(
                                                          _selectedLocation,
                                                        );
                                                      }
                                                    });
                                                  }
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 1100.ms)
                                  .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    duration: 600.ms,
                                    delay: 1100.ms,
                                  ),
                              const SizedBox(height: 20),
                              // Status Toggle
                              Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[50],
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.grey[300]!,
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color:
                                                (_status == 'active'
                                                        ? Colors.green
                                                        : Colors.red)
                                                    .withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Icon(
                                            _status == 'active'
                                                ? Icons.check_circle
                                                : Icons.cancel,
                                            color: _status == 'active'
                                                ? Colors.green
                                                : Colors.red,
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Status',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: Colors.grey[600],
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                _status == 'active'
                                                    ? 'Active'
                                                    : 'Inactive',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: _status == 'active'
                                                      ? Colors.green
                                                      : Colors.red,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Switch(
                                          value: _status == 'active',
                                          onChanged: (value) {
                                            setState(() {
                                              _status = value
                                                  ? 'active'
                                                  : 'inactive';
                                            });
                                          },
                                          activeColor: Colors.green,
                                          inactiveThumbColor: Colors.red,
                                          inactiveTrackColor: Colors.red
                                              .withValues(alpha: 0.3),
                                        ),
                                      ],
                                    ),
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 1200.ms)
                                  .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    duration: 600.ms,
                                    delay: 1200.ms,
                                  ),
                              const SizedBox(height: 32),
                              Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed:
                                              (_isLoading || _isUploadingImage)
                                              ? null
                                              : _saveAttraction,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                AppTheme.accentYellow,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 18,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                            elevation: 2,
                                          ),
                                          child: _isLoading || _isUploadingImage
                                              ? const SizedBox(
                                                  height: 24,
                                                  width: 24,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2.5,
                                                        color: Colors.white,
                                                      ),
                                                )
                                              : Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      _isEditing
                                                          ? Icons.update
                                                          : Icons.add,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      _isEditing
                                                          ? 'Update Attraction'
                                                          : 'Add Attraction',
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      OutlinedButton(
                                        onPressed:
                                            (_isLoading || _isUploadingImage)
                                            ? null
                                            : _resetForm,
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 18,
                                            horizontal: 24,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                        ),
                                        child: const Text('Cancel'),
                                      ),
                                    ],
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 1300.ms)
                                  .slideY(
                                    begin: 0.2,
                                    end: 0,
                                    duration: 600.ms,
                                    delay: 1300.ms,
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.3, end: 0, duration: 600.ms),

                // Attractions List - Table View
                if (!_isAdding)
                  Expanded(
                    child: _attractions.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                      padding: const EdgeInsets.all(32),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.05,
                                            ),
                                            blurRadius: 20,
                                          ),
                                        ],
                                      ),
                                      child: Icon(
                                        Icons.place_outlined,
                                        size: 80,
                                        color: Colors.grey[400],
                                      ),
                                    )
                                    .animate()
                                    .fadeIn(duration: 600.ms)
                                    .scale(
                                      begin: const Offset(0.8, 0.8),
                                      end: const Offset(1, 1),
                                      duration: 800.ms,
                                    ),
                                const SizedBox(height: 24),
                                Text(
                                      'No attractions yet',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey[700],
                                      ),
                                    )
                                    .animate()
                                    .fadeIn(duration: 600.ms, delay: 200.ms)
                                    .slideY(
                                      begin: 0.2,
                                      end: 0,
                                      duration: 600.ms,
                                      delay: 200.ms,
                                    ),
                                const SizedBox(height: 8),
                                Text(
                                      'Add your first attraction to get started',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                      ),
                                    )
                                    .animate()
                                    .fadeIn(duration: 600.ms, delay: 400.ms)
                                    .slideY(
                                      begin: 0.2,
                                      end: 0,
                                      duration: 600.ms,
                                      delay: 400.ms,
                                    ),
                              ],
                            ),
                          )
                        : _buildAttractionsTable(screenWidth),
                  ),
              ],
            ),
      floatingActionButton: !_isAdding
          ? FloatingActionButton.extended(
                  onPressed: () {
                    setState(() {
                      _isAdding = true;
                      _isEditing = false;
                    });
                  },
                  backgroundColor: AppTheme.accentYellow,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Attraction'),
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 300.ms)
                .scale(
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1, 1),
                  duration: 700.ms,
                  delay: 300.ms,
                )
          : null,
      bottomNavigationBar: const AdminBottomAppBar(
        currentRoute: AppRoutes.adminAttractionManagement,
      ),
    );
  }

  Widget _buildAttractionsTable(double screenWidth) {
    final isMobile = _isMobile(screenWidth);
    final isTablet = _isTablet(screenWidth);

    if (isMobile) {
      // Mobile: Card view
      return ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: _attractions.length,
        itemBuilder: (context, index) {
          final attraction = _attractions[index];
          return _buildAttractionCard(attraction, index);
        },
      );
    } else {
      // Tablet/Desktop: Table view
      return LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.all(isTablet ? 16.0 : 24.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Table Header
                        Container(
                          padding: EdgeInsets.all(isTablet ? 16 : 20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppTheme.accentYellow,
                                AppTheme.accentYellow.withValues(alpha: 0.8),
                              ],
                            ),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(20),
                              topRight: Radius.circular(20),
                            ),
                          ),
                          child: LayoutBuilder(
                            builder: (context, headerConstraints) {
                              final minWidth = isTablet ? 800.0 : 1000.0;
                              return ConstrainedBox(
                                constraints: BoxConstraints(minWidth: minWidth),
                                child: Row(
                                  children: [
                                    _buildTableHeader(
                                      'Image',
                                      isTablet ? 70 : 80,
                                      isTablet,
                                      headerConstraints.maxWidth,
                                    ),
                                    _buildTableHeader(
                                      'Name',
                                      isTablet ? 120 : 150,
                                      isTablet,
                                      headerConstraints.maxWidth,
                                    ),
                                    _buildTableHeader(
                                      'Category',
                                      isTablet ? 100 : 120,
                                      isTablet,
                                      headerConstraints.maxWidth,
                                    ),
                                    Expanded(
                                      child: _buildTableHeader(
                                        'Description',
                                        null,
                                        isTablet,
                                        headerConstraints.maxWidth,
                                      ),
                                    ),
                                    _buildTableHeader(
                                      'Status',
                                      isTablet ? 90 : 100,
                                      isTablet,
                                      headerConstraints.maxWidth,
                                    ),
                                    _buildTableHeader(
                                      'Actions',
                                      isTablet ? 130 : 150,
                                      isTablet,
                                      headerConstraints.maxWidth,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        // Table Rows
                        ...List.generate(_attractions.length, (index) {
                          final attraction = _attractions[index];
                          return _buildTableRow(attraction, index, isTablet);
                        }),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    }
  }

  Widget _buildTableHeader(
    String title,
    double? width,
    bool isTablet,
    double availableWidth,
  ) {
    Widget headerWidget = Text(
      title,
      style: TextStyle(
        fontSize: isTablet ? 12 : 14,
        fontWeight: FontWeight.bold,
        color: Colors.white,
        letterSpacing: 0.3,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    if (width != null) {
      return SizedBox(width: width, child: headerWidget);
    } else {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        child: headerWidget,
      );
    }
  }

  Widget _buildTableRow(
    Map<String, dynamic> attraction,
    int index,
    bool isTablet,
  ) {
    final status = attraction['status'] ?? 'active';
    final isActive = status == 'active';
    final category = attraction['category'] ?? 'Unknown';

    return Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Colors.grey[200]!, width: 1),
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _editAttraction(attraction),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final minWidth = isTablet ? 800.0 : 1000.0;
                  return ConstrainedBox(
                    constraints: BoxConstraints(minWidth: minWidth),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? 12.0 : 16.0,
                        vertical: 12.0,
                      ),
                      child: Row(
                        children: [
                          // Image
                          SizedBox(
                            width: isTablet ? 70 : 80,
                            child: Container(
                              width: isTablet ? 50 : 60,
                              height: isTablet ? 50 : 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                gradient: isActive
                                    ? LinearGradient(
                                        colors: [
                                          AppTheme.accentYellow,
                                          AppTheme.accentYellow.withValues(
                                            alpha: 0.7,
                                          ),
                                        ],
                                      )
                                    : null,
                                color: isActive ? null : Colors.grey[300],
                                image:
                                    attraction['imageUrl'] != null &&
                                        attraction['imageUrl']
                                            .toString()
                                            .isNotEmpty
                                    ? DecorationImage(
                                        image: NetworkImage(
                                          attraction['imageUrl'],
                                        ),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child:
                                  attraction['imageUrl'] == null ||
                                      attraction['imageUrl'].toString().isEmpty
                                  ? Icon(
                                      Icons.place,
                                      color: Colors.white,
                                      size: isTablet ? 24 : 28,
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Name
                          SizedBox(
                            width: isTablet ? 120 : 150,
                            child: Text(
                              attraction['name'] ?? 'Unknown',
                              style: TextStyle(
                                fontSize: isTablet ? 13 : 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Category
                          SizedBox(
                            width: isTablet ? 100 : 120,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                category,
                                style: TextStyle(
                                  color: AppTheme.primaryBlue,
                                  fontSize: isTablet ? 11 : 12,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Description
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4.0,
                              ),
                              child: Text(
                                attraction['description'] ?? '',
                                style: TextStyle(
                                  fontSize: isTablet ? 12 : 13,
                                  color: Colors.grey[600],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Status
                          SizedBox(
                            width: isTablet ? 90 : 100,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: isActive
                                    ? LinearGradient(
                                        colors: [
                                          Colors.green.shade400,
                                          Colors.green.shade600,
                                        ],
                                      )
                                    : LinearGradient(
                                        colors: [
                                          Colors.red.shade400,
                                          Colors.red.shade600,
                                        ],
                                      ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isActive
                                        ? Icons.check_circle
                                        : Icons.cancel,
                                    color: Colors.white,
                                    size: 12,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      isActive ? 'Active' : 'Inactive',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Actions
                          SizedBox(
                            width: isTablet ? 100 : 130,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryBlue.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: IconButton(
                                    padding: EdgeInsets.all(isTablet ? 6 : 8),
                                    constraints: const BoxConstraints(),
                                    icon: Icon(
                                      Icons.edit_rounded,
                                      color: AppTheme.primaryBlue,
                                      size: isTablet ? 18 : 20,
                                    ),
                                    onPressed: () =>
                                        _editAttraction(attraction),
                                    tooltip: 'Edit',
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: IconButton(
                                    padding: EdgeInsets.all(isTablet ? 6 : 8),
                                    constraints: const BoxConstraints(),
                                    icon: Icon(
                                      Icons.delete_rounded,
                                      color: Colors.red,
                                      size: isTablet ? 18 : 20,
                                    ),
                                    onPressed: () =>
                                        _deleteAttraction(attraction['id']),
                                    tooltip: 'Delete',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms, delay: (index * 50).ms)
        .slideX(begin: -0.1, end: 0, duration: 500.ms, delay: (index * 50).ms);
  }

  Widget _buildAttractionCard(Map<String, dynamic> attraction, int index) {
    final status = attraction['status'] ?? 'active';
    final isActive = status == 'active';
    final category = attraction['category'] ?? 'Unknown';

    return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 15,
                offset: const Offset(0, 5),
                spreadRadius: 0,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _editAttraction(attraction),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image/Avatar
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: isActive
                            ? LinearGradient(
                                colors: [
                                  AppTheme.accentYellow,
                                  AppTheme.accentYellow.withValues(alpha: 0.7),
                                ],
                              )
                            : null,
                        color: isActive ? null : Colors.grey[300],
                        image:
                            attraction['imageUrl'] != null &&
                                attraction['imageUrl'].toString().isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(attraction['imageUrl']),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child:
                          attraction['imageUrl'] == null ||
                              attraction['imageUrl'].toString().isEmpty
                          ? Icon(Icons.place, color: Colors.white, size: 28)
                          : null,
                    ),
                    const SizedBox(width: 12),

                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  attraction['name'] ?? 'Unknown',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  gradient: isActive
                                      ? LinearGradient(
                                          colors: [
                                            Colors.green.shade400,
                                            Colors.green.shade600,
                                          ],
                                        )
                                      : LinearGradient(
                                          colors: [
                                            Colors.red.shade400,
                                            Colors.red.shade600,
                                          ],
                                        ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isActive
                                          ? Icons.check_circle
                                          : Icons.cancel,
                                      color: Colors.white,
                                      size: 12,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isActive ? 'Active' : 'Inactive',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBlue.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              category,
                              style: TextStyle(
                                color: AppTheme.primaryBlue,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            attraction['description'] ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),
                    // Actions
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: IconButton(
                            padding: const EdgeInsets.all(8),
                            constraints: const BoxConstraints(),
                            icon: const Icon(
                              Icons.edit_rounded,
                              color: AppTheme.primaryBlue,
                              size: 18,
                            ),
                            onPressed: () => _editAttraction(attraction),
                            tooltip: 'Edit',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: IconButton(
                            padding: const EdgeInsets.all(8),
                            constraints: const BoxConstraints(),
                            icon: const Icon(
                              Icons.delete_rounded,
                              color: Colors.red,
                              size: 18,
                            ),
                            onPressed: () =>
                                _deleteAttraction(attraction['id']),
                            tooltip: 'Delete',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms, delay: (index * 50).ms)
        .slideY(begin: 0.2, end: 0, duration: 500.ms, delay: (index * 50).ms)
        .scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1, 1),
          duration: 500.ms,
          delay: (index * 50).ms,
        );
  }
}
