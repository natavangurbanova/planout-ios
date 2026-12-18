**Effective date:** 17 December 2026

Planout ("the app", "we", "us") helps you plan an evening out. This policy explains what information the app uses, why, and the choices you have. Planout is built and run by an independent developer, Natavan Gurbanova.

In short: your account details, saved plans and preferences are stored on your device. If you agree to AI planning, your answers are sent to our server and to OpenAI to build your plan. We do not sell your data, show ads, or track you across other apps or websites.

## 1. Information the app uses

### Account information
When you sign in with **Apple** or **Google**, the app receives:
- a unique account identifier from that provider,
- your name and email address, if you choose to share them. With Sign in with Apple you can hide your email, in which case we receive a private relay address instead.

This information is stored on your device (in the app's local database and the iOS Keychain). It is used to show your name in the app and to keep your plans and subscription tied to your account. Your account identifier is also sent to RevenueCat (see Purchases) and, if you use AI planning, to our server (see AI planning).

### Location
If you allow it, the app uses your approximate location (to about 100 metres) **only while you are using the app**, to find places near you. You can instead choose a city manually. Your chosen city is saved on your device. Location is never collected in the background.

To find places, your location or chosen city is sent to **Apple Maps (MapKit)**. To show the weather and plan around it, your location or chosen city is sent to **Apple Weather (WeatherKit)**. When you ask for directions, the place's location is opened in Apple Maps or Google Maps.

### Place links
To show a place's Instagram or Facebook page next to its website, the app opens that place's public website, the same link Apple Maps lists for it, and looks for links to those pages. Nothing about you is sent beyond a normal web request, and the links found are kept only on your device.

### Your plans and preferences
Your answers to the planning questions (such as who you're with, mood, budget and distance), the plans generated for you, and your default preferences are stored on your device. Your answers leave your device only if you agree to AI planning, described below.

### AI planning
Before your first AI plan, the app asks for your permission. If you choose **Plan without AI**, nothing in this section is sent. If you agree, each time you ask for a plan the app sends the following to our server, which runs on **Cloudflare**:
- your answers, and anything you type in your own words,
- the area you chose, the local time, the weather and your app language,
- a list of nearby places with their locations and distances, which shows roughly where you are,
- your account identifier.

Our server passes everything except your account identifier to **OpenAI**, which chooses the stops and explains why they fit. Your name and email address are never included, unless you type them into your answers yourself. OpenAI does not use this data to train its models by default, and may keep it for up to 30 days to detect abuse.

Our server uses your account identifier only to check your subscription and count how many plans you have made. It does not store your answers or your area.

### Plan links
So you can share a plan as a link, when a plan opens the app sends a copy of it to our server: the title, the stops with their names, addresses, times and estimated costs, who it is for, the mood, the budget and the area name. The copy has no account identifier, name or email, and the distances in it are measured from the first stop, not from you. Anyone with the link can open the plan. Copies are deleted automatically after 90 days.

### Calendar
If you choose **Add to Calendar**, the app adds your plan's stops to your calendar. It can only add events and cannot read your calendar.

### Purchases
Subscriptions are processed by **Apple** through the App Store. We never see or store your payment details. We use **RevenueCat** to check whether your subscription is active; RevenueCat receives your account identifier and your App Store purchase history for this purpose.

### App usage and crash reports
To understand how many people use Planout and to fix crashes, the app uses **Google Firebase Analytics** and **Firebase Crashlytics**. They receive:
- basic usage events, such as when the app is opened and which screens are used,
- crash reports: what the app was doing when it crashed, the app version, iOS version and device model,
- an app-specific random identifier and your approximate country, worked out from your IP address.

This data is not linked to your account, name or email, and is not used for advertising or to track you across other apps or websites. The app does not ask for your advertising identifier.

### Feedback and support messages
If you send feedback from the app, we receive:
- your message and the type of feedback you chose,
- your name and email address, only if you include them so we can reply,
- basic technical details: app version, iOS version and device model, to help fix problems.

These messages are delivered to our email inbox through **Web3Forms**, a form delivery service.

### What we don't collect
We do not collect contacts, photos, camera images, health data, advertising identifiers or browsing history. We do not use advertising tools.

## 2. How we use information

We use the information above only to:
- sign you in and keep your account on your device,
- suggest places and build your evening plan,
- check your subscription and count your plans,
- let you share a plan as a link,
- manage your subscription,
- count how many people use the app and fix crashes,
- reply to your feedback and fix problems.

We do not sell, rent or share your personal information for advertising or marketing.

## 3. Third-party services

Planout relies on these services, each of which handles data under its own privacy policy:

| Service | What it does | Privacy policy |
|---|---|---|
| Apple (Sign in with Apple, MapKit, WeatherKit, App Store) | Sign-in, place search, maps, weather, payments | https://www.apple.com/legal/privacy/ |
| Google (Sign in with Google, Google Maps) | Sign-in, directions if you choose Google Maps | https://policies.google.com/privacy |
| OpenAI | Builds your plan, if you agree | https://openai.com/policies/privacy-policy/ |
| Cloudflare | Runs our server for AI planning and plan links | https://www.cloudflare.com/privacypolicy/ |
| RevenueCat | Subscription status | https://www.revenuecat.com/privacy |
| Google Firebase (Analytics, Crashlytics) | Usage counts and crash reports | https://firebase.google.com/support/privacy |
| Web3Forms | Delivers feedback messages by email | https://web3forms.com/privacy |

## 4. How long we keep information

- **Data on your device** stays until you delete your account in the app or delete the app.
- **Plan counts** on our server: the count of free plans is kept so the free limit applies once per account; daily Pro counts are deleted within 2 days. Basic server logs, which include your account identifier, are kept only for a short time.
- **Plan links** are deleted automatically after 90 days.
- **AI requests** may be kept by OpenAI for up to 30 days.
- **Usage events** are kept by Firebase Analytics for up to 2 months, and **crash reports** by Crashlytics for up to 90 days.
- **Feedback emails** are kept only as long as needed to respond and improve the app.
- **Subscription records** are kept by Apple and RevenueCat as required to manage your purchases.

## 5. Deleting your account

You can delete your account at any time in **Profile → Delete account**. This removes your account, plans and preferences from your device. If you signed in with Google, the app also revokes its access to your Google account.

Deleting your account does not cancel an App Store subscription. Manage or cancel subscriptions in **Settings → [your name] → Subscriptions** on your iPhone.

You can also stop the app's access at any time:
- **Location:** Settings → Planout → Location.
- **Sign in with Apple:** Settings → [your name] → Sign-In & Security → Sign in with Apple.
- **Google:** https://myaccount.google.com/permissions

## 6. Your rights

Depending on where you live, you may have the right to access, correct or delete your personal information, or to object to how it is used. Because most of your data is stored on your device, you can view, change or delete it directly in the app. For anything else, including feedback messages we have received, contact us and we will respond within 30 days.

## 7. Children

Planout is not directed at children under 13, and we do not knowingly collect information from them. If you believe a child has sent us information, contact us and we will delete it.

## 8. Security

Sign-in credentials are stored in the iOS Keychain, and all network requests use encrypted connections (HTTPS). No method of storage or transmission is completely secure, but we take reasonable steps to protect your information.

## 9. Changes to this policy

If this policy changes, we will update the effective date above. Significant changes will be noted in the app or on this page.

## 10. Contact

Questions or requests about your privacy:
**planout.app@gmail.com**
