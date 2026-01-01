import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../services/firebase_service.dart';
import '../../services/cloudinary_service.dart';
import '../../config/constants.dart';
import '../../widgets/admin_bottom_app_bar.dart';


class AdminCityManagementScreen extends StatefulWidget {
  const AdminCityManagementScreen({super.key});

  @override
  State<AdminCityManagementScreen> createState() => _AdminCityManagementScreenState();
}

class _AdminCityManagementScreenState extends State<AdminCityManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isLoading = false;
  bool _isUploadingImage = false;
  List<Map<String, dynamic>> _cities = [];
  bool _isAdding = false;
  bool _isEditing = false;
  String? _editingCityId;
  String? _imageUrl;
  Uint8List? _imageBytes;
  String _status = 'active';
  final ImagePicker _picker = ImagePicker();

  // Responsive helper methods
  bool _isMobile(double width) => width < 600;
  bool _isTablet(double width) => width >= 600 && width < 1024;

  @override
  void initState() {
    super.initState();
    _loadCities();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadCities() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final snapshot = await FirebaseService.firestore
          .collection(AppConstants.citiesCollection)
          .orderBy('createdAt', descending: true)
          .get();

      setState(() {
        _cities = snapshot.docs.map((doc) {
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
        folder: 'city_images',
        fileName: 'city_${DateTime.now().millisecondsSinceEpoch}',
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 5),
          ),
        );
      }
      return null;
    }
  }

  Future<void> _saveCity() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        String? imageUrl = await _uploadImage();
        if (imageUrl == null && _imageBytes != null) {
          throw Exception('Failed to upload image');
        }

        final cityData = {
          'name': _nameController.text.trim(),
          'description': _descriptionController.text.trim(),
          'imageUrl': imageUrl ?? _imageUrl ?? '',
          'status': _status,
          'updatedAt': DateTime.now().toIso8601String(),
        };

        if (_isEditing && _editingCityId != null) {
          await FirebaseService.firestore
              .collection(AppConstants.citiesCollection)
              .doc(_editingCityId)
              .update(cityData);
        } else {
          cityData['createdAt'] = DateTime.now().toIso8601String();
          await FirebaseService.firestore
              .collection(AppConstants.citiesCollection)
              .add(cityData);
        }

        _resetForm();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(_isEditing ? 'City updated successfully!' : 'City added successfully!'),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }

        _loadCities();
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
      _editingCityId = null;
      _nameController.clear();
      _descriptionController.clear();
      _imageUrl = null;
      _imageBytes = null;
      _status = 'active';
      _isLoading = false;
      _isUploadingImage = false;
    });
  }

  void _editCity(Map<String, dynamic> city) {
    setState(() {
      _isEditing = true;
      _isAdding = true;
      _editingCityId = city['id'];
      _nameController.text = city['name'] ?? '';
      _descriptionController.text = city['description'] ?? '';
      _imageUrl = city['imageUrl'];
      _status = city['status'] ?? 'active';
    });
  }

  Future<void> _deleteCity(String cityId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.delete, color: Colors.red, size: 28),
            const SizedBox(width: 12),
            const Text('Delete City'),
          ],
        ),
        content: const Text('Are you sure you want to delete this city?'),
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
            .collection(AppConstants.citiesCollection)
            .doc(cityId)
            .delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('City deleted successfully!')),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }

        _loadCities();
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.location_city, size: 24),
            )
                .animate()
                .fadeIn(duration: 600.ms)
                .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 700.ms),
            const SizedBox(width: 12),
            const Text('City Management')
                .animate()
                .fadeIn(duration: 600.ms, delay: 100.ms)
                .slideX(begin: -0.2, end: 0, duration: 700.ms, delay: 100.ms),
          ],
        ),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading && !_isAdding
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Add/Edit City Form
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
                                      AppTheme.primaryBlue,
                                      AppTheme.primaryBlue.withValues(alpha: 0.8),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        _isEditing ? Icons.edit_rounded : Icons.add_location_alt_rounded,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                    )
                                        .animate()
                                        .fadeIn(duration: 600.ms)
                                        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 700.ms),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _isEditing ? 'Edit City' : 'Add New City',
                                            style: const TextStyle(
                                              fontSize: 24,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          )
                                              .animate()
                                              .fadeIn(duration: 600.ms, delay: 100.ms)
                                              .slideX(begin: -0.2, end: 0, duration: 700.ms, delay: 100.ms),
                                          const SizedBox(height: 4),
                                          Text(
                                            _isEditing ? 'Update city information' : 'Create a new city entry',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.white.withValues(alpha: 0.9),
                                            ),
                                          )
                                              .animate()
                                              .fadeIn(duration: 600.ms, delay: 200.ms)
                                              .slideX(begin: -0.2, end: 0, duration: 700.ms, delay: 200.ms),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                                  .animate()
                                  .fadeIn(duration: 600.ms)
                                  .slideY(begin: -0.3, end: 0, duration: 700.ms),
                              const SizedBox(height: 24),
                              
                              // City Name
                              TextFormField(
                                controller: _nameController,
                                decoration: InputDecoration(
                                  labelText: 'City Name *',
                                  hintText: 'Enter city name',
                                  prefixIcon: const Icon(Icons.location_city),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter city name';
                                  }
                                  return null;
                                },
                              )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 300.ms)
                                  .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 300.ms),
                              const SizedBox(height: 20),
                              
                              // Description
                              TextFormField(
                                controller: _descriptionController,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  labelText: 'Description *',
                                  hintText: 'Enter city description',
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
                                  .fadeIn(duration: 600.ms, delay: 400.ms)
                                  .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 400.ms),
                              const SizedBox(height: 20),
                              
                              // Image Picker with Loading
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'City Image',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  GestureDetector(
                                    onTap: _isUploadingImage ? null : _pickImage,
                                    child: Container(
                                      height: 200,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[100],
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: AppTheme.primaryBlue.withValues(alpha: 0.3),
                                          width: 2,
                                          style: BorderStyle.solid,
                                        ),
                                      ),
                                      child: Stack(
                                        children: [
                                          if (_isUploadingImage)
                                            Center(
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  const CircularProgressIndicator(),
                                                  const SizedBox(height: 16),
                                                  Text(
                                                    'Loading image...',
                                                    style: TextStyle(
                                                      color: Colors.grey[600],
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            )
                                          else if (_imageBytes != null)
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(18),
                                              child: Image.memory(_imageBytes!, fit: BoxFit.cover, width: double.infinity),
                                            )
                                          else if (_imageUrl != null && _imageUrl!.isNotEmpty)
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(18),
                                              child: Image.network(_imageUrl!, fit: BoxFit.cover, width: double.infinity),
                                            )
                                          else
                                            Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.all(20),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Icon(
                                                    Icons.add_photo_alternate_rounded,
                                                    size: 50,
                                                    color: AppTheme.primaryBlue,
                                                  ),
                                                ),
                                                const SizedBox(height: 16),
                                                Text(
                                                  'Tap to add city image',
                                                  style: TextStyle(
                                                    color: Colors.grey[600],
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w500,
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
                                          if (_imageBytes != null || (_imageUrl != null && _imageUrl!.isNotEmpty))
                                            Positioned(
                                              top: 8,
                                              right: 8,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  shape: BoxShape.circle,
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black.withValues(alpha: 0.2),
                                                      blurRadius: 8,
                                                    ),
                                                  ],
                                                ),
                                                child: IconButton(
                                                  icon: const Icon(Icons.close, size: 20),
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
                                  .fadeIn(duration: 600.ms, delay: 500.ms)
                                  .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 500.ms),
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
                                        color: (_status == 'active' 
                                            ? Colors.green 
                                            : Colors.red).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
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
                                        crossAxisAlignment: CrossAxisAlignment.start,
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
                                            _status == 'active' ? 'Active' : 'Inactive',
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
                                          _status = value ? 'active' : 'inactive';
                                        });
                                      },
                                      activeColor: Colors.green,
                                      inactiveThumbColor: Colors.red,
                                      inactiveTrackColor: Colors.red.withValues(alpha: 0.3),
                                    ),
                                  ],
                                ),
                              )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 600.ms)
                                  .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 600.ms),
                              const SizedBox(height: 32),
                              
                              // Action Buttons
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: (_isLoading || _isUploadingImage) ? null : _saveCity,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.primaryBlue,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 18),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        elevation: 2,
                                      ),
                                      child: _isLoading || _isUploadingImage
                                          ? const SizedBox(
                                              height: 24,
                                              width: 24,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.5,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(_isEditing ? Icons.update : Icons.add),
                                                const SizedBox(width: 8),
                                                Text(
                                                  _isEditing ? 'Update City' : 'Add City',
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  OutlinedButton(
                                    onPressed: _isLoading || _isUploadingImage ? null : _resetForm,
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    child: const Text('Cancel'),
                                  ),
                                ],
                              )
                                  .animate()
                                  .fadeIn(duration: 600.ms, delay: 700.ms)
                                  .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 700.ms),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .slideY(begin: 0.3, end: 0, duration: 600.ms),

                // Cities List - Table View
                if (!_isAdding)
                  Expanded(
                    child: _cities.isEmpty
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
                                        color: Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 20,
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.location_city_outlined,
                                    size: 80,
                                    color: Colors.grey[400],
                                  ),
                                )
                                    .animate()
                                    .fadeIn(duration: 600.ms)
                                    .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 800.ms),
                                const SizedBox(height: 24),
                                Text(
                                  'No cities yet',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey[700],
                                  ),
                                )
                                    .animate()
                                    .fadeIn(duration: 600.ms, delay: 200.ms)
                                    .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 200.ms),
                                const SizedBox(height: 8),
                                Text(
                                  'Add your first city to get started',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[600],
                                  ),
                                )
                                    .animate()
                                    .fadeIn(duration: 600.ms, delay: 400.ms)
                                    .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 400.ms),
                              ],
                            ),
                          )
                        : _buildCitiesTable(screenWidth),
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
              backgroundColor: AppTheme.primaryBlue,
              icon: const Icon(Icons.add),
              label: const Text('Add City'),
              elevation: 4,
            )
              .animate()
              .fadeIn(duration: 600.ms, delay: 300.ms)
              .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), duration: 700.ms, delay: 300.ms)
          : null,
      bottomNavigationBar: const AdminBottomAppBar(
        currentRoute: AppRoutes.adminCityManagement,
      ),
    );
  }

  Widget _buildCitiesTable(double screenWidth) {
    final isMobile = _isMobile(screenWidth);
    final isTablet = _isTablet(screenWidth);
    
    if (isMobile) {
      // Mobile: Card view
      return ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: _cities.length,
        itemBuilder: (context, index) {
          final city = _cities[index];
          return _buildCityCard(city, index);
        },
      );
    } else {
      // Tablet/Desktop: Table view
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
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
                children: [
                  // Table Header
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryBlue,
                          AppTheme.primaryBlue.withValues(alpha: 0.8),
                        ],
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      children: [
                        _buildTableHeader('Image', 80, isTablet),
                        _buildTableHeader('City Name', 200, isTablet),
                        _buildTableHeader('Description', isTablet ? 300 : 400, isTablet),
                        _buildTableHeader('Status', 120, isTablet),
                        _buildTableHeader('Actions', 150, isTablet),
                      ],
                    ),
                  ),
                  // Table Rows
                  ...List.generate(_cities.length, (index) {
                    final city = _cities[index];
                    return _buildTableRow(city, index, isTablet);
                  }),
                ],
              ),
            ),
          ),
        ),
      );
    }
  }

  Widget _buildTableHeader(String title, double width, bool isTablet) {
    return SizedBox(
      width: width,
      child: Text(
        title,
        style: TextStyle(
          fontSize: isTablet ? 14 : 16,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTableRow(Map<String, dynamic> city, int index, bool isTablet) {
    final status = city['status'] ?? 'active';
    final isActive = status == 'active';
    
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey[200]!,
            width: 1,
          ),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _editCity(city),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                // Image
                SizedBox(
                  width: 80,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: isActive
                          ? LinearGradient(
                              colors: [AppTheme.primaryBlue, AppTheme.primaryBlue.withValues(alpha: 0.7)],
                            )
                          : null,
                      color: isActive ? null : Colors.grey[300],
                      image: city['imageUrl'] != null && city['imageUrl'].toString().isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(city['imageUrl']),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: city['imageUrl'] == null || city['imageUrl'].toString().isEmpty
                        ? Icon(Icons.location_city, color: Colors.white, size: 28)
                        : null,
                  ),
                ),
                // City Name
                SizedBox(
                  width: 200,
                  child: Text(
                    city['name'] ?? 'Unknown',
                    style: TextStyle(
                      fontSize: isTablet ? 14 : 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Description
                SizedBox(
                  width: isTablet ? 300 : 400,
                  child: Text(
                    city['description'] ?? '',
                    style: TextStyle(
                      fontSize: isTablet ? 13 : 14,
                      color: Colors.grey[600],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Status
                SizedBox(
                  width: 120,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: isActive
                          ? LinearGradient(colors: [Colors.green.shade400, Colors.green.shade600])
                          : LinearGradient(colors: [Colors.red.shade400, Colors.red.shade600]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isActive ? Icons.check_circle : Icons.cancel,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isActive ? 'Active' : 'Inactive',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Actions
                SizedBox(
                  width: 150,
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.edit_rounded, color: AppTheme.primaryBlue, size: 20),
                          onPressed: () => _editCity(city),
                          tooltip: 'Edit',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.delete_rounded, color: Colors.red, size: 20),
                          onPressed: () => _deleteCity(city['id']),
                          tooltip: 'Delete',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: (index * 50).ms)
        .slideX(begin: -0.1, end: 0, duration: 500.ms, delay: (index * 50).ms);
  }

  Widget _buildCityCard(Map<String, dynamic> city, int index) {
    final status = city['status'] ?? 'active';
    final isActive = status == 'active';
    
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
          onTap: () => _editCity(city),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Image/Avatar
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: isActive
                        ? LinearGradient(
                            colors: [AppTheme.primaryBlue, AppTheme.primaryBlue.withValues(alpha: 0.7)],
                          )
                        : null,
                    color: isActive ? null : Colors.grey[300],
                    image: city['imageUrl'] != null && city['imageUrl'].toString().isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(city['imageUrl']),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: city['imageUrl'] == null || city['imageUrl'].toString().isEmpty
                      ? Icon(Icons.location_city, color: Colors.white, size: 32)
                      : null,
                ),
                const SizedBox(width: 16),
                
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              city['name'] ?? 'Unknown',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: isActive
                                  ? LinearGradient(colors: [Colors.green.shade400, Colors.green.shade600])
                                  : LinearGradient(colors: [Colors.red.shade400, Colors.red.shade600]),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isActive ? Icons.check_circle : Icons.cancel,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isActive ? 'Active' : 'Inactive',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        city['description'] ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Actions
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.edit_rounded, color: AppTheme.primaryBlue),
                        onPressed: () => _editCity(city),
                        tooltip: 'Edit',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.delete_rounded, color: Colors.red),
                        onPressed: () => _deleteCity(city['id']),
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
        .scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1), duration: 500.ms, delay: (index * 50).ms);
  }
}
