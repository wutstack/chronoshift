# ปัญหาและวิธีแก้ของ ChronoShift

อ่านดัชนีนี้ก่อนเริ่มงาน แล้วเปิดรายละเอียดเฉพาะเคสที่เกี่ยวข้อง เมื่อเจอปัญหาให้ค้นอาการ ชื่อ test หรือ error ที่นี่ก่อนเริ่มวิเคราะห์ใหม่

| อาการ / คำค้น | เคส | สถานะ |
| --- | --- | --- |
| widget test ค้างหลัง assertion ผ่าน, ค้างกลางเทสต์, เรนเดอร์ภาพทั้งแอปค้าง, `--timeout` ไม่ทำงาน, `watchAll().first`, `DayCubit.close`, `getIt.reset`, `ActiveOwner.bind`, Drift, fake async, `sqlite3.dll`, `PathAccessException` | [Widget test ค้างตอน teardown](flutter-widget-test-teardown-hang.md) | แก้และตรวจผ่าน 2026-09-14 |
| เลือก Google account แล้ว login ล้มเหลว, Supabase session, `authorizationForScopes`, missing access token, `serverClientId` | [Google → Supabase token exchange](google-sign-in-token-exchange.md) | ผู้ใช้ยืนยัน Android login ผ่าน 2026-09-15 |
| signed-in แล้วปิด Account sheet, กลับมากด `ซิงก์ตอนนี้` ไม่ได้, Settings ไม่มีทางเปิด Account | [Signed-in Settings เปิด Account/Sync ซ้ำไม่ได้](signed-in-settings-account-entry.md) | แก้และตรวจผ่าน 2026-09-29 |
| สองเครื่อง, ลบ Project + child, อีกเครื่องเหลือ Task/Event ghost ใน Inbox, child tombstone ไม่ชนะ | [Sync ghost Inbox หลัง Project + child delete](sync-ghost-inbox-after-project-child-delete.md) | แก้ + automated regression + Android rerun ผ่าน 2026-09-30 |
| Import JSON, parser helper ซ้ำ, `expected_executable`, duplicate definition, timestamp `\$field`, valid export ถูก reject | [Import parser source corruption](import-parser-source-corruption.md) | แก้ + automated regression 2026-10-01 |
| งานใหม่หายเงียบ, ตัวกรองค้าง, `Project does not belong to the active owner`, รหัสสี `#ZZZZZZ` ถูกบันทึก, สีที่พิมพ์ไว้ไม่ถูกใช้ | [ฟอร์ม Space ส่งค่าที่ใช้ไม่ได้](space-form-sends-unusable-values.md) | แก้ + automated regression 2026-11-06 |
| แตะข้างช่องติ๊กแล้วเปิดฟอร์มแทน, ดินสอกดติดยาก, `MinTapTarget`, `HitTestBehavior`, เป้าแตะ 48px แต่แตะไม่ติด | [MinTapTarget รับแตะแค่บนตัววาด](min-tap-target-dead-zone.md) | แก้ + automated regression 2026-11-06 |
| `RenderFlex overflowed` ใน Space, ชื่อโปรเจกต์ยาวล้น, ชื่อหน้า "งานข…" ถูกตัด, ปี พ.ศ. ในช่องวันที่ถูกตัด, จอ 320/360, ดูหน้าจอด้วยฟอนต์จริงใน test | [Space บีบ/ล้นบนจอแคบ](space-narrow-screen-layout.md) | แก้ + automated regression 2026-11-06 |
| ชื่อไทยยาวแล้วโปรเจกต์/งาน/นัด/บริการหายเงียบ, `InvalidDataException`, `withLength`, `maxLength` นับ grapheme แต่ drift นับ UTF-16, สระบน/วรรณยุกต์ | [ชื่อภาษาไทยยาวเกินคอลัมน์](thai-name-exceeds-column-length.md) | แก้ครบสี่ฟอร์ม + automated regression 2026-11-07 |
| ราคาบริการเปลี่ยนเองหลังกดบันทึก, ทศนิยมหาย, 99.50 เป็น 100, `price.round()`, `digitsOnly` | [ราคาทศนิยมถูกปัดตอนแก้ไข](subscription-price-rounded-on-edit.md) | แก้ + automated regression 2026-11-07 |
| แถบวันหยุดบนไทม์ไลน์ไม่ขึ้น, พื้นรางโปร่ง, `ColoredBox` สูงศูนย์, `Positioned.fill` | [แถบวันหยุดไม่ถูกวาด](gantt-weekend-shading-invisible.md) | แก้ + automated regression 2026-11-07 |
| ไอคอนออกจากระบบมองไม่เห็น, กล่องแดงทึบ, `errorContainer` เท่ากับ `error` | [ไอคอนสีแดงบนพื้นแดง](danger-icon-red-on-red.md) | แก้ + automated regression 2026-11-07 |
| TalkBack/VoiceOver ไม่เจอปุ่มตั้งค่า, ปุ่มเล็กได้กรอบทั้งแถว, `container`, หัวจอหายจาก semantics tree, `BlockSemantics`, Navigator ซ้อน, `excludeSemantics` แล้วกดไม่ได้, ไม่มี action แตะ, สวิตช์ไม่มีชื่อ | [Screen reader ไม่เห็นปุ่ม](screen-reader-misses-buttons.md) | แก้ + automated regression 2026-11-07 |
| ตัวหนังสือใน dialog เป็นสี่เหลี่ยม, หัวข้อ dialog ฟอนต์ไม่เหมือนส่วนอื่น, `dialogTheme`, `fontFamily` เป็น null | [ข้อความใน dialog ไม่ใช้ฟอนต์ของแอป](dialog-text-outside-app-font.md) | แก้ + automated regression 2026-11-07 |
| ปุ่มบันทึกชนแถบท่าทาง, `SafeArea(bottom: false)`, จอแนวนอนคีย์บอร์ดเปิดแล้วมองไม่เห็นช่องกรอก, คำบนปุ่มเล็กมาก, `FittedBox` | [แถบปุ่มของ sheet และที่ว่างตอนคีย์บอร์ดเปิด](sheet-bars-and-keyboard-space.md) | แก้ + automated regression 2026-11-07 |
| `Cannot emit new states after calling close`, ปิดแผงตั้งค่าระหว่างนำเข้า/ส่งออก, `isClosed` | [ปิดแผงตั้งค่าระหว่างนำเข้าหรือส่งออก](settings-closed-during-import-export.md) | แก้ + automated regression 2026-11-07 |
| วงวันที่เลือกในปฏิทินเล็กกว่าตัวเลข, จอ 320×480, แถววันเตี้ย, `DatePickerDialog`, `_dayPickerRowHeight` | [ปฏิทินบนจอเตี้ย](date-picker-short-screen.md) | แก้ + automated regression 2026-11-07 |
| อีเมลหักกลางคำ, `SelectableText` ลากไม่เลื่อน, `SelectionArea` | [อีเมลในแผงบัญชี](account-email-breaks-mid-word.md) | แก้ + automated regression 2026-11-07 |
| คำไทยหักกลางคำ, `โปร/เจกต์`, `ราย/เดือน`, `100/%`, ตัวอักษรใหญ่จอแคบ, `singleLineWidth`, ปุ่ม toolbar เป็นกล่องสี่เหลี่ยมในภาพเทสต์ | [คำไทยหักกลางคำในช่องแคบ](thai-text-squeezed-beside-controls.md) | แก้ + automated regression 2026-11-07 |
| exit code 0 ทั้งที่เทสต์ล้ม, `$LASTEXITCODE`, `fvm.bat`, สคริปต์รายงานว่าเทสต์ผ่าน | [`fvm flutter test` กลืน exit code](fvm-exit-code-hides-test-failure.md) | ยืนยันอาการ + วิธีเลี่ยง 2026-11-06 |
| widget test จอไม่เปลี่ยนหลัง emit session, `cubit.state` เปลี่ยนแล้วแต่หน้ายังเป็น Guest, `initialize()` ใน `setUp`, `emitSession` หลัง `pumpWidget` | [เปลี่ยน session หลัง pumpWidget แล้วจอไม่เปลี่ยน](widget-test-state-after-pump-not-shown.md) | วิธีเลี่ยงยืนยันแล้ว กลไกยังสันนิษฐาน 2026-12-03 |
| ลดการเคลื่อนไหวแล้วเนื้อหาเดิมค้าง, สองขั้นซ้อนกัน, `AnimatedSwitcher`, `Duration.zero`, `disableAnimations` | [AnimatedSwitcher ค้างเนื้อหาเดิมหนึ่งเฟรม](animated-switcher-zero-duration-overlap.md) | แก้ในขั้นตอนลบบัญชี + automated regression 2026-12-03 |
| `dart format` แก้ไฟล์ที่ไม่ได้แตะ, diff บวม, trailing comma หาย, tall style | [dart format แก้โค้ดเดิมทั้งไฟล์](dart-format-reformats-untouched-code.md) | ยืนยันอาการ + วิธีเลี่ยง 2026-12-03 |
| เปิดแอปออฟไลน์แล้วขึ้น "ซิงก์ไม่สำเร็จ", `initialSession`, `ReplaySubject`, `AuthRetryableFetchException` unhandled, ไม่ได้รับ `tokenRefreshed` หลังเน็ตกลับ, auto-sync เริ่มก่อน refresh | [เปิดแอปออฟไลน์แล้วซิงก์ล้มและหยุดฟัง auth](offline-startup-sync-failure.md) | แก้ + automated regression + ตรวจบน Pixel AVD 2026-12-04 |
| เครื่องจริงตัวอักษรใหญ่แล้วชื่อหน้าถูกตัดแต่เทสต์ผ่าน, "งานของ…", "4 ธ.ค. 25…", เวลา "09:0/0", `TextScaler.scale(390)`, `textScalerOf(context).scale`, Android 14 non-linear font scaling, `wm density` | [เกณฑ์จอกว้างพอไหมไม่ทำงานเมื่อตัวอักษรขยายไม่เป็นเส้นตรง](nonlinear-font-scale-layout-thresholds.md) | แก้ + automated regression + ตรวจบน Pixel AVD 2026-12-04 |
| `A Timer is still pending even after the widget tree was disposed`, `!timersPending`, เทสต์แอปเต็มล้มหลายสิบตัวพร้อมกัน, ตัวจับเวลาใน cubit ระดับ shell, `setHidden` ค้าง, `shared_preferences` ใน widget test, `MissingPluginException` `getAll` หลังเทสต์จบ, ผ่านตอนรันเดี่ยวแต่ล้มตอนรันทั้งไฟล์, `setMockInitialValues` | [ตัวจับเวลาของ cubit ระดับ shell ค้างหลังต้นไม้วิดเจ็ตถูกทิ้ง](timer-pending-after-widget-tree-disposed.md) | แก้ + automated regression 2026-12-04 · ภาคต่อ shared_preferences 2026-12-05 |
| TalkBack ไม่พูด "Heading", `Semantics(header: true)`, `headingLevel`, `isHeader` ผ่านใน test แต่ Android ไม่ประกาศ, `role=ROLE_NONE` | [TalkBack ไม่ประกาศหัวข้อเป็น Heading](talkback-heading-not-announced.md) | แก้ + automated regression + ตรวจด้วย TalkBack 2026-12-04 |
| `database-tests` แดง, `You need to provide asyncStorage to perform pkce flow`, `_asyncStorage != null`, `GoTrueClient.signUp`, contract test ของ sync, รันซ้ำแล้วล้มที่ tombstone | [Contract test ของ sync ล้มเพราะ PKCE ไม่มีที่เก็บ](contract-test-pkce-async-storage.md) | แก้ + ผ่านทั้งในเครื่องและ CI 2026-12-05 |
| `adb reboot` แล้ว emulator ปิดไป, `wait-for-device` ไม่จบ, `INSTALL_FAILED_INSUFFICIENT_STORAGE` ตอนลง APK debug, `run-as` ใช้ไม่ได้, นาฬิกากลับเป็นเวลาจริงหลัง cold boot, `-no-snapshot-load` | [ข้อจำกัดของ AVD ตอนทำ Android smoke](avd-smoke-device-quirks.md) | ยืนยันอาการ + วิธีเลี่ยง 2026-12-05 |
| ทดสอบ TalkBack ผ่าน adb, `input tap` กดปุ่มจริงแทนการอ่าน, `adb emu event send`, `Speaking fragment text`, `sendevent` Permission denied, กล่องขอสิทธิ์แจ้งเตือนของ Accessibility Suite บังแอป, `user-fixed`, Enable verbose logging, ได้ยินแค่ Double-tap to activate | [ขับ TalkBack ผ่าน adb](driving-talkback-over-adb.md) | ยืนยันอาการ + วิธีที่ใช้ได้ 2026-12-04 · เพิ่มข้อสังเกต 2026-12-05 |
| `Looking up a deactivated widget's ancestor is unsafe` ตอน dispose, `late final AnimationController`, `TickerMode.getValuesNotifier`, `createTicker` ใน `dispose()`, เทสต์ล้มหลายสิบตัวตอนทิ้งแอป | [AnimationController แบบ late ถูกสร้างตอน dispose](late-animation-controller-created-in-dispose.md) | แก้ + automated regression 2026-12-05 |
| เงาการ์ดเป็นแถบเหลี่ยมใต้การ์ด, เงาถูกตัด, ธีมสว่าง, `SizeTransition` ตัดขอบ, `ClipRect`, แถวเลื่อนแนวนอนตัดเงา | [เงาการ์ดถูกตัดเป็นแถบเหลี่ยม](card-shadow-clipped-by-size-transition.md) | แก้ + ตรวจบน Pixel AVD 2026-12-05 |

