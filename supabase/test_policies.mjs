import { strict as assert } from 'node:assert';
import { readFile } from 'node:fs/promises';
import { PGlite } from '@electric-sql/pglite';

const db = new PGlite();
const applicant = '10000000-0000-0000-0000-000000000001';
const sponsor = '10000000-0000-0000-0000-000000000002';
const admin = '10000000-0000-0000-0000-000000000003';

async function act(id, role) {
    await db.exec('RESET ROLE');
    await db.query("select set_config('request.jwt.claims',$1,false)",
        [JSON.stringify({sub:id,app_metadata:{role}})]);
    await db.exec(id ? 'SET ROLE authenticated' : 'SET ROLE anon');
}
async function count(table) {
    return (await db.query('select count(*)::int n from '+table)).rows[0].n;
}
async function denied(sql, args=[]) {
    await assert.rejects(db.query(sql,args), /permission denied|row-level security/);
}
try {
    await db.exec(`
        CREATE ROLE anon;
        CREATE ROLE authenticated;
        CREATE SCHEMA auth;
        CREATE FUNCTION auth.jwt() RETURNS jsonb LANGUAGE sql STABLE AS
         'select coalesce(nullif(current_setting(''request.jwt.claims'',true),''''),''{}'')::jsonb';
        CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS
         'select (auth.jwt()->>''sub'')::uuid';
        GRANT USAGE ON SCHEMA auth TO anon, authenticated;
        CREATE TABLE auth.users(id uuid primary key,email text,raw_app_meta_data jsonb,raw_user_meta_data jsonb);
        CREATE SCHEMA storage;
        CREATE TABLE storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);
        CREATE TABLE storage.objects(id uuid default gen_random_uuid(),bucket_id text,name text);
        ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
        GRANT USAGE ON SCHEMA storage TO anon, authenticated;
        GRANT SELECT,INSERT ON storage.objects TO anon, authenticated;
    `);
    for (const path of ['supabase/migrations/202612090001_schema.sql',
                         'supabase/migrations/202612090002_security.sql','supabase/seed.sql']) {
        await db.exec(await readFile(path,'utf8'));
    }
    for (const [id, email, trusted, requested] of [
        [applicant,'applicant@example.invalid',{}, {role:'admin'}],
        [sponsor,'sponsor@example.invalid',{}, {role:'sponsor'}],
        [admin,'admin@example.invalid',{role:'admin'}, {}],
    ]) {
        await db.query('insert into auth.users values($1,$2,$3,$4)', [id,email,trusted,requested]);
    }
    assert.deepEqual((await db.query('select role from public.users order by id')).rows.map(row=>row.role),
        ['applicant','sponsor','admin']);

    await act(null,null);
    assert.equal(await count('public.projects'),1);
    await denied('select * from public.applications');
    await act(applicant,'applicant');
    await db.query("insert into public.students(id,email,full_name) values($1,'applicant@example.invalid','Demo Applicant')",[applicant]);
    await denied("insert into public.students(id,email,full_name,registration_status) values($1,'test@example.invalid','Other','approved')",[sponsor]);
    const entry = (await db.query('insert into public.applications(applicant_id) values($1) returning id',[applicant])).rows[0].id;
    assert.equal(await count('public.applications'),1);
    assert.equal((await db.query("update public.applications set status='approved'")).affectedRows,0);
    await db.query("insert into storage.objects(bucket_id,name) values('student-documents',$1)",[applicant+'/demo.pdf']);
    await denied("insert into storage.objects(bucket_id,name) values('student-documents',$1)",[sponsor+'/forbidden.pdf']);
    await act(sponsor,'sponsor');
    await db.query("insert into public.sponsor_users(id,email,full_name) values($1,'sponsor@example.invalid','Demo Sponsor')",[sponsor]);
    await db.query("insert into storage.objects(bucket_id,name) values('sponsor-documents',$1)",[sponsor+'/demo.pdf']);
    assert.equal(await count('public.applications'),0);
    assert.equal(await count('storage.objects'),1);
    await act(admin,'admin');
    assert.equal(await count('public.applications'),1);
    assert.equal(await count('storage.objects'),2);
    await db.query('insert into public.sponsor_assignments(sponsor_id,application_id) values($1,$2)',[sponsor,entry]);
    assert.equal((await db.query("update public.applications set status='approved'")).affectedRows,1);
    await act(sponsor,'sponsor');
    assert.equal(await count('public.sponsor_assignments'),1);
    assert.equal(await count('public.applications'),0);
    console.log('PostgreSQL verified signup role restrictions, catalog, ownership, private storage and admin review.');
} finally {
    await db.close();
}
