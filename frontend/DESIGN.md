# CAMPNESIA customer app

Primary visual reference: the user-selected `design appss` folder at `C:\laragon\www\campnesia\design appss` (11 November 2026). This direction supersedes the previous forest-green/warm-background treatment. The application remains a camping equipment rental app.

## Visual language

White canvas, soft grey-lavender panels, dark navy text, teal navigation and price labels, lime primary actions. Rounded photo-led cards and generous separation between content groups. As requested on 12 November 2026, headings use Lato, rupiah amounts use Montserrat, and the remaining text uses Raleway. All are bundled locally with their licenses. Montserrat regular/semibold/bold distinguishes prices, deposits, totals and payment balances; adjacent labels retain their own font. ENERGY 2 / RHYTHM 2 / MOTION 1.

| Token | Value | Purpose |
| --- | --- | --- |
| Background | #FFFFFF | Clean canvas matching the reference |
| Panel | #F4F4F8 | Search, product cards and transaction groups |
| Text | #252B5C | Headings, body and text on lime actions |
| Muted | #606780 | Supporting text with readable contrast |
| Primary | #234F65 | Selected categories, navigation and price labels |
| Accent | #8BC83F | Main rental/authentication actions |

Type scale: 28/24 for major headings, 20 for sections, 16 for subheadings, 14 for body, 13 for supporting text. Card titles use 14 semibold. Main actions use 15 semibold. Text remains scalable. Navy text on lime replaces the reference's white button labels to maintain contrast.

Login exception requested on 12 November 2026: the entire sign-in page uses Lato, including title, description, email/password labels and input, notices, buttons, and links. Authentication controls inherit their page's text theme so this exception stays scoped to login.

Radii: 24 for panels/cards, 20 for search/fields/card photos, 16 for primary action buttons, 32 for the main detail photo. Icon controls are circular. No extra glow or ornamental animation.

## Screen mapping

| Source image | CAMPNESIA adaptation |
| --- | --- |
| Home/Short.png | Greeting, search, categories, camping photo banner, actual equipment |
| Search/Result.png | Two-column mobile product cards, prices over photos, search/filter/sort |
| Detail/Short.png | Large equipment photo, working gallery thumbnails, real tariff and rental period |
| Transaction/Review - Fill.png | Selected equipment, rental dates and cost summary |
| Transaction Detail/History Detail.png | Order number/status, period, item and payment-record information |
| Profile/Transaction.png | Centred account identity and real account/order actions |
| Profile/Edit Profile.png | Soft filled fields with the existing profile-update flow |

## Product content

The mountain photo and camping catalog assets remain the app's content. Property photos, agent identities, real-estate locations, ratings, promotions, vouchers, card payments and social-account linking from the reference are not application data. Active navigation remains Beranda, Katalog, Pesanan, Profil. Pricing, stock, orders and profiles use the existing Laravel API. Manual transfers support full payment or a minimum 50% deposit. Only admin-approved transfers reduce the balance.

## Payment and order composition

Checkout keeps the total and continuation action at the bottom; full payment is selected first and the 50% deposit is an alternative beside the cart contents. The order detail is a full page, with the current next step first, a pale equipment-and-date group, an unboxed bill, transfer destination, proof upload, and chronological review history. This follows the transaction reference while giving the outstanding amount priority. Montserrat is used for rupiah amounts, and Lato for section headings; large headings are reserved for the current order state. Adjacent labels and descriptions use Raleway. Secondary outlined buttons use a 12 px radius to distinguish controls from the 20 px content panels. Lime belongs to the submission action. No new visual assets are generated. Demonstration bank details and demonstration payments are labelled visibly; they are not real receipts.

The app uses the phone composition on every device. Wide browser windows centre a maximum 430 px app viewport instead of introducing a sidebar or dashboard. Home uses horizontal categories, an approximately 180 px photo carousel, and approximately 156 px horizontal equipment cards at normal text size. Catalog uses a compact centred header, two-column results and a filter sheet. Bottom navigation follows the reference's icons and active dot; destination names remain available to accessibility and tooltips. Text scaling can increase component heights.
