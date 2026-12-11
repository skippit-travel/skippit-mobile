# Age rating and review notes

## App Store: age rating

App Store Connect > the app > **App Information > Age Ratings > Set Up Age Ratings**.

| Question | Answer |
| --- | --- |
| Parental Controls, Age Assurance | No |
| Unrestricted Web Access | No |
| User-Generated Content | Yes: profiles with text and photos |
| Messaging and Chat | Yes |
| Advertising | No |
| Every content question (violence, sexual content, language, alcohol and drugs, horror, medical, contests, gambling, loot boxes) | None or No |
| Made for Kids | No |
| Override to Higher Age Rating | **18+** |

The answers alone give 4+. Choose 18+ because Skippit's terms say that renters are 18 or older,
and Apple asks for an override when the terms set a higher age.

## Google Play: content rating

**Monitor and improve > Policy and programs > App content > Content ratings**.

| Question | Answer |
| --- | --- |
| Category | All other app types |
| Violence, sexuality, language, controlled substances, gambling | No |
| Can users interact or exchange content with other users? | Yes |
| Can users share their location with other users? | No |
| Can users buy digital goods? | No: they book real trips |

Other pages of **App content**:

| Page | Answer |
| --- | --- |
| Ads | No ads |
| Target audience and content | 18 and over |
| Sign-in details | Some parts are restricted: the two [demo accounts](#demo-accounts) |
| Advertising ID | The app does not use one |
| Government, financial features, health, news | No. Paying for a trip is not a financial feature |

## Demo accounts

Make both on the live site before you send the app to review, and keep them working: the stores
check every update. Put the emails and passwords only into the two stores' forms, never in this
repository.

| Account | What it needs |
| --- | --- |
| `<guest email>` / `<guest password>` | a confirmed email, and one approved trip with a few chat messages |
| `<skipper email>` / `<skipper password>` | a confirmed email, a published listing with photos and bookable dates in the next months, and one pending request |

## App Store: review notes

App Store Connect > the version > **App Review Information**. Tick **Sign-in required**, enter the
guest account, and paste this into **Notes** (put the skipper account in):

```text
Skippit is a marketplace for sailing trips in Greece: guests book skippers and yachts, and skippers manage their listings and bookings. All trips are real-world services, paid by card through Braintree, so the app has no in-app purchases (guideline 3.1.3(e)).

GUEST (the account in the sign-in fields)
1. Open the app: search works without logging in. Choose dates, then tap a skipper or a yacht.
2. Profile > Log in. Trips shows a booking; Messages shows its chat.
3. "Request to book" asks for a card. The amount is held on the card, and charged only when the skipper approves. There is no need to pay: the trip already in Trips shows the rest.

SKIPPER (second account)
Email: <skipper email>
Password: <skipper password>
Log out (Profile > Log out), log in with this account, then tap Profile > Dashboard: booking requests, chat, listing, calendar and payouts.

ACCOUNT DELETION
Profile > Personal & Security > Delete account.

NOTIFICATIONS
The app asks for permission after a log-in, to tell people about new messages and answers to their requests.

LINKS
Links of skippit.gr to trips, messages, skippers and yachts open in the app.
```
