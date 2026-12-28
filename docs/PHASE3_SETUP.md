# Mobile sign-in and notifications

## App owner and Flutter developer

1. Copy `providers.example.json` to `providers.local.json`. Replace the example API URL with your HTTPS staging URL ending in `/api/v1`. Use `flutter run --dart-define-from-file=providers.local.json`. Use the same argument for builds with the corresponding environment. Flags and client IDs are public build inputs. Keep Apple private keys, OAuth secrets and Firebase service account credentials on trusted servers. Mock mode hides these integrations.
2. Register Android and iOS apps for `az.vidsell.app`. Android requires API 24 or later and iOS requires 15 or later. In Google Cloud, create an Android OAuth client with matching signing fingerprints for each build including Play App Signing. Register SHA-1 and SHA-256 in Firebase. Set `GOOGLE_WEB_CLIENT_ID` to the web OAuth client ID agreed with the API developer. On iOS also set `GOOGLE_IOS_CLIENT_ID`. Copy `ios/Flutter/Providers.example.xcconfig` to `ios/Flutter/Providers.xcconfig` and set the matching reversed iOS client ID as the URL scheme before enabling Google.
3. Enable Sign in with Apple and Push Notifications on the Apple Developer App ID and refresh the signing profiles in Xcode. Enable the entitlements line in Providers.xcconfig. The supplied entitlements include both services. If deploying only one, remove the unused entitlement from your signing setup. Check background modes for remote notifications. Enable `ENABLE_APPLE_LOGIN` only when the API is ready. Android Apple login additionally requires a Services ID in `APPLE_SERVICE_ID` and its registered HTTPS return URL in `APPLE_REDIRECT_URI`.
4. For push, put Firebase's Android config in `android/app/google-services.json`. Add `ios/Runner/GoogleService-Info.plist` to the Runner target in Xcode and confirm it is in Copy Bundle Resources. Supply both files in CI. Upload the APNs authentication key to Firebase for the iOS app. Set `ENABLE_PUSH` to true. Sign in and use the switch in Settings or Notifications. OS permission is requested when enabling. The account preference is shared across devices. OS permission is local.
5. Verify on signed Android and iOS builds. Test successful sign-in, cancelled sign-in, an unlinked account, logout and relaunch. Test push with permission granted and denied, then restore in system settings. Send a staging notification while foregrounded, backgrounded and terminated. Verify the correct conversation or listing opens, the inbox fallback works, and a second account on the same phone never receives the first account's messages.

## Backend developer

- Confirm the audience for `POST /auth/google` with `{"idToken":"..."}`. The documented API returns 404 for unlinked accounts. Agree on account linking, registration and any required phone verification.
- Add or confirm `POST /auth/apple` with `{"identityToken":"...","authorizationCode":"...","nonce":"..."}`. Both providers must return the normal API session with accessToken, refreshToken, tokenType and user.id. Verify provider signatures, issuer, audience, expiry and Apple nonce. Exchange the Apple code server-side, prevent replay and identify Apple accounts by their stable subject. Support the iOS bundle ID and Android Services ID as appropriate.
- For Android, accept Apple's form POST at the registered callback. Forward the encoded response including state, code and id_token or cancellation error to `intent://callback?<encoded-form-fields>#Intent;package=az.vidsell.app;scheme=signinwithapple;end`. Keep the destination fixed and avoid logging credentials.
- Confirm authenticated `PUT /devices` with token and platform ANDROID or IOS, `DELETE /devices` with token, and `GET /settings` and `PUT /settings` with notificationsEnabled. Make registration and deletion idempotent, enforce ownership, reassign tokens safely on account changes and prune invalid registrations. Invalidate registrations for revoked sessions even if the client was offline during logout.
- Send FCM notification plus data messages from the server. Respect account settings and authorize each recipient. Use string IDs. Include recipientId to filter messages across account switches. Use productId for listings or conversationId for chats. Avoid sensitive content on lock screens. The OS displays background notifications. Foreground messages use an in-app banner. Silent background jobs are outside this flow.

```json
{
  "message": {
    "token": "DEVICE_TOKEN",
    "notification": {"title": "Vidsell", "body": "You have a new message"},
    "data": {"notificationId": "n1", "recipientId": "u1", "conversationId": "c1"}
  }
}
```

See [Firebase setup](https://firebase.google.com/docs/cloud-messaging/flutter/client), [message handling](https://firebase.google.com/docs/cloud-messaging/flutter/receive), [Google Android](https://pub.dev/packages/google_sign_in_android), [Google iOS](https://pub.dev/packages/google_sign_in_ios) and [Apple callback setup](https://pub.dev/packages/sign_in_with_apple).
