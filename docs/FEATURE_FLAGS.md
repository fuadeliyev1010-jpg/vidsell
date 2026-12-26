# Feature flags

- The public `GET /api/v1/features` endpoint returns `paymentsEnabled`, `walletEnabled`, and `promotionsEnabled`.
- Failed or unrecognized responses disable all three flags.
- `kForceMonetizationOff` is an additional local safety switch in `lib/core/config/feature_flags.dart`.
- `walletEnabled` controls wallet entries, balances, top-ups, and wallet requests.
- `promotionsEnabled` controls promotion steps/actions/badges and the VIP listings section.
- `paymentsEnabled` controls payment actions and the pending-payment listing tab/status.
- A `403 MONETIZATION_DISABLED` shows “Bu özellik şu anda kullanılamıyor” and refreshes the flags.
