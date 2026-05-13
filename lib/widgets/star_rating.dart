import 'package:flutter/material.dart';

class StarRating extends StatelessWidget {
  final double rating;
  final double size;
  final Color color;
  final int totalStars;
  final Function(int)? onRatingChanged;

  const StarRating({
    super.key,
    this.rating = 0,
    this.size = 20,
    this.color = Colors.amber,
    this.totalStars = 5,
    this.onRatingChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(totalStars, (index) {
        IconData icon;
        if (index >= rating) {
          icon = Icons.star_border_rounded;
        } else if (index > rating - 1 && index < rating) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_rounded;
        }

        return GestureDetector(
          onTap: onRatingChanged != null ? () => onRatingChanged!(index + 1) : null,
          child: Icon(
            icon,
            size: size,
            color: color,
          ),
        );
      }),
    );
  }
}
