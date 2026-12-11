# s1-training

A minimal Salesforce source project for the Pinewick returns prototype. This repo contains only the scoped prototype component and its translatable labels; it is not a full clone of the Training Playground metadata.

## Prototype scope

- `returnsPrototype` reads the Pinewick demo account, its single demo order, and the approved five line-value combinations through `ReturnsPrototypeController`; it fails closed if the order count, line count, or expected line values differ. The Apex class uses `with sharing` and `WITH USER_MODE` and is intended only for users assigned the read-only demo viewer permission set with record-level access. Eligibility applies the 30-day-from-ship-date rule against a fixed demo snapshot date of 2026-12-11 so the seeded lines do not age out; it blocks CTL/SPO and does not apply the disputed 90-day blanket-order exception.
- Brightline’s explicit 0% fee is shown as confirmed; Keller’s blank rate remains unknown. The demo does not calculate nonzero dollar fees because the sample lines do not include line prices.
- Line selection and quantity caps remain local UI state. Submission only shows a simulated pending view; it creates no Salesforce request, makes no ERP/RMA/carrier call, and produces no RMA number or label.
- The buyer-facing return-status timeline remains in the separate screen-mockup artifact. This repo contains the source-controlled `Pinewick_Returns_Demo` App Page with `returnsPrototype` in its main content region. The page needs deployment and Lightning page activation/assignment before it is reachable; neither has been performed.
- The loader requires exactly one Brightline demo order and five source lines, rejects duplicate products or unexpected order names, and verifies the five approved line-value combinations. Do not add or replace seed lines without updating the demo scenario and tests.
- Access has been verified only for the connected demo user, who can read both private demo accounts and their order lines. The permission set alone does not share those records with other users; do not activate this page for additional users until their record access is granted and checked.
- The code, App Page, `Pinewick_Returns_Demo_View`, and `Pinewick_Returns_Demo_Seed` permission sets are source-controlled in `s1-training`; the demo object schema remains in `pinewick-training-playground` and is already deployed in this target. `Pinewick_Returns_Demo_View` grants controller access plus read-only object/field access; `Pinewick_Returns_Demo_Seed` is reserved for demo-data maintenance. Assign the viewer set only to intended users after confirming their record-level access. No permission assignment or page activation is included here.

Seed records are read from the Pinewick Training Playground, not copied into the UI fixtures. `sourceApiVersion` is preserved at 67.0.
