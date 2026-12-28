# Migration Status

## Completed migrations

- **Home feed:** migrated from `HomeListing` to canonical `FeedItem`/`Product`, including feed media and product-card handling. Commit `9e150f9`.
- **Storefronts:** migrated the read-only and owner storefront flows from `BusinessAccount` to `Store`/`MyStore`; the deprecated model and its repository callers were removed. Commit `1767889`.
- **Wallet and promotions:** updated wallet top-up paths and connected promotion availability and purchases to the documented API. Commit `f4e12e7`.
- **Product listing creation:** migrated create, promotion, and success flows to `Product`/`ProductStatus`; removed the legacy `Listing` model, related create-flow wrappers, and product legacy adapter. Commit `7972bfb`.

The form-only `ListingDraft` and `ListingRepository` retain their names, but they are not the deleted legacy `Listing` API model.

## Run in API mode

Development defaults to mock mode. Select API mode and pass the backend URL as Dart defines at build/run time; the URL must include `/api/v1` because repository paths are appended to that prefix.

Android emulator:

```powershell
flutter run --dart-define=BACKEND_MODE=api --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1
```

Physical Android device connected over USB:

```powershell
adb reverse tcp:8080 tcp:8080
flutter run --dart-define=BACKEND_MODE=api --dart-define=API_BASE_URL=http://localhost:8080/api/v1
```

Use `--dart-define=BACKEND_MODE=mock` to select mock mode. Do not put credentials or tokens in Dart defines; authenticated requests use the app's session store.

## Remaining contract gap

| Area | Finding |
|---|---|
| `ProductSubcategory` category mapping | All 24 codes are verified, but neither `enums.json` nor OpenAPI defines their category associations. OpenAPI's subcategory operation declares no category query parameter; the available backend endpoint returned all codes for every category query. The mapping remains unresolved. |
| Store edit during application | The refreshed spec documents `PUT /storefronts/me`, but does not state whether it is accepted while the store status is `APPLICATION`; verify against the live API. |
| Store title (ünvan) | No backend field exists; this field remains local-only. |
| Account changes | No change-password or change-phone operation exists. |
| Messaging | No delete-single-message or clear-chat endpoint exists; those actions remain disabled. |
| Store discovery | No public storefront-directory endpoint exists; the API-mode Stores screen remains unavailable. |
| Individual seller phone | No seller phone is exposed for individual sellers. |

## Contract notes

- backend returns relative media URLs; client resolves them against the API origin.
- `POST /storefronts/{sellerId}/call-log` has no request body in OpenAPI.
- `POST /images` accepts multipart field `file` and returns `ImageResponse`. The contract sets no MIME-type or file-size limits; the app relies on image-only pickers and rejects missing or empty files.
- Store logo, banner, and profile avatar images upload through `/images`; the resulting URL is sent through `PUT /storefronts/me` or `PUT /users/me`.
- `StoreApplicationRequest` accepts `name`, `category`, `categories`, `logoUrl`, `bannerUrl`, `description`, `city`, `address`, `contactEmail`, `phoneNumbers`, `shortNumber`, `open24Hours`, `workingHours`, `latitude`, and `longitude`. The schema requires `contactEmail`, `name`, and the `phoneNumbers` array (0–5 entries); categories allow 1–6 values. The UI still requires a category although the refreshed schema no longer marks `category` required.
- `UpdateStoreRequest` also accepts `city`, `address`, `contactEmail`, `phoneNumbers` (1–5 entries), `shortNumber`, and `categories` (1–6 values). `slogan` remains absent from the application request, so it is sent in the follow-up `PUT /storefronts/me` together with the other editable details.
- `StoreProfileResponse.store` references `StoreResponse`, so its public payload includes `city`, `address`, `contactEmail`, `phoneNumbers`, `shortNumber`, and `categories`. `StoreView` separately includes city/contact email/phone numbers/short number/categories but has no address field.
- Product creation and editing upload local photos through `POST /images`. The cabinet editor updates title, description, price, city, brand, model, condition, color, storage and photos through `PUT /products/{id}`.
- After product creation the app keeps a private video copy and an upload record under application support, scoped by API base URL and user ID. Open Cabinet → My Videos to retry. The app reuses the video ID once returned, and removes the copy after tagging or local discard. An interrupted transfer restarts from byte zero if no ID was received. The API provides no upload idempotency key or cross-device video index.
- Discover links to the paginated store directory. Store profiles open by seller ID. Discover filters use the products endpoint. Text search applies filters and sorting locally across the returned search pages.
- Search reads and clears recent queries through `/search/history`. The Save button writes to `/search/saved`. Confirm on staging that the server records submitted queries automatically.
- Store application has no dedicated OTP/phone-verification operation. The cabinet user is already authenticated; do not repurpose `/auth/verify-otp`, which returns a password-reset token.

## Questions for the backend developer

1. Can the backend publish the authoritative category association for each `ProductSubcategory` code?
2. Is `PUT /storefronts/me` accepted while the store status is `APPLICATION`?
3. Can the backend add a store title (ünvan) field?
4. Are change-password and change-phone operations planned?
5. Can the backend add a public storefront-directory endpoint?
6. Will seller phone become available for individual sellers through a consent-aware response or endpoint?
7. Can the backend add delete-single-message or clear-chat support?

## Manual device checklist

- [ ] Home feed loads and scrolls; HLS playback starts, buffers, and recovers from a playback error.
- [ ] Search and Discover: submit text search, browse categories/subcategories, and apply/clear filters.
- [ ] Favorites: add/remove an item, reopen the screen, and verify state remains consistent.
- [ ] Public and owner store pages: load store details, status/open state, products, and statistics; verify loading, error, and empty states.
- [ ] Chat: open a seller conversation and send a message; verify phone actions are shown only when a phone is present.
- [ ] Create a listing in mock mode and API mode; confirm mock-only controls/media behavior and API request fields.
- [ ] Upload a video, wait for processing, and verify it is tagged to the created product.
- [ ] Promotions: purchase BOOST/VIP/PREMIUM, exercise the insufficient-wallet response, and verify wallet navigation/retry behavior.
- [ ] Wallet top-up: create an intent, view its status, and verify confirmation behavior in the supported payment environment.
- [ ] Store application: submit an application and verify owner status; open store statistics and compare the displayed metrics with the response.

## Legacy symbol search

The final source search found no references to `BusinessAccount`, `BusinessAccountDraft`, the legacy `Listing` model, `ListingMedia`, `ListingStatus`, `HomeListing`, or `ProductListing`. The standalone word “Listing” remains in API documentation, navigation comments, and localized user-facing copy; those are not references to the deleted model.
