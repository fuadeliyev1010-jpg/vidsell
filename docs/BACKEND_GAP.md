# Backend API coverage and gaps

Live source: `http://localhost:8080/v3/api-docs`, saved as [openapi_live.json](./openapi_live.json) on 2026-11-26. The live document contains 152 operations; 37 `/admin/**` operations are excluded, leaving 115 audited operations. Flutter API repository calls, `ApiClient` helper calls (including enum loading and token refresh), and the chat event stream were counted. The external geocoder's Dio requests are not backend endpoints.

`USED` means the app invokes this method/path. `MOCK-ONLY` means the related UI/data is supplied by a mock/local repository but has no corresponding live API implementation. `NOT USED` means the operation is not invoked. Effort is a rough implementation estimate: S (small), M (medium), L (large); `—` means already used.

## account-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/users/me` | USED | Account deletion | Yes | — |
| POST `/api/v1/users/me/password` | USED | Change password | Yes | — |
| POST `/api/v1/users/me/phone/confirm` | USED | Phone change verification | Yes | — |
| POST `/api/v1/users/me/phone/otp` | USED | Phone change | Yes | — |

## auth-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| POST `/api/v1/auth/forgot-password` | USED | Forgot password | Yes | — |
| POST `/api/v1/auth/google` | NOT USED | Provider integration pending | No | L |
| POST `/api/v1/auth/login` | USED | Login | Yes | — |
| POST `/api/v1/auth/logout` | USED | Account/logout | Yes | — |
| POST `/api/v1/auth/refresh` | USED | Authenticated API requests after token expiry | Yes (background) | — |
| POST `/api/v1/auth/register` | USED | Registration | Yes | — |
| POST `/api/v1/auth/reset-password` | USED | Password reset | Yes | — |
| POST `/api/v1/auth/send-registration-otp` | USED | Registration OTP | Yes | — |
| POST `/api/v1/auth/verify-otp` | USED | OTP verification | Yes | — |

## conversation-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/conversations/{conversationId}` | USED | Messages list | Yes | — |
| DELETE `/api/v1/conversations/{conversationId}/messages/{messageId}` | USED | Chat message deletion | Yes | — |
| DELETE `/api/v1/conversations/{conversationId}/mute` | USED | Chat unmute action | Yes | — |
| GET `/api/v1/conversations` | USED | Messages list | Yes | — |
| GET `/api/v1/conversations/{conversationId}/messages` | USED | Chat detail | Yes | — |
| PATCH `/api/v1/conversations/{conversationId}/read` | USED | Chat read state | Yes | — |
| POST `/api/v1/conversations` | USED | Start conversation | Yes | — |
| POST `/api/v1/conversations/{conversationId}/messages` | USED | Send chat message | Yes | — |
| POST `/api/v1/conversations/{conversationId}/mute` | USED | Chat mute action | Yes | — |

## device-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/devices` | USED | Device-token removal | Yes (background) | — |
| PUT `/api/v1/devices` | USED | Device-token registration | Yes (background) | — |

## favorite-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/favorites/{productId}` | USED | Remove favorite | Yes | — |
| GET `/api/v1/favorites` | USED | Favorites list | Yes | — |
| GET `/api/v1/favorites/summary` | USED | Favorite counts/summary | Yes | — |
| POST `/api/v1/favorites/{productId}` | USED | Add favorite | Yes | — |

## features-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/features` | USED | Feature-flag bootstrap | Yes (background) | — |

## feed-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/feed` | USED | Home/Discover feed | Yes | — |

## i18n

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/i18n/enums` | USED | Localized enum labels and catalog | Yes | — |

## image-upload-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| POST `/api/v1/images` | USED | Profile/store/listing image upload | Yes | — |

## interaction-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/videos/{videoId}/comments/{commentId}` | USED | Video comments | Yes | — |
| DELETE `/api/v1/videos/{videoId}/like` | USED | Unlike video | Yes | — |
| GET `/api/v1/videos/{videoId}/comments` | USED | Video comments | Yes | — |
| GET `/api/v1/videos/{videoId}/likes` | USED | Video like count/list | Yes | — |
| POST `/api/v1/videos/{videoId}/comments` | USED | Add video comment | Yes | — |
| POST `/api/v1/videos/{videoId}/like` | USED | Like video | Yes | — |

## live-events-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/events` | USED | Realtime chat event stream | Yes (background) | — |

