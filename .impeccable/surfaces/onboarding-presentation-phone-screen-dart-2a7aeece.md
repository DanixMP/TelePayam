---
version: 1
slug: "onboarding-presentation-phone-screen-dart-2a7aeece"
primary_target: "frontend/lib/features/onboarding/presentation/phone_screen.dart"
related_targets:
  - "frontend/lib/features/onboarding/presentation/welcome_screen.dart"
  - "frontend/lib/features/onboarding/presentation/otp_screen.dart"
  - "frontend/lib/features/registration/presentation/student_profile_screen.dart"
  - "frontend/lib/features/registration/presentation/professor_profile_screen.dart"
  - "frontend/lib/features/registration/presentation/registration_review_screen.dart"
  - "frontend/lib/features/registration/presentation/pending_screen.dart"
---

# Phone sign-in and registration

Mode: Operate. University members use `/phone` to request a verification code and complete their assigned profile if needed.

## Direction contract

**THESIS:** One quiet page introduces TelePayam on first use and gets returning users straight to phone sign-in.

**OWN-WORLD:** Use TelePayam’s existing mark, Vazirmatn, the selected palette’s flat surface and primary color, and themed Material controls.

**STORY:** New users can step through or skip the introduction, then use **Continue with phone** to reveal the form on the same route. Enter an Iranian mobile number, verify the six-digit code, and complete and review the role-specific profile when required. After student submission, the same shell shows pending approval and lets the user check their status. Settings stays in the same corner for language and appearance.

**FIRST VIEWPORT:** First use opens with the illustrated introduction in the active palette. In the form, center the mark, title, and guidance over a narrow, left/right-aligned field stack. Pair the static Iran display with a matching outlined number field whose +98 prefix stays to the left in either language. Place one full-width request button below. Let the form scroll with the keyboard or larger type.

**FORM:** Telegram Android’s stacked, outlined country and phone fields in TelePayam’s existing visual system. Verification and registration continue the same centered header, outlined controls, and single filled primary action. Code-led with a user-pinned Telegram direction; no concept seed was run.

**FINISH:** unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
