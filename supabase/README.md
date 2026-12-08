# CertFund database setup

Apply the two migration files in order to a fresh Supabase project or a local Supabase stack. Apply `seed.sql` only to the demo environment. Configure the frontend with the project URL and public key via `.env.example`.

The Auth trigger assigns applicants by default and accepts sponsor self-registration. An administrator role must be provisioned using Supabase's trusted administrative interface. The supplied trigger never grants admin from user-editable metadata.

The catalog is public. Applicant and sponsor records are private, and document buckets use owner-scoped paths. Admins have access to private review records, and sponsor assignments expose assignment IDs without revealing applicants' private documents. The existing immediate-upload registration flow requires an active Auth session after signup. An isolated demo can use immediate signup sessions. A deployment that requires email confirmation needs a post-confirmation profile completion step.

Use fictional accounts and documents when testing. No live Supabase project or production data is provided by this repository.
