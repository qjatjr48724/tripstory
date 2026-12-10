import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router.dart';
import '../../../../core/constants/roles.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/travel_member.dart';
import '../providers/travel_providers.dart';

class TravelDetailPage extends ConsumerWidget {
  const TravelDetailPage({super.key, required this.travelId});

  final String travelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncTravel = ref.watch(travelDetailProvider(travelId));
    final dateFormat = DateFormat('yyyy.MM.dd');

    // 상세 membership을 목록 캐시에 동기화 (승인 후 '승인 대기' 뱃지 제거)
    ref.listen(travelDetailProvider(travelId), (prev, next) {
      next.whenData((_) => ref.invalidate(myTravelsProvider));
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('여행'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            ref.invalidate(myTravelsProvider);
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.travels);
            }
          },
        ),
      ),
      body: asyncTravel.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$e', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () =>
                      ref.invalidate(travelDetailProvider(travelId)),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ),
        ),
        data: (travel) {
          final isPending = travel.myMemberStatus == MemberStatus.pending;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(travelDetailProvider(travelId));
              await ref.read(travelDetailProvider(travelId).future);
            },
            child: ListView(
              padding: const EdgeInsets.all(24),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            travel.name,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${dateFormat.format(travel.startDate)} ~ '
                            '${dateFormat.format(travel.endDate)}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            travel.region,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(
                                  color: AppColors.primary,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (!isPending &&
                        travel.myRole?.canViewInviteCode == true &&
                        travel.inviteCode != null)
                      _InviteCodeChip(code: travel.inviteCode!),
                  ],
                ),
                if (travel.myRole != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      label: Text(
                        isPending ? '승인 대기' : travel.myRole!.label,
                      ),
                      backgroundColor: AppColors.surfaceMuted,
                      side: BorderSide.none,
                    ),
                  ),
                ],
                if (travel.memo != null && travel.memo!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(travel.memo!),
                ],
                if (isPending) ...[
                  const SizedBox(height: 28),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.hourglass_top_outlined, size: 36),
                        const SizedBox(height: 12),
                        Text(
                          '여행장의 참가 승인을 기다리는 중이에요',
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '승인되면 장소·구성원 메뉴를 이용할 수 있습니다.',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () {
                            ref.invalidate(travelDetailProvider(travelId));
                            ref.invalidate(myTravelsProvider);
                          },
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('승인 여부 확인'),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 28),
                  Text(
                    '메뉴',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  _MenuGrid(
                    items: [
                      _MenuItem(
                        icon: Icons.group_outlined,
                        title: '구성원',
                        subtitle: '역할 · 총무 · 퇴장',
                        onTap: () => context.go(
                          '${AppRoutes.travels}/${travel.id}/members',
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.place_outlined,
                        title: '장소',
                        subtitle: '후보 · 지도',
                        onTap: () => context.go(
                          '${AppRoutes.travels}/${travel.id}/places',
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.calendar_month_outlined,
                        title: '일정',
                        subtitle: '날짜 · Plan B',
                        onTap: () => context.push(
                          '${AppRoutes.travels}/${travel.id}/schedules',
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.receipt_long_outlined,
                        title: '비용',
                        subtitle: '지출 · 분담',
                        onTap: () => context.push(
                          '${AppRoutes.travels}/${travel.id}/expenses',
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.account_balance_wallet_outlined,
                        title: '정산',
                        subtitle: '잔액 · 송금',
                        onTap: () => context.push(
                          '${AppRoutes.travels}/${travel.id}/settlements',
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.airplane_ticket_outlined,
                        title: '예약',
                        subtitle: '교통 · 숙소',
                        onTap: () => context.push(
                          '${AppRoutes.travels}/${travel.id}/reservations',
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.photo_library_outlined,
                        title: '사진',
                        subtitle: '앨범 · 메모',
                        onTap: () => context.push(
                          '${AppRoutes.travels}/${travel.id}/photos',
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.link,
                        title: '링크',
                        subtitle: '외부 링크',
                        onTap: () => context.push(
                          '${AppRoutes.travels}/${travel.id}/links',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  Text(
                    '알림 · 오프라인 등은 다음 단계에서 추가됩니다.',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MenuItem {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _MenuGrid extends StatelessWidget {
  const _MenuGrid({required this.items});

  final List<_MenuItem> items;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.92,
      ),
      itemBuilder: (context, index) => _MenuCard(item: items[index]),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.item});

  final _MenuItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.icon, color: AppColors.primary, size: 20),
                ),
                const Spacer(),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InviteCodeChip extends StatelessWidget {
  const _InviteCodeChip({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: code));
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('초대코드를 복사했어요')),
          );
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '초대코드',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  Text(
                    code,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                  ),
                ],
              ),
              const Icon(Icons.copy, size: 16),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
