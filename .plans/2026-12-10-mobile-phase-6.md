# Mobile app, Phase 6: business side

Status: in progress.

Phase 6 of the mobile app plan (`2026-12-10-mobile-app.md`): a business owner sets up and manages
their skipper listing, its prices and dates, answers booking requests, talks to guests, and keeps
their companies and payout accounts. It is one pull request built in two parts.

## Terms

- **Business account:** an account with the business role (`BUSINESS_AUTHORITY` in its access
  token).
- **Listing:** the owner's public skipper profile. An owner has at most one that is not deleted.
- **Setup:** the four steps that fill a draft listing before it goes to review (the web's wizard).
- **Review:** an admin approves or rejects a submitted listing.

## What the web app does (the rules this phase copies)

1. **Account menu:** a business account gets Dashboard; any other account gets "Become a skipper",
   which creates a draft listing (`POST /api/business/listings/skippers`) and adds the business
   role.
2. **Business navigation:** Dashboard, Messages, Listings, Bookings. Dashboard and Bookings are the
   same page: the bookings of the owner's listings, filtered by Pending approval, Currently on
   trip, Upcoming or All.
3. **Listings:** each listing's name, photo and status, with Edit, Availability, Preview listing
   and Delete listing.
   - `DRAFT` and `PENDING` show as badges. `ACTIVE` and `HIDDEN` show as a switch that puts the
     listing online or hides it, after a confirmation.
   - Edit opens the setup for a draft, and the profile editor for any other listing.
4. **Setup:** Personal details (name, date of birth, mobile number, languages), Profile (profile
   photo, description, gallery, regions, working areas), Licence (boat types, licences and
   qualifications with a photo each) and Company (an approved company or a new one's details and
   logo).
   - Next, Back and a tap on a step save the draft (`PUT /api/business/listings/skippers/<id>`)
     and move on even when fields are missing. The backend answers with the errors of every
     visited step, and the step list marks those steps.
   - Submit for Review saves, then asks for both sides of the identity card, whose upload
     (`POST /api/business/listings/skippers/<id>`) sends the listing to review and activates the
     company. It then opens the availability calendar.
5. **Profile editor** (a listing past draft): photos, description, languages, regions, phone and
   date of birth, each saved on its own. Boat types and qualifications are read-only.
6. **Availability:** a calendar with a daily price. Two taps pick a range; Select month and Select
   season (a year ahead) pick one at once; then a price and an optional discount apply to every
   day of it. Clear calendar removes every price. A day without a price cannot be booked.

## Part A: business area, listings and availability

### Navigation

- **Profile tab:** a business account gets a Dashboard button, any other account a Become a skipper
  button.
- **Business area** (`/business`): its own tab bar, with Dashboard and Listings (part B adds its own
  tabs), and a button in the header back to the guest side. Its layout sends away anyone without
  the business role, so its screens need no check of their own.

| Route | Screen |
| --- | --- |
| `/business` | Dashboard: the bookings list with its filters |
| `/business/listings` | the listing: status, actions, Create a listing |
| `/business/listings/<id>/setup` | the four setup steps and the identity card |
| `/business/listings/<id>` | the profile editor |
| `/business/listings/<id>/edit/<field>` | one field of it |
| `/business/listings/<id>/availability` | the availability calendar |

### Behavior

- **Setup** is one screen that holds the values of all steps. The backend's answers are the only
  validation, so its rules are never copied. An error under a field goes away when the field is
  edited and comes back with the next save if it still holds.
- **Photos and documents** reuse Phase 5's picker and upload: from the library or the camera,
  scaled to 1440 px and saved as JPEG.
- **Status:** Draft, Pending confirmation, Active or Hidden (the switch), Rejected, Disabled. The
  backend stores no reason for a rejection, so none shows. A rejected listing can be deleted and a
  new one created.
- **Availability** reuses Phase 2's calendar, with each day's price under its number. A picked
  range can also be made unavailable.

### Backend (skippit-backend)

The backend can only clear every date of a listing. A new `DELETE
/api/business/listings/skippers/<id>/availability/dates?startDate=&endDate=` removes the price
of the days in one range, so they can't be booked. Its own pull request.

## Part B: bookings, messages, money

### Navigation

The business area's tabs become Dashboard, Messages, Listings and Settings.

| Route | Screen |
| --- | --- |
| `/business/bookings/<id>` | a booking request: the client, the trip, the price, and its actions |
| `/business/messages` | the owner's conversations |
| `/business/settings` | Companies, Payout, and Personal & Security |
| `/business/companies`, `/business/companies/add`, `/business/companies/<id>` | the companies, and one's form |
| `/business/payouts`, `/business/payouts/add` | the bank accounts, and the form of a new one |

### Behavior

- **Booking requests:** a dashboard card opens the request. A request that waits for an answer offers
  Approve and Reject on its card, on its screen and in the chat's Booking sheet; an approved one
  offers Cancel booking on its screen and in the sheet. Each asks first with the web's message and
  reports a failure with the web's message. The backend charges the guest's card on approval.
- **Booking push:** an owner's tap opens the request. The push does not say who it is for, so the
  app opens it as a trip first, and goes to the request when the trip is not the account's own.
- **Messages:** Phase 4's list and chat. The owner's View booking opens the request.
- **Companies:** the setup's company form with the web's required fields. A logo chosen before the
  company is saved makes a draft company, as on the web.
- **Payout accounts:** the web's fields and rules, checked with the same library (`ibantools`).
  Spaces and small letters in an IBAN or a SWIFT code are put right as they are typed.

## Decisions

- **A separate business area** in place of a mode switch: it opens from Profile and Back leaves it,
  as the web's account menu does, and no state has to remember which side was last used.
- **The dashboard is the bookings list**, as on the web. Part A lists; part B adds the actions.
- **Hardware Back leaves the setup without saving**, like the web's Cancel. Each Next has saved the
  steps before.
- **Removing a qualification saves at once**, not with the next save, so adding another one cannot
  bring it back.
- **The date of birth is three fields** (day, month, year), the quickest way to type a birth date,
  and needs no date picker dependency.
- **The phone is a country code and a number.** The backend checks the number, so the app needs no
  phone library.
- **The documents are the web's:** a photo of each licence or qualification and of both sides of the
  identity card. The web has no CV upload.

- **Companies and payout accounts live in the business area**, whose layout already keeps everyone
  else out. On the web they sit in the account settings, behind the same role.
- **Deleting a company or a bank account asks first**, unlike the web: a stray tap is easy on a
  phone.

## Verification

A recipe per feature (`business-*`), on the Android emulator against the backend's local stack.
