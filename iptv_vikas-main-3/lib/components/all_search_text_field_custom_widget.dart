import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../src/colors/colors.dart';
import '../src/strings/strings.dart';
import '../view_models/firebase_event_view_model.dart';
import '../view_models/search_view_model.dart';
import 'text_field_custom_widget.dart';

class AllSearchTextFieldCustomWidget extends StatefulWidget {
  const AllSearchTextFieldCustomWidget({
    super.key,
    required this.searchDataType,
  });

  final String? searchDataType;

  @override
  State<AllSearchTextFieldCustomWidget> createState() =>
      _AllSearchTextFieldCustomWidgetState();
}

class _AllSearchTextFieldCustomWidgetState
    extends State<AllSearchTextFieldCustomWidget> {
  final SearchViewModel searchViewModel = Get.find();
  final FirebaseEventViewModel firebaseEventViewModel = Get.find();
  StreamSubscription<dynamic>? _searchTypeSubscription;

  @override
  void initState() {
    super.initState();
    _searchTypeSubscription = searchViewModel.searchDataType.listen((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _searchTypeSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSearchActive = searchViewModel.searchDataType.isNotEmpty;

    return Container(
      height: 45,
      margin: const EdgeInsets.symmetric(horizontal: 16.0),
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.greyColor.withValues(alpha: 0.2),
        borderRadius: const BorderRadius.all(Radius.circular(8.0)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: TextFieldCustomWidget(
              height: 45.0,
              fillColor: false,
              label: AppStrings.whatAreYouWatchingToday(context),
              textEditingController:
                  searchViewModel.searchTextEditingController,
              obscureText: false,
              autofocus: false,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              focusNode: searchViewModel.focusNode,
              onFieldSubmitted: () {},
              onChanged: (value) {
                debugPrint('value = $value');
                debugPrint('searchDataType = ${widget.searchDataType}');

                if (value.toString().isEmpty) {
                  searchViewModel.searchedData.clear();
                } else {
                  searchViewModel.searchDataType.value = widget.searchDataType!;

                  if (widget.searchDataType == 'movies') {
                    searchViewModel.getMoviesSearchedData(
                      searchViewModel.searchTextEditingController!.text,
                    );
                  } else if (widget.searchDataType == 'series') {
                    searchViewModel.getSeriesSearchedData(
                      searchViewModel.searchTextEditingController!.text,
                    );
                  } else if (widget.searchDataType == 'live tv') {
                    searchViewModel.getLiveTvSearchedData(
                      searchViewModel.searchTextEditingController!.text,
                    );
                  }
                }
              },
              textStyle: const TextStyle(
                color: AppColors.whiteColor,
                fontWeight: FontWeight.w400,
                fontSize: 12,
              ),
            ),
          ),
          Container(
            width: 1,
            height: 30,
            color: AppColors.greyColor.withValues(alpha: 0.3),
          ),
          Expanded(
            flex: 1,
            child: InkWell(
              hoverColor: Colors.transparent,
              highlightColor: Colors.transparent,
              focusColor: Colors.transparent,
              splashColor: Colors.transparent,
              onTap: () {
                if (!isSearchActive) {
                  searchViewModel.focusNode.requestFocus();
                } else {
                  searchViewModel.searchDataType.value = '';
                  searchViewModel.searchTextEditingController!.clear();
                  FocusScope.of(context).unfocus();
                }
              },
              child: isSearchActive
                  ? const Icon(Icons.close, color: AppColors.whiteColor)
                  : SvgPicture.asset('assets/icons/search_icon.svg'),
            ),
          ),
        ],
      ),
    );
  }
}
