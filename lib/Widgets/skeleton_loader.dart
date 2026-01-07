import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A skeleton loader widget that displays animated shimmer placeholders
/// while content is loading. Provides better perceived performance.
class SkeletonLoader extends StatefulWidget {
  final int itemCount;
  final bool isListView;
  final bool showThumbnails;

  const SkeletonLoader({
    this.itemCount = 5,
    this.isListView = true,
    this.showThumbnails = false,
    super.key,
  });

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _animation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.isListView ? _buildListSkeleton() : _buildGridSkeleton();
  }

  Widget _buildListSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: widget.itemCount,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
          child: _SkeletonListItem(
            animation: _animation,
            showThumbnail: widget.showThumbnails,
          ),
        );
      },
    );
  }

  Widget _buildGridSkeleton() {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.7,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: widget.itemCount,
      itemBuilder: (context, index) {
        return _SkeletonGridItem(animation: _animation);
      },
    );
  }
}

class _SkeletonListItem extends StatelessWidget {
  final Animation<double> animation;
  final bool showThumbnail;

  const _SkeletonListItem({
    required this.animation,
    this.showThumbnail = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Container(
          height: 72,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              // Leading thumbnail/icon skeleton
              if (showThumbnail)
                _ShimmerBox(
                  width: 48,
                  height: 64,
                  animation: animation,
                  borderRadius: 4,
                )
              else
                _ShimmerBox(
                  width: 40,
                  height: 40,
                  animation: animation,
                  isCircle: true,
                ),
              const SizedBox(width: 16),

              // Title and subtitle skeleton
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ShimmerBox(
                      width: double.infinity,
                      height: 16,
                      animation: animation,
                      borderRadius: 4,
                    ),
                    const SizedBox(height: 8),
                    _ShimmerBox(
                      width: 150,
                      height: 12,
                      animation: animation,
                      borderRadius: 4,
                    ),
                  ],
                ),
              ),

              // Trailing menu skeleton
              _ShimmerBox(
                width: 24,
                height: 24,
                animation: animation,
                isCircle: true,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SkeletonGridItem extends StatelessWidget {
  final Animation<double> animation;

  const _SkeletonGridItem({required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon/thumbnail skeleton
              _ShimmerBox(
                width: 80,
                height: 100,
                animation: animation,
                borderRadius: 8,
              ),
              const SizedBox(height: 12),

              // Title skeleton
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Column(
                  children: [
                    _ShimmerBox(
                      width: double.infinity,
                      height: 12,
                      animation: animation,
                      borderRadius: 4,
                    ),
                    const SizedBox(height: 6),
                    _ShimmerBox(
                      width: 60,
                      height: 12,
                      animation: animation,
                      borderRadius: 4,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final Animation<double> animation;
  final double borderRadius;
  final bool isCircle;

  const _ShimmerBox({
    required this.width,
    required this.height,
    required this.animation,
    this.borderRadius = 0,
    this.isCircle = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;
    final highlightColor = isDark ? Colors.grey.shade700 : Colors.grey.shade100;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: isCircle ? null : BorderRadius.circular(borderRadius),
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [baseColor, highlightColor, baseColor],
          stops: [
            math.max(0.0, animation.value - 1),
            math.max(0.0, animation.value),
            math.min(1.0, animation.value + 1),
          ],
        ),
      ),
    );
  }
}
