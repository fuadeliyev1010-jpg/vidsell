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
| POST `/api/v1/auth/google` | USED | Sign in when Google clients are configured | Yes | — |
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
| GET `/api/v1/products/brands` | USED | Brand suggestions for new and edited listings | Yes | — |
| GET `/api/v1/products/categories` | USED | Category pickers | Yes | — |
| GET `/api/v1/products/cities` | USED | City picker prioritizes recognized API cities and retains all 81 Turkish provinces | Yes | — |
| GET `/api/v1/products/conditions` | USED | Create and edit condition choices | Yes | — |
| GET `/api/v1/products/map` | USED | Discover → Nearby map pins | Yes | — |
| GET `/api/v1/products/me` | USED | My listings | Yes | — |
| GET `/api/v1/products/me/status-counts` | USED | My-listing status tabs | Yes | — |
| GET `/api/v1/products/nearby` | USED | Discover → Nearby paginated results | Yes | — |
| GET `/api/v1/products/popular/brands` | USED | Popular brands first in listing forms | Yes | — |
| GET `/api/v1/products/popular/models` | USED | Model suggestions in listing forms | Yes | — |
| GET `/api/v1/products/subcategories` | USED | Category/subcategory pickers | Yes | — |
| GET `/api/v1/products/subcategory-options` | USED | Category-specific codes and labels | Yes | — |
| GET `/api/v1/products/{id}` | USED | Product details | Yes | — |
| POST `/api/v1/products` | USED | Create listing | Yes | — |
| POST `/api/v1/products/{id}/activate` | USED | Activate listing | Yes | — |
| POST `/api/v1/products/{id}/deactivate` | USED | Deactivate listing | Yes | — |
| POST `/api/v1/products/{id}/share` | USED | Feed sharing requests a link after an action is chosen | Yes | — |
| POST `/api/v1/products/{id}/sold` | USED | Mark listing sold | Yes | — |
| POST `/api/v1/products/{id}/submit-review` | USED | Owner submits an active listing for moderation after confirmation | Yes | — |
| PUT `/api/v1/products/{id}` | USED | Edit listing in Cabinet | Yes | — |

## promotion-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/promotions/availability` | USED | Free quota by service when promotions are enabled | Yes | — |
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
| GET `/api/v1/storefronts` | USED | Discover store directory | Yes | — |
| GET `/api/v1/storefronts/following` | USED | Followed stores | Yes | — |
| GET `/api/v1/storefronts/me` | USED | My storefront | Yes | — |
| GET `/api/v1/storefronts/me/statistics` | USED | Business statistics | Yes | — |
| GET `/api/v1/storefronts/{sellerId}` | USED | Public storefront profile | Yes | — |
| GET `/api/v1/storefronts/{sellerId}/products` | USED | Public storefront listings | Yes | — |
| GET `/api/v1/storefronts/{sellerId}/response-rate` | USED | Store profile response rate | Yes | — |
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
| GET `/api/v1/users/blocked` | USED | Settings → Blocked users | Yes | — |
| POST `/api/v1/users/{blockedId}/block` | USED | Block user | Yes | — |

## user-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| GET `/api/v1/users/me` | USED | Profile | Yes | — |
| PUT `/api/v1/users/me` | USED | Edit profile | Yes | — |

## video-controller

| Endpoint | Status | Screen/feature | UI exists? | Effort |
|---|---|---|---|---|
| DELETE `/api/v1/videos/{id}` | USED | My Videos and owned feed videos | Yes | — |
| DELETE `/api/v1/videos/{id}/products/{productId}` | USED | My Videos and owned feed videos | Yes | — |
| GET `/api/v1/videos/{id}` | USED | Poll listing video processing | Yes | — |
| GET `/api/v1/videos/{id}/products` | USED | My Videos and owned feed videos | Yes | — |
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

## Remaining checks

- The optional Apple sign-in adapter expects a proposed `POST /auth/apple` route absent from the saved snapshot. See [provider setup](PHASE3_SETUP.md).
- Keep package-based promotion purchases. Calling the alternative `/products/{id}/promote` action as well could duplicate a purchase.
- Check [Phase 4 device and staging cases](PHASE4.md) against the deployed server.
