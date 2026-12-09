# Design System

<!-- impeccable:design-schema 1 -->

## Direction

University Messenger uses shadcn_flutter for its Telegram-familiar interface, with a verification thread connecting phone, identity, review, and access. Flutter's Material navigation and controls share the palette and typography during the migration. Messaging screens prioritize recognition and speed over ornament. University identity appears through verified professor markers, clear role/state language, and restrained navy support colors rather than administrative portal styling.

## Color

`AppTheme` defines the shadcn light and dark color schemes and maps their common roles to Material. Feature widgets consume semantic colors; app-specific identity and status values live in `AppTokens`.

| Token | Light | Dark | Use |
|---|---:|---:|---|
| Primary | `#1769AA` | `#70BAF2` | Actions, selection, unread state |
| Hero blue | `#1769AA` | `#0D4775` | Identity-flow field with white content |
| Navy | `#153B61` | `#8ABBE0` | Institutional support tone |
| Success | `#16885A` | `#72D6A1` | Completed verification state |
| Warning | `#9A5B00` | `#FFD18A` | Pending/corrective attention |

Chat surfaces use semantic background, card, selection, and border colors; raw brand values should not be repeated in feature widgets.

## Type

The shadcn theme sets Vazirmatn as the UI font and defines the display and body styles mapped to Material's typography. Headlines use 700–800 weight with compact tracking; body copy uses 1.5–1.55 line height. The messenger bundles Vazirmatn Regular and Bold for Persian and Latin content, including offline web rendering. IDs, OTPs, phone numbers, and timestamps stay LTR/tabular inside an otherwise RTL-aware interface.

## Shape And Spacing

- Page padding: 24dp; dense list padding: 12–14dp.
- Controls: 14dp radius and at least 48dp touch height.
- Cards and transient surfaces: 14–16dp radius.
- Message bubbles: 16dp corners with a 4dp directional tail corner.
- Dividers use `outlineVariant`; do not combine borders and broad shadows.

## Layout

Compact widths show one task at a time. Chat list opens a full conversation route with system Back recovery. At 900dp and above, the list holds a 390dp pane and the selected conversation fills the remaining width. `AuthScaffold` switches at 840dp from a stacked mobile composition to a 40/60 identity-and-form split.

The main app opens the introduction on `/phone` for new users. **Continue with phone** reveals the form in place; returning users start at the form. The introduction, phone sign-in, verification, and registration flow use the active app palette and keep Settings at the top trailing edge. The forms share a single scrollable column centered horizontally, with the existing app mark (`frontend/assets/Logo.png`), heading, and guidance above the fields. Registration has room for paired fields on desktop and stacks them on smaller screens or at large type sizes.

## Components

- `AuthFormScaffold`: flat, centered layout for phone sign-in, OTP, registration, review, and pending approval.
- `AuthScaffold`: adaptive shell for session restoration and rejected or blocked accounts.
- `VerificationThread`: current/completed account stages; honors reduced motion.
- `MessengerMark`: temporary geometric product mark, not a university logo.
- `ChatListPane`: local-stream inbox, unread counts, search, and refresh.
- `ChatScreen`: header, sequence-backed history, local read updates, and composer.
- Message bubble: mixed-direction text, optimistic state, sent ticks, failure retry.
- Message action menu: a card beside the tapped bubble (kept inside the viewport) with a quick-reaction row, a \"Seen\"/\"Reactions\" summary header, the action rows, and a panel listing who read or reacted and when. Read lists stay private to the author; people who reacted count as having seen the message.
- Tab strips: icon and label over a flat bar, with a straight primary underline for the active tab and a full-width divider below — no pill backgrounds.
- `AsyncPrimaryButton` and `InlineError`: shared loading and recoverable error behavior using shadcn's primary button and destructive alert.
- Phone entry: unfilled, outlined Material controls with localized floating labels for the read-only Iran display and the mobile number. The `+98` prefix stays to the left of the LTR number in Persian and English.
- OTP uses six unfilled outlined slots with LTR code entry and a localized label. Resend and change-number actions sit below the primary verification button.
- Registration text and picker fields use unfilled outlines and floating labels. The review groups read-only values with dividers and masks the national ID.
- Pending approval groups status in outlined rows and shows the automatic-check hint above the filled status action. Sign-out is a secondary text action.
- Chat search and composer use shadcn text fields with app-localized labels and input behavior.

## Motion And State

Motion is short Material easing and disappears when platform animation reduction is enabled. Messages enter locally as `sending`, reconcile to `sent`, and remain actionable as `failed`. Typing expires locally after six seconds. Network failures preserve cached identity, conversations, and messages; errors must state the recovery action.

## Accessibility

Maintain 48dp Android targets, semantic labels, keyboard focus, large-text reflow, safe areas, edge-to-edge insets, and color contrast. Never use color alone for delivery, approval, or error state. Persian/English direction is selected per message body while structural direction follows the selected locale.
