import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/rise_in.dart';
import 'package:chronoshifts/features/shell/app_shell.dart';
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/sub/presentation/pages/sub_page.dart';
import 'package:chronoshifts/features/time/presentation/pages/time_page.dart';
import 'package:chronoshifts/features/today/presentation/pages/today_page.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// เส้นทางทั้งหมดของแอปอยู่ที่ไฟล์นี้ที่เดียว
///
/// ทุก Lens เป็นสาขาของ `StatefulShellRoute.indexedStack` ไม่ใช่เส้นทาง
/// อิสระ — หัวจอ แถบล่าง และปุ่ม + จึงถูกสร้างครั้งเดียว และแต่ละ Lens
/// จำ state กับตำแหน่งที่เลื่อนค้างไว้ของตัวเองตอนสลับไปมา
///
/// `/splash` อยู่นอก shell เพราะมันไม่มีแถบล่าง และเพื่อให้ ticket ที่เพิ่ม
/// การล็อกอินภายหลังแทรก redirect ตรงนี้ได้โดยไม่ต้องแตะหน้าอื่น
GoRouter createAppRouter() => GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      pageBuilder: (context, state) =>
          _enterPage(context, state, const SplashPage()),
    ),
    StatefulShellRoute.indexedStack(
      pageBuilder: (context, state, navigationShell) => _enterPage(
        context,
        state,
        AppShell(navigationShell: navigationShell),
      ),
      branches: [
        _branch(Lens.today, const TodayPage()),
        _branch(Lens.space, const SpacePage()),
        _branch(Lens.time, const TimePage()),
        _branch(Lens.sub, const SubPage()),
      ],
    ),
  ],
);

/// หน้าที่จางเข้าและขยับขึ้นตาม `motionPage` แบบเดียวกับตอนเปลี่ยน Lens
///
/// ใช้แทนการเปลี่ยนหน้าตั้งต้นของ Material (จาก splash เข้า shell) ซึ่งไม่สน
/// การลดการเคลื่อนไหวของเครื่อง ลดแล้วหน้าใหม่ขึ้นทันที
Page<void> _enterPage(BuildContext context, GoRouterState state, Widget child) {
  final duration = context.motion(motionPage);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        RiseIn(
          progress: animation.drive(CurveTween(curve: curvePage)),
          child: child,
        ),
    child: child,
  );
}

StatefulShellBranch _branch(Lens lens, Widget page) => StatefulShellBranch(
  routes: [
    GoRoute(path: lens.path, builder: (context, state) => page),
  ],
);
