# CertFund Africa

A collaborative web platform designed to connect students seeking professional certifications with sponsors who can help fund their learning and career development.

**Repository:** [shifaalnakhlani-eng/Certfund-Africa](https://github.com/shifaalnakhlani-eng/Certfund-Africa)

## Project overview

CertFund Africa is built around a simple idea: make it easier for learners to find support for professional certification costs. The platform presents funding projects, lets visitors explore project details, and provides donation links.

This is a collaborative project built with a team.

## Website preview

![CertFund Africa homepage rendered from its production build](previews/home.png)

![CertFund portal selection rendered from the same build](previews/login.png)

## Key features

### For visitors
- Browse active funding projects.
- View project descriptions, locations, funding goals, and progress.
- Explore individual project details.
- Follow external donation links.
- Use a responsive interface on desktop and mobile.

### For administrators
- Access an admin area for project management.
- Create, edit, and remove projects.
- Add project images and donation links.
- Update project funding amounts and statuses.
- View dashboard statistics.

> Feature availability depends on the application's configured Supabase project and environment variables.

## Technology

| Area | Tools |
|---|---|
| Frontend | React, TypeScript |
| Build tooling | Vite |
| Styling | Tailwind CSS |
| Routing | React Router |
| Backend services | Supabase |
| Database | PostgreSQL (through Supabase) |
| Icons and UI | Lucide React, Sonner, Motion |

Portal sign-in uses Supabase Auth. Provision accounts in Supabase and assign the trusted `app_metadata.role` value `admin`, `sponsor` or `applicant`. Backend row-level policies must enforce those roles for database access. Use the public project URL and publishable or anon key in Vite.

## Getting started

### Prerequisites
- Node.js 18 or later
- npm 9 or later
- A Supabase project

### 1. Clone the repository

```bash
git clone https://github.com/shifaalnakhlani-eng/Certfund-Africa.git
cd Certfund-Africa
```

### 2. Install dependencies

```bash
npm install
```

### 3. Configure environment variables

Copy the example file and add the values for your Supabase project:

```bash
cp .env.example .env
```

Set the Supabase URL and anon/publishable key in your local `.env` file. Do not commit your real `.env` file.

**Security note:** values prefixed with `VITE_` are bundled into client-side code and must not contain passwords, service-role keys, or other private secrets. Keep privileged keys on a trusted server only.

### 4. Set up Supabase

Apply the [Supabase migrations](supabase/README.md) to a fresh project to create tables, registration role handling, row-level policies, and storage buckets. The optional seed contains fictional demo content.

### 5. Run the development server

```bash
npm run dev
```

Open the local URL printed by Vite (usually `http://localhost:5173`).

## Available scripts

```bash
npm run dev      # Start the local development server
npm run build    # Type-check and build for production
npm run preview  # Preview the production build
npm run lint     # Run ESLint
```

## Main application areas

| Route | Purpose |
|---|---|
| `/` | Landing page |
| `/projects` | Browse funding projects |
| `/project-detail/:id` | View a project |
| `/donate` | Donation information |
| `/about` | About the initiative |
| `/contact` | Contact page |
| `/admin` | Admin entry point |

Routes and functionality may evolve as the project is developed.

## Data and services

The application is documented around Supabase services for:
- Project records and funding information.
- Donation records.
- Project image storage.
- Database access policies.

Before using real donor or student information, review the database policies, authentication flow, and data-handling practices carefully.

## Deployment

The frontend can be deployed to a static hosting platform such as Vercel or Netlify.

1. Import this GitHub repository into your hosting provider.
2. Add the required public Supabase environment variables in the provider's project settings.
3. Confirm the Supabase database and storage policies are configured.
4. Run the production build and test the deployed routes.
5. Keep all private credentials out of frontend environment variables and source control.

## Collaboration

CertFund Africa was developed collaboratively. The repository is part of a team project, and contributions should be credited accurately to the people who worked on it.

## Future improvements

- Add a public live demo and screenshots.
- Document the exact database schema and setup scripts.
- Strengthen and document the authentication and authorization flow.
- Add automated tests and continuous integration.
- Provide clearer donation status and payment-provider documentation.

## License

The repository currently identifies the project as MIT licensed. See the `LICENSE` file for the full terms.

---

*Built to help learners access opportunities and move their careers forward.*

## Verification

```sh
npm run build
npm run test:database
```

The database test runs the migrations in embedded PostgreSQL with Supabase-compatible role and JWT fixtures. It checks owner-only access, private storage policies, sponsor assignments, and admin review. A full integration test requires a running Supabase Auth and Storage stack.

The screenshots are 3200 by 1960 pixel browser captures of the local production bundle. The public homepage and role selector rendered without a connected Supabase project.
