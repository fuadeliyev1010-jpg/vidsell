# API Coverage

## Step 0: non-admin OpenAPI operation audit

Compared the 100 non-admin operations in `docs/openapi.json` with the API repository calls and screens. `wired` means the documented method/path is called by the API-mode graph; `mock-only` means a related UI exists but this operation is not called (it may still use mock data or an obsolete route); `no UI` means no screen currently exposes the operation. Admin operations are excluded.

| Endpoint | Status | Screen |
|---|---|---|
| POST `/api/v1/auth/forgot-password` | wired | Forgot password |
| POST `/api/v1/auth/google` | wired | Sign in when Google clients are configured |
| POST `/api/v1/auth/login` | wired | Login |
| POST `/api/v1/auth/logout` | wired | Account/logout |
| POST `/api/v1/auth/refresh` | wired | All authenticated screens after 401 |
| POST `/api/v1/auth/register` | wired | Registration |
| POST `/api/v1/auth/reset-password` | wired | Password reset |
| POST `/api/v1/auth/send-registration-otp` | wired | Registration OTP |
| POST `/api/v1/auth/verify-otp` | wired | Forgot-password OTP verification |
| GET `/api/v1/conversations` | wired | Messages list |
| POST `/api/v1/conversations` | wired | Start chat |
| DELETE `/api/v1/conversations/{conversationId}` | wired | Messages list |
| GET `/api/v1/conversations/{conversationId}/messages` | wired | Chat detail |
| POST `/api/v1/conversations/{conversationId}/messages` | wired | Chat detail |
| DELETE `/api/v1/conversations/{conversationId}/mute` | wired | Chat detail mute action |
| POST `/api/v1/conversations/{conversationId}/mute` | wired | Chat detail mute action |
| PATCH `/api/v1/conversations/{conversationId}/read` | wired | Chat detail |
| GET `/api/v1/favorites` | wired | Favorites |
| GET `/api/v1/favorites/summary` | wired | Favorites summary |
| DELETE `/api/v1/favorites/{productId}` | wired | Favorites and product cards |
| POST `/api/v1/favorites/{productId}` | wired | Favorites and product cards |
| GET `/api/v1/feed` | wired | Home/Discover feed |
| GET `/api/v1/i18n/enums` | wired | Discover filters, listing form, wallet top-up |
| POST `/api/v1/images` | wired | Store branding, profile avatars, listing photos and covers |
| GET `/api/v1/notifications` | wired | Notifications |
| PATCH `/api/v1/notifications/read-all` | wired | Notifications |
| DELETE `/api/v1/notifications/{notificationId}` | wired | Notifications |
| PATCH `/api/v1/notifications/{notificationId}/read` | wired | Notifications |
| GET `/api/v1/products` | wired | Discover/catalog |
| POST `/api/v1/products` | wired | New listing |
| GET `/api/v1/products/brands` | wired | Brand suggestions for new and edited listings |
| GET `/api/v1/products/categories` | wired | Discover and listing category pickers |
| GET `/api/v1/products/cities` | wired | City picker prioritizes recognized API cities and retains all 81 Turkish provinces |
| GET `/api/v1/products/conditions` | wired | Create and edit condition choices |
| GET `/api/v1/products/map` | wired | Discover → Nearby map pins |
| GET `/api/v1/products/me` | wired | My listings |
| GET `/api/v1/products/me/status-counts` | wired | My listings/status tabs |
| GET `/api/v1/products/nearby` | wired | Discover → Nearby paginated results |
| GET `/api/v1/products/popular/brands` | wired | Popular brands first in listing forms |
| GET `/api/v1/products/popular/models` | wired | Model suggestions in listing forms |
| GET `/api/v1/products/subcategories` | wired | Discover filters and listing form |
| DELETE `/api/v1/products/{id}` | mock-only | My listings (repository uses `/me/listings/{id}`) |
| GET `/api/v1/products/{id}` | mock-only | Product details (repository uses `/listings/{id}`) |
| PUT `/api/v1/products/{id}` | wired | Cabinet listing editor |
| POST `/api/v1/products/{id}/activate` | wired | My listings |
| POST `/api/v1/products/{id}/deactivate` | wired | My listings |
| POST `/api/v1/products/{id}/promote` | alternative | Package purchases use the promotion-purchases endpoint |
| POST `/api/v1/products/{id}/share` | wired | Feed sharing requests a link after an action is chosen |
| POST `/api/v1/products/{id}/submit-review` | wired | Owner submits an active listing for moderation after confirmation |
| POST `/api/v1/products/{productId}/report` | wired | Listing report |
| GET `/api/v1/products/{productId}/reviews` | wired | Product reviews/details |
| POST `/api/v1/products/{productId}/reviews` | wired | Product review form |
| GET `/api/v1/promotions/availability` | wired | Free quota by service when promotions are enabled |
| GET `/api/v1/search` | wired | Search |
| GET `/api/v1/search/autocomplete` | wired | Search suggestions |
| DELETE `/api/v1/search/history` | wired | Clear recent searches |
| GET `/api/v1/search/history` | wired | Recent searches |
| GET `/api/v1/search/saved` | wired | Saved searches |
| POST `/api/v1/search/saved` | wired | Save search |
| DELETE `/api/v1/search/saved/{savedSearchId}` | wired | Saved searches |
| GET `/api/v1/settings` | wired | Settings |
| PUT `/api/v1/settings` | wired | Settings |
| GET `/api/v1/storefronts` | wired | Paginated store directory |
| GET `/api/v1/storefronts/following` | wired | Followed stores |
| GET `/api/v1/storefronts/me` | wired | My storefront/cabinet |
| PUT `/api/v1/storefronts/me` | wired | Edit storefront |
| POST `/api/v1/storefronts/me/application` | wired | Store application |
| POST `/api/v1/storefronts/me/deactivate` | wired | Store settings |
| POST `/api/v1/storefronts/me/reactivate` | wired | Store settings |
| GET `/api/v1/storefronts/me/statistics` | wired | Business statistics |
| GET `/api/v1/storefronts/{sellerId}` | wired | Public storefront |
| POST `/api/v1/storefronts/{sellerId}/call-log` | wired | Public store profile phone actions |
| DELETE `/api/v1/storefronts/{sellerId}/follow` | wired | Store profile unfollow action |
| POST `/api/v1/storefronts/{sellerId}/follow` | wired | Store profile follow action |
| GET `/api/v1/storefronts/{sellerId}/products` | wired | Public storefront products |
| GET `/api/v1/storefronts/{sellerId}/response-rate` | wired | Store profile response rate |
| GET `/api/v1/users/blocked` | wired | Settings → Blocked users |
| GET `/api/v1/users/me` | wired | Profile |
| PUT `/api/v1/users/me` | wired | Edit profile |
| DELETE `/api/v1/users/{blockedId}/block` | wired | Unblock user action |
| POST `/api/v1/users/{blockedId}/block` | wired | Block user action |
| POST `/api/v1/users/{userId}/report` | wired | User report in chat |
| POST `/api/v1/videos` | wired | Listing video upload |
| DELETE `/api/v1/videos/{id}` | wired | Delete a video after confirmation |
| GET `/api/v1/videos/{id}` | wired | Listing video processing poll |
| POST `/api/v1/videos/{id}/pause` | wired | Video management |
| GET `/api/v1/videos/{id}/products` | wired | Video product tags |
| DELETE `/api/v1/videos/{id}/products/{productId}` | wired | Video product tags |
| POST `/api/v1/videos/{id}/products/{productId}` | wired | Listing video attachment |
| POST `/api/v1/videos/{id}/resume` | wired | Video management |
| GET `/api/v1/videos/{videoId}/comments` | wired | Video comments |
| POST `/api/v1/videos/{videoId}/comments` | wired | Video comments |
| DELETE `/api/v1/videos/{videoId}/comments/{commentId}` | wired | Video comments |
| DELETE `/api/v1/videos/{videoId}/like` | wired | Video feed |
| POST `/api/v1/videos/{videoId}/like` | wired | Video feed |
| GET `/api/v1/videos/{videoId}/likes` | wired | Video feed; refresh like count after unlike |
| GET `/api/v1/wallet/balance` | wired | Wallet |
| POST `/api/v1/wallet/top-up` | wired | Wallet top-up |
| GET `/api/v1/wallet/top-up/{id}` | wired | Wallet top-up status |
| POST `/api/v1/wallet/top-up/{id}/confirm` | wired | Wallet top-up |
| GET `/api/v1/wallet/transactions` | wired | Wallet transactions |

## Known API gaps

- The API has no per-account list of uploaded videos. My Videos uses the current account’s on-device upload records. Owned videos in the feed also expose tag management and deletion.
- No delete-single-message or clear-chat endpoint exists; those actions remain disabled.
- Category options use the newer live contract. The flat list and local grouping are a fallback for servers returning 404 or 405.
