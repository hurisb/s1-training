# s1-training

A minimal Salesforce source project for the Pinewick returns prototype. This repo contains only the scoped prototype component and its translatable labels; it is not a full clone of the Training Playground metadata.

## Prototype scope

- `returnsPrototype` demonstrates a client-side, prototype-only 30-day-from-ship-date check for separate sample source lines, requested-quantity limits, Brightline Mechanical's contractual 0% fee, and the distinct unknown-rate state for Keller Facilities Group. The fixture includes the chemical and power-tool examples plus two separate fittings lines; the 30-day scenario is explicitly not a blanket-order release. This is not authoritative policy enforcement.
- Submission is a local pending-state interaction only. It does not create Salesforce records or call ERP, RMA, or carrier-label services.
- The buyer-facing return-status timeline remains the separate screen-mockup artifact.

Sample values are based on the project Org Facts Sheet. They are UI fixtures, not records queried from or inserted into the Training Playground. `sourceApiVersion` is copied from the org-seeded project configuration (67.0).
