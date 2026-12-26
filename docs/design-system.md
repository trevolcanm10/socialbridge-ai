# Design System — SocialBridge AI

## Overview
This design system documents the visual and interaction standards for the SocialBridge AI Flutter application (AccessHack 2026). Based on a Tiimo-inspired style, Material 3, and WCAG 2.2 AA accessibility goals.

---

## Color Tokens

| Token | Value | Usage |
|-------|-------|-------|
| `primary` | #7051C4 | Primary action, toolbar accents |
| `primaryContainer` | #E8DEF8 | Cards with primary context |
| `primaryFixed` | #E0D5F5 | Fixed/permanent surfaces |
| `accent` | #B29AFA | Secondary actions, highlights |
| `accentContainer` | #FFF0F5 | Accent-backed surfaces |
| `wellbeing` | #EAE4FC | Wellbeing module background |
| `wellbeingContainer` | #D6D0E8 | Wellbeing card backgrounds |
| `planner` | #FCF0CC | Planner module background |
| `plannerContainer` | #FEFAD6 | Planner card backgrounds |
| `inclusion` | #DDEDDC | Inclusion module background |
| `inclusionContainer` | #E8E4EF | Inclusion card backgrounds |
| `background` | #F9F8F6 | Global page background |
| `surface` | #FFFFFF | Card/surface base |
| `textPrimary` | #242329 | Primary text (body, labels) |
| `textSecondary` | #5F5E5D | Secondary text (hints, metadata) |
| `textTertiary` | #868583 | Tertiary text (disabled, subtle) |
| `error` | #CF6679 | Error states |
| `errorContainer` | #FFD8DC | Error-backed surfaces |

## Lavender Focus

Pair dark text (#242329) with pastel cards. Use white on primary buttons.
Reserve tertiary and pale accent colors for decoration. Verify actual
foreground/background pairs against a 4.5:1 text contrast target.

## Typography and layout

Inter variable is bundled for body and interface text. DM Serif Display
Regular is bundled for page headings. Both come from Google Fonts
([Inter](https://github.com/google/fonts/tree/main/ofl/inter),
[DM Serif Display](https://github.com/google/fonts/tree/main/ofl/dmserifdisplay)).
The corresponding OFL licenses are in `frontend/fonts`.

Material 3 cards use 24 dp corners, 22 dp padding and no elevation.
Each feature owns its screen under `frontend/lib/features`. Shared
navigation, network and theme code lives under `frontend/lib/core`.
The content column is capped at 800 dp. The theme is light only.

## Navigation and accessibility

The go_router shell in `frontend/lib/core/navigation/app_router.dart` uses NavigationBar
through 600 logical pixels and a scrollable NavigationRail above 600.
Routes are / (Today), /wellbeing, /planner and /inclusion.
Both layouts use labeled Material controls and preserve the selected route.
Use 48 dp minimum targets, semantic headings, live connection announcements
and no page transitions. Test with keyboard and screen readers.

## Integration

Welcome, Sign in and Create account use /welcome, /sign-in and /create-account.
Private routes require a verified [Identity profile](identity.md). Registration
is followed by login. Both login and demo call /me before opening Today.
The JWT stays in memory. Expiry, reload and local logout end the session.
Today also checks the health endpoint. See the [frontend guide](../frontend/README.md)
for local setup, API configuration and verification commands.
