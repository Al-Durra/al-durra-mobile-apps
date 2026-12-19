# Store review accounts: note template

Apple and Google reviewers need a working account for each app. Staff create these accounts on **production**, following the backend plan.

**Never write the real credentials in this repository.** Paste them into App Store Connect ("App Review Information → Sign-in required") and the Play Console ("App content → App access") only.

---

## Client app (Al Durra / الدرة)

> **Sign-in required for:** cart checkout, orders and account. Browsing works without an account.
>
> - Phone: `<review customer phone, +20…>`
> - Password: `<password>`
>
> **How to test**
> 1. Browse the store and open any product.
> 2. Add it to the cart and check out with **Cash on delivery** using the saved address.
> 3. Open **Account → My orders** to follow the order.
>
> Orders placed with this account are marked as review orders by our staff and are never shipped.
>
> If a verification code is requested, use `<code, or "contact us at …">`.

## Delivery app (Durra Driver / الدرة للسائقين)

> **This app is for Al Durra's own delivery drivers only.** There is no public sign-up; accounts are created by the store.
>
> - Phone: `<review driver phone, +20…>`
> - Password: `<password>`
>
> **How to test**
> 1. Sign in. The **Orders** tab lists the test orders assigned to this driver.
> 2. Open an order and swipe **Picked up**, then **Out for delivery**, then **Delivered**.
> 3. Or try **Couldn't deliver** and pick a reason.
> 4. **Cash** and **History** show the driver's collected cash and past deliveries.
>
> Customer names and addresses shown are test data.
>
> **Camera:** used only to take a proof-of-delivery photo when the store requires one.

---

## Checklist before each submission

- The review driver has at least **three assigned test orders**, so the reviewer can complete the full flow. Re-seed them after each review.
- Both accounts are active, not throttled, and the passwords still work.
- The review customer has a saved default address in a delivery governorate.
- Notifications: the reviewer may deny the permission. Both apps keep working without it.