## notification-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/notifications/{notificationId}` | USED | Dismiss notification | Yes | — |
| GET `/api/v1/notifications` | USED | Notifications list | Yes | — |
| PATCH `/api/v1/notifications/read-all` | USED | Mark all notifications read | Yes | — |
| PATCH `/api/v1/notifications/{notificationId}/read` | USED | Mark notification read | Yes | — |

## product-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/products/{id}` | USED | My listings deletion | Yes | — |
| GET `/api/v1/products` | USED | Product catalog and filtered results | Yes | — |
| GET `/api/v1/products/brands` | NOT USED | Listing-form brand autocomplete; only a plain text field exists | Partial | M |
| GET `/api/v1/products/categories` | USED | Category pickers | Yes | — |
| GET `/api/v1/products/cities` | MOCK-ONLY | City pickers use the local/mock city catalog | Yes | S |
| GET `/api/v1/products/conditions` | NOT USED | New-listing condition selector currently uses local enum values | Yes | S |
| GET `/api/v1/products/map` | NOT USED | Discover map; currently populated through the feed/products flow | Yes | M |
| GET `/api/v1/products/me` | USED | My listings | Yes | — |
| GET `/api/v1/products/me/status-counts` | USED | My-listing status tabs | Yes | — |
| GET `/api/v1/products/nearby` | NOT USED | Nearby/map results; current home repository uses feed/products endpoints | Yes | M |
| GET `/api/v1/products/popular/brands` | NOT USED | Listing-form brand suggestions; no suggestion list is implemented | Partial | M |
| GET `/api/v1/products/popular/models` | NOT USED | Listing-form model suggestions; no suggestion list is implemented | Partial | M |
| GET `/api/v1/products/subcategories` | USED | Category/subcategory pickers | Yes | — |
| GET `/api/v1/products/subcategory-options` | NOT USED | Category/subcategory pickers currently use other catalog endpoints | Yes | M |
| GET `/api/v1/products/{id}` | USED | Product details | Yes | — |
| POST `/api/v1/products` | USED | Create listing | Yes | — |
| POST `/api/v1/products/{id}/activate` | USED | Activate listing | Yes | — |
| POST `/api/v1/products/{id}/deactivate` | USED | Deactivate listing | Yes | — |
| POST `/api/v1/products/{id}/share` | NOT USED | Product share sheet uses native/platform sharing; backend share tracking is not called | Yes | S |
| POST `/api/v1/products/{id}/sold` | USED | Mark listing sold | Yes | — |
| POST `/api/v1/products/{id}/submit-review` | NOT USED | Product review flow uses `/products/{productId}/reviews` instead | Yes | S |
| PUT `/api/v1/products/{id}` | NOT USED | Edit listing; there is no listing-edit screen/form in the app | No | L |

## promotion-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/promotions/availability` | NOT USED | Listing promotion pages use package/purchase operations instead | Yes | S |
| POST `/api/v1/products/{id}/promote` | NOT USED | Listing promotion flow uses promotion-purchase endpoint instead | Yes | S |

## promotion-purchase-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/promotions/packages` | USED | Listing promotion packages | Yes | — |
| GET `/api/v1/promotions/purchases/{id}` | USED | Promotion purchase status | Yes | — |
| POST `/api/v1/products/{id}/promotion-purchases` | USED | Purchase listing promotion | Yes | — |

## report-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| POST `/api/v1/products/{productId}/report` | USED | Report listing | Yes | — |
| POST `/api/v1/users/{userId}/report` | USED | Report user from chat | Yes | — |

## review-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/products/{productId}/reviews` | USED | Product reviews | Yes | — |
| POST `/api/v1/products/{productId}/reviews` | USED | Submit product review | Yes | — |

## search-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/search/history` | USED | Clear recent searches | Yes | — |
| DELETE `/api/v1/search/saved/{savedSearchId}` | USED | Remove saved search | Yes | — |
| GET `/api/v1/search` | USED | Search results | Yes | — |
| GET `/api/v1/search/autocomplete` | USED | Search suggestions | Yes | — |
| GET `/api/v1/search/history` | USED | Recent searches | Yes | — |
| GET `/api/v1/search/saved` | USED | Saved searches | Yes | — |
| POST `/api/v1/search/saved` | USED | Explicit Save button | Yes | — |

## settings-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/settings` | USED | Settings | Yes | — |
| PUT `/api/v1/settings` | USED | Update settings | Yes | — |

