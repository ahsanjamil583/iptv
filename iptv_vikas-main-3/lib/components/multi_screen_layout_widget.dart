import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/multi_screen_view_model.dart';

import '../src/colors/colors.dart';

MultiScreenViewModel multiScreenViewModel = Get.find();

Widget multiScreenLayoutWidget(data, context) {
  return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      padding: const EdgeInsets.all(24.0),
      mainAxisSpacing: 20,
      crossAxisSpacing: 20,
      childAspectRatio: 1.15,
      children: [
        _layoutCard(
          title: "2 Screens (V)",
          type: 2,
          designId: 2,
          data: data,
          context: context,
          grid: Column(children: [
            Expanded(child: _miniScreen()),
            const SizedBox(height: 2),
            Expanded(child: _miniScreen()),
          ]),
        ),
        _layoutCard(
          title: "2 Screens (H)",
          type: 2,
          designId: 3,
          data: data,
          context: context,
          grid: Row(children: [
            Expanded(child: _miniScreen()),
            const SizedBox(width: 2),
            Expanded(child: _miniScreen()),
          ]),
        ),
        _layoutCard(
          title: "3 Screens (Main)",
          type: 3,
          designId: 1,
          data: data,
          context: context,
          grid: Row(children: [
            Expanded(flex: 2, child: _miniScreen()),
            const SizedBox(width: 2),
            Expanded(child: Column(children: [
              Expanded(child: _miniScreen()),
              const SizedBox(height: 2),
              Expanded(child: _miniScreen()),
            ])),
          ]),
        ),
        _layoutCard(
          title: "3 Screens (Col)",
          type: 3,
          designId: 4,
          data: data,
          context: context,
          grid: Column(children: [
            Expanded(child: _miniScreen()),
            const SizedBox(height: 2),
            Expanded(child: _miniScreen()),
            const SizedBox(height: 2),
            Expanded(child: _miniScreen()),
          ]),
        ),
        _layoutCard(
          title: "4 Screens (2x2)",
          type: 4,
          designId: 5,
          data: data,
          context: context,
          grid: Column(children: [
            Expanded(child: Row(children: [Expanded(child: _miniScreen()), const SizedBox(width: 2), Expanded(child: _miniScreen())])),
            const SizedBox(height: 2),
            Expanded(child: Row(children: [Expanded(child: _miniScreen()), const SizedBox(width: 2), Expanded(child: _miniScreen())])),
          ]),
        ),
        _layoutCard(
          title: "4 Screens (Main)",
          type: 4,
          designId: 6,
          data: data,
          context: context,
          grid: Row(children: [
            Expanded(flex: 2, child: _miniScreen()),
            const SizedBox(width: 2),
            Expanded(child: Column(children: [
              Expanded(child: _miniScreen()),
              const SizedBox(height: 2),
              Expanded(child: _miniScreen()),
              const SizedBox(height: 2),
              Expanded(child: _miniScreen()),
            ])),
          ]),
        ),
      ],
    );
}

Widget _layoutCard({required String title, required int type, required int designId, required dynamic data, required BuildContext context, required Widget grid}) {
  return InkWell(
    onTap: () {
      multiScreenViewModel.multiScreenType.value = designId;
      multiScreenViewModel.selectedLayout(type, data, context);
    },
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 50,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(4),
            ),
            child: grid,
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    ),
  );
}

Widget _miniScreen() {
  return Container(
    decoration: BoxDecoration(
      color: AppColors.primaryColor.withOpacity(0.4),
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
