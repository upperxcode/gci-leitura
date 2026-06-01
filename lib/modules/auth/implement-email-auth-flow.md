# Implement Email Auth Flow

**Objective:** Implement a robust and premium email/password authentication flow, including Sign In, Sign Up, and Forgot Password, with session validation and a modern UI.

## Phase 1: Service Layer (gci_common)

- [x] Add `signUp` method to `AuthService`.
- [x] Add `sendPasswordResetEmail` method to `AuthService`.
- [x] Implement session "short-circuit" in `signInWithPassword`.

## Phase 2: Premium UI Design

- [x] Upgrade `LoginPage` visual:
  - [x] Glassmorphism container.
  - [x] Modern typography using `JxTextStyle`.
  - [x] Smooth input fields with custom decoration.
  - [x] Vibrant but professional color palette (Blues/Greys).
- [x] Create `SignupPage` with premium design.
- [x] Create `ForgotPasswordPage` with premium design.

## Phase 3: Logic & Validation

- [x] Implement Form validation only on button click.
- [x] Handle Supabase Auth exceptions with user-friendly messages.
- [x] Test flow on Web environment.

## Phase 4: Final Checks

- [x] Verify session persistence.
- [x] Check responsive layout for Web.
- [x] Run lint and basic tests (Clean: No issues found).
