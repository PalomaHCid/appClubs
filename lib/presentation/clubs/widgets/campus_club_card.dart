
import 'package:flutter/material.dart';

import '../../../data/models/club_model.dart';
import '../../common/theme/campus_theme.dart';
import 'club_cover.dart';

class CampusClubCard extends StatelessWidget {
  const CampusClubCard({
    super.key,
    required this.club,
    required this.onTap,
  });

  final ClubModel club;
  final VoidCallback onTap;

  String get _studentsLabel {
    return club.totalStudents == 1
        ? '1 inscrito'
        : '${club.totalStudents} inscritos';
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Material(
        color: CampusTheme.ink,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClubCover(club: club),

              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      club.category.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CampusTheme.cream,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.7,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      club.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CampusTheme.paper,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        height: 1.2,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      club.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: CampusTheme.paper
                            .withValues(alpha: 0.75),
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        const Icon(
                          Icons.groups_outlined,
                          size: 16,
                          color: CampusTheme.cream,
                        ),

                        const SizedBox(width: 5),

                        Expanded(
                          child: Text(
                            _studentsLabel,
                            style: const TextStyle(
                              color: CampusTheme.cream,
                              fontSize: 11,
                            ),
                          ),
                        ),

                        const Icon(
                          Icons.north_east_rounded,
                          color: CampusTheme.cream,
                          size: 19,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
