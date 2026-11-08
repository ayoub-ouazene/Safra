# Prompt 09 — Dynamic Trip Registration Form Renderer

This is a critical Safra MVP feature. Implement a schema-driven form renderer using the published form version returned by the API/fake repository. Read the form design in `docs/design_traveler.png` and the field model in `docs/DATABASE_ARCHITECTURE_MVP.md`.

Support field types: text, textarea, number, phone, email, date, single-choice, multiple-choice and file upload. Each field may be required/optional and may have help text, choices and validation rules. Fields have `booking` or `participant` scope. Render only fields in the exact form version returned for the trip.

Do not hardcode a fixed form for one agency. Collect typed answers in a structured form state. Validate client-side for usability, but assume FastAPI validates again. File uploads must show filename, size/type errors, replace/remove state and upload progress. Use mock upload repository for now. Add tests for each field type, required rules, field ordering and participant-vs-booking scope.
