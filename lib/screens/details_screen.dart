import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dashboard_screen.dart';

class DetailsScreen extends StatefulWidget {
  const DetailsScreen({
    super.key,
    this.isFirstTime = false,
  });

  // true  = opened after first registration
  // false = opened from My Details for editing
  final bool isFirstTime;

  @override
  State<DetailsScreen> createState() =>
      _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  // ============================================================
  // FORM
  // ============================================================

  final _formKey = GlobalKey<FormState>();

  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController nameController =
  TextEditingController();

  final TextEditingController ageController =
  TextEditingController();

  final TextEditingController phoneController =
  TextEditingController();

  final TextEditingController addressController =
  TextEditingController();

  final TextEditingController standardController =
  TextEditingController();

  final TextEditingController courseController =
  TextEditingController();

  final TextEditingController yearController =
  TextEditingController();

  final TextEditingController examController =
  TextEditingController();

  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // STATE
  // ============================================================

  String? gender;
  String? educationType;

  bool _isLoading = true;
  bool _isSaving = false;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadDetails();
  }

  // ============================================================
  // LOAD USER DETAILS
  // ============================================================

  Future<void> _loadDetails() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'User is not logged in.',
      );

      return;
    }

    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      // ----------------------------------------------------------
      // PROFILE EXISTS
      // ----------------------------------------------------------

      if (data != null) {
        nameController.text =
            data['full_name']?.toString() ?? '';

        ageController.text =
            data['age']?.toString() ?? '';

        phoneController.text =
            data['phone']?.toString() ?? '';

        addressController.text =
            data['address']?.toString() ?? '';

        standardController.text =
            data['standard']?.toString() ?? '';

        courseController.text =
            data['course']?.toString() ?? '';

        yearController.text =
            data['year_of_study']?.toString() ?? '';

        examController.text =
            data['exam']?.toString() ?? '';

        final savedGender =
        data['gender']?.toString();

        final savedEducationType =
        data['education_type']?.toString();

        if (savedGender != null &&
            savedGender.isNotEmpty) {
          gender = savedGender;
        }

        if (savedEducationType != null &&
            savedEducationType.isNotEmpty) {
          educationType =
              savedEducationType;
        }
      }
    } catch (e) {
      debugPrint(
        'Error loading profile: $e',
      );

      if (mounted) {
        _showMessage(
          'Could not load your details.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // SAVE USER DETAILS
  // ============================================================

  Future<void> saveDetails() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = _supabase.auth.currentUser;

    if (user == null) {
      _showMessage(
        'User is not logged in.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await _supabase
          .from('profiles')
          .upsert(
        {
          'id': user.id,

          'full_name':
          nameController.text.trim(),

          'age':
          int.tryParse(
            ageController.text.trim(),
          ),

          'gender':
          gender,

          'phone':
          phoneController.text.trim(),

          'address':
          addressController.text.trim(),

          'education_type':
          educationType,

          'standard':
          educationType == 'School'
              ? standardController.text.trim()
              : null,

          'course':
          educationType == 'College'
              ? courseController.text.trim()
              : null,

          'year_of_study':
          educationType == 'College'
              ? yearController.text.trim()
              : null,

          'exam':
          educationType == 'Aspirant'
              ? examController.text.trim()
              : null,

          'updated_at':
          DateTime.now().toIso8601String(),
        },
        onConflict: 'id',
      );

      if (!mounted) return;

      _showMessage(
        'Details saved successfully!',
      );

      // ========================================================
      // FIRST TIME USER
      // GO TO DASHBOARD
      // ========================================================

      if (widget.isFirstTime) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) =>
            const DashboardScreen(),
          ),
              (route) => false,
        );
      }

      // ========================================================
      // EXISTING USER EDITING DETAILS
      // RETURN TO DASHBOARD
      // ========================================================

      else {
        Navigator.pop(context);
      }
    } on PostgrestException catch (e) {
      debugPrint(
        'Supabase profile error: ${e.message}',
      );

      if (!mounted) return;

      _showMessage(
        'Could not save your details.\n\n'
            '${e.message}',
      );
    } catch (e) {
      debugPrint(
        'Error saving profile: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Could not save your details.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    nameController.dispose();
    ageController.dispose();
    phoneController.dispose();
    addressController.dispose();
    standardController.dispose();
    courseController.dispose();
    yearController.dispose();
    examController.dispose();

    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isFirstTime
              ? 'Complete Your Profile'
              : 'My Details',
        ),
      ),

      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : SafeArea(
        child: SingleChildScrollView(
          padding:
          const EdgeInsets.all(20),

          child: Form(
            key: _formKey,

            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.stretch,

              children: [

                // ==================================================
                // PROFILE ICON
                // ==================================================

                const Icon(
                  Icons
                      .account_circle_outlined,
                  size: 80,
                ),

                const SizedBox(
                  height: 15,
                ),

                // ==================================================
                // TITLE
                // ==================================================

                Text(
                  widget.isFirstTime
                      ? 'Tell us about yourself'
                      : 'My Details',

                  textAlign:
                  TextAlign.center,

                  style:
                  const TextStyle(
                    fontSize: 26,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const SizedBox(
                  height: 8,
                ),

                Text(
                  widget.isFirstTime
                      ? 'These details will help us personalize your study experience.'
                      : 'View and edit your personal and education details.',

                  textAlign:
                  TextAlign.center,
                ),

                const SizedBox(
                  height: 30,
                ),

                // ==================================================
                // NAME
                // ==================================================

                TextFormField(
                  controller:
                  nameController,

                  enabled:
                  !_isSaving,

                  decoration:
                  const InputDecoration(
                    labelText: 'Name',

                    prefixIcon:
                    Icon(
                      Icons
                          .person_outline,
                    ),

                    border:
                    OutlineInputBorder(),
                  ),

                  validator: (value) {
                    if (value == null ||
                        value
                            .trim()
                            .isEmpty) {
                      return 'Please enter your name';
                    }

                    return null;
                  },
                ),

                const SizedBox(
                  height: 16,
                ),

                // ==================================================
                // AGE
                // ==================================================

                TextFormField(
                  controller:
                  ageController,

                  enabled:
                  !_isSaving,

                  keyboardType:
                  TextInputType.number,

                  decoration:
                  const InputDecoration(
                    labelText: 'Age',

                    prefixIcon:
                    Icon(
                      Icons
                          .cake_outlined,
                    ),

                    border:
                    OutlineInputBorder(),
                  ),

                  validator: (value) {
                    if (value == null ||
                        value
                            .trim()
                            .isEmpty) {
                      return 'Please enter your age';
                    }

                    final age =
                    int.tryParse(
                      value.trim(),
                    );

                    if (age == null ||
                        age < 5 ||
                        age > 100) {
                      return 'Please enter a valid age';
                    }

                    return null;
                  },
                ),

                const SizedBox(
                  height: 16,
                ),

                // ==================================================
                // GENDER
                // ==================================================

                DropdownButtonFormField<String>(
                  initialValue: gender,

                  decoration:
                  const InputDecoration(
                    labelText: 'Gender',

                    prefixIcon:
                    Icon(
                      Icons
                          .people_outline,
                    ),

                    border:
                    OutlineInputBorder(),
                  ),

                  items: const [
                    DropdownMenuItem(
                      value: 'Male',
                      child:
                      Text('Male'),
                    ),
                    DropdownMenuItem(
                      value: 'Female',
                      child:
                      Text('Female'),
                    ),
                    DropdownMenuItem(
                      value: 'Other',
                      child:
                      Text('Other'),
                    ),
                    DropdownMenuItem(
                      value:
                      'Prefer not to say',
                      child:
                      Text(
                        'Prefer not to say',
                      ),
                    ),
                  ],

                  onChanged:
                  _isSaving
                      ? null
                      : (value) {
                    setState(() {
                      gender =
                          value;
                    });
                  },

                  validator: (value) {
                    if (value == null) {
                      return 'Please select your gender';
                    }

                    return null;
                  },
                ),

                const SizedBox(
                  height: 16,
                ),

                // ==================================================
                // PHONE
                // ==================================================

                TextFormField(
                  controller:
                  phoneController,

                  enabled:
                  !_isSaving,

                  keyboardType:
                  TextInputType.phone,

                  decoration:
                  const InputDecoration(
                    labelText:
                    'Phone Number',

                    prefixIcon:
                    Icon(
                      Icons
                          .phone_outlined,
                    ),

                    border:
                    OutlineInputBorder(),
                  ),

                  validator: (value) {
                    if (value == null ||
                        value
                            .trim()
                            .isEmpty) {
                      return 'Please enter your phone number';
                    }

                    return null;
                  },
                ),

                const SizedBox(
                  height: 16,
                ),

                // ==================================================
                // ADDRESS
                // ==================================================

                TextFormField(
                  controller:
                  addressController,

                  enabled:
                  !_isSaving,

                  maxLines: 3,

                  decoration:
                  const InputDecoration(
                    labelText: 'Address',

                    prefixIcon:
                    Icon(
                      Icons
                          .home_outlined,
                    ),

                    border:
                    OutlineInputBorder(),

                    alignLabelWithHint:
                    true,
                  ),

                  validator: (value) {
                    if (value == null ||
                        value
                            .trim()
                            .isEmpty) {
                      return 'Please enter your address';
                    }

                    return null;
                  },
                ),

                const SizedBox(
                  height: 24,
                ),

                // ==================================================
                // EDUCATION
                // ==================================================

                const Text(
                  'Education',

                  style:
                  TextStyle(
                    fontSize: 20,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const SizedBox(
                  height: 12,
                ),

                // ==================================================
                // EDUCATION TYPE
                // ==================================================

                DropdownButtonFormField<String>(
                  initialValue:
                  educationType,

                  decoration:
                  const InputDecoration(
                    labelText:
                    'Education Type',

                    prefixIcon:
                    Icon(
                      Icons
                          .school_outlined,
                    ),

                    border:
                    OutlineInputBorder(),
                  ),

                  items: const [
                    DropdownMenuItem(
                      value: 'School',
                      child:
                      Text('School'),
                    ),
                    DropdownMenuItem(
                      value: 'College',
                      child:
                      Text('College'),
                    ),
                    DropdownMenuItem(
                      value: 'Aspirant',
                      child:
                      Text('Aspirant'),
                    ),
                    DropdownMenuItem(
                      value:
                      'Self Learning',
                      child:
                      Text(
                        'Self Learning',
                      ),
                    ),
                  ],

                  onChanged:
                  _isSaving
                      ? null
                      : (value) {
                    setState(() {
                      educationType =
                          value;
                    });
                  },

                  validator: (value) {
                    if (value == null) {
                      return 'Please select your education type';
                    }

                    return null;
                  },
                ),

                const SizedBox(
                  height: 16,
                ),

                // ==================================================
                // SCHOOL
                // ==================================================

                if (educationType ==
                    'School')
                  TextFormField(
                    controller:
                    standardController,

                    enabled:
                    !_isSaving,

                    decoration:
                    const InputDecoration(
                      labelText:
                      'Standard',

                      prefixIcon:
                      Icon(
                        Icons
                            .class_outlined,
                      ),

                      border:
                      OutlineInputBorder(),
                    ),

                    validator: (value) {
                      if (educationType !=
                          'School') {
                        return null;
                      }

                      if (value == null ||
                          value
                              .trim()
                              .isEmpty) {
                        return 'Please enter your standard';
                      }

                      return null;
                    },
                  ),

                // ==================================================
                // COLLEGE
                // ==================================================

                if (educationType ==
                    'College') ...[
                  TextFormField(
                    controller:
                    courseController,

                    enabled:
                    !_isSaving,

                    decoration:
                    const InputDecoration(
                      labelText:
                      'Course',

                      prefixIcon:
                      Icon(
                        Icons
                            .menu_book_outlined,
                      ),

                      border:
                      OutlineInputBorder(),
                    ),

                    validator: (value) {
                      if (educationType !=
                          'College') {
                        return null;
                      }

                      if (value == null ||
                          value
                              .trim()
                              .isEmpty) {
                        return 'Please enter your course';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(
                    height: 16,
                  ),

                  TextFormField(
                    controller:
                    yearController,

                    enabled:
                    !_isSaving,

                    decoration:
                    const InputDecoration(
                      labelText: 'Year',

                      prefixIcon:
                      Icon(
                        Icons
                            .calendar_today_outlined,
                      ),

                      border:
                      OutlineInputBorder(),
                    ),

                    validator: (value) {
                      if (educationType !=
                          'College') {
                        return null;
                      }

                      if (value == null ||
                          value
                              .trim()
                              .isEmpty) {
                        return 'Please enter your year';
                      }

                      return null;
                    },
                  ),
                ],

                // ==================================================
                // ASPIRANT
                // ==================================================

                if (educationType ==
                    'Aspirant')
                  TextFormField(
                    controller:
                    examController,

                    enabled:
                    !_isSaving,

                    decoration:
                    const InputDecoration(
                      labelText:
                      'Exam you are preparing for',

                      prefixIcon:
                      Icon(
                        Icons
                            .assignment_outlined,
                      ),

                      border:
                      OutlineInputBorder(),
                    ),

                    validator: (value) {
                      if (educationType !=
                          'Aspirant') {
                        return null;
                      }

                      if (value == null ||
                          value
                              .trim()
                              .isEmpty) {
                        return 'Please enter the exam name';
                      }

                      return null;
                    },
                  ),

                // ==================================================
                // SELF LEARNING
                // ==================================================

                if (educationType ==
                    'Self Learning')
                  const Padding(
                    padding:
                    EdgeInsets.symmetric(
                      vertical: 10,
                    ),

                    child: Text(
                      'You can add your learning subjects later from the Subjects page.',
                    ),
                  ),

                const SizedBox(
                  height: 30,
                ),

                // ==================================================
                // SAVE BUTTON
                // ==================================================

                SizedBox(
                  height: 52,

                  child:
                  ElevatedButton.icon(
                    onPressed:
                    _isSaving
                        ? null
                        : saveDetails,

                    icon: _isSaving
                        ? const SizedBox(
                      height: 22,
                      width: 22,

                      child:
                      CircularProgressIndicator(
                        strokeWidth:
                        2,
                      ),
                    )
                        : const Icon(
                      Icons
                          .save_outlined,
                    ),

                    label: Text(
                      _isSaving
                          ? 'Saving...'
                          : 'Save & Continue',

                      style:
                      const TextStyle(
                        fontSize: 16,
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}