import 'package:flutter/material.dart';
import '../../../../shared/widgets/shimmer_loading.dart';

/// ألوان ورق المصحف للهيكل العظمي.
const _paperBg = Color(0xFFF2E9DC);
const _skeletonBase = Color(0xFFE8E2D6);
const _skeletonHighlight = Color(0xFFF5F0E8);
const _frameColor = Color(0xFFD4CFC4);

/// هيكل تحميل لصفحة قارئ السورة — يقلّد صفحة مصحف مع سطور placeholder ولمعة.
class MushafLoadingSkeleton extends StatelessWidget {
  const MushafLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: ShimmerLoading(
        duration: const Duration(milliseconds: 1600),
        baseColor: _skeletonBase,
        highlightColor: _skeletonHighlight,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 400),
          decoration: BoxDecoration(
            color: _paperBg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _frameColor, width: 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 140,
                      height: 24,
                      decoration: BoxDecoration(
                        color: _skeletonBase,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Container(
                      width: 100,
                      height: 18,
                      decoration: BoxDecoration(
                        color: _skeletonBase,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  ...List.generate(6, (_) => Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: Container(
                      height: 20,
                      decoration: BoxDecoration(
                        color: _skeletonBase,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