## storefront-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/storefronts/{sellerId}/follow` | USED | Unfollow store | Yes | — |
| GET `/api/v1/storefronts` | MOCK-ONLY | Store directory; API repository currently reports it unavailable, while the mock repository supplies stores | Yes | S |
| GET `/api/v1/storefronts/following` | USED | Followed stores | Yes | — |
| GET `/api/v1/storefronts/me` | USED | My storefront | Yes | — |
| GET `/api/v1/storefronts/me/statistics` | USED | Business statistics | Yes | — |
| GET `/api/v1/storefronts/{sellerId}` | USED | Public storefront profile | Yes | — |
| GET `/api/v1/storefronts/{sellerId}/products` | USED | Public storefront listings | Yes | — |
| GET `/api/v1/storefronts/{sellerId}/response-rate` | NOT USED | Public storefront response-rate display; no app UI/model field found | No | M |
| POST `/api/v1/storefronts/me/application` | USED | Create store application | Yes | — |
| POST `/api/v1/storefronts/me/deactivate` | USED | Deactivate own store | Yes | — |
| POST `/api/v1/storefronts/me/reactivate` | USED | Reactivate own store | Yes | — |
| POST `/api/v1/storefronts/{sellerId}/call-log` | USED | Log call to seller | Yes | — |
| POST `/api/v1/storefronts/{sellerId}/follow` | USED | Follow store | Yes | — |
| PUT `/api/v1/storefronts/me` | USED | Edit own storefront | Yes | — |

## user-block-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/users/{blockedId}/block` | USED | Unblock user | Yes | — |
| GET `/api/v1/users/blocked` | USED | Blocked-user data | Yes (repository/API; no dedicated screen) | — |
| POST `/api/v1/users/{blockedId}/block` | USED | Block user | Yes | — |

## user-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/users/me` | USED | Profile | Yes | — |
| PUT `/api/v1/users/me` | USED | Edit profile | Yes | — |

## video-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/videos/{id}` | NOT USED | Delete uploaded video; current picker only manages local selection | No (remote video management) | M |
| DELETE `/api/v1/videos/{id}/products/{productId}` | NOT USED | Remove a product tag from a video; only initial tagging is supported | Partial (video upload/tag-on-create) | M |
| GET `/api/v1/videos/{id}` | USED | Poll listing video processing | Yes | — |
| GET `/api/v1/videos/{id}/products` | NOT USED | View products tagged to a video; no tag-management view exists | No | M |
| POST `/api/v1/videos` | USED | Upload listing video | Yes | — |
| POST `/api/v1/videos/{id}/pause` | USED | Pause video processing | Yes | — |
| POST `/api/v1/videos/{id}/products/{productId}` | USED | Tag product to listing video | Yes | — |
| POST `/api/v1/videos/{id}/resume` | USED | Resume video processing | Yes | — |

## wallet-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/wallet/balance` | USED | Wallet | Yes | — |
| GET `/api/v1/wallet/top-up/{id}` | USED | Top-up status | Yes | — |
| GET `/api/v1/wallet/transactions` | USED | Wallet transactions | Yes | — |
| POST `/api/v1/wallet/top-up` | USED | Start wallet top-up | Yes | — |
| POST `/api/v1/wallet/top-up/{id}/confirm` | USED | Confirm wallet top-up | Yes | — |

## Reverse check: app calls missing from live spec

None found. All app backend paths found in the API repositories and direct `ApiClient` calls match a non-admin live operation after normalizing `/api/v1` and path-parameter names.

## Quick wins

- **GET `/api/v1/storefronts`** — the Stores page exists and the mock directory is present; implement the API repository method.
- **GET `/api/v1/products/cities`** — city-picker UI exists; replace the static/mock catalog with the API-backed catalog.
- **GET `/api/v1/products/conditions`** — the listing condition selector exists; load its values from the endpoint instead of the local enum list.

## New work

- Implement Google sign-in and add a listing-edit form for **PUT `/api/v1/products/{id}`**.
- **M:** Add brand/model autocomplete UI and wire the brand/popular-brand/popular-model endpoints; add remote video management and tagged-product viewing/removal; add a response-rate display before wiring its endpoint.
- **M:** Integrate the map/nearby and subcategory-options endpoints with their existing map and category-picker screens; this needs response/query mapping beyond a simple repository call.
- **S (optional/alternative routes):** Promotion availability and `/products/{id}/promote` are not needed by the current package/purchase flow; `/products/{id}/submit-review` duplicates the used reviews route; `/products/{id}/share` is not needed for native sharing unless backend share tracking is desired.
