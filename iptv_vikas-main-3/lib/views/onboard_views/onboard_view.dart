import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/button_custom_widget.dart';
import '../../core/analytics_service.dart';
import '../../routes/app_pages.dart';
import '../../services/onboarding_experiment_service.dart';
import '../../src/colors/colors.dart';

class OnboardView extends StatefulWidget {
  const OnboardView({super.key});

  @override
  State<OnboardView> createState() => _OnboardViewState();
}

class _OnboardViewState extends State<OnboardView> {
  final OnboardingExperimentService _experimentService =
      OnboardingExperimentService();

  final List<Map<String, String>> _variantA = <Map<String, String>>[
    {
      'title': 'Easy Access Content',
      'subTitle':
          'Browse live channels, movies and series with a simple, fast experience.',
      'icon': 'assets/images/onboard_1.png',
    },
    {
      'title': 'Personalized Options',
      'subTitle':
          'Find relevant shows and movies faster with recommendations and favorites.',
      'icon': 'assets/images/onboard_2.png',
    },
    {
      'title': 'Plan for Every Fan',
      'subTitle':
          'Create an account and enjoy your favorite entertainment in one place.',
      'icon': 'assets/images/onboard_3.png',
    },
  ];

  final List<Map<String, String>> _variantC = <Map<String, String>>[
    {
      'title': 'Upgrade for More Value',
      'subTitle':
          'Go premium for ad-free streaming, synced purchases, and priority features.',
      'icon': 'assets/images/onboard_3.png',
    },
    {
      'title': 'Start Faster',
      'subTitle':
          'Jump into Live TV, Movies, and Series with a quicker onboarding flow.',
      'icon': 'assets/images/onboard_1.png',
    },
  ];

  String _variant = 'a';
  int _selectedIndex = 0;
  bool _isLoading = true;
  DateTime _startedAt = DateTime.now();
  String _selectedPreference = 'Live TV';

  @override
  void initState() {
    super.initState();
    _initializeVariant();
  }

  Future<void> _initializeVariant() async {
    await _experimentService.initialize();
    final variant = await _experimentService.getAssignedVariant();
    await AnalyticsService().logOnboardingEvent(
      eventName: 'onboarding_started',
      variant: variant,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _variant = variant;
      _isLoading = false;
      _startedAt = DateTime.now();
    });
  }

  List<Map<String, String>> get _slides {
    if (_variant == 'c') {
      return _variantC;
    }
    return _variantA;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryColor),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Variant ${_variant.toUpperCase()}',
                    style: const TextStyle(
                      color: AppColors.greyColor,
                      fontSize: 12,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _completeOnboarding(skipped: true),
                    child: const Text(
                      'Skip',
                      style: TextStyle(
                        color: AppColors.greyColor,
                        fontSize: 16,
                        fontFamily: 'youtubeSans',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _variant == 'b'
                    ? _buildVariantB()
                    : _buildStandardVariant(_slides),
              ),
              ButtonCustomWidget(
                height: 50,
                title: _buttonTitle(),
                buttonColor: AppColors.primaryColor,
                onTap: _handlePrimaryAction,
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStandardVariant(List<Map<String, String>> slides) {
    final slide = slides[_selectedIndex];
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Image.asset(slide['icon']!),
          const SizedBox(height: 40),
          Text(
            slide['title']!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.whiteColor,
              fontSize: 24,
              fontFamily: 'youtubeSans',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            slide['subTitle']!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.greyColor,
              fontSize: 14,
              fontFamily: 'youtubeSans',
            ),
          ),
          if (_variant == 'c') ...<Widget>[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Premium benefits',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontFamily: 'youtubeSansBold',
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Ad-free streaming, faster access, and synced purchase status.',
                    style: TextStyle(
                      color: AppColors.greyColor,
                      fontSize: 13,
                      fontFamily: 'youtubeSans',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVariantB() {
    return SingleChildScrollView(
      child: Column(
        children: <Widget>[
          Image.asset(_variantA.first['icon']!),
          const SizedBox(height: 28),
          const Text(
            'Choose what you want first',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.whiteColor,
              fontSize: 24,
              fontFamily: 'youtubeSans',
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'We will use this to personalize your first session.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.greyColor,
              fontSize: 14,
              fontFamily: 'youtubeSans',
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children:
                <String>['Live TV', 'Movies', 'Series'].map((String item) {
              final selected = _selectedPreference == item;
              return ChoiceChip(
                label: Text(item),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _selectedPreference = item;
                  });
                },
                selectedColor: AppColors.primaryColor,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppColors.greyColor,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Interactive tutorial',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontFamily: 'youtubeSansBold',
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'You can skip anytime and land directly in the dashboard.',
                  style: TextStyle(
                    color: AppColors.greyColor,
                    fontSize: 13,
                    fontFamily: 'youtubeSans',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _buttonTitle() {
    if (_variant == 'b') {
      return 'Continue';
    }
    return _selectedIndex == _slides.length - 1 ? 'Get Started' : 'Next';
  }

  Future<void> _handlePrimaryAction() async {
    if (_variant == 'b') {
      await AnalyticsService().logOnboardingEvent(
        eventName: 'onboarding_preference_selected',
        variant: _variant,
        extra: {'preference': _selectedPreference},
      );
      await _completeOnboarding();
      return;
    }

    if (_selectedIndex == _slides.length - 1) {
      await _completeOnboarding();
      return;
    }

    setState(() {
      _selectedIndex += 1;
    });
  }

  Future<void> _completeOnboarding({bool skipped = false}) async {
    final elapsedSeconds = DateTime.now().difference(_startedAt).inSeconds;
    await AnalyticsService().logOnboardingEvent(
      eventName: skipped ? 'onboarding_skipped' : 'onboarding_completed',
      variant: _variant,
      extra: {
        'elapsed_seconds': elapsedSeconds,
        'screen_count': _variant == 'b' ? 1 : _slides.length,
      },
    );
    Get.offAllNamed(
      Routes.authMainView,
      arguments: {'showBackButton': false},
    );
  }
}
