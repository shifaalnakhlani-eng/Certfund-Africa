-- Public website content and private registration records. Run inside Supabase.
create table public.projects (
 id uuid primary key default gen_random_uuid(), name text not null, date text default '',
 description text default '', image text default '', video_url text,
 goal_amount numeric, raised_amount numeric, status text, location text, donation_link text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.team_members (
 id uuid primary key default gen_random_uuid(), name text not null, role text not null, image text default '',
 order_index integer default 0, linkedin text, email text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.testimonials (
 id uuid primary key default gen_random_uuid(), name text not null, role text, location text,
 image text, rating integer check (rating between 1 and 5), feedback text, project text, date text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.success_stories (
 id uuid primary key default gen_random_uuid(), name text not null, age integer, location text, project text,
 image text, story text, impact text, date text, video_url text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.partners (
 id uuid primary key default gen_random_uuid(), name text not null, description text, logo text,
 logo_url text, website text, website_url text, is_active boolean not null default true, display_order integer default 0,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.users (
 id uuid primary key references auth.users(id) on delete cascade,
 email text not null, full_name text, phone text, role text not null,
 status text not null default 'active', created_at timestamptz not null default now()
);
create table public.students (
 id uuid primary key references auth.users(id) on delete cascade, email text not null,
 full_name text not null, phone text, date_of_birth date, nationality text, resident_country text,
 city text, address text, education_level text, id_document_url text, eligibility_age integer,
 eligibility_country text, eligibility_education text, registration_status text not null default 'pending',
 created_at timestamptz not null default now()
);
create table public.sponsor_users (
 id uuid primary key references auth.users(id) on delete cascade, email text not null,
 full_name text not null, phone text, age integer, nationality text, country text, city text,
 address text, organization text, sponsor_type text, id_document_url text, proof_of_funds_url text,
 eligibility_motivation text, eligibility_financial text, account_status text not null default 'pending',
 approval_status text not null default 'pending', created_at timestamptz not null default now()
);
create table public.sponsors (
 id uuid primary key default gen_random_uuid(), user_id uuid references auth.users(id),
 name text, email text, phone text, address text, city text, country text, organization text,
 project_id uuid references public.projects(id), amount numeric, contribution_amount numeric,
 active_sponsorships integer default 0, max_sponsorships integer default 5,
 status text default 'active', created_at timestamptz not null default now()
);
create table public.applications (
 id uuid primary key default gen_random_uuid(), applicant_id uuid not null references public.users(id),
 project_id uuid references public.projects(id), assigned_sponsor_id uuid references public.users(id),
 full_name text, email text, phone text, date_of_birth text, gender text, nationality text, address text,
 city text, country text, education_level text, institution_name text, field_of_study text,
 graduation_year text, current_gpa text, certification_name text, certification_provider text,
 exam_center text, preferred_exam_date text, certification_cost text,
 why_certification text, career_goals text, financial_situation text, previous_certifications text,
 resume_url text, id_document_url text, transcript_url text, motivation_letter_url text,
 status text not null default 'pending', current_stage integer not null default 1,
 stage1_status text not null default 'pending', stage2_status text not null default 'not_started',
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.sponsor_assignments (
 id uuid primary key default gen_random_uuid(), sponsor_id uuid not null references public.users(id),
 application_id uuid not null references public.applications(id) on delete cascade,
 created_at timestamptz not null default now(), unique(sponsor_id,application_id)
);
create table public.sponsor_applications (
 id uuid primary key default gen_random_uuid(), sponsor_id uuid references public.users(id),
 project_id uuid references public.projects(id), status text not null default 'pending',
 message text, created_at timestamptz not null default now()
);
create table public.application_history (
 id uuid primary key default gen_random_uuid(), application_id uuid not null references public.applications(id) on delete cascade,
 changed_by_id uuid references public.users(id), old_status text, new_status text not null,
 stage integer, notes text, created_at timestamptz not null default now()
);
create table public.notifications (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references public.users(id),
 title text not null, message text not null, type text not null default 'info', link text,
 is_read boolean not null default false, created_at timestamptz not null default now()
);
create index applications_by_applicant on public.applications(applicant_id);
create index notifications_by_user on public.notifications(user_id);

create function public.assign_registration_role() returns trigger
language plpgsql set search_path='' as $$
begin
 if new.raw_app_meta_data->>'role' is null then
   new.raw_app_meta_data := coalesce(new.raw_app_meta_data,'{}'::jsonb) ||
     jsonb_build_object('role', case when new.raw_user_meta_data->>'role'='sponsor' then 'sponsor' else 'applicant' end);
 end if;
 return new;
end $$;
create trigger assign_certfund_registration_role before insert on auth.users
for each row execute function public.assign_registration_role();

create function public.sync_user_profile() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 insert into public.users(id,email,full_name,phone,role)
 values(new.id, coalesce(new.email,''), new.raw_user_meta_data->>'full_name',
  new.raw_user_meta_data->>'phone', coalesce(new.raw_app_meta_data->>'role','applicant'))
 on conflict(id) do update set email=excluded.email, role=excluded.role;
 return new;
end $$;
revoke all on function public.sync_user_profile() from public;
create trigger sync_certfund_user_profile after insert or update of raw_app_meta_data,email on auth.users
for each row execute function public.sync_user_profile();
