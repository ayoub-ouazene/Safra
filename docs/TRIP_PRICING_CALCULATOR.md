# Pro trip pricing calculator

The calculator appears on **Agency home**, directly below **Create New Expedition**.
It is completely hidden from Simple agencies. A current Pro agency can open it at
`/agency/pricing`; the backend checks its current plan on every request. Expired,
removed, suspended, traveler and guest accounts cannot use it. Legacy Pro plans
without an expiry follow the existing billing convention and remain active.

## What it estimates

- Fixed trip costs: transport, guide, accommodation packages, etc.
- Costs per paying traveler, with quantities: meals, admissions, overnight stays.
- Total capacity and a separate, realistic expected number of paying travelers.
- Desired **total** profit, optional contingency on costs, and optional fees on
  revenue. The entered fee is not a fee charged by Safra.
- A suggested rounded price, break-even attendance, attendance needed for the
  profit target, and profits at roughly 50%, 75% and 100% occupancy.
- A manual selling-price experiment, with warnings when costs or the profit
  target cannot be covered. Occupancy scenarios keep the same selling price and
  also show the alternative price needed for the target at that attendance.

The suggestion is based on costs, **not** market demand, competitor pricing or
guaranteed sales. Staff, complimentary places, taxes and discounts must be
accounted for explicitly. Expected travelers means paying places, including any
paying companions.

Let `F` be total fixed costs, `v` variable cost per paying traveler, `n` expected
paying travelers, `c` the contingency fraction, `f` the revenue-fee fraction, and
`G` target total profit:

```
suggested price = round UP to selected step:
                 ((F + v × n) × (1 + c) + G) / (n × (1 - f))

profit at price P = P × n × (1 - f) - (F + v × n) × (1 + c)

break-even travelers = ceil(F × (1 + c) / (P × (1 - f) - v × (1 + c)))
```

The final expression is only usable with positive contribution per traveler.
Nonpositive contributions and counts beyond capacity are flagged. Zero-cost
trips have defined zero break-even results. Calculations use Python `Decimal`;
the backend returns money as decimal strings. No external AI or financial API is
involved.

## Behavior and data

- `GET /api/v1/agency/pricing/access`: checks entitlement and returns the expiry
  and server clock. The app rechecks on resume and before passing a price to a
  draft, and hides the workbench at expiry.
- `POST /api/v1/agency/pricing/estimate`: authenticated, active-Pro-only estimate.
  Enforces limits: 1–500 travelers, expected attendance no greater than capacity,
  1–30 cost rows, quantities 1–1,000, monetary inputs 0–1,000,000,000 DZD with up
  to two decimals, contingency 0–50%, revenue fees 0–30%.
- Input changes are debounced and late responses ignored. Stale results are
  dimmed and cannot be used to start a draft. Connection errors retain the
  current numbers and offer recalculation.
- Budgets are sent to Safra's API for calculation and are **not persisted** in
  the database or offline cache. Leaving the page clears the budget; edited
  budgets have a discard confirmation. No migration or new secrets are needed.
- **Create a trip with this price** only prefills a new draft's price and total
  capacity. All ordinary form validation, saving, review and publishing remain
  unchanged. Editing an existing trip never uses calculator prefill.
- English, French and Arabic strings and currency formats are provided, with
  Arabic RTL. Money uses the same locale-aware parser as the trip editor.

## Verification

From `backend`:

```powershell
.\.venv\Scripts\python.exe -m pytest tests/unit/test_pricing_calculator.py tests/unit/test_pricing_api.py tests/unit/test_billing_api.py -q
```

From `mobile`:

```powershell
.\tool\test_pricing.ps1
dart analyze lib/features/agency/pricing lib/features/agency/presentation/agency_forms.dart lib/features/agency/presentation/agency_pages.dart lib/app/app_router.dart
```

The UI script tests production Dart widgets in a temporary Flutter harness,
without invoking the unrelated OCR native build hook or building an APK.

Manual checks: compare a Simple and an active Pro account; enter a fixed cost of
60,000 DZD, 1,000 DZD per traveler, 30 expected travelers out of 40 places, and
30,000 DZD total profit. The suggested price is 4,000 DZD at the default 50 DZD
rounding step. Break-even is 20 travelers. Try a lower manual price, fewer
travelers, a connection failure, Arabic layout, and copying the chosen price
into a draft. No existing trip should change.
