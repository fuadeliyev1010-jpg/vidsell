# Phase 4 verification

The Flutter adapters use the [saved API contract](openapi_live.json). Automated tests simulate responses. Use a staging account with disposable listings for these checks.

## Marketplace

- In Discover, open Nearby. Deny location first and verify recovery. Grant permission, choose a radius and compare the first page with the map. The map requests up to 200 pins. Nearby starts at page zero using the Spring pageable schema. Open a pin outside the first page, verify details and load more results. Confirm location coordinates are absent from debug request URLs.
- Check category-specific labels and the 404/405 fallback on an older deployment. Create and edit a listing with the suggested brand and model, then try a custom value. Verify all supported conditions round-trip. City hints prioritize matching provinces while keeping the full Turkish list available.
- Open a share sheet and cancel. No share request should occur until a destination is chosen. The counter measures share attempts because external apps may cancel after link generation.
- From Cabinet, submit a disposable active listing for review and verify its updated tab and counts. Confirm cancelling leaves it active. Customer reviews use a separate operation.
- Check the percentage on a store with incoming messages. If promotions are enabled, compare the displayed remaining quota with the server for each service. Package purchases remain authoritative.

## Account

- Open Edit Profile and check that preview opens the signed-in seller’s public page. Verify that only the delete row opens account deletion. Check that email updates preserve the other profile fields and confirm the server’s verification and account-linking behavior. The API profile request has no biography field.
- Open Settings → Blocked users. Cancel an unblock and then confirm it. Reopen the screen to verify persistence. Test multi-page results and failed requests.
- Account controls without a documented endpoint are hidden. Business store controls remain in the business profile.
