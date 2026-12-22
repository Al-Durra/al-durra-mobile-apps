# Loading: one answer per situation

| Situation | UI | Never |
|---|---|---|
| A screen's content is loading | **Skeletonizer** over the real widgets built from fake data of the same shape (technique §14.2) | A centred `CircularProgressIndicator`, or a blank screen |
| A button's request is running | **`ButtonSpinner.onButton()`** inside that button. The other actions are disabled and back is held (technique §14.10) | Disabling the whole screen, or a dialog spinner |
| A blocking full-screen wait (sign-in, checkout, upload) | **`BrandLoader`** overlay (size 72) with a one-line status under it | A generic spinner, or a loader with no text past 2 s |
| Refreshing a list | **`BrandRefresh`** (pull assembles the logo) | The stock `RefreshIndicator` in a branded app |
| Next page of a list | A skeleton row at the end, triggered ~3 rows before the bottom | A full-screen skeleton again |
| An image | A `surface`-coloured box of the final size, then a 150 ms fade-in (`frameBuilder`). Decode at `cacheWidth` | Layout jumping when the image arrives |
| Cold start | Native splash, then the animated splash; bootstrap runs in parallel | Spinner screens between splash and home |
| Background sync | Nothing, or a thin `LinearProgressIndicator` under the app bar for a long user-started job | Blocking UI |

## Skeleton rules

- The skeleton **is the screen**: the same widgets fed `Model.fake()` data, so loaded and loading never shift by a pixel. Head matter (titles, filters) is included, or the screen jumps.
- Count: as many rows as fit the viewport (`(height / rowExtent).ceil()`), not 20.
- `Skeletonizer.zone` + `Bone` only for parts with no real widget yet.
- The effect comes from the theme (`SkeletonizerConfig`) and follows light/dark and the brand surface tones.
- Under reduced motion the shimmer is off; the static bones stay.

## States a loaded screen can be in (one `BaseStatus`)

```
initial → loading → success (data) | empty (EmptyState) | failure (LoadFailedState + Retry)
                  ↘ refreshing (data stays, BrandRefresh shows)
```

- A refresh failure keeps the old data and shows a snackbar. It never wipes the list.
- An offline start shows cached data with an "offline" banner when a cache exists, and `LoadFailedState` with the offline message when it does not.

## Optimistic updates

For quick toggles (wishlist, read/unread, quantity ±):

1. Change the state at once.
2. Send the request.
3. On failure, roll back and show a snackbar.

Never do this for money, orders or anything with side effects the user must trust. Those use the button lock.
