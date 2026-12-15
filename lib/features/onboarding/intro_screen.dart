import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/widgets/ui.dart';

/// First-launch step 2: three value slides (practice in your language,
/// real exam simulation, readiness tracking).
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _slides = ['practice', 'exam', 'progress'];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _slides.length - 1) {
      context.go(Routes.goal);
    } else {
      _controller.nextPage(duration: Motion.medium, curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final last = _page == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 12, 0),
              child: Row(
                children: [
                  Text(
                    'onboarding.intro.step'.tr(
                      namedArgs: {'n': '${_page + 1}', 'total': '3'},
                    ),
                    style: context.text.small.copyWith(color: c.textTertiary),
                  ),
                  const Spacer(),
                  if (!last)
                    TextButton(
                      onPressed: () => context.go(Routes.goal),
                      child: Text(
                        'common.skip'.tr(),
                        style: context.text.bodyStrong.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => _Slide(id: _slides[i]),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: Motion.fast,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? c.primary : c.borderStrong,
                      borderRadius: Radii.all(4),
                    ),
                  ),
              ],
            ),
            BottomActions(
              children: [
                AppButton(
                  label: (last ? 'onboarding.intro.start' : 'common.next').tr(),
                  onPressed: _next,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: Radii.all(32),
              ),
              padding: const EdgeInsets.all(Space.x24),
              child: Center(
                child: switch (id) {
                  'practice' => const _PracticeArt(),
                  'exam' => const _ExamArt(),
                  _ => const _ProgressArt(),
                },
              ),
            ),
          ),
          const SizedBox(height: Space.x24),
          Text('onboarding.intro.$id.title'.tr(), style: context.text.h1),
          const SizedBox(height: Space.x8),
          Text(
            'onboarding.intro.$id.body'.tr(),
            style: context.text.body.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ArtCard extends StatelessWidget {
  const _ArtCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 280),
    padding: const EdgeInsets.all(Space.x16),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: Radii.all(20),
      boxShadow: Elevations.raised,
    ),
    child: child,
  );
}

class _PracticeArt extends StatelessWidget {
  const _PracticeArt();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ArtCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LA RÉPUBLIQUE · Q12',
                style: context.text.overline.copyWith(color: c.primary),
              ),
              const SizedBox(height: 8),
              Text(
                'Quelle est la devise de la République française ?',
                style: context.text.title,
              ),
              const SizedBox(height: 10),
              TranslationBox(text: 'onboarding.intro.practice.sample'.tr()),
            ],
          ),
        ),
        const SizedBox(height: Space.x16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final l in ['English', 'العربية', 'اردو', 'پښتو', 'বাংলা'])
              AppChip(label: l, selected: l == 'English'),
          ],
        ),
      ],
    );
  }
}

class _ExamArt extends StatelessWidget {
  const _ExamArt();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ArtCard(
          child: Column(
            children: [
              Icon(Icons.timer_outlined, color: c.primary, size: 28),
              Text('45:00', style: context.text.display),
              Text(
                'onboarding.intro.exam.meta'.tr(),
                style: context.text.small.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: 10),
              const AppProgressBar(value: 0.3),
            ],
          ),
        ),
        const SizedBox(height: Space.x16),
        const AnswerOption(
          letter: 'B',
          text: 'Liberté, Égalité, Fraternité',
          state: AnswerState.correct,
        ),
      ],
    );
  }
}

class _ProgressArt extends StatelessWidget {
  const _ProgressArt();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ScoreRing(
          value: 0.85,
          size: 140,
          color: c.success,
          child: Text('85%', style: context.text.h1),
        ),
        const SizedBox(height: Space.x16),
        _ArtCard(
          child: Column(
            children: [
              for (final (label, v) in [
                ('La République', 0.9),
                ('Histoire', 0.72),
                ('Institutions', 0.58),
              ]) ...[
                Row(
                  children: [
                    Expanded(child: Text(label, style: context.text.caption)),
                    Text(
                      '${(v * 100).round()}%',
                      style: context.text.caption.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                AppProgressBar(value: v, color: v > 0.8 ? c.success : null),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
