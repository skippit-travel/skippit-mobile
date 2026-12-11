# Privacy answers

What to answer in App Store Connect (**App Privacy**) and Google Play Console (**App content >
Data safety**). They describe what the app and the code inside it send off the phone. When a
release starts to collect something new, change the answers, and `collectedData` in
`app.config.ts`, with it.

## What the app sends, and where

| What | When | Where |
| --- | --- | --- |
| Name, email, password | sign-up, log-in, account settings | Skippit's backend |
| Profile photo | a person adds one | Skippit's backend |
| Trip dates, guests, bookings | a person books | Skippit's backend |
| Messages | a person writes in a chat or with a request | Skippit's backend |
| Card details | a person pays | Braintree, through its own form in a web page inside the app; Skippit never sees them |
| Phone, birth date, bio, photos, ID card, licences | a skipper sets up a listing | Skippit's backend |
| Company name, address, VAT number, bank account (IBAN) | a skipper sets up a company or a payout | Skippit's backend |
| Push token, which names the app on one phone | a person allows notifications | Skippit's backend, and Expo, Google and Apple, which deliver them |
| Google, Facebook or Apple account ID, name, email | a person logs in with that provider | the provider and Skippit's backend |
| Phone model, system version, a made-up ID, crash reports of their own code | Android, as the app runs | Google (notifications; the map, when the map key is set) |

There are no ads, no analytics and no tracking: Facebook's automatic events and advertising ID are
off, and the app asks Android for no advertising ID.

## App Store: App Privacy

**Privacy Policy URL:** `https://skippit.gr/legal/privacy`

**Do you or your third-party partners collect data from this app?** Yes.

Tick these types. For each one choose the purpose **App Functionality** only, **linked to the
user's identity: Yes**, **used for tracking: No**.

| Category | Type |
| --- | --- |
| Contact Info | Name, Email Address, Phone Number, Physical Address |
| Financial Info | Payment Info (the skipper's IBAN; Apple does not count a card typed in Braintree's form) |
| Purchases | Purchase History |
| User Content | Emails or Text Messages, Photos or Videos, Other User Content |
| Identifiers | User ID, Device ID |
| Other Data | Other Data Types (birth date, identity documents, VAT number) |

With **Facebook login** on, tick one more: **Diagnostics > Crash Data**, App Functionality,
**not** linked, not for tracking. Facebook's code sends its own crash reports, and that cannot be
turned off.

## Google Play: Data safety

| Question | Answer |
| --- | --- |
| Does your app collect or share any of the required user data types? | Yes |
| Is all of the user data collected by your app encrypted in transit? | Yes |
| Which account creation methods does your app support? | Username and password; with Google or Facebook login on, OAuth too |
| Delete account URL | see [the guide](guide.md#two-decisions-before-you-start): Google needs a web page for it |
| Do you provide a way to request that some data is deleted, without deleting the account? | No |

Then tick these types. For every one: **collected, not shared** (the companies in the table above
work for Skippit, or the person sends the data on purpose), **not processed ephemerally**, purpose
**App functionality**, and **Account management** too for name, email and user IDs.

| Category | Type | Required or optional |
| --- | --- | --- |
| Personal info | Name, Email address, User IDs | Required |
| Personal info | Phone number, Address, Other info (birth date, identity documents, VAT number) | Optional |
| Financial info | User payment info, Purchase history | Optional |
| Messages | Other in-app messages | Optional |
| Photos and videos | Photos | Optional |
| App activity | Other user-generated content (the skipper's bio) | Optional |
| App info and performance | Crash logs, Diagnostics (purpose **Analytics**; from Google's and Facebook's code) | Required |
| Device or other IDs | Device or other IDs | Required |

A release on the internal testing track alone does not need this form yet. The closed, open and
production tracks do.