## วิธีใช้และบันทึกเคสใหม่

1. ค้นอาการในโฟลเดอร์นี้ เช่น `rg -n 'DayCubit|sqlite3.dll|teardown' docs/troubleshooting`
2. อ่านเคสที่ตรง แล้วเทียบ SDK, dependency, lifecycle และโค้ดปัจจุบันก่อนใช้วิธีแก้ ผลตรวจในเอกสารเป็นหลักฐาน ณ วันที่บันทึก
3. ถ้าอาการเดิมแต่สาเหตุต่าง ให้บันทึกความแตกต่าง ถ้าเป็นเคสใหม่ให้สร้างไฟล์ชื่ออาการแบบ kebab-case และเพิ่มแถวในดัชนีนี้
4. เคสต้องมี: วันที่/สถานะ, อาการ, วิธีทำซ้ำ, หลักฐาน, สาเหตุที่ยืนยัน, วิธีแก้, แนวทางที่ลองแล้วไม่ได้ผล, ไฟล์ที่เกี่ยวข้อง และคำสั่งกับผลตรวจจริง ระบุสิ่งที่ยังไม่ยืนยันตรง ๆ

รายละเอียดปัญหาอยู่ที่นี่; `AGENTS.md` เก็บกติกาและลิงก์เข้าดัชนี; `docs/adr/` เก็บการตัดสินใจเชิงสถาปัตยกรรม; spec ยังคงเป็นข้อกำหนดผลิตภัณฑ์
